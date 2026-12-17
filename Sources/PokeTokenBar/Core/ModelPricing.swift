import Foundation

/// Standard token rates in USD. These estimate API-equivalent usage, not subscription bills.
struct ModelRate: Equatable, Sendable {
    let input: Double        // USD per token
    let output: Double
    let cacheWrite: Double   // cache creation
    let cacheRead: Double

    static let zero = ModelRate(input: 0, output: 0, cacheWrite: 0, cacheRead: 0)

    /// USD per **million** tokens 로 선언(가독성) → per-token 으로 변환.
    static func perMillion(_ input: Double, _ output: Double, _ cacheWrite: Double, _ cacheRead: Double) -> ModelRate {
        ModelRate(input: input / 1_000_000, output: output / 1_000_000,
                  cacheWrite: cacheWrite / 1_000_000, cacheRead: cacheRead / 1_000_000)
    }
}

enum ModelPricing {
    /// Standard API prices: https://developers.openai.com/api/docs/pricing
    /// Historical GPT rates: https://developers.openai.com/api/docs/models/<model-id>
    /// Built-in fallback rates for historical models absent from models.dev and newly released
    /// SKUs before the catalog catches up. The live `ModelPricingCatalog` takes precedence for
    /// standard current rates once installed.
    static let table: [String: ModelRate] = [
        // Claude rates, checked 2026-09-13: https://platform.claude.com/docs/en/about-claude/pricing
        // (base input, output, 5m cache write, cache hit — the header URL above covers GPT only).
        // Claude 5 family. Exact rows are mandatory: the model-family fallback that used to
        // price these was removed in #289, which left them unpriced and the cost row blank (#303).
        "claude-opus-5":              .perMillion(5, 25, 6.25, 0.5),
        // Opus 5.5, checked 2026-09-25: cheaper than Opus 5, cache read cut to $0.20/MTok (0.05× input).
        "claude-opus-5-5":            .perMillion(4, 20, 5, 0.2),
        "claude-sonnet-5":            .perMillion(2, 10, 2.5, 0.2),
        // Sonnet 5.5, checked 2026-10-16: 5m cache write $2.50 and cache read $0.10 / MTok.
        "claude-sonnet-5-5":          .perMillion(2, 10, 2.5, 0.1),
        "claude-opus-4-20250514":     .perMillion(15, 75, 18.75, 1.5),
        "claude-sonnet-4-20250514":   .perMillion(3, 15, 3.75, 0.3),
        "claude-sonnet-4-5-20250929": .perMillion(3, 15, 3.75, 0.3),
        "claude-opus-4-8":            .perMillion(5, 25, 6.25, 0.5),
        "claude-opus-4-7":            .perMillion(5, 25, 6.25, 0.5),
        "claude-sonnet-4-6":          .perMillion(3, 15, 3.75, 0.3),
        "claude-haiku-4-5-20251001":  .perMillion(1, 5, 1.25, 0.1),
        "claude-fable-5":             .perMillion(10, 50, 12.5, 1.0), // LiteLLM 스냅샷 가격 등재됨(2026-08) — 기존 미가격 $0 플레이스홀더 대체
        // Fable 5.1: same base rates as Fable 5, cache read cut to $0.25/MTok (0.025× input).
        "claude-fable-5-1":           .perMillion(10, 50, 12.5, 0.25),
        // Fable 5.2, checked 2026-11-10: https://platform.claude.com/docs/en/models/fable-5-2/overview
        // Standard input, output, 5m cache write, cache read (USD / MTok).
        "claude-fable-5-2":           .perMillion(8, 40, 10, 0.2),
        "gpt-6-astra":                .perMillion(10, 50, 12.5, 1),
        // GPT-6 Sol variants and Luna rates checked 2026-09-30 against the official API pricing page above.
        "gpt-6-sol":                  .perMillion(2, 10, 2.5, 0.2),
        "gpt-6.1-sol":                .perMillion(2, 10, 2.5, 0.1),
        "gpt-6-luna":                 .perMillion(0.1, 0.5, 0.125, 0.01),
        "gpt-5.6-sol":                .perMillion(4, 20, 5, 0.4),
        "gpt-5.6-terra":              .perMillion(2, 12, 2.5, 0.2),
        "gpt-5.6-luna":               .perMillion(0.2, 1.2, 0.25, 0.02),
        "gpt-5":                      .perMillion(1.25, 10, 0, 0.125),
        "gpt-5-codex":                .perMillion(1.25, 10, 0, 0.125),
        "gpt-5.1":                    .perMillion(1.25, 10, 0, 0.125),
        "gpt-5.1-codex":              .perMillion(1.25, 10, 0, 0.125),
        "gpt-5.2":                    .perMillion(1.75, 14, 0, 0.175),
        "gpt-5.2-codex":              .perMillion(1.75, 14, 0, 0.175),
        "gpt-5.3-codex":              .perMillion(1.75, 14, 0, 0.175),
        "gpt-5.4":                    .perMillion(2.5, 15, 0, 0.25),
        "gpt-5.5":                    .perMillion(5, 30, 0, 0.5),
        // Text token rates: https://ai.google.dev/gemini-api/docs/pricing
        // Cache storage duration and audio rates cannot be recovered from these logs.
        "gemini-2.5-pro":             .perMillion(1.25, 10, 0, 0.125),
        "gemini-2.5-flash":           .perMillion(0.30, 2.5, 0, 0.03),
        // Distinct SKU. A "flash" substring match would bill this at Flash rates.
        "gemini-2.5-flash-lite":      .perMillion(0.10, 0.40, 0, 0.01),
        "gemini-2.0-flash":           .perMillion(0.10, 0.4, 0, 0.025),
        // Gemini 3.6 / 3.8 / 4 standard API rates (thinking tokens billed at output rate;
        // Antigravity's `output_tokens` `1.4.3` already includes `1.4.9` thinking tokens).
        "gemini-4-hydrogen":          .perMillion(1.50, 7.50, 0, 0.075),
        "gemini-4-neon":              .perMillion(3.00, 15.00, 0, 0.15),
        "gemini-4-carbon":            .perMillion(4.00, 20.00, 0, 0.20),
        "gemini-3.6-flash":           .perMillion(1.50, 7.50, 0, 0.15),
        "gemini-3.8-flash":           .perMillion(1.50, 7.50, 0, 0.15),
    ]

