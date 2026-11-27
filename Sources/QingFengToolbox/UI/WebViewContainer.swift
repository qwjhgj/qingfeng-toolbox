//
//  WebViewContainer.swift
//  清风工具箱 iOS 原生壳 —— SwiftUI ↔ WKWebView 桥接层
//
//  职责：
//    1. 创建并配置 WKWebView（允许相机/麦克风、内联播放、JS 默认开启）
//    2. 按来源加载页面：
//       - .bundled：qingfeng://local/index.html（包内资源，通过 LocalSchemeHandler 提供）
//       - .remote ：电脑后端页面（http://<后端IP>:8412/）
//    3. 处理网页需要的系统能力：弹窗（alert/confirm/prompt）、文件选择、媒体采集授权
//    4. 维护返回手势状态（canGoBack）与加载状态、错误信息，回传给 SwiftUI
//    5. 每页加载完成后把权限级别注入网页（window.QingFengNative）
//

import SwiftUI
import WebKit
import UIKit
import UniformTypeIdentifiers

/// 页面加载来源（运行时形态）
enum WebLoadSource: Equatable {
    /// 包内内置页面
    case bundled(webRoot: URL)
    /// 电脑后端在线页面
    case remote(baseURL: URL)
}

/// WebView 操作通道：让 SwiftUI 界面上的按钮（如返回）能作用到 WKWebView
/// ContentView 持有它，WebViewContainer 的 Coordinator 在 attach 时把实际动作填进来。
final class WebNavigator {
    /// 返回上一页（由 Coordinator 注入）
    var goBackHandler: (() -> Void)?

    func goBack() {
        goBackHandler?()
    }
}

struct WebViewContainer: UIViewRepresentable {

    let source: WebLoadSource
    /// 后端地址提供者：每次 /api 请求时实时读取，用户改完设置立刻生效
    let backendProvider: () -> URL?
    /// 权限中心（用于向网页注入能力信息）
    let permissionCenter: PermissionCenter
    /// 界面按钮 → WebView 的操作通道
    let navigator: WebNavigator
    /// 权限桥版本（等于当前权限级别的原始值），变化时重新向网页注入能力信息
    let bridgeVersion: String

    @Binding var canGoBack: Bool
    @Binding var isLoading: Bool
    @Binding var loadError: String?

    // MARK: - UIViewRepresentable

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()

        // 包内页面：注册 qingfeng:// 虚拟站点，静态资源走包内，/api 走后端转发
        if case .bundled(let webRoot) = source {
            let handler = LocalSchemeHandler(webRoot: webRoot,
                                             backendURLProvider: backendProvider)
            configuration.setURLSchemeHandler(handler, forURLScheme: LocalSchemeHandler.scheme)
        }

        // 与网页能力相关的配置
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = true
        configuration.allowsInlineMediaPlayback = true              // 视频不强制全屏
        configuration.mediaTypesRequiringUserActionForPlayback = [] // 允许自动播放
        configuration.websiteDataStore = .default()                 // 保留 localStorage / 登录态

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator

        // 状态栏 / 背景：与网页纯黑背景一致，避免加载瞬间白闪
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.backgroundColor = .black
        webView.underPageBackgroundColor = .black
        webView.scrollView.contentInsetAdjustmentBehavior = .never   // 全屏沉浸，安全区交给网页 viewport-fit=cover 处理

        // 返回手势：开启系统级边缘右滑返回上一页（网页历史栈）
        webView.allowsBackForwardNavigationGestures = true
        webView.allowsLinkPreview = true

