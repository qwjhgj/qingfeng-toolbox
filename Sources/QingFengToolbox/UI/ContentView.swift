//
//  ContentView.swift
//  清风工具箱 iOS 原生壳 —— 主界面
//
//  界面结构：
//    ZStack
//      ├─ 纯黑底（与网页 #000000 一致，避免启动白闪）
//      ├─ WebViewContainer（全屏，沉浸式，安全区由网页 viewport-fit=cover 处理）
//      └─ 覆盖层：顶部加载进度条 / 右上设置入口 / 左下返回按钮 / 错误提示
//
//  返回手势：WKWebView 自带边缘右滑返回（WebViewContainer 中已开启
//  allowsBackForwardNavigationGestures），此处额外提供可点击的返回按钮。
//

import SwiftUI

struct ContentView: View {

    @EnvironmentObject private var config: AppConfig
    @EnvironmentObject private var permissionCenter: PermissionCenter

    /// 包内网页根目录（启动时定位一次）
    @State private var webRoot: URL? = WebResourceLocator.webRoot()

    @State private var canGoBack = false
    @State private var isLoading = true
    @State private var loadError: String?

    /// 界面按钮 → WebView 的操作通道
    @State private var navigator = WebNavigator()

    @State private var showSettings = false
    /// 用于「重新加载」：改变该值会重建 WebView
    @State private var reloadToken = UUID()

    /// 主题色（与网页青绿品牌色一致）
    private let brandColor = Color(red: 0.176, green: 0.831, blue: 0.749)

    var body: some View {
        ZStack(alignment: .top) {
            Color.black.ignoresSafeArea()

            pageLayer

            overlayLayer
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showSettings) {
            ConnectionSettingsView(isInitialSetup: false)
                .environmentObject(config)
                .environmentObject(permissionCenter)
        }
    }

    // MARK: - 页面层

    @ViewBuilder
    private var pageLayer: some View {
        switch config.pageSource {
        case .bundled:
            if let root = webRoot {
                webView(source: .bundled(webRoot: root))
            } else {
                BundledResourceMissingView(brandColor: brandColor)
            }

        case .remote:
            if let backend = config.normalizedBackendURL {
                webView(source: .remote(baseURL: backend))
            } else {
                BackendNotConfiguredView(brandColor: brandColor) {
                    showSettings = true
                }
            }
        }
    }

    private func webView(source: WebLoadSource) -> some View {
        WebViewContainer(source: source,
                         backendProvider: { config.normalizedBackendURL },
                         permissionCenter: permissionCenter,
                         navigator: navigator,
                         bridgeVersion: permissionCenter.level.rawValue,
                         canGoBack: $canGoBack,
                         isLoading: $isLoading,
                         loadError: $loadError)
            .ignoresSafeArea()
            // 切换「包内 / 在线」或点重新加载时重建 WebView（scheme handler 需要在创建时注册）
            .id(config.pageSource.rawValue + reloadToken.uuidString)
    }

    // MARK: - 覆盖层

    private var overlayLayer: some View {
        ZStack(alignment: .top) {
            // 顶部加载进度条
            VStack(spacing: 0) {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(.linear)
                        .tint(brandColor)
                }
                Spacer()
            }

            // 右上角设置入口（半透明，尽量不遮挡网页内容）
            HStack {
                Spacer()
                Button(action: { showSettings = true }) {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white.opacity(0.75))
                        .frame(width: 30, height: 30)
                        .background(Color.white.opacity(0.10))
                        .clipShape(Circle())
                }
                .opacity(0.55)
            }
            .padding(.trailing, 8)
            .padding(.top, 2)

            // 左下角返回按钮（网页有历史时才出现；边缘右滑手势同样有效）
            if canGoBack {
                VStack {
                    Spacer()
                    HStack {
                        Button(action: goBack) {
                            Image(systemName: "chevron.backward")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(.white.opacity(0.85))
                                .frame(width: 40, height: 40)
                                .background(Color.black.opacity(0.55))
                                .overlay(Circle().stroke(Color.white.opacity(0.18), lineWidth: 0.5))
                                .clipShape(Circle())
                        }
                        Spacer()
                    }
                    .padding(.leading, 14)
                    .padding(.bottom, 28)
                }
            }

            // 加载失败提示
            if let message = loadError {
                ErrorOverlayView(message: message,
                                 brandColor: brandColor,
                                 onRetry: {
                                     loadError = nil
                                     isLoading = true
                                     reloadToken = UUID()
                                 },
                                 onShowSettings: { showSettings = true })
            }
        }
        .animation(.easeInOut(duration: 0.2), value: canGoBack)
    }

    // MARK: - 动作

    private func goBack() {
        // 通过操作通道让 WKWebView 回到上一页（ContentView 不直接持有 WebView 实例）
        navigator.goBack()
    }
}

// MARK: - 辅助界面

/// 包内资源缺失提示（打包时 Resources 未嵌入会出现）
private struct BundledResourceMissingView: View {
    let brandColor: Color

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "shippingbox")
                .font(.system(size: 38, weight: .light))
                .foregroundColor(brandColor)

            Text("未找到随包网页资源")
                .font(.headline)
                .foregroundColor(.white)

            Text("请确认打包时已把 Sources/QingFengToolbox/Resources 打进 App，\n其中应包含 index.html、manifest.json、icon-*.png 与 assets/fonts。")
                .font(.footnote)
                .foregroundColor(.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
    }
}

/// 后端未配置提示
private struct BackendNotConfiguredView: View {
    let brandColor: Color
    let onConfigure: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 38, weight: .light))
                .foregroundColor(brandColor)

            Text("尚未配置电脑后端地址")
                .font(.headline)
                .foregroundColor(.white)

            Text("在线页面模式需要先填写电脑后端地址，形如 http://192.168.1.10:8412")
                .font(.footnote)
                .foregroundColor(.white.opacity(0.6))
                .multilineTextAlignment(.center)

            Button(action: onConfigure) {
                Text("去填写")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.black)
                    .padding(.horizontal, 26)
                    .padding(.vertical, 10)
                    .background(brandColor)
                    .clipShape(Capsule())
            }
            .padding(.top, 6)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
    }
}

/// 加载失败覆盖层
private struct ErrorOverlayView: View {
    let message: String
    let brandColor: Color
    let onRetry: () -> Void
    let onShowSettings: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 30, weight: .light))
                .foregroundColor(brandColor)

            Text("页面加载失败")
                .font(.headline)
                .foregroundColor(.white)

            Text(message)
                .font(.footnote)
                .foregroundColor(.white.opacity(0.6))
                .multilineTextAlignment(.center)

            HStack(spacing: 12) {
                Button(action: onRetry) {
                    Text("重新加载")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.black)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 9)
                        .background(brandColor)
                        .clipShape(Capsule())
                }

                Button(action: onShowSettings) {
                    Text("连接设置")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 9)
                        .overlay(Capsule().stroke(Color.white.opacity(0.25), lineWidth: 1))
                }
            }
            .padding(.top, 4)
        }
        .padding(24)
        .frame(maxWidth: 320)
        .background(Color(white: 0.08))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.white.opacity(0.12), lineWidth: 0.5))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.5), radius: 20, y: 8)
    }
}
