//
//  QFTheme.swift
//  清风工具箱 —— 原生界面主题令牌
//
//  设计口径（沿用电脑版黑底青绿的视觉语言，但全部由原生控件实现）：
//    • 深色（默认）：背景 #000000、卡片 #161616、正文 #FFFFFF / #D9D9D9、次要文字 #A6A6A6
//    • 浅色（跟随系统）：背景 #F2F2F7、卡片 #FFFFFF、正文 #000000 / #1C1C1E、次要文字 #8E8E93
//    • 强调色 #2DD4BF 只用于按钮填充、选中态与关键图标，不做大面积背景
//
//  使用方式：根视图注入 .environment(\.qfTheme, QFTheme.resolve(colorScheme))，
//  子视图用 @Environment(\.qfTheme) private var theme 读取当前主题。
//

import SwiftUI

// MARK: - 外观模式

/// 外观模式：跟随系统 / 强制深色 / 强制浅色
enum QFAppearance: String, CaseIterable, Identifiable {

    case system
    case dark
    case light

    /// UserDefaults 存储键（App 入口与设置页共用同一个 key）
    static let storageKey = "qf.appearance"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return "跟随系统"
        case .dark:   return "深色"
        case .light:  return "浅色"
        }
    }

    /// nil 表示不强制，交给系统决定
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .dark:   return .dark
        case .light:  return .light
        }
    }

    /// 从存储字符串安全还原，非法值回落到深色
    static func from(_ rawValue: String) -> QFAppearance {
        QFAppearance(rawValue: rawValue) ?? .dark
    }
}

// MARK: - 颜色扩展

extension Color {

    /// 用 0xRRGGBB 字面量构造颜色，便于与设计稿色值一一对应
    init(qfHex hex: UInt32, opacity: Double = 1.0) {
        let red = Double((hex >> 16) & 0xFF) / 255.0
        let green = Double((hex >> 8) & 0xFF) / 255.0
        let blue = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: opacity)
    }
}

// MARK: - 尺寸令牌

enum QFMetrics {

    /// 卡片圆角
    static let cardCorner: CGFloat = 16
    /// 行最小高度（满足 iOS 44pt 触摸目标）
    static let rowMinHeight: CGFloat = 44
    /// 页面左右留白
    static let pagePadding: CGFloat = 16
    /// 分组之间的间距
    static let sectionSpacing: CGFloat = 18
}

// MARK: - 主题

/// 一次性传给视图的颜色集合，避免各页面各自硬编码色值
struct QFTheme {

    /// 是否为深色主题
    let isDark: Bool

    /// 页面底色
    let background: Color
    /// 卡片 / 列表行底色
    let card: Color
    /// 卡片内再浅一层的小块底色（如指标块）
    let cardSubtle: Color
    /// 正文主色
    let textPrimary: Color
    /// 正文次级色
    let textSecondary: Color
    /// 说明文字、时间戳
    let textTertiary: Color
    /// 分隔线
    let separator: Color
    /// 强调色（青绿）
    let accent: Color
    /// 强调色淡底（选中态背景）
    let accentSoft: Color
    /// 强调色填充块上的文字色
    let onAccent: Color

    static let dark = QFTheme(
        isDark: true,
        background: Color(qfHex: 0x000000),
        card: Color(qfHex: 0x161616),
        cardSubtle: Color(qfHex: 0x1F1F1F),
        textPrimary: Color(qfHex: 0xFFFFFF),
        textSecondary: Color(qfHex: 0xD9D9D9),
        textTertiary: Color(qfHex: 0xA6A6A6),
        separator: Color(qfHex: 0x2C2C2E),
        accent: Color(qfHex: 0x2DD4BF),
        accentSoft: Color(qfHex: 0x2DD4BF, opacity: 0.15),
        onAccent: Color(qfHex: 0x00110F)
    )

    static let light = QFTheme(
        isDark: false,
        background: Color(qfHex: 0xF2F2F7),
        card: Color(qfHex: 0xFFFFFF),
        cardSubtle: Color(qfHex: 0xF6F6FA),
        textPrimary: Color(qfHex: 0x000000),
        textSecondary: Color(qfHex: 0x1C1C1E),
        textTertiary: Color(qfHex: 0x8E8E93),
        separator: Color(qfHex: 0xE3E3E8),
        accent: Color(qfHex: 0x2DD4BF),
        accentSoft: Color(qfHex: 0x2DD4BF, opacity: 0.18),
        onAccent: Color(qfHex: 0x00201C)
    )

    /// 按当前配色方案取主题
    static func resolve(_ scheme: ColorScheme) -> QFTheme {
        scheme == .dark ? .dark : .light
    }
}

// MARK: - 环境注入

private struct QFThemeKey: EnvironmentKey {
    static let defaultValue: QFTheme = .dark
}

extension EnvironmentValues {
    /// 当前主题，由根视图注入
    var qfTheme: QFTheme {
        get { self[QFThemeKey.self] }
        set { self[QFThemeKey.self] = newValue }
    }
}