        // 调试：iOS 16.4+ 允许用 Safari 远程检查这个 WebView
        if #available(iOS 16.4, *) {
            webView.isInspectable = true
        }

        context.coordinator.attach(webView: webView)
        context.coordinator.load(source: source, in: webView)

        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        // 让 Coordinator 始终拿到最新的 bindings / 权限中心
        context.coordinator.parent = self
        context.coordinator.refreshBridge(in: uiView, version: bridgeVersion)
    }

    // MARK: - Coordinator

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, UIDocumentPickerDelegate {

        var parent: WebViewContainer

        private weak var webView: WKWebView?
        private var observations: [NSKeyValueObservation] = []

        /// 网页文件选择回调
        private var filePickerCompletion: (([URL]?) -> Void)?
        /// 已注入的权限级别（变化时才重新注入）
        private var injectedLevelRawValue: String?

        init(_ parent: WebViewContainer) {
            self.parent = parent
        }

        // MARK: 初始化与加载

        func attach(webView: WKWebView) {
            self.webView = webView

            // 界面按钮 → WebView 的通道
            parent.navigator.goBackHandler = { [weak self] in
                DispatchQueue.main.async {
                    self?.goBack()
                }
            }

            // KVO 监听可返回状态与加载状态，实时回传给 SwiftUI
            observations.append(webView.observe(\.canGoBack, options: [.initial, .new]) { [weak self] view, _ in
                self?.publishCanGoBack(view.canGoBack)
            })
            observations.append(webView.observe(\.isLoading, options: [.initial, .new]) { [weak self] view, _ in
                self?.publishIsLoading(view.isLoading)
            })
        }

        func load(source: WebLoadSource, in webView: WKWebView) {
            switch source {
            case .bundled:
                webView.load(URLRequest(url: LocalSchemeHandler.pageURL))
            case .remote(let baseURL):
                webView.load(URLRequest(url: baseURL))
            }
        }

        /// 返回上一页（供界面按钮调用）
        func goBack() {
            guard let webView = webView, webView.canGoBack else { return }
            webView.goBack()
        }

        // MARK: 状态回传

        private func publishCanGoBack(_ value: Bool) {
            DispatchQueue.main.async { [weak self] in
                self?.parent.$canGoBack.wrappedValue = value
            }
        }

        private func publishIsLoading(_ value: Bool) {
            DispatchQueue.main.async { [weak self] in
                self?.parent.$isLoading.wrappedValue = value
            }
        }

        private func publishError(_ message: String?) {
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                self.parent.$loadError.wrappedValue = message
            }
        }

        // MARK: 注入网页桥

        func refreshBridge(in webView: WKWebView, version: String) {
            guard injectedLevelRawValue != version else { return }
            let script = parent.permissionCenter.javascriptBridge()
            injectedLevelRawValue = version
            webView.evaluateJavaScript(script, completionHandler: nil)
        }

        // MARK: WKNavigationDelegate

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            publishError(nil)
            publishIsLoading(true)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            publishIsLoading(false)
            injectedLevelRawValue = nil      // 页面换新后需要重新注入
            refreshBridge(in: webView, version: parent.bridgeVersion)
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            handle(error)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            handle(error)
        }

        private func handle(_ error: Error) {
            let nsError = error as NSError
            // -999 是主动取消（重复导航、页面跳走），不是真错误
            if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled {
                return
            }
            publishIsLoading(false)
            publishError(error.localizedDescription)
        }

        /// target="_blank" 等新窗口请求：直接在当前 WebView 打开，避免新窗口丢失
        func webView(_ webView: WKWebView,
                     createWebViewWith configuration: WKWebViewConfiguration,
                     for navigationAction: WKNavigationAction,
                     windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let url = navigationAction.request.url {
                webView.load(URLRequest(url: url))
            }
            return nil
        }

        // MARK: WKUIDelegate —— 弹窗

        func webView(_ webView: WKWebView,
                     runJavaScriptAlertPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo,
                     completionHandler: @escaping () -> Void) {

            let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "好", style: .default) { _ in completionHandler() })
            present(alert, fallback: completionHandler)
        }

        func webView(_ webView: WKWebView,
                     runJavaScriptConfirmPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo,
                     completionHandler: @escaping (Bool) -> Void) {

            let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in completionHandler(false) })
            alert.addAction(UIAlertAction(title: "确定", style: .default) { _ in completionHandler(true) })
            present(alert, fallback: { completionHandler(false) })
        }

        func webView(_ webView: WKWebView,
                     runJavaScriptTextInputPanelWithPrompt prompt: String,
                     defaultText: String?,
                     initiatedByFrame frame: WKFrameInfo,
                     completionHandler: @escaping (String?) -> Void) {

            let alert = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
            alert.addTextField { field in
                field.text = defaultText
            }
            alert.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in completionHandler(nil) })
            alert.addAction(UIAlertAction(title: "确定", style: .default) { _ in
                completionHandler(alert.textFields?.first?.text)
            })
            present(alert, fallback: { completionHandler(nil) })
        }

        // MARK: WKUIDelegate —— 文件选择

        // WKOpenPanelParameters 在 iOS 18.4 才纳入公开 SDK，低版本系统不会回调该 delegate，
        // 因此这里用 @available 隔离，保证部署目标 iOS 15+ 能编译、18.4+ 系统可正常弹文件选择器
        @available(iOS 18.4, *)
        func webView(_ webView: WKWebView,
                     runOpenPanelWith parameters: WKOpenPanelParameters,
                     initiatedByFrame frame: WKFrameInfo,
                     completionHandler: @escaping ([URL]?) -> Void) {

            filePickerCompletion = completionHandler

            // .item 覆盖全部类型；网页用 <input type="file" accept="..."> 时的类型约束由系统按文件过滤
            let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.item], asCopy: true)
            picker.allowsMultipleSelection = parameters.allowsMultipleSelection
            picker.delegate = self
            present(picker, fallback: { completionHandler(nil) })
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            filePickerCompletion?(urls)
            filePickerCompletion = nil
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            filePickerCompletion?(nil)
            filePickerCompletion = nil
        }

        // MARK: WKUIDelegate —— 相机 / 麦克风授权

        func webView(_ webView: WKWebView,
                     requestMediaCapturePermissionFor origin: WKSecurityOrigin,
                     initiatedByFrame frame: WKFrameInfo,
                     type: WKMediaCaptureType,
                     decisionHandler: @escaping (WKPermissionDecision) -> Void) {

            // 三级权限自适应挂点：
            //   普通沙盒 / 受管环境 → 放行相机与麦克风（网页扫码、语音输入需要）
            //   越狱环境          → 可在后续版本追加更细粒度的授权策略
            // 当前统一放行，系统层面的相机/麦克风隐私授权仍会照常弹出。
            _ = parent.permissionCenter.level
            decisionHandler(.grant)
        }

        // MARK: 展示辅助

        private func present(_ viewController: UIViewController, fallback: @escaping () -> Void) {
            guard let host = topViewController() else {
                fallback()
                return
            }
            host.present(viewController, animated: true)
        }

        private func topViewController() -> UIViewController? {
            var root: UIViewController?

            if let window = webView?.window {
                root = window.rootViewController
            }

            if root == nil {
                let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
                root = scenes.first(where: { $0.activationState == .foregroundActive })?
                    .windows.first(where: { $0.isKeyWindow })?.rootViewController
                if root == nil {
                    root = scenes.first?.windows.first?.rootViewController
                }
            }

            var top = root
            while let presented = top?.presentedViewController {
                top = presented
            }
            return top
        }
    }
}
