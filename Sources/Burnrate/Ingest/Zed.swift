import Foundation
import libzstd

/// Reads Zed's agent threads from `~/Library/Application Support/Zed/threads/threads.db`.
///
/// Each row of the `threads` table holds a whole thread as zstd-compressed JSON. Messages carry
/// no timestamps and tokens are kept per thread, not per request:
/// - `cumulative_token_usage`: running total of every request (Zed records it since mid-2026).
/// - `request_token_usage`: one entry per prompt with only the *last* request's usage. Older
///   threads only have this, so their token counts are a lower bound.
/// Every `Agent` message is one model response, which is how requests are counted.
struct ZedThread {
    var title: String?
    var model: String?
    var provider: String?
    var agentMessages = 0
    var input = 0, output = 0, cacheRead = 0, cacheWrite = 0
    /// False when the tokens come from `request_token_usage` (a lower bound).
    var exact = false
    var tools: [(id: String, name: String)] = []
}

enum ZedParser {
    static let dbPath = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Application Support/Zed/threads/threads.db").path

    static func decode(_ blob: Data, dataType: String) -> ZedThread? {
        let raw = dataType == "zstd" ? Zstd.decompress(blob) : blob
        guard let raw, let d = (try? JSONSerialization.jsonObject(with: raw)) as? [String: Any] else { return nil }
        var t = ZedThread()
        t.title = d["title"] as? String
        if let m = d["model"] as? [String: Any] {
            t.model = m["model"] as? String
            t.provider = m["provider"] as? String
        }

        func add(_ u: [String: Any]) {
            t.input += int(u["input_tokens"])
            t.output += int(u["output_tokens"])
            t.cacheRead += int(u["cache_read_input_tokens"])
            t.cacheWrite += int(u["cache_creation_input_tokens"])
        }
        if let cum = d["cumulative_token_usage"] as? [String: Any], !cum.isEmpty {
            add(cum)
            t.exact = true
        } else {
            for case let u as [String: Any] in (d["request_token_usage"] as? [String: Any] ?? [:]).values { add(u) }
        }

        for case let msg as [String: Any] in d["messages"] as? [Any] ?? [] {
            guard let agent = msg["Agent"] as? [String: Any] else { continue }
            t.agentMessages += 1
            for case let block as [String: Any] in agent["content"] as? [Any] ?? [] {
                guard let use = block["ToolUse"] as? [String: Any], let name = use["name"] as? String else { continue }
                t.tools.append(((use["id"] as? String) ?? "\(t.agentMessages)-\(name)", name))
            }
        }
        return t
    }

    /// Zed's provider ids, mapped to the names omp/pi use for the same service.
    static func provider(_ raw: String?) -> String {
        switch raw {
        case "copilot_chat": "github-copilot"
        case "zed.dev": "zed"
        case let p?: p
        case nil: "unknown"
        }
    }

    static func date(_ s: String) -> Date? { parseISODate(s) }

    private static func int(_ v: Any?) -> Int { (v as? NSNumber)?.intValue ?? 0 }
}

/// UTC timestamps such as `2026-12-01T09:15:33.110893+00:00` or `…Z` (Zed, LiteLLM). Fractions
/// longer than milliseconds are handled here because ISO8601DateFormatter rejects them.
func parseISODate(_ s: String) -> Date? {
    guard s.count >= 19, let base = ISO8601DateFormatter().date(from: String(s.prefix(19)) + "Z") else { return nil }
    var frac = 0.0
    if s.count > 20, s[s.index(s.startIndex, offsetBy: 19)] == "." {
        let digits = s.dropFirst(20).prefix { $0.isNumber }
        frac = Double("0." + digits) ?? 0
    }
    return base.addingTimeInterval(frac)
}

enum Zstd {
    static func decompress(_ input: Data) -> Data? {
        guard let ds = ZSTD_createDStream() else { return nil }
        defer { ZSTD_freeDStream(ds) }
        ZSTD_initDStream(ds)
        var out = Data()
        let chunk = ZSTD_DStreamOutSize()
        var buf = [UInt8](repeating: 0, count: chunk)
        let ok = input.withUnsafeBytes { (src: UnsafeRawBufferPointer) -> Bool in
            var inb = ZSTD_inBuffer(src: src.baseAddress, size: src.count, pos: 0)
            while true {
                let (ret, produced) = buf.withUnsafeMutableBytes { dst -> (Int, Int) in
                    var outb = ZSTD_outBuffer(dst: dst.baseAddress, size: dst.count, pos: 0)
                    let r = ZSTD_decompressStream(ds, &outb, &inb)
                    return (ZSTD_isError(r) != 0 ? -1 : r, outb.pos)
                }
                if ret < 0 { return false }
                out.append(buf, count: produced)
                // Done when the frame is finished and all input is consumed.
                if ret == 0 && inb.pos == inb.size { return true }
                // No progress possible: truncated input.
                if inb.pos == inb.size && produced < chunk && ret != 0 { return false }
            }
        }
        return ok ? out : nil
    }
}
