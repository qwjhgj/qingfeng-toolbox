//
//  JailbreakDetector.swift
//  清风工具箱 iOS 原生壳 —— 设备环境探测（越狱 / MDM）
//
//  判定思路（双重判断）：
//    通道 A：常见越狱文件路径是否存在（Cydia、Sileo、Substrate、/var/jb、bash、sshd ...）
//    通道 B：运行中进程名是否命中可疑名单（Cydia / Substrate / frida-server / sshd ...）
//
//    默认策略：任一通道命中即判定为越狱环境（宁可多放开、不可误判成普通环境导致功能不可用）；
//    需要更严格的判定时把 strictMode 设为 true，改为「两个通道同时命中」才算越狱。
//
//  隐私：全部为本地判断，不保存、不上报、不写任何文件（沙盒逃逸写测试默认关闭）。
//

import Foundation
import Darwin

/// 设备环境探测结果
struct DeviceSecurityReport {

    /// 命中的越狱特征文件路径
    let jailbreakPaths: [String]
    /// 命中的可疑进程名
    let jailbreakProcesses: [String]
    /// 是否存在 MDM 受管配置（com.apple.configuration.managed）
    let hasManagedConfiguration: Bool
    /// 是否存在系统级描述文件安装标记（受监管设备常见）
    let hasProfileMarker: Bool

    /// 最终权限级别：越狱 > 受管 > 普通沙盒
    var level: PermissionLevel {
        if isJailbroken { return .jailbroken }
        if isManaged { return .managed }
        return .sandbox
    }

    /// 是否判定为越狱环境
    var isJailbroken: Bool {
        !jailbreakPaths.isEmpty || !jailbreakProcesses.isEmpty
    }

    /// 是否判定为受管（MDM）环境
    var isManaged: Bool {
        hasManagedConfiguration || hasProfileMarker
    }

    static let empty = DeviceSecurityReport(jailbreakPaths: [],
                                            jailbreakProcesses: [],
                                            hasManagedConfiguration: false,
                                            hasProfileMarker: false)
}

enum DeviceSecurityInspector {

    /// 严格模式：需要「文件 + 进程」两个通道同时命中才判定越狱
    /// 默认 false，任一命中即判定，避免漏判导致功能被误锁。
    static var strictMode = false

    /// 常见越狱环境特征路径
    static let suspiciousPaths: [String] = [
        "/Applications/Cydia.app",
        "/Applications/Sileo.app",
        "/Applications/Zebra.app",
        "/Applications/Installer.app",
        "/Applications/blackra1n.app",
        "/private/var/lib/apt",
        "/private/var/lib/cydia",
        "/private/var/stash",
        "/private/var/jb",                          // rootless 越狱常用根
        "/private/preboot/jb",
        "/Library/MobileSubstrate/MobileSubstrate.dylib",
        "/Library/MobileSubstrate/DynamicLibraries",
        "/usr/lib/libsubstitute.dylib",
        "/usr/lib/libhooker.dylib",
        "/usr/sbin/sshd",
        "/usr/bin/ssh",
        "/bin/bash",                                 // iOS 原生无 bash
        "/etc/apt",
        "/var/cache/apt",
        "/var/lib/dpkg/status"
    ]

    /// 可疑进程名（不区分大小写，做包含匹配）
    static let suspiciousProcessNames: [String] = [
        "Cydia",
        "Sileo",
        "Zebra",
        "MobileSubstrate",
        "Substrate",
        "Substitute",
        "frida-server",
        "frida_server",
        "sshd",
        "bash",
        "TrollStore",
        "unc0ver",
        "palera1n",
        "Dopamine"
    ]

