import SwiftUI

/// Providers that have a live quota card already; budgets matter most for everything else.
private let builtInProviders: Set<String> = ["anthropic", "github-copilot", "openrouter"]

/// Limits page card: the user's own budgets and per-provider prices.
struct BudgetsCard: View {
    @EnvironmentObject var app: AppState
    @State private var editingBudget: Budget?
    @State private var editingPrice: PriceDraft?

    var body: some View {
        let s = app.budgetSettings
        Card(title: "Your budgets",
             subtitle: "Limits you set for any provider (custom endpoints included), measured from local usage. No keys are read and nothing is sent anywhere.") {
            VStack(alignment: .leading, spacing: 10) {
                if s.budgets.isEmpty {
                    Text("No budgets yet. A monthly cost budget for a custom provider is the usual start.")
                        .font(.callout).foregroundStyle(.secondary)
                }
                ForEach(s.budgets) { b in
                    HStack {
                        Image(systemName: "target").foregroundStyle(.secondary)
                        Text(b.provider).fontWeight(.medium)
                        Text("\(b.metric.short) · \(b.periodLabel)").foregroundStyle(.secondary)
                        Spacer()
                        Text(b.metric.format(b.limit)).monospacedDigit()
                        Button("Edit") { editingBudget = b }.buttonStyle(.borderless)
                        Button(role: .destructive) {
                            var n = s; n.budgets.removeAll { $0.id == b.id }; app.saveBudgets(n)
                        } label: { Image(systemName: "trash") }.buttonStyle(.borderless).help("Delete budget")
                    }
                    .font(.callout)
                }
                Button { editingBudget = Budget(provider: defaultProvider) } label: { Label("Add budget", systemImage: "plus") }

                Divider().padding(.vertical, 4)

                Text("Prices per 1M tokens").font(.subheadline.weight(.semibold))
                Text("Used for cost everywhere in Burnrate. They replace the public list prices for that provider, and costs a tool logs as $0. Without one, models are priced from Anthropic's list and OpenRouter's public list (≈).")
                    .font(.caption).foregroundStyle(.secondary)
                ForEach(s.prices.keys.sorted(), id: \.self) { p in
                    HStack {
                        Image(systemName: "dollarsign.circle").foregroundStyle(.secondary)
                        Text(p).fontWeight(.medium)
                        Text(s.prices[p]!.summary).foregroundStyle(.secondary)
                        Spacer()
                        Button("Edit") { editingPrice = PriceDraft(provider: p, price: s.prices[p]!, isNew: false) }.buttonStyle(.borderless)
                        Button(role: .destructive) {
                            var n = s; n.prices[p] = nil; app.saveBudgets(n)
                        } label: { Image(systemName: "trash") }.buttonStyle(.borderless).help("Remove price")
                    }
                    .font(.callout)
                }
                Button { editingPrice = PriceDraft(provider: defaultProvider, price: ProviderPrice(), isNew: true) } label: {
                    Label("Set a price", systemImage: "plus")
                }
            }
        }
        .sheet(item: $editingBudget) { b in
            BudgetEditor(budget: b, providers: providerChoices(including: b.provider), isNew: !s.budgets.contains { $0.id == b.id })
        }
        .sheet(item: $editingPrice) { d in
            PriceEditor(draft: d, providers: providerChoices(including: d.provider))
        }
    }

    /// Custom providers first, then the rest, most recently used first within each group.
    private var orderedProviders: [String] {
        let all = app.knownProviders
        return all.filter { !builtInProviders.contains($0) } + all.filter { builtInProviders.contains($0) }
    }

    private var defaultProvider: String { orderedProviders.first ?? "" }

    private func providerChoices(including p: String) -> [String] {
        orderedProviders.contains(p) || p.isEmpty ? orderedProviders : [p] + orderedProviders
    }
}

struct PriceDraft: Identifiable {
    var id: String { provider }
    var provider: String
    var price: ProviderPrice
    var isNew: Bool
}

// MARK: - Budget editor