    // Only documented model identities and simple provider namespaces are normalized.
    // A model containing "gpt"/"opus" is not evidence that it shares another model's price.
    private static let aliases: [String: String] = [
        "gpt-5.6": "gpt-5.6-sol",
        "claude-sonnet-4": "claude-sonnet-4-20250514",
        "claude-opus-4": "claude-opus-4-20250514",
        "claude-sonnet-4-5": "claude-sonnet-4-5-20250929",
        "claude-haiku-4-5": "claude-haiku-4-5-20251001",
        "gpt-5-2025-08-07": "gpt-5",
        "gpt-5.1-2025-11-13": "gpt-5.1",
        "gpt-5.2-2025-12-11": "gpt-5.2",
        "gpt-5.4-2026-03-05": "gpt-5.4",
        "gpt-5.5-2026-04-23": "gpt-5.5",
        // GitHub Copilot and similar routers emit dotted Claude minor versions (e.g. claude-sonnet-4.6).
        "claude-sonnet-4.6": "claude-sonnet-4-6",
        "claude-sonnet-4.5": "claude-sonnet-4-5-20250929",
        "claude-haiku-4.5": "claude-haiku-4-5-20251001",
        "claude-opus-4.5": "claude-opus-4-5-20251101",
        "claude-opus-4.6": "claude-opus-4-6",
        "claude-opus-4.7": "claude-opus-4-7",
        "claude-opus-4.8": "claude-opus-4-8",
        "claude-opus-5.5": "claude-opus-5-5",
        "claude-sonnet-5.5": "claude-sonnet-5-5",
        "claude-fable-5.1": "claude-fable-5-1",
        "claude-fable-5.2": "claude-fable-5-2",
    ]

    private static let fallbackAliases: [String: String] = [
        "gemini-3.1-pro": "gemini-3.1-pro-preview",
    ]

    private static let catalogLock = NSLock()
    private static let bundledCatalog: ModelPricingCatalog = ModelPricingCatalog.bundled() ?? .empty
    nonisolated(unsafe) private static var installedCatalog: ModelPricingCatalog?

    static func install(_ catalog: ModelPricingCatalog) {
        catalogLock.lock()
        installedCatalog = catalog
        catalogLock.unlock()
    }

    static func resetCatalogForTesting() {
        catalogLock.lock()
        installedCatalog = nil
        catalogLock.unlock()
    }

    private static func currentCatalog() -> (catalog: ModelPricingCatalog, hasLive: Bool) {
        catalogLock.lock()
        let live = installedCatalog
        catalogLock.unlock()
        if let live {
            return (bundledCatalog.overlaying(live), true)
        }
        return (bundledCatalog, false)
    }

    private static let carbonStandardEffectiveDate = utcDate(year: 2026, month: 12, day: 1)
    private static let flash38StandardEffectiveDate = utcDate(year: 2027, month: 1, day: 1)

    private static func utcDate(year: Int, month: Int, day: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }

    private static func modelKey(_ model: String, catalog: ModelPricingCatalog? = nil) -> String {
        var key = model.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if key.hasPrefix("antigravity/") {
            key = AntigravityModelNormalizer.normalize(key)
        } else {
            key = ModelPricingCatalog.normalizedVendorPrefix(key)
        }
        key = aliases[key] ?? key
        if let catalog, !catalog.contains(key), table[key] == nil, let fallback = fallbackAliases[key] {
            return fallback
        }
        return key
    }

