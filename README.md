# 清风工具箱 iOS 原生壳（QingFengToolbox）

清风工具箱（Clearwind Agent）的 iOS 原生外壳工程。用 **SwiftPM 可执行工程** 组织，界面由 **SwiftUI + WKWebView** 承载，网页主体（`index.html` 及其字体、图标、manifest）全部随包内置，**不联网也能打开界面**；只有回连电脑后端（默认 `8412` 端口）的 `/api` 请求才走局域网网络。

本工程的目标产物是 `.ipa`：在 WSL 里用 `xtool` 交叉编译，再自签安装到 iPhone / iPad。

> 说明：本工程只创建了源码骨架，**尚未编译**。首次编译请在恢复 WSL 服务后按第 6 节逐步执行。

---

## 1. 目录结构

```
D:\iOS\QingFengToolbox
├─ Package.swift                       SwiftPM 清单（iOS 16.0 / 产品名 QingFengToolbox）
├─ Info.plist                          iOS 必需配置（ATS、局域网、方向、启动屏、权限说明）
├─ README.md                           本文件
└─ Sources
   └─ QingFengToolbox
      ├─ App
      │  ├─ QingFengToolboxApp.swift   @main 入口（SwiftUI App 生命周期）
      │  └─ AppConfig.swift            全局配置：后端地址 / 页面来源（UserDefaults）
      ├─ UI
      │  ├─ ContentView.swift          主界面：全屏 WebView + 返回按钮 + 加载态 + 错误提示
      │  ├─ WebViewContainer.swift     SwiftUI ↔ WKWebView 桥接（导航、弹窗、文件选择、相机授权）
      │  └─ ConnectionSettingsView.swift 连接设置 + 当前设备权限查看
      ├─ Web
      │  ├─ WebResourceLocator.swift   定位随包网页根目录（多候选路径，找不到返回 nil 不崩溃）
      │  ├─ LocalSchemeHandler.swift   qingfeng:// 虚拟站点：包内静态资源 + /api 转发
      │  └─ BackendProxy.swift         /api 请求转发到电脑后端（URLSession，含流式响应）
      ├─ Permission
      │  ├─ PermissionLevel.swift      权限三级模型 + 能力枚举
      │  ├─ JailbreakDetector.swift    越狱 / MDM 双重探测
      │  └─ PermissionCenter.swift     权限中心（唯一对外入口 + 网页注入 JS）
      └─ Resources                     随包网页资源（.copy 方式整体打包）
         ├─ index.html                 清风工具箱前端（纯黑 + 灰阶 + 青绿强调色版本）
         ├─ manifest.json              PWA 清单（#000000 主题色、portrait）
         ├─ icon-180.png / icon-512.png
         └─ assets/fonts/*.woff2       Lora / Poppins 字体
```

---

## 2. 运行架构

```
        ┌──────────────────────── iPhone / iPad ────────────────────────┐
        │                                                               │
        │  SwiftUI（ContentView）                                       │
        │      │                                                        │
        │      ▼                                                        │
        │  WKWebView                                                    │
        │      │  ① 静态资源  qingfeng://local/index.html                │
        │      ├──────────────►  LocalSchemeHandler                     │
        │      │                    ├─ 命中包内文件 → 直接读 Resources    │
        │      │                    └─ /api/*        →  BackendProxy ───┼──► 电脑后端
        │      │                                          （URLSession）│    http://<IP>:8412
        │      └  ② 在线页面  http://<IP>:8412/  （可选模式）             │
        │                                                               │
        │  PermissionCenter ──► 注入 window.QingFengNative               │
        └───────────────────────────────────────────────────────────────┘
```

**为什么用自定义 scheme 而不是 `file://`**
`index.html` 里大量使用绝对路径（`/icon-180.png`、`manifest.json`、`/api/...`），`file://` 下会被解析到磁盘根目录而全部 404。用 `qingfeng://local/` 虚拟站点后，`/xxx` 会自动映射到资源根目录，网页**一行都不用改**；同时 `qingfeng://` 与后端 API 不同源带来的跨域问题也由同一个 handler 统一处理。

