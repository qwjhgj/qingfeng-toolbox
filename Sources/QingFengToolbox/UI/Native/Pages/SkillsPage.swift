//
//  SkillsPage.swift
//  清风工具箱 —— 技能中心
//
//  内容：分类筛选、技能清单、收藏与启停开关（仅本地状态）。
//  TODO: 接入后端后，技能清单与启停状态改由 QFBackendService 提供与持久化。
//

import SwiftUI

struct SkillsPage: View {

    @Environment(\.qfTheme) private var theme

    @State private var skills: [SkillItem] = QFSampleData.skills
    @State private var selectedCategory: SkillCategory = .all
    @State private var keyword: String = ""

    private var filteredSkills: [SkillItem] {
        skills.filter { skill in
            let matchesCategory = selectedCategory == .all || skill.category == selectedCategory
            let trimmed = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
            let matchesKeyword = trimmed.isEmpty
                || skill.name.localizedCaseInsensitiveContains(trimmed)
                || skill.summary.localizedCaseInsensitiveContains(trimmed)
            return matchesCategory && matchesKeyword
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    categoryChips
                        .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                        .listRowBackground(Color.clear)
                }

                Section {
                    if filteredSkills.isEmpty {
                        Text("没有匹配的技能")
                            .font(.subheadline)
                            .foregroundColor(theme.textTertiary)
                            .frame(minHeight: QFMetrics.rowMinHeight)
                            .listRowBackground(theme.card)
                    } else {
                        ForEach(filteredSkills) { skill in
                            skillRow(skill)
                                .listRowBackground(theme.card)
                        }
                    }
                } header: {
                    QFSectionHeader(title: "共 \(filteredSkills.count) 项")
                } footer: {
                    Text("收藏与启停目前只改本地状态，重启应用后恢复默认。")
                        .font(.caption2)
                        .foregroundColor(theme.textTertiary)
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(theme.background.ignoresSafeArea())
            .searchable(text: $keyword, placement: .navigationBarDrawer(displayMode: .always), prompt: "搜索技能")
            .navigationTitle("技能中心")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - 分类

    private var categoryChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(SkillCategory.allCases) { category in
                    Button {
                        QFHaptics.tap()
                        selectedCategory = category
                    } label: {
                        Text(category.title)
                            .font(.footnote.weight(.medium))
                            .foregroundColor(selectedCategory == category ? theme.onAccent : theme.textSecondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(selectedCategory == category ? theme.accent : theme.card)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selectedCategory == category ? [.isSelected] : [])
                }
            }
            .padding(.horizontal, QFMetrics.pagePadding)
        }
    }

    // MARK: - 行

    private func skillRow(_ skill: SkillItem) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: skill.systemImage)
                .font(.footnote)
                .foregroundColor(skill.isEnabled ? theme.accent : theme.textTertiary)
                .frame(width: 24)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(skill.name)
                        .font(.subheadline.weight(.medium))
                        .foregroundColor(theme.textPrimary)

                    QFStatusPill(text: skill.category.title, tint: theme.textTertiary)
                }

                Text(skill.summary)
                    .font(.caption)
                    .foregroundColor(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            VStack(spacing: 10) {
                Button {
                    toggleFavorite(skill.id)
                } label: {
                    Image(systemName: skill.isFavorite ? "star.fill" : "star")
                        .font(.footnote)
                        .foregroundColor(skill.isFavorite ? theme.accent : theme.textTertiary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(skill.isFavorite ? "取消收藏 \(skill.name)" : "收藏 \(skill.name)"))

                Toggle("", isOn: bindingForEnabled(skill.id))
                    .labelsHidden()
                    .tint(theme.accent)
                    .accessibilityLabel(Text("启用 \(skill.name)"))
            }
        }
        .padding(.vertical, 4)
        .frame(minHeight: QFMetrics.rowMinHeight, alignment: .top)
    }

    // MARK: - 状态修改

    private func toggleFavorite(_ id: String) {
        guard let index = skills.firstIndex(where: { $0.id == id }) else { return }
        QFHaptics.tap()
        skills[index].isFavorite.toggle()
    }

    private func bindingForEnabled(_ id: String) -> Binding<Bool> {
        Binding(
            get: { skills.first(where: { $0.id == id })?.isEnabled ?? false },
            set: { newValue in
                guard let index = skills.firstIndex(where: { $0.id == id }) else { return }
                skills[index].isEnabled = newValue
            }
        )
    }
}
