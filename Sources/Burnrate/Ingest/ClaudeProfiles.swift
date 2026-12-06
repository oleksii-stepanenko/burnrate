import Foundation

/// One Claude Code config directory. The default is `~/.claude`; others are `~/.claude-<name>`,
/// used with `CLAUDE_CONFIG_DIR` (e.g. a second Anthropic login) or by `claude-gw <name>`, which
/// sends the models through the CORS Anywhere gateway to another provider.
struct ClaudeProfile: Sendable, Hashable {
    /// Empty for `~/.claude`; otherwise the part after `.claude-`.
    let name: String
    let dir: String
    /// Has `settings.overlay.json`, the marker `claude-gw` profiles carry.
    let isGateway: Bool
    /// Provider id written on the profile's rows.
    var provider = "anthropic"
    /// Gateway model aliases (`claude-private-main`) → the upstream model they currently map to.
    var aliases: [String: String] = [:]
    /// Gateway prefix for "any upstream model" ids, e.g. `claude-copilot/`.
    var modelPrefix: String?
    /// The gateway didn't answer this time. The profile's logs are left unread until it does,
    /// since stored rows keep their provider and model for good.
    var unresolved = false

    var isDefault: Bool { name.isEmpty }
    var projectsDir: String { "\(dir)/projects" }
    /// Row-key prefix. The default profile keeps `cc` so rows stored before profiles existed match.
    var keyPrefix: String { isDefault ? "cc" : "cc@\(name)" }
    var label: String { ClaudeProfile.label(name) }

    static func label(_ name: String) -> String { name.isEmpty ? "Claude Code" : "Claude Code · \(name)" }
    static func shortLabel(_ name: String) -> String { name.isEmpty ? "Claude" : "Claude · \(name)" }

    /// The model a logged name stands for: gateway aliases and prefixed ids are resolved to the
    /// upstream model (with the mapping current now; presets can change it later).
    func model(_ raw: String) -> String {
        if let p = modelPrefix, raw.hasPrefix(p) { return ModelNames.canonical(String(raw.dropFirst(p.count))) }
        if let m = aliases[raw] { return ModelNames.canonical(m) }
        return ModelNames.canonical(raw)
    }

    /// `~/.claude` (always) plus every `~/.claude-<name>` that has session logs.
    /// `resolveGateway` asks CORS Anywhere for each gateway profile's provider and models.
    static func discover(home: String, resolveGateway: Bool = true) -> [ClaudeProfile] {
        let fm = FileManager.default
        var out = [ClaudeProfile(name: "", dir: "\(home)/.claude", isGateway: false)]
        let entries = (try? fm.contentsOfDirectory(atPath: home)) ?? []
        for entry in entries.sorted() where entry.hasPrefix(".claude-") {
            let dir = "\(home)/\(entry)"
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: "\(dir)/projects", isDirectory: &isDir), isDir.boolValue else { continue }
            let name = String(entry.dropFirst(".claude-".count))
            guard !name.isEmpty else { continue }
            var p = ClaudeProfile(name: name, dir: dir, isGateway: fm.fileExists(atPath: "\(dir)/settings.overlay.json"))
            if p.isGateway, resolveGateway { p.applyGateway(CorsAnywhere.status(profile: name)) }
            out.append(p)
        }
        return out
    }

    private mutating func applyGateway(_ result: CorsAnywhere.Result) {
        let st: CorsAnywhere.Status
        switch result {
        case .ok(let s): st = s
        // Missing CLI too: it can be mid-update, and claude-gw can't run without it anyway.
        case .failed, .notInstalled: unresolved = true; return
        }
        provider = st.type == "copilot" ? "github-copilot" : (st.provider ?? name)
        modelPrefix = st.prefix
        aliases = st.aliases
    }
}

/// Reads the CORS Anywhere gateway's profile settings with its CLI (`llm status <p> --json`).
/// That answer holds no keys and sends nothing upstream.
enum CorsAnywhere {
    enum Result { case ok(Status), failed, notInstalled }

    struct Status {
        var type: String?
        var provider: String?
        var prefix: String?
        var aliases: [String: String] = [:]
    }

    static var binary: String {
        ProcessInfo.processInfo.environment["CORS_ANYWHERE_BIN"]
            ?? "/Applications/CORS Anywhere.app/Contents/MacOS/cors-anywhere"
    }

    static func status(profile: String) -> Result {
        guard FileManager.default.isExecutableFile(atPath: binary) else { return .notInstalled }
        // Output goes to a file, not a pipe, so a child process left holding it can't block the read.
        let out = FileManager.default.temporaryDirectory.appendingPathComponent("burnrate-gw-\(UUID().uuidString).json")
        guard FileManager.default.createFile(atPath: out.path, contents: nil),
              let fh = try? FileHandle(forWritingTo: out) else { return .failed }
        defer { try? fh.close(); try? FileManager.default.removeItem(at: out) }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: binary)
        p.arguments = ["llm", "status", profile, "--json"]
        p.standardOutput = fh
        p.standardError = FileHandle.nullDevice
        let done = DispatchSemaphore(value: 0)
        p.terminationHandler = { _ in done.signal() }
        do { try p.run() } catch { return .failed }
        // It answers in milliseconds; never let a stuck gateway hold up reading the logs.
        if done.wait(timeout: .now() + 2) == .timedOut {
            p.terminate()
            if done.wait(timeout: .now() + 0.5) == .timedOut { kill(p.processIdentifier, SIGKILL) }
            return .failed
        }
        guard let data = try? Data(contentsOf: out),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              root["profile"] as? String == profile else { return .failed }
        var s = Status(type: root["type"] as? String, provider: root["provider"] as? String,
                       prefix: (root["prefix"] as? String).flatMap { $0.isEmpty ? nil : $0 })
        for case let slot as [String: Any] in (root["slots"] as? [String: Any] ?? [:]).values {
            if let alias = slot["alias"] as? String, let model = slot["model"] as? String { s.aliases[alias] = model }
        }
        return .ok(s)
    }
}
