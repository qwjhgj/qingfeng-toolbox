//
//  QFNativeRootView.swift
//  清风工具箱 —— 原生界面根容器
//
//  结构：TabView 六页，底部标签栏系统原生；
//        主题由本视图按「外观设置 + 系统配色」解析后注入 environment，
//        子页面统一用 @Environment(\.qfTheme) 取色，不各自硬编码。
//
//  说明：网页版完整界面保留在「设置 → 完整网页版」入口内，ContentView 与
//        WebViewContainer 均未删除。
//

import SwiftUI

// MARK: - 底部标签

/// 六个原生页面
enum QFTab: String, CaseIterable, Identifiable, Hashable {

    case home
    case assistant
    case files
    case network
    case skills
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home:      return "首页"
        case .assistant: return "AI 助手"
        case .files:     return "文件"
        case .network:   return "网络"
        case .skills:    return "技能"
        case .settings:  return "设置"
        }
    }

    /// 标签栏图标（SF Symbols）
    var systemImage: String {
        switch self {
        case .home:      return "square.grid.2x2.fill"
        case .assistant: return "bubble.left.and.bubble.right.fill"
        case .files:     return "folder.fill"
        case .network:   return "antenna.radiowaves.left.and.right"
        case .skills:    return "sparkles"
        case .settings:  return "gearshape.fill"
        }
    }
}

// MARK: - 根视图

struct QFNativeRootView: View {

    /// 系统配色（外观设置为「跟随系统」时使用）
    @Environment(\.colorScheme) private var colorScheme

    /// 外观设置，与设置页共用同一个存储键
    @AppStorage(QFAppearance.storageKey) private var appearanceRaw: String = QFAppearance.dark.rawValue

    @State private var selection: QFTab = .home

    var body: some View {
        let theme = QFTheme.resolve(effectiveScheme)

        TabView(selection: $selection) {
            HomePage(selection: $selection)
                .tabItem { Label(QFTab.home.title, systemImage: QFTab.home.systemImage) }
                .tag(QFTab.home)

            AIAssistantPage()
                .tabItem { Label(QFTab.assistant.title, systemImage: QFTab.assistant.systemImage) }
                .tag(QFTab.assistant)

            FileManagerPage()
                .tabItem { Label(QFTab.files.title, systemImage: QFTab.files.systemImage) }
                .tag(QFTab.files)

            NetworkToolsPage()
                .tabItem { Label(QFTab.network.title, systemImage: QFTab.network.systemImage) }
                .tag(QFTab.network)

            SkillsPage()
                .tabItem { Label(QFTab.skills.title, systemImage: QFTab.skills.systemImage) }
                .tag(QFTab.skills)

            SettingsPage()
                .tabItem { Label(QFTab.settings.title, systemImage: QFTab.settings.systemImage) }
                .tag(QFTab.settings)
        }
        .tint(theme.accent)
        .environment(\.qfTheme, theme)
    }

    /// 外观设置优先，跟随系统时回落到系统配色
    private var effectiveScheme: ColorScheme {
        QFAppearance.from(appearanceRaw).colorScheme ?? colorScheme
    }
}

#if DEBUG
struct QFNativeRootView_Previews: PreviewProvider {
    static var previews: some View {
        QFNativeRootView()
            .environmentObject(AppConfig())
            .environmentObject(PermissionCenter())
    }
}
#endif