**两种页面来源**

| 模式 | 加载地址 | 优点 | 限制 |
|---|---|---|---|
| 包内内置（默认） | `qingfeng://local/index.html` | 断网可用、启动快、不依赖电脑在线 | SSE / WebSocket 长连接需后端允许跨域（已在响应头放行 `*`） |
| 在线页面 | `http://<后端IP>:8412/` | 与后端同源，流式输出 / WebSocket 全可用 | 电脑关机或不同局域网时打不开 |

在 App 内「右上角齿轮 → 页面来源」切换即可。

---

## 3. 权限三级自适应

`PermissionCenter` 在启动、回到前台、手动点击「重新检测」时做一次**纯本地**判定，得到三种级别之一：

| 级别 | 判定依据 | 放开的能力 |
|---|---|---|
| `sandbox` 普通沙盒 | 默认 | 沙盒文件读写、App 组共享、快捷指令跳转 |
| `managed` 受管设备 | 存在 MDM 下发的 `com.apple.configuration.managed` 配置，或系统描述文件安装标记 | 上述 + MDM 策略项、受管配置读取 |
| `jailbroken` 已越狱 | 越狱特征文件 **或** 可疑进程命中（双重通道） | 上述 + 系统级文件访问、进程控制、常驻守护（**当前仅占位，未实现**） |

- 越狱检测：通道 A 查常见越狱路径（`/Applications/Cydia.app`、`/var/jb`、`/Library/MobileSubstrate/...`、`/bin/bash`、`/usr/sbin/sshd` 等）；通道 B 用 `sysctl` 取进程名比对可疑名单。任一命中即判越狱；如需严格判定，把 `DeviceSecurityInspector.strictMode` 设为 `true`（要求两个通道同时命中）。
- **隐私**：检测结果只存在内存，不写文件、不上传、不弹窗打扰。
- 网页侧可通过注入的全局对象做能力降级：

```js
if (window.QingFengNative) {
  console.log(window.QingFengNative.permissionLevel);   // sandbox / managed / jailbroken
  if (!window.QingFengNative.canUse('advancedProcessControl')) {
    // 越狱专属功能未实现，走降级分支
  }
}
```

- 扩展点：`Capability` 枚举里三个 `advanced*` 项已声明、`isImplemented == false`。后续要做越狱专属功能，只需在对应位置实现并把 `isImplemented` 改为 `true`，无需改动调用方。

---

## 4. iOS 配置要点（Info.plist）

| 配置 | 值 | 原因 |
|---|---|---|
| `NSAppTransportSecurity` | `NSAllowsArbitraryLoads` / `NSAllowsLocalNetworking` / `NSAllowsArbitraryLoadsInWebContent` = true | 后端是局域网明文 http，iOS 默认拦截 |
| `NSLocalNetworkUsageDescription` | 已写中文说明 | iOS 14+ 访问 `192.168.x.x` 必须声明，否则直接拒绝 |
| `NSCameraUsageDescription` / `NSMicrophoneUsageDescription` | 已写 | 网页扫码、语音输入 |
| `NSPhotoLibraryUsageDescription` / `...AddUsageDescription` | 已写 | 图片选择与保存 |
| `UISupportedInterfaceOrientations` | iPhone 竖屏；iPad 四方向 | 网页 manifest 声明 `portrait`，iPad 横屏看列表更方便 |
| `UILaunchScreen` | 空字典 | 使用系统纯色启动屏，与网页纯黑背景衔接 |
| `UIFileSharingEnabled` / `LSSupportsOpeningDocumentsInPlace` | true | 可在「文件」App 里查看沙盒文档 |
| `MinimumOSVersion` | 16.0 | 与 `Package.swift` 的 `.iOS(.v16)` 一致 |

