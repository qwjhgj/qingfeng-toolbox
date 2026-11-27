//
//  HomePage.swift
//  清风工具箱 —— 首页概览
//
//  内容：应用抬头 + 权限/后端状态胶囊、四宫格指标、快捷入口、最近动态。
//  数据：QFSampleData 占位示例，接入后端后替换为 QFBackendService 返回值。
//

import SwiftUI

struct HomePage: View {

    /// 用于快捷入口切换底部标签
    @Binding var selection: QFTab

    @Environment(\.qfTheme) private var theme
    @EnvironmentObject private var config: AppConfig
    @EnvironmentObject private var permissionCenter: PermissionCenter

    @State private var summary: HomeSummary = QFSampleData.homeSummary

    private var metricColumns: [GridItem] {
        [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: QFMetrics.sectionSpacing) {
                    headerCard
                    metricsGrid
                    quickActions
                    activitySection
                }
                .padding(.horizontal, QFMetrics.pagePadding)
                .padding(.top, 8)
                .padding(.bottom, 24)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(theme.background.ignoresSafeArea())
            .navigationTitle("清风工具箱")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - 抬头

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(summary.appName)
                    .font(.title2.weight(.bold))
                    .foregroundColor(theme.textPrimary)

                Spacer(minLength: 8)

                QFStatusPill(text: permissionCenter.level.title)
            }

            Text(summary.greeting)
                .font(.subheadline)
                .foregroundColor(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                QFStatusPill(
                    text: config.isBackendConfigured ? "后端已配置" : "后端未配置",
                    tint: config.isBackendConfigured ? theme.accent : Color.orange
                )
                QFStatusPill(text: "v" + summary.versionText, tint: theme.textTertiary)
            }
        }
        .qfCard(theme)
    }

    // MARK: - 指标

    private var metricsGrid: some View {
        VStack(alignment: .leading, spacing: 12) {
            QFSectionHeader(title: "运行概览")

            LazyVGrid(columns: metricColumns, spacing: 12) {
                ForEach(metricsForDisplay) { metric in
                    QFMetricTile(metric: metric)
                }
            }
        }
    }

    /// 权限级别一项用实时数据，其余沿用占位示例
    private var metricsForDisplay: [HomeMetric] {
        summary.metrics.map { metric in
            guard metric.id == "metric-permission" else { return metric }
            return HomeMetric(
                id: metric.id,
                title: metric.title,
                value: permissionCenter.level.title,
                unit: "",
                caption: "已启用 \(permissionCenter.availableCapabilities.count) 项能力",
                systemImage: metric.systemImage
            )
        }
    }

    // MARK: - 快捷入口

    private var quickActions: some View {
        VStack(alignment: .leading, spacing: 12) {
            QFSectionHeader(title: "快捷入口")

            LazyVGrid(columns: metricColumns, spacing: 12) {
                quickAction(tab: .assistant, detail: "对话与模型开关")
                quickAction(tab: .files, detail: "沙盒文件浏览")
                quickAction(tab: .network, detail: "连通性与测速")
                quickAction(tab: .skills, detail: "本地技能清单")
            }
        }
    }

    private func quickAction(tab: QFTab, detail: String) -> some View {
        Button {
            QFHaptics.tap()
            selection = tab
        } label: {
            HStack(spacing: 10) {
                Image(systemName: tab.systemImage)
                    .font(.body)
                    .foregroundColor(theme.accent)
                    .frame(width: 26)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text(tab.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(theme.textPrimary)
                    Text(detail)
                        .font(.caption2)
                        .foregroundColor(theme.textTertiary)
                        .lineLimit(1)
                }

                Spacer(minLength: 0)
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: QFMetrics.rowMinHeight, alignment: .leading)
            .background(theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text("切换到 \(tab.title)"))
    }

    // MARK: - 最近动态

    private var activitySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            QFSectionHeader(title: "最近动态")

            VStack(spacing: 0) {
                ForEach(Array(summary.activities.enumerated()), id: \.element.id) { index, item in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: item.systemImage)
                            .font(.footnote)
                            .foregroundColor(theme.accent)
                            .frame(width: 24)
                            .accessibilityHidden(true)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.title)
                                .font(.subheadline.weight(.medium))
                                .foregroundColor(theme.textPrimary)
                            Text(item.detail)
                                .font(.caption)
                                .foregroundColor(theme.textTertiary)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Spacer(minLength: 8)

                        Text(item.timeText)
                            .font(.caption2)
                            .foregroundColor(theme.textTertiary)
                    }
                    .padding(.vertical, 12)
                    .frame(minHeight: QFMetrics.rowMinHeight, alignment: .top)

                    if index < summary.activities.count - 1 {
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
}
