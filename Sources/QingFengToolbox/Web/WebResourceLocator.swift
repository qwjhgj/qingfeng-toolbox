//
//  WebResourceLocator.swift
//  清风工具箱 iOS 原生壳 —— 随包网页资源定位
//
//  Package.swift 里把 Resources 目录以 .copy 方式打进 SwiftPM 资源包，
//  打包进 .app 后通常是一个名为 "QingFengToolbox_QingFengToolbox.bundle" 的独立 bundle。
//
//  这里不使用 SwiftPM 自动生成的 Bundle.module：
//  该访问器在找不到资源包时会直接 fatalError 让 App 崩溃；
//  改为自行按多个候选路径查找，找不到就返回 nil，由界面给出可读的提示。
//

import Foundation

enum WebResourceLocator {

    /// 资源根目录名（与 Package.swift 中 .copy("Resources") 保持一致）
    static let resourceDirectoryName = "Resources"

    /// SwiftPM 资源包名：<包名>_<target名>.bundle
    static let swiftPMBundleName = "QingFengToolbox_QingFengToolbox"

    /// 缓存结果，避免每次加载页面都扫目录
    private static var cached: URL?

    /// 返回随包网页的根目录（其下应有 index.html、assets/ 等）
    static func webRoot() -> URL? {
        if let cached = cached, isDirectory(cached) { return cached }

        guard let found = locate() else { return nil }
        cached = found
        return found
    }

    private static func locate() -> URL? {
        let candidates = searchRoots()

        for root in candidates {
            // 1) 资源包内含 Resources 子目录
            let nested = root.appendingPathComponent(resourceDirectoryName, isDirectory: true)
            if hasIndexHTML(nested) { return nested }

            // 2) 资源包根目录直接就是网页根（例如打包工具摊平了资源）
            if hasIndexHTML(root) { return root }

            // 3) 在资源根下再找一遍 SwiftPM 生成的 xxx.bundle
            if let items = try? FileManager.default.contentsOfDirectory(at: root,
                                                                       includingPropertiesForKeys: [.isDirectoryKey],
                                                                       options: [.skipsHiddenFiles]) {
                for item in items {
                    guard item.pathExtension == "bundle" else { continue }
                    let inside = item.appendingPathComponent(resourceDirectoryName, isDirectory: true)
                    if hasIndexHTML(inside) { return inside }
                    if hasIndexHTML(item) { return item }
                }
            }
        }
        return nil
    }

    /// 可能存放资源的目录（按优先级）
    private static func searchRoots() -> [URL] {
        var roots: [URL] = []

        let main = Bundle.main
        if let resourceURL = main.resourceURL {
            roots.append(resourceURL.appendingPathComponent(swiftPMBundleName + ".bundle", isDirectory: true))
            roots.append(resourceURL)
        }
        roots.append(main.bundleURL.appendingPathComponent(swiftPMBundleName + ".bundle", isDirectory: true))
        roots.append(main.bundleURL)

        // SwiftPM 在部分打包方式下把资源包放在 Frameworks 目录
        if let privateFrameworks = main.privateFrameworksURL {
            roots.append(privateFrameworks.appendingPathComponent(swiftPMBundleName + ".bundle", isDirectory: true))
            roots.append(privateFrameworks)
        }

        // 去重并只保留真实存在的目录
        var seen = Set<String>()
        return roots.compactMap { url in
            let path = url.standardizedFileURL.path
            guard seen.insert(path).inserted else { return nil }
            return isDirectory(url) ? url : nil
        }
    }

    private static func isDirectory(_ url: URL) -> Bool {
        var isDir: ObjCBool = false
        return FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir) && isDir.boolValue
    }

    private static func hasIndexHTML(_ directory: URL) -> Bool {
        FileManager.default.fileExists(atPath: directory.appendingPathComponent("index.html").path)
    }
}
