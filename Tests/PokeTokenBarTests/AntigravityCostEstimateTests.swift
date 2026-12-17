import Foundation
import XCTest
@testable import PokeTokenBar

final class AntigravityCostEstimateTests: XCTestCase {
    func testNormalizerHandlesSuffixCombinationsAndAliasesWithoutTouchingOtherProviders() {
        XCTAssertEqual(AntigravityModelNormalizer.normalize("antigravity/gemini-4-hydrogen"), "gemini-4-hydrogen")
        XCTAssertEqual(AntigravityModelNormalizer.normalize("antigravity/gemini-4-hydrogen-tiered-high"), "gemini-4-hydrogen")
        XCTAssertEqual(AntigravityModelNormalizer.normalize("antigravity/gemini-4-hydrogen-trial"), "gemini-4-hydrogen")
        XCTAssertEqual(AntigravityModelNormalizer.normalize("antigravity/gemini-4-hydrogen-c"), "gemini-4-hydrogen")
        XCTAssertEqual(AntigravityModelNormalizer.normalize("antigravity/gemini-4-hydrogen-tiered-high-trial-c"), "gemini-4-hydrogen")
        XCTAssertEqual(AntigravityModelNormalizer.normalize("antigravity/gemini-4-neon-n-xhigh"), "gemini-4-neon")
        XCTAssertEqual(AntigravityModelNormalizer.normalize("antigravity/gemini-4-argon-low"), "gemini-4-carbon")
        XCTAssertEqual(AntigravityModelNormalizer.normalize("antigravity/gemini-3.7-flash-max"), "gemini-3.8-flash")
        XCTAssertEqual(AntigravityModelNormalizer.normalize("antigravity/Gemini 4 Hydrogen (XHigh)"), "gemini-4-hydrogen")
        // Single-letter suffix stripping applies exclusively to gemini-* models.
        XCTAssertEqual(AntigravityModelNormalizer.normalize("antigravity/claude-opus-4-8-c"), "claude-opus-4-8-c")
        // Non-antigravity models keep exact ModelPricing behavior (suffixes are not stripped).
        XCTAssertNil(ModelPricing.estimatedCost(model: "google/gemini-4-hydrogen-trial", input: 1000, output: 100, cacheWrite: 0, cacheRead: 0))
        // Both gemini-3.1-pro and gemini-3.1-pro-preview resolve via catalog.
        XCTAssertEqual(ModelPricing.rate(for: "antigravity/gemini-3.1-pro"), ModelPricing.rate(for: "antigravity/gemini-3.1-pro-preview"))
    }

    func testUnknownModelsAndUnsupportedCacheWriteReturnNil() {
        XCTAssertNil(ModelPricing.estimatedCost(model: "antigravity/unknown-model", input: 1000, output: 100, cacheWrite: 0, cacheRead: 0))
        XCTAssertNil(ModelPricing.estimatedCost(model: "antigravity/gemini-default", input: 1000, output: 100, cacheWrite: 0, cacheRead: 0))
        XCTAssertNil(ModelPricing.estimatedCost(model: "antigravity/claude-opus-4-8-c", input: 1000, output: 100, cacheWrite: 0, cacheRead: 0))
        XCTAssertNil(ModelPricing.estimatedCost(model: "antigravity/gemini-4-hydrogen", input: 1000, output: 100, cacheWrite: 1, cacheRead: 0))
    }

    func testEffectiveDateBoundariesInUTC() throws {
        let beforeCarbon = try iso("2026-11-30T23:59:59Z")
        let atCarbon = try iso("2026-12-01T00:00:00Z")
        XCTAssertEqual(
            try XCTUnwrap(ModelPricing.estimatedCost(
                model: "antigravity/gemini-4-argon", input: 1_000_000, output: 1_000_000,
                cacheWrite: 0, cacheRead: 1_000_000, date: beforeCarbon)),
            12.10, accuracy: 1e-12)
        XCTAssertEqual(
            try XCTUnwrap(ModelPricing.estimatedCost(
                model: "antigravity/gemini-4-argon", input: 1_000_000, output: 1_000_000,
                cacheWrite: 0, cacheRead: 1_000_000, date: atCarbon)),
            24.20, accuracy: 1e-12)

        let beforeFlash = try iso("2026-12-31T23:59:59Z")
        let atFlash = try iso("2027-01-01T00:00:00Z")
        XCTAssertEqual(
            try XCTUnwrap(ModelPricing.estimatedCost(
                model: "antigravity/gemini-3.7-flash-trial", input: 1_000_000, output: 1_000_000,
                cacheWrite: 0, cacheRead: 1_000_000, date: beforeFlash)),
            4.575, accuracy: 1e-12)
        XCTAssertEqual(
            try XCTUnwrap(ModelPricing.estimatedCost(
                model: "antigravity/gemini-3.7-flash-trial", input: 1_000_000, output: 1_000_000,
                cacheWrite: 0, cacheRead: 1_000_000, date: atFlash)),
            9.15, accuracy: 1e-12)
    }