    /// Historical UTC rate overrides for dated entries. Returns a rate when a historical date
    /// precedes a documented price transition (or an unrefreshed Flash 3.6/3.8 transition).
    /// When `date == nil` (direct call sites without a per-request timestamp), defaults to
    /// `Date()` so callers observe the rate active at the current instant.
    private static func historicalOrTransitionRate(
        for key: String,
        at date: Date?,
        hasLiveCatalog: Bool
    ) -> ModelRate? {
        let effectiveDate = date ?? Date()
        switch key {
        case "gemini-4-carbon":
            return effectiveDate < carbonStandardEffectiveDate
                ? .perMillion(2.00, 10.00, 0, 0.10)
                : nil
        case "gemini-3.6-flash", "gemini-3.8-flash":
            if effectiveDate < flash38StandardEffectiveDate {
                return .perMillion(0.75, 3.75, 0, 0.075)
            }
            return hasLiveCatalog ? nil : table[key]
        default:
            return nil
        }
    }

    /// Compatibility for callers that only need a numeric rate. New aggregation uses
    /// estimatedCost so an unknown model remains distinguishable from a genuine zero.
    static func rate(for model: String, at date: Date? = nil) -> ModelRate {
        let (catalog, hasLive) = currentCatalog()
        let key = modelKey(model, catalog: catalog)
        if let override = historicalOrTransitionRate(for: key, at: date, hasLiveCatalog: hasLive) {
            return override
        }
        return catalog.rate(for: key) ?? table[key] ?? .zero
    }

    /// One request's disjoint token buckets. Never pass daily/session aggregates here:
    /// request size controls long-context pricing. Total-only logs cannot reconstruct
    /// the bucket split; callers must mark those estimates as unavailable.
    /// Excludes Fast/Batch/Flex, regional uplift, tools, storage and subscription terms.
    /// In particular Codex's Astra allowance differs from this API-equivalent estimate.
    static func estimatedCost(model: String, input: Int, output: Int,
                              cacheWrite: Int, cacheRead: Int, date: Date? = nil) -> Double? {
        guard input >= 0, output >= 0, cacheWrite >= 0, cacheRead >= 0 else { return nil }
        let (catalog, hasLive) = currentCatalog()
        let key = modelKey(model, catalog: catalog)

        if let override = historicalOrTransitionRate(for: key, at: date, hasLiveCatalog: hasLive) {
            guard cacheWrite == 0 || override.cacheWrite > 0 else { return nil }
            return Double(input) * override.input
                + Double(cacheWrite) * override.cacheWrite
                + Double(cacheRead) * override.cacheRead
                + Double(output) * override.output
        }

        if catalog.contains(key) {
            return catalog.estimatedCost(
                model: key, input: input, output: output, cacheWrite: cacheWrite, cacheRead: cacheRead
            )
        }

        guard let r = table[key] else { return nil }
        // Zero in this column means no supported separate write rate, not free write tokens.
        guard cacheWrite == 0 || r.cacheWrite > 0 else { return nil }
        let prompt = Double(input) + Double(cacheRead) + Double(cacheWrite)
        let longContext = ["gpt-6-astra", "gpt-6-sol", "gpt-6.1-sol", "gpt-6-luna",
                           "gpt-5.6-sol", "gpt-5.6-terra", "gpt-5.6-luna",
                           "gpt-5.5", "gpt-5.4"].contains(key) && prompt > 272_000
            || key == "gemini-2.5-pro" && prompt > 200_000
        let inputMultiplier = longContext ? 2.0 : 1.0
        let outputMultiplier = longContext ? 1.5 : 1.0
        return (Double(input) * r.input + Double(cacheWrite) * r.cacheWrite
                + Double(cacheRead) * r.cacheRead) * inputMultiplier
            + Double(output) * r.output * outputMultiplier
    }

    /// A model the table cannot price renders as "Unavailable" with no other trace — Opus 5.5
    /// went unnoticed until a screenshot. Log each unpriced identity once per process so a new
    /// model shows up in the log the first time a provider reports it.
    static func noteUnpriced(_ model: String) {
        guard firstUnpricedSighting(model) else { return }
        AppLog.write("Unpriced model: \(model) — its cost shows as Unavailable until ModelPricing.table has a row")
    }

    /// True only the first time `model` is seen (normalized) — the dedupe behind `noteUnpriced`.
    static func firstUnpricedSighting(_ model: String) -> Bool {
        let key = modelKey(model)
        unpricedLock.lock(); defer { unpricedLock.unlock() }
        return unpricedSeen.insert(key).inserted
    }

    nonisolated(unsafe) private static var unpricedSeen: Set<String> = []
    private static let unpricedLock = NSLock()

    static func cost(model: String, input: Int, output: Int, cacheWrite: Int, cacheRead: Int) -> Double {
        estimatedCost(model: model, input: input, output: output,
                      cacheWrite: cacheWrite, cacheRead: cacheRead) ?? 0
    }
}