struct BudgetEditor: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @State var budget: Budget
    let providers: [String]
    let isNew: Bool
    @State private var price = ProviderPrice()
    @State private var hasPrice = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(isNew ? "New budget" : "Edit budget").font(.title3.weight(.semibold))
            Form {
                Picker("Provider", selection: $budget.provider) {
                    ForEach(providers, id: \.self) { Text($0).tag($0) }
                }
                Picker("Measure", selection: $budget.metric) {
                    ForEach(BudgetMetric.allCases) { Text($0.title).tag($0) }
                }
                Picker("Period", selection: $budget.period) {
                    ForEach(BudgetPeriod.allCases) { Text($0.title).tag($0) }
                }
                .onChange(of: budget.period) { _, p in
                    budget.startDay = p == .week ? 2 : 1
                }
                switch budget.period {
                case .month:
                    Stepper("Starts on day \(budget.startDay)", value: $budget.startDay, in: 1...28)
                case .week:
                    Picker("Starts on", selection: $budget.startDay) {
                        ForEach(1...7, id: \.self) { Text(Calendar.current.weekdaySymbols[$0 - 1]).tag($0) }
                    }
                case .day:
                    EmptyView()
                }
                TextField(limitLabel, value: $budget.limit, format: .number)
                    .multilineTextAlignment(.trailing)

                if budget.metric == .cost {
                    Section {
                        Toggle("Set a price for \(budget.provider)", isOn: $hasPrice)
                        if hasPrice { PriceFields(price: $price) }
                    } footer: {
                        Text(hasPrice
                             ? "Cost uses these prices for all of this provider's usage."
                             : "Without your price, cost uses Anthropic's and OpenRouter's public list prices (approximate). Models with no public price count as $0.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            .formStyle(.grouped)
            .frame(height: budget.metric != .cost ? 260 : hasPrice ? 500 : 340)

            HStack {
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Save") { save() }.keyboardShortcut(.defaultAction)
                    .disabled(budget.provider.isEmpty || budget.limit <= 0)
            }
        }
        .padding(20)
        .frame(width: 440)
        .onAppear(perform: loadPrice)
        .onChange(of: budget.provider) { _, _ in loadPrice() }
    }

    private var limitLabel: String {
        switch budget.metric {
        case .cost: "Limit (USD)"
        case .tokens, .inOut: "Limit (tokens)"
        case .requests: "Limit (requests)"
        }
    }

    private func loadPrice() {
        if let p = app.budgetSettings.prices[budget.provider] {
            price = p; hasPrice = true
        } else {
            price = ProviderPrice(); hasPrice = false
        }
    }

    private func save() {
        var s = app.budgetSettings
        if let i = s.budgets.firstIndex(where: { $0.id == budget.id }) { s.budgets[i] = budget } else { s.budgets.append(budget) }
        if budget.metric == .cost { s.prices[budget.provider] = hasPrice ? price : nil }
        app.saveBudgets(s)
        dismiss()
    }
}

// MARK: - Price editor

struct PriceEditor: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @State var draft: PriceDraft
    let providers: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(draft.isNew ? "Set a price" : "Edit price").font(.title3.weight(.semibold))
            Form {
                Picker("Provider", selection: $draft.provider) {
                    ForEach(providers, id: \.self) { Text($0).tag($0) }
                }
                .disabled(!draft.isNew)
                PriceFields(price: $draft.price)
            }
            .formStyle(.grouped)
            .frame(height: 280)
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Save") {
                    var s = app.budgetSettings
                    s.prices[draft.provider] = draft.price
                    app.saveBudgets(s)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(draft.provider.isEmpty)
            }
        }
        .padding(20)
        .frame(width: 440)
    }
}

/// Input/output prices plus optional cache prices (blank = same as input).
struct PriceFields: View {
    @Binding var price: ProviderPrice

    var body: some View {
        TextField("Input, $ per 1M tokens", value: $price.input, format: .number)
            .multilineTextAlignment(.trailing)
        TextField("Output, $ per 1M tokens", value: $price.output, format: .number)
            .multilineTextAlignment(.trailing)
        TextField("Cache read, $ per 1M", value: $price.cacheRead, format: .number, prompt: Text("same as input"))
            .multilineTextAlignment(.trailing)
        TextField("Cache write, $ per 1M", value: $price.cacheWrite, format: .number, prompt: Text("same as input"))
            .multilineTextAlignment(.trailing)
    }
}
