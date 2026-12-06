import AppKit
import SwiftUI

/// A model family: who makes it and which tier. Hue and icon follow the family, so a model's
/// color never depends on how many other models there are or which filter is on.
enum ModelFamily: String, CaseIterable, Sendable {
    case opus, sonnet, haiku, fable, claude, openai, google, qwen, glm, deepseek, kimi, minimax,
         mistral, llama, grok, nvidia, tencent, router, other

    var title: String {
        switch self {
        case .opus: "Claude Opus"
        case .sonnet: "Claude Sonnet"
        case .haiku: "Claude Haiku"
        case .fable: "Claude Fable / Mythos"
        case .claude: "Claude"
        case .openai: "OpenAI"
        case .google: "Google Gemini / Gemma"
        case .qwen: "Qwen"
        case .glm: "Z.ai GLM"
        case .deepseek: "DeepSeek"
        case .kimi: "Moonshot Kimi"
        case .minimax: "MiniMax"
        case .mistral: "Mistral"
        case .llama: "Meta Llama"
        case .grok: "xAI Grok"
        case .nvidia: "NVIDIA Nemotron"
        case .tencent: "Tencent Hunyuan"
        case .router: "Router"
        case .other: "Other"
        }
    }

    /// Generic SF Symbols, not brand marks. Kept distinct from the agent (source) icons.
    var symbol: String {
        switch self {
        case .opus, .sonnet, .haiku, .fable, .claude: "asterisk"
        case .openai: "hexagon.fill"
        case .google: "diamond.fill"
        case .qwen: "cloud.fill"
        case .glm: "circle.hexagongrid.fill"
        case .deepseek: "fish.fill"
        case .kimi: "moon.fill"
        case .minimax: "waveform"
        case .mistral: "wind"
        case .llama: "infinity"
        case .grok: "bolt.fill"
        case .nvidia: "cpu"
        case .tencent: "circle.circle.fill"
        case .router: "arrow.triangle.branch"
        case .other: "cube.fill"
        }
    }

    /// The maker's logo, where Simple Icons has one; other families use `symbol`.
    var logo: BrandLogo? {
        switch self {
        case .opus, .sonnet, .haiku, .fable, .claude: .claude
        case .openai: .openai
        case .google: .gemini
        case .qwen: .qwen
        case .deepseek: .deepseek
        case .kimi: .kimi
        case .minimax: .minimax
        case .mistral: .mistral
        case .llama: .meta
        case .nvidia: .nvidia
        case .glm, .grok, .tencent, .router, .other: nil
        }
    }

    /// Claude tiers each get a hue because they carry most of the volume; open-weight families
    /// share aqua and tell apart by shade and icon; routers and unknowns are gray.
    var hue: Hue {
        switch self {
        case .opus, .claude: .orange
        case .sonnet: .yellow
        case .haiku: .magenta
        case .fable: .red
        case .openai: .green
        case .google: .blue
        case .qwen: .violet
        case .glm, .deepseek, .kimi, .minimax, .mistral, .llama, .grok, .nvidia, .tencent: .aqua
        case .router, .other: .gray
        }
    }

    static func of(_ model: String) -> ModelFamily {
        let m = model.lowercased()
        let vendor = m.contains("/") ? String(m.split(separator: "/").first!) : ""
        let name = m.split(separator: "/").last.map(String.init) ?? m
        func has(_ s: String...) -> Bool { s.contains { name.contains($0) } }
        if vendor == "openrouter" { return .router }
        if has("opus") { return .opus }
        if has("sonnet") { return .sonnet }
        if has("haiku") { return .haiku }
        if has("fable", "mythos") { return .fable }
        if has("claude") || vendor == "anthropic" { return .claude }
        if name.hasPrefix("gpt") || name.range(of: #"^o\d"#, options: .regularExpression) != nil
            || has("codex") || vendor == "openai" { return .openai }
        if has("gemini", "gemma") || vendor == "google" { return .google }
        if has("qwen") || vendor == "qwen" { return .qwen }
        if has("glm") || vendor == "z-ai" || vendor == "zai-org" { return .glm }
        if has("deepseek") { return .deepseek }
        if has("kimi", "moonshot") || vendor == "moonshotai" { return .kimi }
        if has("minimax") { return .minimax }
        if has("mistral", "codestral", "devstral", "magistral", "ministral") { return .mistral }
        if has("llama") || vendor == "meta-llama" { return .llama }
        if has("grok") || vendor == "x-ai" { return .grok }
        if has("nemotron") || vendor == "nvidia" { return .nvidia }
        if has("hunyuan", "hy3") || vendor == "tencent" { return .tencent }
        return .other
    }
}

enum Hue: Sendable { case blue, orange, aqua, yellow, magenta, green, violet, red, gray }

/// Color, icon and glyph ink for one model.
struct ModelStyle {
    let family: ModelFamily
    let color: Color
    /// Glyph color on top of `color` (dark on light fills such as yellow).
    let ink: Color