`Bundle ID` 为 `com.clearwind.qingfengtoolbox`，需要改时只改 `CFBundleIdentifier`。

---

## 5. 首次运行会做什么

1. `QingFengToolboxApp` 启动 → `PermissionCenter.refresh()` 做一次设备环境判定。
2. `ContentView` 用 `WebResourceLocator.webRoot()` 在 App 包内查找网页根目录（找不到会显示「未找到随包网页资源」提示，不会崩溃）。
3. `WebViewContainer` 创建 `WKWebView`，注册 `qingfeng://` 处理器，加载 `qingfeng://local/index.html`。
4. 页面加载完成 → 注入 `window.QingFengNative`（权限级别与能力清单）。
5. 网页发起 `/api/...` → `LocalSchemeHandler` 转给 `BackendProxy` → 请求电脑 `http://<后端IP>:8412/api/...`。
6. 用户填后端地址：右上角齿轮 → 输入（如 `192.168.1.10:8412`，`http://` 可省略）→ 保存。地址变更后新请求立即生效，无需重启 App。

---

## 6. 在 WSL 里用 xtool 构建

### 6.1 前置条件

- WSL（Ubuntu 22.04 及以上）可用，且**能正常启动**（当前机器 WSL 服务曾出现僵死，务必先 `wsl -l -v` 确认状态正常，必要时 `wsl --shutdown` 后重启）。
- WSL 内已安装 `xtool` 及其 iOS SDK 组件（安装方法与首次初始化按 xtool 官方文档执行，需联网拉取 SDK，属于一次性操作）。
- 工程路径：Windows 侧 `D:\iOS\QingFengToolbox`，WSL 侧即 `/mnt/d/iOS/QingFengToolbox`。

### 6.2 构建

```bash
# 进入工程目录
cd /mnt/d/iOS/QingFengToolbox

# 先确认本机 xtool 支持哪些子命令与参数（不同版本差异较大，务必以此为准）
xtool --help

# 按 xtool 的方式构建（release、iOS 设备架构 arm64）
# 常见形态（择一，取决于本机 xtool 版本）：
#   xtool build -c release
#   xtool build --configuration release --sdk iphoneos
#   swift build -c release --triple arm64-apple-ios16.0 --sdk "$(xtool sdk-path)"
xtool build -c release
```

构建成功后，可执行文件位于：

```
.build/release/QingFengToolbox                       # 主可执行文件（arm64，iOS）
.build/release/QingFengToolbox_QingFengToolbox.bundle # 随包资源包（含 index.html 等）
```

> `.bundle` 的名字来自 SwiftPM 的 `<包名>_<target名>.bundle` 规则。若 `.build/release` 下名字略有差异，按实际文件名处理；`WebResourceLocator` 已按多种候选路径查找，包含「资源包根目录直接被摊平」的情况。

### 6.3 组装 .app

```bash
APP_DIR=build/QingFengToolbox.app
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR"

# 1) 可执行文件
cp .build/release/QingFengToolbox "$APP_DIR/QingFengToolbox"
chmod +x "$APP_DIR/QingFengToolbox"

# 2) Info.plist（放 .app 根目录，与可执行文件同级）
cp Info.plist "$APP_DIR/Info.plist"

# 3) 随包资源包（必须与可执行文件同级，WebResourceLocator 在这里找）
cp -r .build/release/QingFengToolbox_QingFengToolbox.bundle "$APP_DIR/"
```

### 6.4 打成 .ipa

```bash
cd build
rm -rf Payload QingFengToolbox.ipa
mkdir -p Payload
cp -r QingFengToolbox.app Payload/
zip -qry QingFengToolbox.ipa Payload
ls -lh QingFengToolbox.ipa
```

产物路径：`build/QingFengToolbox.ipa`（WSL 内；Windows 侧对应 `D:\iOS\QingFengToolbox\build\QingFengToolbox.ipa`）。

