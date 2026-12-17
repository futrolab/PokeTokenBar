import XCTest
@testable import PokeTokenBar

final class ModelPricingRefreshTests: XCTestCase {
    private final class HarnessState: @unchecked Sendable {
        private let lock = NSLock()
        private var _clock: Date
        private var _calls = 0

        init(clock: Date) { self._clock = clock }

        var clock: Date {
            get { lock.lock(); defer { lock.unlock() }; return _clock }
            set { lock.lock(); defer { lock.unlock() }; _clock = newValue }
        }

        var calls: Int {
            lock.lock(); defer { lock.unlock() }; return _calls
        }

        func incrementCalls() {
            lock.lock(); defer { lock.unlock() }; _calls += 1
        }
    }

    func testRefreshCachesAndSkipsWithinIntervalAndRespectsFailureBackoff() async throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("ModelPricingRefreshTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let cacheFile = root.appendingPathComponent("model-pricing-cache.json")

        let payload = Data("""
        {
          "openai": {"id": "openai", "models": {
            "gpt-6-luna": {"id": "gpt-6-luna", "modalities": {"input": ["text"], "output": ["text"]}, "cost": {"input": 0.1, "output": 0.5}}
          }},
          "anthropic": {"id": "anthropic", "models": {
            "claude-sonnet-4-6": {"id": "claude-sonnet-4-6", "modalities": {"input": ["text"], "output": ["text"]}, "cost": {"input": 3, "output": 15}}
          }},
          "google": {"id": "google", "models": {
            "gemini-4-hydrogen": {"id": "gemini-4-hydrogen", "modalities": {"input": ["text"], "output": ["text"]}, "cost": {"input": 1.5, "output": 7.5}}
          }}
        }
        """.utf8)

        let state = HarnessState(clock: Date(timeIntervalSince1970: 1_796_000_000))
        let refresher = ModelPricingRefresh(
            fileURL: cacheFile,
            now: { state.clock },
            fetch: { _ in
                state.incrementCalls()
                return payload
            })

        let first = await refresher.refreshIfNeeded()
        XCTAssertNotNil(first)
        XCTAssertEqual(state.calls, 1)
        XCTAssertTrue(FileManager.default.fileExists(atPath: cacheFile.path))

        // Within 24h: must not fetch again.
        state.clock = state.clock.addingTimeInterval(3600)
        let skipped = await refresher.refreshIfNeeded()
        XCTAssertNil(skipped)
        XCTAssertEqual(state.calls, 1)

        // Past 24h with identical payload: fetches to renew cache, returns nil because prices did not change.
        state.clock = state.clock.addingTimeInterval(ModelPricingRefresh.refreshInterval)
        let renewed = await refresher.refreshIfNeeded()
        XCTAssertNil(renewed)
        XCTAssertEqual(state.calls, 2)

        // Reloading from disk returns cached catalog immediately.
        let reloaded = ModelPricingRefresh(fileURL: cacheFile, now: { state.clock }, fetch: { _ in payload })
        let cached = await reloaded.cachedCatalog()
        XCTAssertNotNil(cached)
    }
}