    /// Shade steps per hue: [base, step 1, step 2, step 3] as (light, dark). The base steps are
    /// the validated series palette; the others move OKLCH lightness (±0.07–0.21) at the same
    /// hue. Shades of one hue are too close to tell apart by color alone, so every place that
    /// shows a model also shows its name and family icon.
    static let ramps: [Hue: [(UInt32, UInt32)]] = [
        .blue: [(0x2A78D6, 0x3987E5), (0x0452A2, 0x70AEFD), (0x418EEE, 0x1C6ECA), (0x033D7B, 0x9AC5FC)],
        .orange: [(0xEB6834, 0xD95926), (0xBA4203, 0xFC855B), (0xFC8458, 0xBA430C), (0x963300, 0xFEA98C)],
        .aqua: [(0x1BAF7A, 0x199E70), (0x0D825A, 0x4EC494), (0x3FC68F, 0x04835B), (0x066847, 0x67DBAA)],
        .yellow: [(0xEDA100, 0xC98500), (0xB87D0B, 0xF1AB43), (0xFDBB57, 0xA8700C), (0x99680E, 0xFFC577)],
        .magenta: [(0xE87BA4, 0xD55181), (0xBB537D, 0xFC7BA6), (0xFD93BA, 0xB9376A), (0xA13B66, 0xFFA2BD)],
        .green: [(0x008300, 0x0AAC23), (0x055804, 0x4BD350), (0x2A9926, 0x118F20), (0x013F01, 0x65EB68)],
        .violet: [(0x4A3AA7, 0x9085E9), (0x2C0B7D, 0xB5AFFF), (0x5C50BE, 0x796CCE), (0x1A0153, 0xCDCBFE)],
        .red: [(0xE34948, 0xE66767), (0xB51221, 0xFC9C98), (0xFC615D, 0xCA4E50), (0x8F0616, 0xFEBEBB)],
        .gray: [(0xA8A7A0, 0x6B6A66), (0x818079, 0x8E8D89), (0xBEBDB6, 0x555450), (0x696862, 0xA4A39E)],
    ]

    /// Styles for every model, given the all-time usage rank: within a hue, the most used model
    /// gets the base step, the next ones the other steps.
    static func assign(rank: [String]) -> [String: ModelStyle] {
        var used: [Hue: Int] = [:]
        var out: [String: ModelStyle] = [:]
        for model in rank where out[model] == nil {
            let family = ModelFamily.of(model)
            let ramp = ramps[family.hue]!
            let step = used[family.hue, default: 0]
            used[family.hue] = step + 1
            let (light, dark) = ramp[min(step, ramp.count - 1)]
            out[model] = ModelStyle(family: family, color: .adaptive(light: light, dark: dark),
                                    ink: .adaptive(light: inkHex(on: light), dark: inkHex(on: dark)))
        }
        return out
    }

    static func fallback(_ model: String) -> ModelStyle {
        let family = ModelFamily.of(model)
        let (light, dark) = ramps[family.hue]![0]
        return ModelStyle(family: family, color: .adaptive(light: light, dark: dark),
                          ink: .adaptive(light: inkHex(on: light), dark: inkHex(on: dark)))
    }

    /// White or near-black, whichever contrasts more with the fill.
    private static func inkHex(on hex: UInt32) -> UInt32 {
        func lin(_ c: UInt32) -> Double {
            let v = Double(c) / 255
            return v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
        }
        let l = 0.2126 * lin(hex >> 16 & 0xFF) + 0.7152 * lin(hex >> 8 & 0xFF) + 0.0722 * lin(hex & 0xFF)
        let vsWhite = 1.05 / (l + 0.05), vsBlack = (l + 0.05) / (0.0033 + 0.05)
        return vsWhite >= vsBlack ? 0xFFFFFF : 0x0B0B0B
    }

    /// Symbols that don't exist on this macOS render blank; `--dump` lists any.
    static func missingSymbols() -> [String] {
        ModelFamily.allCases.map(\.symbol).filter { NSImage(systemSymbolName: $0, accessibilityDescription: nil) == nil }
    }
}

/// Model styles as a plain environment value, not `AppState`: macOS `Table` cells sit in their
/// own hosting views, which can lay out after they've lost the window's environment (on
/// filter changes and page switches). There an `@EnvironmentObject` traps; this falls back.
private struct ModelStylesKey: EnvironmentKey {
    static let defaultValue: [String: ModelStyle] = [:]
}

extension EnvironmentValues {
    var modelStyles: [String: ModelStyle] {
        get { self[ModelStylesKey.self] }
        set { self[ModelStylesKey.self] = newValue }
    }
}

/// Hands the app's model styles to everything below, updating when they change.
private struct ProvideModelStyles: ViewModifier {
    @ObservedObject var app: AppState
    func body(content: Content) -> some View { content.environment(\.modelStyles, app.modelStyles) }
}

extension View {
    func modelStyles(from app: AppState) -> some View { modifier(ProvideModelStyles(app: app)) }
}

/// A small rounded badge with the family icon, filled with the model's color.
struct ModelIcon: View {
    @Environment(\.modelStyles) private var styles
    let model: String
    var size: CGFloat = 14

    var body: some View {
        let s = styles[model] ?? ModelStyle.fallback(model)
        Group {
            if let logo = s.family.logo {
                LogoShape(logo: logo).fill(s.ink).padding(size * 0.17)
            } else {
                Image(systemName: s.family.symbol)
                    .font(.system(size: size * 0.6, weight: .bold))
                    .foregroundStyle(s.ink)
            }
        }
        .frame(width: size, height: size)
        .background(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous).fill(s.color))
        .help(s.family.title)
    }
}

/// Icon + display name, the standard way to show a model.
struct ModelLabel: View {
    let model: String
    var font: Font = .callout

    var body: some View {
        HStack(spacing: 6) {
            ModelIcon(model: model)
            Text(ModelNames.display(model)).font(font).lineLimit(1)
        }
    }
}
