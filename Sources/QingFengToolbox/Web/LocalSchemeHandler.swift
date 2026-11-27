//
//  LocalSchemeHandler.swift
//  清风工具箱 iOS 原生壳 —— qingfeng:// 本地虚拟站点
//
//  作用：让「包内页面」和「原本由 http 服务器托管的页面」行为一致。
//   - 静态资源（index.html / manifest.json / assets/fonts/*.woff2 / icon-*.png）
//     直接从 App 包内 Resources 目录读出，不经过网络；
//   - /api 开头的请求转发到电脑后端（BackendProxy）；
//   - 页面里的绝对路径引用（如 /icon-180.png）会自动映射到资源根目录。
//
//  这样 index.html 一行都不用改，就能在 App 内跑起来。
//

import Foundation
import WebKit

final class LocalSchemeHandler: NSObject, WKURLSchemeHandler {

    /// 自定义协议名：qingfeng://local/...
    static let scheme = "qingfeng"
    static let host = "local"

    /// 页面入口地址
    static var pageURL: URL {
        // 常量字符串，force unwrap 安全
        URL(string: "\(scheme)://\(host)/index.html")!
    }

    private let webRoot: URL
    private let backendURLProvider: () -> URL?
    private let proxy = BackendProxy()

    /// 记录已被 WebView 停止的请求，避免向已取消的 task 回调导致异常崩溃
    private var stoppedTasks = Set<ObjectIdentifier>()
    /// 记录已完成请求，用于清理上面的集合，防止无限增长
    private let lock = NSLock()

    init(webRoot: URL, backendURLProvider: @escaping () -> URL?) {
        self.webRoot = webRoot.standardizedFileURL
        self.backendURLProvider = backendURLProvider
        super.init()
    }

    // MARK: - WKURLSchemeHandler

    func webView(_ webView: WKWebView, start urlSchemeTask: WKURLSchemeTask) {
        guard let url = urlSchemeTask.request.url else {
            respond(task: urlSchemeTask,
                    url: URL(string: "\(Self.scheme)://\(Self.host)/")!,
                    statusCode: 400,
                    contentType: "application/json; charset=utf-8",
                    data: Self.jsonError("请求地址为空"))
            return
        }

        var path = url.path
        if path.isEmpty || path == "/" {
            path = "/index.html"
        }

        if Self.isAPIRequest(path: path) {
            forwardAPI(task: urlSchemeTask, originalURL: url)
            return
        }

        serveStatic(task: urlSchemeTask, url: url, path: path)
    }

    func webView(_ webView: WKWebView, stop urlSchemeTask: WKURLSchemeTask) {
        let identifier = ObjectIdentifier(urlSchemeTask as AnyObject)
        lock.lock()
        stoppedTasks.insert(identifier)
        lock.unlock()
    }

    // MARK: - 静态资源

    private func serveStatic(task: WKURLSchemeTask, url: URL, path: String) {
        guard let fileURL = resolve(path: path) else {
            // 路径穿越（../）等非法路径，直接拒绝
            respond(task: task, url: url, statusCode: 403,
                    contentType: "application/json; charset=utf-8",
                    data: Self.jsonError("非法资源路径"))
            return
        }

        if let data = try? Data(contentsOf: fileURL) {
            respond(task: task, url: url, statusCode: 200,
                    contentType: Self.mimeType(forExtension: fileURL.pathExtension),
                    data: data)
            return
        }

        // 资源不存在：若是页面导航请求（Accept 含 text/html），回退到 index.html，模拟单页应用行为
        if Self.prefersHTML(task.request) {
            let entry = webRoot.appendingPathComponent("index.html")
            if let data = try? Data(contentsOf: entry) {
                respond(task: task, url: url, statusCode: 200,
                        contentType: Self.mimeType(forExtension: "html"),
                        data: data)
                return
            }
        }

        respond(task: task, url: url, statusCode: 404,
                contentType: "application/json; charset=utf-8",
                data: Self.jsonError("包内未找到资源：\(path)"))
    }

    /// 把 URL 路径映射到资源根下的真实文件，并做目录穿越校验
    private func resolve(path: String) -> URL? {
        let withoutLeadingSlash = path.hasPrefix("/") ? String(path.dropFirst()) : path
        let decoded = withoutLeadingSlash.removingPercentEncoding ?? withoutLeadingSlash

        let candidate = webRoot.appendingPathComponent(decoded).standardizedFileURL
        let rootPath = webRoot.path

        // 必须仍在资源根目录内（前缀校验防止 ../ 跳出沙盒资源目录）
        guard candidate.path == rootPath || candidate.path.hasPrefix(rootPath + "/") else {
            return nil
        }
        return candidate
    }