> 可选：本工程内已随包的图标（`Resources/icon-180.png`、`icon-512.png`）如果要作为桌面图标，需另做 `Assets.car` 或把 `icon-60@2x.png` 等文件放到 `.app` 根目录并在 `Info.plist` 里声明 `CFBundleIconFiles`；当前未做图标资源编译，安装后显示系统默认图标，不影响运行。

---

## 7. 签名与安装（Sideloadly 自签）

1. Windows 侧打开 [Sideloadly](https://sideloadly.io/)，用数据线连接 iPad/iPhone（首次连接需在设备上点「信任此电脑」）。
2. 顶部 `IPA` 处选择 `D:\iOS\QingFengToolbox\build\QingFengToolbox.ipa`。
3. `Apple ID` 处填写自己的 Apple ID（免费个人账号也可，签名有效期 7 天，到期需重新签）。
4. 勾选 `Sideloadly!` 的自动修复选项（如 `Sideloadly Extension`、`Change Bundle ID`），点击 `Start`，按提示输入 Apple ID 密码（用于生成描述文件，只在本地使用）。
5. 安装完成后，设备上首次打开会提示「不受信任的开发者」：
   `设置 → 通用 → VPN 与设备管理 → 开发者 App → 选择你的 Apple ID → 信任`。
6. 打开 App，允许「本地网络」权限（否则连不上电脑后端）。
7. 之后要更新版本：重新用 Sideloadly 覆盖安装同一个 `.ipa` 即可（Bundle ID 保持一致，配置与数据保留）。

> 签名提示：
> - 免费 Apple ID：有效期 7 天，最多 3 个自签 App，过期需重签。
> - 开发者账号（付费）：有效期 1 年。
> - 若第一次装完无法启动，多为签名不完整或设备未信任，重签一次并确认已信任描述文件。

---

## 8. 常见问题

| 现象 | 原因 / 处理 |
|---|---|
| 打开 App 白屏，界面提示「未找到随包网页资源」 | `.bundle` 没被拷进 `.app`，或不在可执行文件同级。按 6.3 第 3 步重新拷贝 |
| 界面出来但所有功能报「请求失败」 | 后端地址没填 / 手机与电脑不在同一局域网 / 电脑防火墙拦了 8412 端口 |
| 首次访问后端时系统弹「本地网络」被拒 | `设置 → 隐私与安全性 → 本地网络 → 清风工具箱` 打开开关 |
| 提示 ATS 禁止明文 http | 确认 `.app` 里的 `Info.plist` 用的是本工程这份（含 `NSAllowsArbitraryLoads`） |
| 网页里的扫码/拍照无反应 | 首次使用需允许相机；被拒后到 `设置 → 隐私 → 相机` 手动开启 |
| 长按能选中网页文字、有白色回弹 | 属正常 WebView 行为；如需禁用可选择文字，后续可在注入的 CSS 里加 `-webkit-user-select` |
| iOS 16.4+ 想调试网页 | 用 Mac 的 Safari「开发 → 设备」连接；本工程已设置 `webView.isInspectable = true` |

---

## 9. 已知取舍与后续可做的事

- 包内页面模式下，`/api` 为跨源请求，已由 `LocalSchemeHandler` 在响应头放行 `Access-Control-Allow-Origin: *`；若后端对 `Origin` 有校验，需要后端侧一并放行 `qingfeng://local`。
- `BackendProxy` 目前透传请求与响应体，未做重试与超时定制；后端若改用 SSE 长连接，建议切到「在线页面」模式（同源，天然支持）。
- 越狱专属能力（系统级文件、进程控制、常驻守护）只留了枚举与界面占位，未实现任何实际功能。
- 图标与启动屏目前使用系统默认，可后续补 `Assets.car` 或 `LaunchScreen` 图片。
- 未接入推送、后台保活、桌面小组件——这些都不在当前范围。
