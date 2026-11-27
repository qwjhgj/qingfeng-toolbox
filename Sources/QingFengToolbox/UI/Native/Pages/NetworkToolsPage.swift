//
//  NetworkToolsPage.swift
//  清风工具箱 —— 网络工具
//
//  内容：最近一次测速结果卡片、测速入口、网络工具清单（含实现状态）。
//  TODO: 测速与探测均待接入后端，当前按钮只给出占位提示，不伪造测量数值。
//

import SwiftUI

struct NetworkToolsPage: View {

    @Environment(\.qfTheme) private var theme
    @EnvironmentObject private var config: AppConfig

    @State private var latestResult: SpeedTestResult? = QFSampleData.speedTestResults.first
    @State private var isTesting: Bool = false
    @State private var hint: String?

    private let tools: [NetworkTool] = QFSampleData.networkTools

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: QFMetrics.sectionSpacing) {
                    speedCard
                    toolList
                    noteCard
                }
                .padding(.horizontal, QFMetrics.pagePadding)
                .padding(.top, 8)
                .padding(.bottom, 24)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(theme.background.ignoresSafeArea())
            .navigationTitle("网络工具")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - 测速卡

    private var speedCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                QFSectionHeader(title: "带宽测速")
                Spacer(minLength: 8)
                QFStatusPill(
                    text: config.isBackendConfigured ? "后端已配置" : "后端未配置",
                    tint: config.isBackendConfigured ? theme.accent : Color.orange
                )
            }

            if let result = latestResult {
                HStack(spacing: 12) {
                    speedTile(title: "下行", value: result.downloadText, unit: "Mbps")
                    speedTile(title: "上行", value: result.uploadText, unit: "Mbps")
                }

                HStack(spacing: 8) {
                    QFStatusPill(text: "延迟 \(result.latencyMs) ms", tint: theme.textTertiary)
                    QFStatusPill(text: "抖动 \(result.jitterMs) ms", tint: theme.textTertiary)
                    QFStatusPill(text: result.timeText, tint: theme.textTertiary)
                }

                Text("节点：\(result.server)")
                    .font(.caption2)
                    .foregroundColor(theme.textTertiary)
            } else {
                Text("还没有测速记录")
                    .font(.subheadline)
                    .foregroundColor(theme.textTertiary)
            }

            Button {
                runPlaceholderTest()
            } label: {
                HStack(spacing: 8) {
                    if isTesting {
                        ProgressView()
                            .progressViewStyle(.circular)
                    } else {
                        Image(systemName: "bolt.fill")
                    }
                    Text(isTesting ? "测量中…" : "开始测速")
                        .font(.subheadline.weight(.semibold))
                }
                .frame(maxWidth: .infinity, minHeight: 42)
                .foregroundColor(theme.onAccent)
                .background(theme.accent)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(isTesting)

            if let hint = hint {
                Text(hint)
                    .font(.caption)
                    .foregroundColor(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .qfCard(theme)
    }

    private func speedTile(title: String, value: String, unit: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundColor(theme.textTertiary)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    .font(.title2.weight(.bold))
                    .foregroundColor(theme.textPrimary)
                Text(unit)
                    .font(.caption2)
                    .foregroundColor(theme.textTertiary)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.cardSubtle)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    // MARK: - 工具清单

    private var toolList: some View {
        VStack(alignment: .leading, spacing: 12) {
            QFSectionHeader(title: "工具箱")

            VStack(spacing: 0) {
                ForEach(Array(tools.enumerated()), id: \.element.id) { index, tool in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: tool.systemImage)
                            .font(.footnote)
                            .foregroundColor(tool.isImplemented ? theme.accent : theme.textTertiary)
                            .frame(width: 24)
                            .accessibilityHidden(true)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(tool.name)
                                .font(.subheadline.weight(.medium))
                                .foregroundColor(theme.textPrimary)
                            Text(tool.summary)
                                .font(.caption)
                                .foregroundColor(theme.textTertiary)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Spacer(minLength: 8)

                        QFStatusPill(
                            text: tool.statusText,
                            tint: tool.isImplemented ? theme.accent : theme.textTertiary
                        )
                    }
                    .padding(.vertical, 12)
                    .frame(minHeight: QFMetrics.rowMinHeight, alignment: .top)

                    if index < tools.count - 1 {
                        Divider().overlay(theme.separator)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 2)
            .background(theme.card)
            .clipShape(RoundedRectangle(cornerRadius: QFMetrics.cardCorner, style: .continuous))
        }
    }

    private var noteCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("说明")
                .font(.footnote.weight(.semibold))
                .foregroundColor(theme.textSecondary)
            Text("测速与探测都需要电脑端后端配合（同一局域网、后端已启动）。以上数值为界面占位示例，不代表真实测量结果。")
                .font(.caption)
                .foregroundColor(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .qfCard(theme)
    }

    // MARK: - 占位测速

    private func runPlaceholderTest() {
        QFHaptics.tap()
        isTesting = true
        hint = nil

        // TODO: 替换为 QFBackendService.runSpeedTest()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            isTesting = false
            hint = "测速接口尚未接入（TODO：QFBackendService.runSpeedTest），接入后此处刷新真实结果。"
        }
    }
}