    func testSyntheticBlobsPreserveRawModelFallbackTo121AndDoNotDoubleCountThinking() throws {
        let formatter = LocalUsageReader.localDayFormatter()
        let stamp: UInt64 = 1_796_120_000 // 2026-12-01+
        let blob119 = makeGenBlob(
            responseID: "r-1", model119: "gemini-4-hydrogen-tiered-high", model121: "Gemini 4 Hydrogen (High)",
            createdAtSeconds: stamp, input: 1_000_000, output: 1_000_000, cacheRead: 1_000_000, thinking: 800_000)
        let blobFallback = makeGenBlob(
            responseID: "r-2", model119: nil, model121: "Gemini 4 Neon (High)",
            createdAtSeconds: stamp, input: 1_000_000, output: 1_000_000, cacheRead: 1_000_000, thinking: 500_000)

        let e1 = try XCTUnwrap(LocalAntigravityUsageReader.parseGenerationMetadata(
            blob119, conversation: "conv", index: 0, formatter: formatter).entry)
        let e2 = try XCTUnwrap(LocalAntigravityUsageReader.parseGenerationMetadata(
            blobFallback, conversation: "conv", index: 1, formatter: formatter).entry)

        XCTAssertEqual(e1.model, "antigravity/gemini-4-hydrogen-tiered-high")
        XCTAssertEqual(e1.output, 1_000_000, "thinking 1.4.9 must not be added to 1.4.3 output")
        XCTAssertEqual(e2.model, "antigravity/Gemini 4 Neon (High)")

        let daily = try XCTUnwrap(LocalUsageReader.daily(entries: [e1, e2], localDay: e1.localDay))
        // Hydrogen: 1.50 + 7.50 + 0.075 = 9.075; Neon: 3.00 + 15.00 + 0.15 = 18.15 -> 27.225
        XCTAssertEqual(daily.totalCost, 27.225, accuracy: 1e-12)
        XCTAssertEqual(daily.costCoverage, .estimate)
    }

    @MainActor
    func testToggleDisablesCostReportingWithoutPollutingCostCoverage() async throws {
        let suite = "AntigravityToggle.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(true, forKey: "disableKeychainAccess")
        defaults.set(false, forKey: "statusChecksEnabled")

        let today = LocalUsageReader.todayKey()
        let fakeAgy = FakeLocalAntigravity(daily: DailyUsage(
            date: today, inputTokens: 1_000_000, outputTokens: 0,
            cacheCreationTokens: 0, cacheReadTokens: 0, totalTokens: 1_000_000,
            totalCost: 1.50, costCoverage: .estimate))
        let store = UsageStore(providers: [fakeAgy], autoRefresh: false, defaults: defaults)
        XCTAssertTrue(store.estimateAntigravityCost)
        await store.refresh(scheduleEmptyRetry: false)
        XCTAssertEqual(store.todayCostTotal, 1.50, accuracy: 1e-12)

        store.estimateAntigravityCost = false
        XCTAssertFalse(store.showsCost)
        XCTAssertEqual(store.todayUsageCost.coverage, .empty)
    }

    private func iso(_ string: String) throws -> Date {
        try XCTUnwrap(ISO8601DateFormatter().date(from: string))
    }

    private func makeGenBlob(
        responseID: String, model119: String?, model121: String?, createdAtSeconds: UInt64,
        input: UInt64, output: UInt64, cacheRead: UInt64, thinking: UInt64
    ) -> Data {
        func varint(_ value: UInt64) -> [UInt8] {
            var v = value, out: [UInt8] = []
            while true {
                let b = UInt8(v & 0x7f); v >>= 7
                if v == 0 { out.append(b); return out }
                out.append(b | 0x80)
            }
        }
        func fieldVarint(_ f: Int, _ v: UInt64) -> [UInt8] { varint(UInt64(f) << 3) + varint(v) }
        func fieldBytes(_ f: Int, _ b: [UInt8]) -> [UInt8] { varint(UInt64(f) << 3 | 2) + varint(UInt64(b.count)) + b }
        func fieldString(_ f: Int, _ s: String) -> [UInt8] { fieldBytes(f, [UInt8](s.utf8)) }

        var usage: [UInt8] = []
        usage += fieldVarint(2, input)
        usage += fieldVarint(3, output)
        usage += fieldVarint(5, cacheRead)
        usage += fieldVarint(9, thinking)
        usage += fieldString(11, responseID)

        let ts = fieldVarint(1, createdAtSeconds)
        let startMeta = fieldBytes(4, ts)

        var chatModel: [UInt8] = []
        chatModel += fieldBytes(4, usage)
        chatModel += fieldBytes(9, startMeta)
        if let model119 { chatModel += fieldString(19, model119) }
        if let model121 { chatModel += fieldString(21, model121) }
        return Data(fieldBytes(1, chatModel))
    }
}

private struct FakeLocalAntigravity: UsageProvider {
    let id = LocalAntigravityProvider.providerID
    let displayName = "Antigravity"
    let daily: DailyUsage?
    func fetchDaily() async throws -> DailyUsage? { daily }
    func fetchEnrichment() async -> ProviderEnrichment { ProviderEnrichment() }
}
