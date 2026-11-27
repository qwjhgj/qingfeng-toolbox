//
//  BackendProxy.swift
//  清风工具箱 iOS 原生壳 —— /api 请求转发
//
//  背景：网页（index.html）原本由电脑后端 http://<电脑IP>:8412 托管，
//  页面里的 fetch('/api/xxx') 是「同源相对路径」。放进 App 包内后，
//  页面来源变成 qingfeng://local，相对路径会打到本地虚拟站点上，
//  因此在 URLSchemeHandler 里把 /api 前缀的请求转发到电脑后端。
//
//  注意：这里用的是 URLSession 一次性转发，SSE 流式响应会被整体返回后一次性下发；
//  若需要真正的流式输出 / WebSocket，请把 AppConfig.pageSource 切到 .remote（直连后端页面）。
//

import Foundation

final class BackendProxy {

    struct Response {
        let statusCode: Int
        let headers: [String: String]
        let data: Data
    }

    enum ProxyError: LocalizedError {
        case invalidRequest
        case transport(Error)
        case badResponse

        var errorDescription: String? {
            switch self {
            case .invalidRequest:
                return "请求地址非法"
            case .transport(let error):
                return error.localizedDescription
            case .badResponse:
                return "后端返回了非 HTTP 响应"
            }
        }
    }

    private let session: URLSession
    private let timeout: TimeInterval

    /// - Parameter timeout: 单次请求超时。AI 对话较慢，默认给 120 秒。
    init(timeout: TimeInterval = 120) {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = timeout
        configuration.timeoutIntervalForResource = timeout
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        // 要求后端以未压缩形式返回，避免「已解压数据 + Content-Encoding: gzip 头」导致 WebView 解码失败
        configuration.httpAdditionalHeaders = ["Accept-Encoding": "identity"]
        self.session = URLSession(configuration: configuration)
        self.timeout = timeout
    }

    /// 把原始请求（来自 WKWebView）转发到后端根地址下的同名路径
    func forward(request: URLRequest,
                 to backend: URL,
                 completion: @escaping (Result<Response, ProxyError>) -> Void) {

        guard let originalURL = request.url,
              var components = URLComponents(url: backend, resolvingAgainstBaseURL: false) else {
            completion(.failure(.invalidRequest))
            return
        }

        // 只替换 scheme / host / port / path / query，保持后端自身的前缀规则
        components.path = originalURL.path.isEmpty ? "/" : originalURL.path
        components.query = originalURL.query

        guard let targetURL = components.url else {
            completion(.failure(.invalidRequest))
            return
        }

        var forwarded = URLRequest(url: targetURL)
        forwarded.httpMethod = request.httpMethod ?? "GET"
        forwarded.timeoutInterval = timeout

        // 复制原始请求头（剔除 Host / 长度 / 连接类头，交由 URLSession 重新计算）
        for (key, value) in request.allHTTPHeaderFields ?? [:] {
            let lower = key.lowercased()
            if lower == "host" || lower == "connection" || lower == "content-length"
                || lower == "accept-encoding" || lower == "transfer-encoding" {
                continue
            }
            forwarded.setValue(value, forHTTPHeaderField: key)
        }

        // 关键坑：WKWebView 交给自定义 scheme 的 POST 请求体常常只存在于 httpBodyStream 中
        if let body = Self.bodyData(from: request) {
            forwarded.httpBody = body
            forwarded.setValue(String(body.count), forHTTPHeaderField: "Content-Length")
        }

        let task = session.dataTask(with: forwarded) { data, response, error in
            if let error = error {
                completion(.failure(.transport(error)))
                return
            }
            guard let http = response as? HTTPURLResponse else {
                completion(.failure(.badResponse))
                return
            }

            var headers: [String: String] = [:]
            for (rawKey, rawValue) in http.allHeaderFields {
                let key = String(describing: rawKey)
                let lower = key.lowercased()
                // 数据已被 URLSession 解压，这几个头必须丢掉，否则 WebView 会当成压缩数据解析失败
                if lower == "content-encoding" || lower == "content-length" || lower == "transfer-encoding" {
                    continue
                }
                headers[key] = String(describing: rawValue)
            }

            completion(.success(Response(statusCode: http.statusCode,
                                         headers: headers,
                                         data: data ?? Data())))
        }
        task.resume()
    }

    /// 读取请求体：优先 httpBody，其次从 httpBodyStream 读出
    private static func bodyData(from request: URLRequest) -> Data? {
        if let body = request.httpBody, !body.isEmpty {
            return body
        }
        guard let stream = request.httpBodyStream else { return nil }

        stream.open()
        defer { stream.close() }

        var data = Data()
        let bufferSize = 8192
        var buffer = [UInt8](repeating: 0, count: bufferSize)
        while true {
            let read = stream.read(&buffer, maxLength: bufferSize)
            if read <= 0 { break }
            data.append(buffer, count: read)
        }
        return data.isEmpty ? nil : data
    }
}
