import Foundation

/// What a budget counts.
enum BudgetMetric: String, Codable, CaseIterable, Identifiable, Sendable {
    case cost, tokens, inOut, requests
    var id: String { rawValue }

    var title: String {
        switch self {
        case .cost: "Cost ($)"
        case .tokens: "Tokens (all, incl. cache)"
        case .inOut: "Tokens (input + output)"
        case .requests: "Requests"
        }
    }

    var short: String {
        switch self {
        case .cost: "Cost"
        case .tokens: "Tokens"
        case .inOut: "Input + output"
        case .requests: "Requests"
        }
    }

    func format(_ v: Double) -> String {
        switch self {
        case .cost: String(format: "$%.2f", v)
        case .tokens, .inOut: Fmt.tokens(Int(v))
        case .requests: Int(v).formatted()
        }
    }
}

enum BudgetPeriod: String, Codable, CaseIterable, Identifiable, Sendable {
    case day, week, month
    var id: String { rawValue }

    var title: String {
        switch self {
        case .day: "Daily"
        case .week: "Weekly"
        case .month: "Monthly"
        }
    }
}

/// A spending or usage limit the user sets for one provider, measured from local usage.
struct Budget: Codable, Identifiable, Hashable, Sendable {
    var id = UUID()
    var provider: String
    var metric: BudgetMetric = .cost
    var period: BudgetPeriod = .month
    var limit: Double = 50
    /// Month: day of the month the period starts (1–28). Week: weekday (1 = Sunday … 7 = Saturday).
    var startDay = 1

    /// The current period, `[start, end)`.
    func window(at now: Date = Date(), calendar cal: Calendar = .current) -> (start: Date, end: Date) {
        let today = cal.startOfDay(for: now)
        switch period {
        case .day:
            return (today, cal.date(byAdding: .day, value: 1, to: today)!)
        case .week:
            let back = (cal.component(.weekday, from: today) - startDay + 7) % 7
            let start = cal.date(byAdding: .day, value: -back, to: today)!
            return (start, cal.date(byAdding: .day, value: 7, to: start)!)
        case .month:
            let day = min(max(startDay, 1), 28)
            var c = cal.dateComponents([.year, .month], from: today)
            c.day = day
            var start = cal.date(from: c)!
            if start > today { start = cal.date(byAdding: .month, value: -1, to: start)! }
            return (start, cal.date(byAdding: .month, value: 1, to: start)!)
        }
    }

    var periodLabel: String {
        switch period {
        case .day: return "daily"
        case .week: return "weekly from " + Calendar.current.weekdaySymbols[(startDay - 1 + 7) % 7]
        case .month: return startDay == 1 ? "monthly" : "monthly from day \(startDay)"
        }
    }
}

/// The user's prices for a provider, in USD per million tokens. They replace the built-in
/// price table for that provider's usage, so cost estimates and cost budgets work for
/// self-hosted or company endpoints.
struct ProviderPrice: Codable, Hashable, Sendable {
    var input: Double = 0
    var output: Double = 0
    /// nil = same as input (OpenAI-style servers bill cached tokens like any other input).
    var cacheRead: Double?
    var cacheWrite: Double?

    var rate: Pricing.Rate {
        Pricing.Rate(input: input, output: output, cacheRead: cacheRead ?? input, cacheWrite: cacheWrite ?? input)
    }

    var summary: String {
        var parts = [String(format: "$%g in", input), String(format: "$%g out", output)]
        if let cacheRead { parts.append(String(format: "$%g cache read", cacheRead)) }
        if let cacheWrite { parts.append(String(format: "$%g cache write", cacheWrite)) }
        return parts.joined(separator: " · ") + " per 1M"
    }
}

/// Saved budgets and prices. Kept in Burnrate's database so they travel with the history.
struct BudgetSettings: Codable, Sendable {
    var budgets: [Budget] = []
    var prices: [String: ProviderPrice] = [:]
}

extension Budget {
    /// The quota-card bar for this budget, given what was used in the current period.
    func limitWindow(used: Double, now: Date = Date()) -> LimitWindow {
        let w = window(at: now)
        var lw = LimitWindow(id: "budget|\(id.uuidString)", label: "\(metric.short) · \(periodLabel)",
                             percent: limit > 0 ? used / limit * 100 : 0, resetsAt: w.end)
        lw.used = used
        lw.total = limit
        lw.detail = "\(metric.format(used)) of \(metric.format(limit))"
        return lw
    }
}
