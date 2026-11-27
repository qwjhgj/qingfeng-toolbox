//
//  PermissionCenter.swift
//  清风工具箱 iOS 原生壳 —— 权限中心（对外唯一入口）
//
//  界面与网页通过它读取当前权限级别和能力集合；
//  实现上只是对 DeviceSecurityInspector 的一次包装，额外提供：
//    • 手动刷新（回到前台、用户点击「重新检测」）
//    • 把级别注入网页（window.QingFengNative.permissionLevel）
//    • 统一的「能力是否可用」查询入口，后续接入功能时只认这里
//
//  隐私：检测结果只存在内存，不写入磁盘、不上传。
//

import Foundation
import Combine

final class PermissionCenter: ObservableObject {

    /// 当前权限级别
    @Published private(set) var level: PermissionLevel = .sandbox

    /// 最近一次探测的完整结果（含命中项，便于排查判定原因）
    @Published private(set) var report: DeviceSecurityReport = .empty

    /// 最近一次检测时间
    @Published private(set) var lastCheckedAt: Date?

    // MARK: - 检测

    /// 重新检测设备环境（幂等，可重复调用）
    func refresh() {
        let newReport = DeviceSecurityInspector.inspect()
        apply(newReport)
    }

    private func apply(_ newReport: DeviceSecurityReport) {
        let update = { [weak self] in
            guard let self = self else { return }
            self.report = newReport
            self.level = newReport.level
            self.lastCheckedAt = Date()
        }
        if Thread.isMainThread {
            update()
        } else {
            DispatchQueue.main.async(execute: update)
        }
    }

    // MARK: - 能力查询

    /// 当前级别是否具备某项能力
    func can(_ capability: Capability) -> Bool {
        level.has(capability)
    }

    /// 该能力当前是否真正可用（级别允许 且 功能已实现）
    func isAvailable(_ capability: Capability) -> Bool {
        level.has(capability) && capability.isImplemented
    }

    /// 当前可用的能力列表
    var availableCapabilities: [Capability] {
        level.capabilities.filter { $0.isImplemented }
    }

    /// 当前级别下已声明但尚未实现的能力（展示用，说明扩展点位置）
    var reservedCapabilities: [Capability] {
        level.capabilities.filter { !$0.isImplemented }
    }

    // MARK: - 注入网页

    /// 生成注入到网页的 JS 片段，供网页侧做能力降级
    /// 用法（网页）：if (window.QingFengNative && window.QingFengNative.permissionLevel === 'jailbroken') { ... }
    func javascriptBridge() -> String {
        let capabilities = level.capabilities.map { $0.rawValue }
        let available = availableCapabilities.map { $0.rawValue }
        let capabilityArray = capabilities.map { "'\($0)'" }.joined(separator: ",")
        let availableArray = available.map { "'\($0)'" }.joined(separator: ",")

        return """
        window.QingFengNative = {
          platform: 'ios',
          appVersion: '1.0.0',
          permissionLevel: '\(level.rawValue)',
          permissionRank: \(level.rank),
          capabilities: [\(capabilityArray)],
          availableCapabilities: [\(availableArray)],
          can: function (name) { return this.capabilities.indexOf(name) >= 0; },
          canUse: function (name) { return this.availableCapabilities.indexOf(name) >= 0; }
        };
        """
    }
}
