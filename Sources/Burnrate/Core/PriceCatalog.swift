import Foundation

/// Public per-model list prices from OpenRouter's model list (`/api/v1/models`). The list is
/// public: it is downloaded without a key or any account details, at most once a day, and kept
/// in Burnrate's database. It prices models the built-in table doesn't know, such as Qwen or GPT
/// models used through Zed, Copilot or a company proxy. These are approximate: a proxy or
/// subscription may bill differently.
struct PriceCatalog: Codable, Sendable, Equatable {
    struct Entry: Codable, Sendable, Equatable {
        /// OpenRouter id, e.g. "qwen/qwen3.8-flash".
        var id: String
        /// USD per million tokens.
        var input: Double
        var output: Double
        var cacheRead: Double?
        var cacheWrite: Double?

        var rate: Pricing.Rate {
            Pricing.Rate(input: input, output: output, cacheRead: cacheRead ?? input, cacheWrite: cacheWrite ?? input)
        }
    }

    /// Keyed by the lowercased model name without the vendor prefix ("qwen3.8-flash").
    var entries: [String: [Entry]] = [:]
    var fetchedAt: Date?

    var isEmpty: Bool { entries.isEmpty }

    static let url = URL(string: "https://openrouter.ai/api/v1/models")!
    /// How often the list is downloaded again.
    static let maxAge: TimeInterval = 24 * 3600

    /// A match and how it was found.
    struct Match: Sendable {
        var entry: Entry
        /// False when a suffix such as "-next" or "-preview" had to be dropped to find it.
        var exact: Bool
    }

    /// Price for a canonical model name. Free variants (":free", "openrouter/free") and routers
    /// ("openrouter/auto") get nothing, so they stay at $0.
    func match(_ model: String) -> Match? {
        let lower = model.lowercased()
        if lower.hasSuffix(":free") || lower.hasPrefix("openrouter/") { return nil }
        let vendor = lower.contains("/") ? String(lower.split(separator: "/").first!) : nil
        var key = Self.key(lower)
        var exact = true
        while true {
            if let list = entries[key] {
                // Same name from several vendors: prefer the one the model id names.
                let pick = list.first { e in vendor.map { e.id.hasPrefix($0 + "/") } ?? false } ?? list[0]
                return Match(entry: pick, exact: exact)
            }
            guard let shorter = Self.dropQualifier(key) else { return nil }
            key = shorter
            exact = false
        }
    }

    /// "~qwen/Qwen3.8-Flash:thinking" -> "qwen3.8-flash".
    static func key(_ id: String) -> String {
        var s = id.lowercased()
        if s.hasPrefix("~") { s.removeFirst() }
        if let slash = s.lastIndex(of: "/") { s = String(s[s.index(after: slash)...]) }
        if let colon = s.firstIndex(of: ":") { s = String(s[..<colon]) }
        return s
    }

    /// Drops one trailing release qualifier: "-next", "-preview", "-latest", "-exp", a date.
    /// Only these, so "qwen3.8-flash" never turns into "qwen3.8" with a different price.
    static func dropQualifier(_ key: String) -> String? {
        guard let dash = key.lastIndex(of: "-") else { return nil }
        let tail = key[key.index(after: dash)...]
        let qualifiers: Set<Substring> = ["next", "preview", "latest", "exp", "experimental", "beta"]
        let isDate = tail.allSatisfy(\.isNumber) && tail.count >= 4
        guard qualifiers.contains(tail) || isDate else { return nil }
        return String(key[..<dash])
    }

    /// Parses OpenRouter's response. Prices there are USD per token, as strings.
    static func parse(_ data: Data, at now: Date = Date()) -> PriceCatalog? {
        guard let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let models = root["data"] as? [[String: Any]] else { return nil }
        func perMillion(_ v: Any?) -> Double? {
            guard let s = v as? String, let d = Double(s), d >= 0 else { return nil }
            return (d * 1e6 * 1e6).rounded() / 1e6
        }
        var c = PriceCatalog(fetchedAt: now)
        for m in models {
            guard var id = m["id"] as? String, let p = m["pricing"] as? [String: Any] else { continue }
            // Variants (":free", ":batch", ":thinking") are priced differently from the model itself.
            if id.contains(":") { continue }
            if id.hasPrefix("~") { id.removeFirst() }
            guard let input = perMillion(p["prompt"]), let output = perMillion(p["completion"]),
                  input > 0 || output > 0 else { continue }
            let read = perMillion(p["input_cache_read"]).flatMap { $0 > 0 ? $0 : nil }
            let write = perMillion(p["input_cache_write"]).flatMap { $0 > 0 ? $0 : nil }
            c.entries[key(id), default: []].append(Entry(id: id, input: input, output: output, cacheRead: read, cacheWrite: write))
        }
        return c.entries.isEmpty ? nil : c
    }

    /// Downloads the list. No key or account details are sent.
    static func download() async -> PriceCatalog? {
        var req = URLRequest(url: url, timeoutInterval: 30)
        req.setValue("Burnrate", forHTTPHeaderField: "User-Agent")
        guard let (data, resp) = try? await URLSession.shared.data(for: req),
              (resp as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return parse(data)
    }
}

/// Where a model's price comes from.
enum PriceSource: Sendable, Equatable {
    /// The user's price for the provider.
    case user
    /// Burnrate's built-in Anthropic table.
    case builtIn
    /// OpenRouter's list; `exact` is false when matched after dropping a suffix.
    case openRouter(id: String, exact: Bool)
    /// A local runtime (LM Studio, Ollama): free.
    case local
    /// No price found: counts as $0.
    case none

    var note: String {
        switch self {
        case .user: "your price"
        case .builtIn: "Anthropic list price"
        case .openRouter(let id, true): "OpenRouter price of \(id)"
        case .openRouter(let id, false): "≈ OpenRouter price of \(id)"
        case .local: "local model, free"
        case .none: "no public price: counts as $0"
        }
    }

    var isApproximate: Bool {
        if case .openRouter(_, false) = self { return true }
        return false
    }
}

enum LocalProviders {
    /// Runtimes on the user's own machine. Their usage costs nothing, whatever the model.
    static let ids: Set<String> = ["lmstudio", "lm-studio", "ollama", "llamacpp", "llama.cpp", "llama-cpp", "mlx", "jan", "localai"]
    static func contains(_ provider: String) -> Bool { ids.contains(provider.lowercased()) }
}
