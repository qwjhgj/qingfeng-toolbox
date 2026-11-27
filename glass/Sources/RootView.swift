import SwiftUI

// MARK: - 数据

struct Tile: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
    let symbol: String
    let tint: Color
}

// MARK: - 根视图

struct RootView: View {
    private let accent = Color(red: 0.10, green: 0.92, blue: 0.78)

    private var tiles: [Tile] {
        [
            Tile(title: "网速测试", subtitle: "上下行 · 延迟 · 抖动", symbol: "wifi", tint: accent),
            Tile(title: "文件管理", subtitle: "本机 / 局域网", symbol: "folder", tint: Color(red: 0.45, green: 0.78, blue: 1.0)),
            Tile(title: "快速下载", subtitle: "多线程 · 断点续传", symbol: "arrow.down.circle", tint: Color(red: 0.56, green: 0.66, blue: 1.0)),
            Tile(title: "AI 助手", subtitle: "识图 · 对话 · 执行", symbol: "sparkles", tint: Color(red: 0.74, green: 0.56, blue: 1.0)),
            Tile(title: "连接与提权", subtitle: "配对 · 调试 · 权限", symbol: "bolt.horizontal", tint: Color(red: 1.0, green: 0.72, blue: 0.42)),
            Tile(title: "设备画面", subtitle: "投屏 · 点击 · 录制", symbol: "rectangle.on.rectangle", tint: Color(red: 0.42, green: 0.95, blue: 0.85))
        ]
    }

    var body: some View {
        ZStack {
            BackgroundLayer()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 22) {
                    HeaderBar(accent: accent)
                        .padding(.top, 8)

                    TileGrid(tiles: tiles)
                        .padding(.horizontal, 20)

                    StatusStrip(accent: accent)
                        .padding(.horizontal, 20)

                    Spacer(minLength: 90)
                }
            }

            VStack {
                Spacer()
                GlassDock(accent: accent)
                    .padding(.horizontal, 44)
                    .padding(.bottom, 26)
            }
        }
    }
}

// MARK: - 背景（给玻璃提供可折射的内容）

struct BackgroundLayer: View {
    var body: some View {
        ZStack {
            Color(red: 0.020, green: 0.028, blue: 0.036)

            RadialGradient(
                colors: [Color(red: 0.00, green: 0.62, blue: 0.52).opacity(0.50), .clear],
                center: UnitPoint(x: 0.12, y: 0.08),
                startRadius: 0,
                endRadius: 540
            )

            RadialGradient(
                colors: [Color(red: 0.00, green: 0.34, blue: 0.58).opacity(0.42), .clear],
                center: UnitPoint(x: 0.94, y: 0.86),
                startRadius: 0,
                endRadius: 600
            )

            RadialGradient(
                colors: [Color.white.opacity(0.06), .clear],
                center: UnitPoint(x: 0.7, y: 0.28),
                startRadius: 0,
                endRadius: 320
            )
        }
        .ignoresSafeArea()
        .overlay(GrainOverlay().ignoresSafeArea())
    }
}

struct GrainOverlay: View {
    var body: some View {
        Canvas { context, size in
            var seed: UInt64 = 0x9E3779B97F4A7C15
            for _ in 0..<1400 {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                let x = Double((seed >> 16) % UInt64(max(size.width, 1)))
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                let y = Double((seed >> 16) % UInt64(max(size.height, 1)))
                let r = Rectangle().path(in: CGRect(x: x, y: y, width: 1, height: 1))
                context.fill(r, with: .color(.white.opacity(0.035)))
            }
        }
        .allowsHitTesting(false)
        .blendMode(.plusLighter)
    }
}

// MARK: - 玻璃容器修饰器

struct GlassSurface: ViewModifier {
    var radius: CGFloat
    var tint: Color?

    @ViewBuilder
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)

        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            if let tint {
                content.glassEffect(.regular.tint(tint.opacity(0.30)), in: shape)
            } else {
                content.glassEffect(.regular, in: shape)
            }
        } else {
            legacy(content, shape: shape)
        }
        #else
        legacy(content, shape: shape)
        #endif
    }

    private func legacy<C: View>(_ content: C, shape: RoundedRectangle) -> some View {
        content
            .background(.ultraThinMaterial, in: shape)
            .overlay(shape.fill((tint ?? .clear).opacity(0.10)))
            .overlay(shape.strokeBorder(Color.white.opacity(0.13), lineWidth: 0.7))
            .shadow(color: .black.opacity(0.35), radius: 18, y: 10)
    }
}

extension View {
    func glassSurface(radius: CGFloat, tint: Color? = nil) -> some View {
        modifier(GlassSurface(radius: radius, tint: tint))
    }
}

// MARK: - 顶栏

struct HeaderBar: View {
    let accent: Color

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("清风工具箱")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("原生 · 液态玻璃")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(accent.opacity(0.85))
            }

            Spacer()

            Button {
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.92))
                    .frame(width: 46, height: 46)
            }
            .buttonStyle(PlainButtonStyle())
            .glassSurface(radius: 23)
        }
        .padding(.horizontal, 20)
    }
}

// MARK: - 卡片网格

struct TileGrid: View {
    let tiles: [Tile]

    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    var body: some View {
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 16) {
                grid
            }
        } else {
            grid
        }
    }

    private var grid: some View {
        LazyVGrid(columns: columns, spacing: 16) {
            ForEach(tiles) { tile in
                TileCard(tile: tile)
            }
        }
    }
}

struct TileCard: View {
    let tile: Tile

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ZStack {
                Circle()
                    .fill(tile.tint.opacity(0.18))
                    .frame(width: 42, height: 42)
                Image(systemName: tile.symbol)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(tile.tint)
            }

            Spacer(minLength: 6)

            Text(tile.title)
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)

            Text(tile.subtitle)
                .font(.system(size: 11.5, weight: .regular, design: .rounded))
                .foregroundStyle(.white.opacity(0.55))
                .lineLimit(1)
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 148, alignment: .leading)
        .glassSurface(radius: 26, tint: tile.tint)
    }
}

// MARK: - 状态条

struct StatusStrip: View {
    let accent: Color

    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(accent)
                .frame(width: 8, height: 8)
                .shadow(color: accent.opacity(0.9), radius: 6)

            Text("后端 8412 已连接")
                .font(.system(size: 12.5, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.82))

            Spacer()

            Text("iPadOS 27")
                .font(.system(size: 11.5, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.45))
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .glassSurface(radius: 20)
    }
}

// MARK: - 底部玻璃坞

struct GlassDock: View {
    let accent: Color

    private let items: [(String, String)] = [
        ("house.fill", "首页"),
        ("folder.fill", "文件"),
        ("bolt.fill", "连接"),
        ("gearshape.fill", "设置")
    ]

    @ViewBuilder
    var body: some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 8) {
                row
            }
        } else {
            row
        }
        #else
        row
        #endif
    }

    private var row: some View {
        HStack(spacing: 6) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                VStack(spacing: 4) {
                    Image(systemName: item.0)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(index == 0 ? accent : Color.white.opacity(0.55))
                    Text(item.1)
                        .font(.system(size: 9.5, weight: .medium, design: .rounded))
                        .foregroundStyle(index == 0 ? accent.opacity(0.95) : Color.white.opacity(0.42))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background {
                    if index == 0 {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(accent.opacity(0.13))
                    }
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .glassSurface(radius: 30)
    }
}

#Preview {
    RootView()
        .preferredColorScheme(.dark)
}
