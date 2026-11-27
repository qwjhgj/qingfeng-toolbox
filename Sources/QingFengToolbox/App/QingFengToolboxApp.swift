//
//  QingFengToolboxApp.swift
//  清风工具箱 iOS 原生壳 —— App 入口
//
//  生命周期使用 SwiftUI App（iOS 16+），
//  主界面在 ContentView，网页由 WebViewContainer 内的 WKWebView 承载。
//

import SwiftUI

@main
struct QingFengToolboxApp: App {

    /// 全局配置：后端地址、页面来源（包内 / 远端）
    @StateObject private var config = AppConfig()

    /// 权限中心：普通沙盒 / MDM 受管 / 越狱 三级自适应判定
    @StateObject private var permissionCenter = PermissionCenter()

    /// 外观设置（与 QFNativeRootView、SettingsPage 共用同一个存储键）
    @AppStorage(QFAppearance.storageKey) private var appearanceRaw: String = QFAppearance.dark.rawValue

    var body: some Scene {
        WindowGroup {
            // 原生六页（TabView）；改造前的网页界面保留在「设置 → 完整网页版」入口内
            QFNativeRootView()
                .environmentObject(config)
                .environmentObject(permissionCenter)
                // 外观由「设置 → 外观」决定，选择「跟随系统」时交给系统
                .preferredColorScheme(QFAppearance.from(appearanceRaw).colorScheme)
                .onAppear {
                    // 启动即做一次权限判定（纯本地判断，不上报、不写任何文件）
                    permissionCenter.refresh()
                }
        }
    }
}
