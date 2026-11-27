// swift-tools-version:5.9
//
//  Package.swift — 清风工具箱 iOS 原生壳工程（SwiftPM 可执行工程）
//  用途：供 xtool 在 WSL 内交叉编译为 iOS 可执行文件，再打包成 .ipa
//  说明：网页主体（index.html + 静态资源）随包内置，由 WKWebView 从本地加载；
//        仅「回连电脑后端」的 /api 请求才会走网络（局域网 http）。
//
import PackageDescription

let package = Package(
    name: "QingFengToolbox",

    // iOS 16.0 起步：SwiftUI App 生命周期、WKWebView 媒体权限代理、
    // UIDocumentPicker 新 API 均在该版本稳定可用。
    platforms: [
        .iOS(.v16)
    ],

    products: [
        // 可执行产品名固定为 QingFengToolbox，xtool 会以该名字产出可执行文件
        .executable(
            name: "QingFengToolbox",
            targets: ["QingFengToolbox"]
        )
    ],

    targets: [
        .executableTarget(
            name: "QingFengToolbox",
            path: "Sources/QingFengToolbox",

            // Resources 目录整体拷贝进 SwiftPM 资源包（保留 assets/fonts 等子目录结构），
            // 运行时通过 Bundle.module 定位，再由 WKURLSchemeHandler 映射成 qingfeng://local/ 下的虚拟站点。
            resources: [
                .copy("Resources")
            ]
        )
    ]
)