    /// 执行一次完整探测
    static func inspect() -> DeviceSecurityReport {
        let paths = detectedJailbreakPaths()
        let processes = detectedSuspiciousProcesses()

        let pathHit = !paths.isEmpty
        let processHit = !processes.isEmpty

        // 组装结果：非严格模式下任一命中即视为越狱，两个通道命中项都保留用于展示
        var finalPaths = paths
        var finalProcesses = processes
        if strictMode && !(pathHit && processHit) {
            finalPaths = []
            finalProcesses = []
        }

        return DeviceSecurityReport(jailbreakPaths: finalPaths,
                                    jailbreakProcesses: finalProcesses,
                                    hasManagedConfiguration: hasManagedConfiguration(),
                                    hasProfileMarker: hasProfileMarker())
    }

    // MARK: - 通道 A：越狱特征文件

    private static func detectedJailbreakPaths() -> [String] {
        suspiciousPaths.filter { FileManager.default.fileExists(atPath: $0) }
    }

    // MARK: - 通道 B：可疑进程

    private static func detectedSuspiciousProcesses() -> [String] {
        let names = runningProcessNames()
        guard !names.isEmpty else { return [] }

        var hits: [String] = []
        for name in names {
            let lower = name.lowercased()
            for suspicious in suspiciousProcessNames where lower.contains(suspicious.lowercased()) {
                if !hits.contains(name) { hits.append(name) }
                break
            }
        }
        return hits
    }

    /// 通过 sysctl 取当前进程名列表（沙盒内只能看到一部分，够用）
    private static func runningProcessNames() -> [String] {
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_ALL, 0]
        var size = 0
        guard sysctl(&mib, u_int(mib.count), nil, &size, nil, 0) == 0, size > 0 else {
            return []
        }

        let entrySize = MemoryLayout<kinfo_proc>.stride
        let count = size / entrySize + 1
        var processes = [kinfo_proc](repeating: kinfo_proc(), count: count)

        guard sysctl(&mib, u_int(mib.count), &processes, &size, nil, 0) == 0 else {
            return []
        }

        let actualCount = min(count, size / entrySize)
        var names: [String] = []
        names.reserveCapacity(actualCount)

        for index in 0..<actualCount {
            var info = processes[index]
            let capacity = MemoryLayout.size(ofValue: info.kp_proc.p_comm)
            let name = withUnsafePointer(to: &info.kp_proc.p_comm) { pointer -> String in
                pointer.withMemoryRebound(to: CChar.self, capacity: capacity) { chars in
                    String(cString: chars)
                }
            }
            if !name.isEmpty {
                names.append(name)
            }
        }
        return names
    }

    // MARK: - MDM / 受管判定

    /// 受管 App 会收到系统下发的 com.apple.configuration.managed 配置
    private static func hasManagedConfiguration() -> Bool {
        if UserDefaults.standard.persistentDomain(forName: "com.apple.configuration.managed") != nil {
            return true
        }
        // 部分系统版本挂在 standard 域下
        if UserDefaults.standard.dictionaryRepresentation().keys.contains(where: {
            $0.hasPrefix("com.apple.configuration.managed")
        }) {
            return true
        }
        return false
    }

    /// 设备是否安装过描述文件（受监管设备的常见标记）
    private static func hasProfileMarker() -> Bool {
        let markers = [
            "/var/db/ConfigurationProfiles/Setup/.profilesAreInstalled",
            "/private/var/db/ConfigurationProfiles/Setup/.profilesAreInstalled"
        ]
        return markers.contains { FileManager.default.fileExists(atPath: $0) }
    }

    // MARK: - 扩展点（当前未启用）

    /// 沙盒逃逸写测试：尝试向 /private/ 目录写文件，成功即说明沙盒被突破。
    /// 会真实写入文件，默认不启用；如需更严格的判定可在启动时手动打开。
    static func canWriteOutsideSandbox() -> Bool {
        let probePath = "/private/qingfeng_jailbreak_probe.txt"
        do {
            try "probe".write(toFile: probePath, atomically: true, encoding: .utf8)
            try? FileManager.default.removeItem(atPath: probePath)
            return true
        } catch {
            return false
        }
    }
}