    // MARK: - /api 转发

    private func forwardAPI(task: WKURLSchemeTask, originalURL: URL) {
        guard let backend = backendURLProvider() else {
            respond(task: task, url: originalURL, statusCode: 503,
                    contentType: "application/json; charset=utf-8",
                    data: Self.jsonError("尚未配置电脑后端地址。请点右上角设置，填写形如 http://192.168.1.10:8412 的地址。"))
            return
        }

        proxy.forward(request: task.request, to: backend) { [weak self] result in
            guard let self = self else { return }
            guard !self.isStopped(task) else { return }

            switch result {
            case .success(let response):
                let contentType = response.headers.first { $0.key.lowercased() == "content-type" }?.value
                    ?? "application/json; charset=utf-8"
                self.respond(task: task, url: originalURL, statusCode: response.statusCode,
                             contentType: contentType, data: response.data)

            case .failure(let error):
                self.respond(task: task, url: originalURL, statusCode: 502,
                             contentType: "application/json; charset=utf-8",
                             data: Self.jsonError("连接电脑后端失败：\(error.localizedDescription)。请确认后端已启动（默认 8412 端口），且手机与电脑处于同一局域网。"))
            }
        }
    }

    // MARK: - 响应下发

    private func respond(task: WKURLSchemeTask,
                         url: URL,
                         statusCode: Int,
                         contentType: String,
                         data: Data) {

        guard !isStopped(task) else { return }

        let headers: [String: String] = [
            "Content-Type": contentType,
            // 页面资源随包固定，但仍保留 no-cache，便于调试期改完资源重装立即生效
            // 不写 Content-Length：交给 WKWebView 按实际下发的 data 计算，避免长度不一致导致白屏
            "Cache-Control": "no-cache",
            "Access-Control-Allow-Origin": "*"
        ]

        let response = HTTPURLResponse(url: url,
                                       statusCode: statusCode,
                                       httpVersion: "HTTP/1.1",
                                       headerFields: headers)

        if let response = response {
            task.didReceive(response)
        } else {
            task.didReceive(URLResponse(url: url,
                                        mimeType: contentType,
                                        expectedContentLength: data.count,
                                        textEncodingName: "utf-8"))
        }
        task.didReceive(data)
        task.didFinish()
        markFinished(task)
    }

    // MARK: - 状态记录

    private func isStopped(_ task: WKURLSchemeTask) -> Bool {
        let identifier = ObjectIdentifier(task as AnyObject)
        lock.lock()
        defer { lock.unlock() }
        return stoppedTasks.contains(identifier)
    }

    private func markFinished(_ task: WKURLSchemeTask) {
        let identifier = ObjectIdentifier(task as AnyObject)
        lock.lock()
        stoppedTasks.remove(identifier)
        lock.unlock()
    }

    // MARK: - 工具方法

    /// 判定是否为需要转发到后端的接口请求
    private static func isAPIRequest(path: String) -> Bool {
        path == "/api" || path.hasPrefix("/api/")
    }

    private static func prefersHTML(_ request: URLRequest) -> Bool {
        let accept = (request.value(forHTTPHeaderField: "Accept") ?? "").lowercased()
        return accept.contains("text/html")
    }

    private static func jsonError(_ message: String) -> Data {
        let payload: [String: Any] = ["ok": false, "error": message, "message": message]
        if let data = try? JSONSerialization.data(withJSONObject: payload, options: []) {
            return data
        }
        return Data("{\"ok\":false,\"error\":\"internal error\"}".utf8)
    }

    private static func mimeType(forExtension pathExtension: String) -> String {
        switch pathExtension.lowercased() {
        case "html", "htm":   return "text/html; charset=utf-8"
        case "css":           return "text/css; charset=utf-8"
        case "js", "mjs":     return "text/javascript; charset=utf-8"
        case "json":          return "application/json; charset=utf-8"
        case "webmanifest":   return "application/manifest+json; charset=utf-8"
        case "svg":           return "image/svg+xml"
        case "png":           return "image/png"
        case "jpg", "jpeg":   return "image/jpeg"
        case "gif":           return "image/gif"
        case "webp":          return "image/webp"
        case "ico":           return "image/x-icon"
        case "woff":          return "font/woff"
        case "woff2":         return "font/woff2"
        case "ttf":           return "font/ttf"
        case "otf":           return "font/otf"
        case "mp4":           return "video/mp4"
        case "mp3":           return "audio/mpeg"
        case "wasm":          return "application/wasm"
        case "txt", "log":    return "text/plain; charset=utf-8"
        default:              return "application/octet-stream"
        }
    }
}
