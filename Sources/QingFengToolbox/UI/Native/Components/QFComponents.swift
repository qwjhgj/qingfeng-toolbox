//
//  QFComponents.swift
//  清风工具箱 —— 原生界面通用组件
//
//  全部基于系统控件封装，保证 Dynamic Type、深浅色、无障碍语义自动生效。
//  触摸目标统一不小于 44pt（QFMetrics.rowMinHeight）。
//

import SwiftUI

// MARK: - 状态胶囊

/// 小胶囊标签：权限级别、连接状态、分类等
struct QFStatusPill: View {

    let text: String
    /// 自定义颜色，缺省用强调色
    var tint: Color? = nil

    @Environment(\.qfTheme) private var theme

    var body: some View {
        let color = tint ?? theme.accent
        Text(text)
            .font(.caption.weight(.semibold))
            .lineLimit(1)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .foregroundColor(color)
            .background(color.opacity(0.16))
            .clipShape(Capsule())
            .accessibilityLabel(Text(text))
    }
}

// MARK: - 通用信息行

/// 图标 + 标题 + 右侧说明 + chevron 的标准行
struct QFInfoRow: View {

    let systemImage: String
    let title: String
    /// 右侧次要文字
    var detail: String? = nil
    /// 是否显示右箭头（可跳转时显示）
    var showsChevron: Bool = false
    /// 图标颜色，缺省用强调色
    var iconTint: Color? = nil
    /// 标题颜色，缺省用正文主色
    var titleColor: Color? = nil

    @Environment(\.qfTheme) private var theme

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.body)
                .foregroundColor(iconTint ?? theme.accent)
                .frame(width: 28, alignment: .center)
                .accessibilityHidden(true)

            Text(title)
                .font(.body)
                .foregroundColor(titleColor ?? theme.textPrimary)
                .lineLimit(1)

            Spacer(minLength: 8)

            if let detail = detail {
                Text(detail)
                    .font(.subheadline)
                    .foregroundColor(theme.textTertiary)
                    .lineLimit(1)
            }

            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundColor(theme.textTertiary.opacity(0.75))
                    .accessibilityHidden(true)
            }
        }
        .frame(minHeight: QFMetrics.rowMinHeight)
        .contentShape(Rectangle())
    }
}

// MARK: - 指标块

/// 首页指标块：标题 + 数值 + 补充说明
struct QFMetricTile: View {

    let metric: HomeMetric

    @Environment(\.qfTheme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: metric.systemImage)
                    .font(.footnote)
                    .foregroundColor(theme.accent)
                    .accessibilityHidden(true)

                Text(metric.title)
                    .font(.footnote)
                    .foregroundColor(theme.textTertiary)
                    .lineLimit(1)
            }

            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(metric.value)
                    .font(.title2.weight(.semibold))
                    .foregroundColor(theme.textPrimary)

                Text(metric.unit)
                    .font(.caption)
                    .foregroundColor(theme.textTertiary)
            }

            Text(metric.caption)
                .font(.caption2)
                .foregroundColor(theme.textTertiary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.cardSubtle)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - 分组标题

/// 分组标题（跟随 List 的 section header 使用）
struct QFSectionHeader: View {

    let title: String

    @Environment(\.qfTheme) private var theme

    var body: some View {
        Text(title)
            .font(.footnote.weight(.semibold))
            .foregroundColor(theme.textTertiary)
            .textCase(nil)
    }
}

// MARK: - 视图修饰符

extension View {

    /// 卡片容器：统一内边距 + 卡片底色 + 连续圆角
    func qfCard(_ theme: QFTheme, padding: CGFloat = 16) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(theme.card)
            .clipShape(RoundedRectangle(cornerRadius: QFMetrics.cardCorner, style: .continuous))
    }

    /// 列表页统一底色（配合 .scrollContentBackground(.hidden) 使用）
    func qfPageBackground(_ theme: QFTheme) -> some View {
        self.background(theme.background.ignoresSafeArea())
    }
}
