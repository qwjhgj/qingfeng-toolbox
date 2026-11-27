//
//  FileManagerPage.swift
//  清风工具箱 —— 文件管理
//
//  内容：沙盒目录浏览（根目录 → 逐级进入）、排序切换、条目行样式。
//  数据：QFSampleData 占位示例；本页不读写真实文件系统，仅展示结构。
//  TODO: 接入后端后，文件列表改由 QFBackendService.fetchFiles(parentID:) 提供，
//        当前 entries 替换为接口返回值。
//

import SwiftUI

struct FileManagerPage: View {

    @Environment(\.qfTheme) private var theme

    @State private var entries: [FileEntry] = QFSampleData.fileEntries
    @State private var sortOrder: FileSortOrder = .name

    /// 根目录条目（parentID 为 nil）
    private var rootEntries: [FileEntry] {
        QFFileSorting.apply(entries.filter { $0.parentID == nil }, order: sortOrder)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    summaryRow
                }

                Section {
                    ForEach(rootEntries) { entry in
                        if entry.isFolder {
                            NavigationLink {
                                FileListPage(
                                    entries: entries,
                                    parentID: entry.id,
                                    sortOrder: $sortOrder,
                                    title: entry.name
                                )
                            } label: {
                                QFFileRow(entry: entry)
                            }
                            .listRowBackground(theme.card)
                        } else {
                            QFFileRow(entry: entry)
                                .listRowBackground(theme.card)
                        }
                    }
                } header: {
                    QFSectionHeader(title: "沙盒根目录")
                } footer: {
                    Text("路径均为沙盒内相对路径，不展示真实的绝对路径。")
                        .font(.caption2)
                        .foregroundColor(theme.textTertiary)
                }
            }
            .scrollContentBackground(.hidden)
            .background(theme.background.ignoresSafeArea())
            .navigationTitle("文件管理")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Picker("排序方式", selection: $sortOrder) {
                            ForEach(FileSortOrder.allCases) { order in
                                Text(order.title).tag(order)
                            }
                        }
                    } label: {
                        Image(systemName: "arrow.up.arrow.down")
                    }
                    .accessibilityLabel(Text("排序方式"))
                }
            }
        }
    }

    // MARK: - 概览行

    private var summaryRow: some View {
        HStack(spacing: 12) {
            Image(systemName: "internaldrive.fill")
                .font(.title3)
                .foregroundColor(theme.accent)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text("共 \(entries.count) 个条目")
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(theme.textPrimary)
                Text("当前排序：\(sortOrder.title)")
                    .font(.caption)
                    .foregroundColor(theme.textTertiary)
            }

            Spacer(minLength: 0)
        }
        .frame(minHeight: QFMetrics.rowMinHeight)
    }
}

// MARK: - 子目录浏览

/// 逐级进入的子目录列表；只做展示，不涉及真实文件 IO
struct FileListPage: View {

    @Environment(\.qfTheme) private var theme

    let entries: [FileEntry]
    let parentID: String
    @Binding var sortOrder: FileSortOrder
    let title: String

    private var children: [FileEntry] {
        QFFileSorting.apply(entries.filter { $0.parentID == parentID }, order: sortOrder)
    }

    var body: some View {
        List {
            if children.isEmpty {
                Section {
                    Text("此目录没有条目")
                        .font(.subheadline)
                        .foregroundColor(theme.textTertiary)
                        .frame(minHeight: QFMetrics.rowMinHeight)
                        .listRowBackground(theme.card)
                }
            } else {
                Section {
                    ForEach(children) { entry in
                        if entry.isFolder {
                            NavigationLink {
                                FileListPage(
                                    entries: entries,
                                    parentID: entry.id,
                                    sortOrder: $sortOrder,
                                    title: entry.name
                                )
                            } label: {
                                QFFileRow(entry: entry)
                            }
                            .listRowBackground(theme.card)
                        } else {
                            QFFileRow(entry: entry)
                                .listRowBackground(theme.card)
                        }
                    }
                } header: {
                    QFSectionHeader(title: title)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(theme.background.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - 条目行

struct QFFileRow: View {

    @Environment(\.qfTheme) private var theme

    let entry: FileEntry

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: entry.kind.systemImage)
                .font(.body)
                .foregroundColor(entry.isFolder ? theme.accent : theme.textSecondary)
                .frame(width: 26)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(entry.name)
                    .font(.body)
                    .foregroundColor(theme.textPrimary)
                    .lineLimit(1)
                Text("\(entry.kind.title) · \(entry.modifiedText)")
                    .font(.caption2)
                    .foregroundColor(theme.textTertiary)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            Text(entry.sizeText)
                .font(.caption)
                .foregroundColor(theme.textTertiary)
                .lineLimit(1)
        }
        .frame(minHeight: QFMetrics.rowMinHeight)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("\(entry.name)，\(entry.kind.title)，\(entry.sizeText)"))
    }
}

// MARK: - 排序

enum QFFileSorting {

    static func apply(_ items: [FileEntry], order: FileSortOrder) -> [FileEntry] {
        switch order {
        case .name:
            return items.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        case .size:
            return items.sorted { $0.sizeBytes > $1.sizeBytes }
        case .modified:
            return items.sorted { $0.modifiedAt > $1.modifiedAt }
        }
    }
}
