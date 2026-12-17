import XCTest
@testable import PokeTokenBar

final class ModelPricingCatalogTests: XCTestCase {
    func testBundledCatalogCoversExtendedVendorsAndAntigravityModels() {
        let catalog = ModelPricingCatalog.bundled()
        XCTAssertNotNil(catalog)
        XCTAssertTrue(catalog?.contains("gpt-5.4") == true)
        XCTAssertTrue(catalog?.contains("claude-sonnet-4-6") == true)
        XCTAssertTrue(catalog?.contains("gemini-4-hydrogen") == true)
        XCTAssertTrue(catalog?.contains("gemini-4-neon") == true)
        XCTAssertTrue(catalog?.contains("grok-4.7") == true)
        XCTAssertTrue(catalog?.contains("kimi-k3") == true)
        XCTAssertTrue(catalog?.contains("deepseek-v4-pro") == true)
    }

    func testCopilotDottedClaudeAndMultiProviderPrefixesResolve() {
        XCTAssertEqual(ModelPricing.rate(for: "github-copilot/claude-sonnet-4.6"), .perMillion(3, 15, 3.75, 0.3))
        XCTAssertEqual(ModelPricing.rate(for: "moonshotai/kimi-k3"), .perMillion(3, 15, 3, 0.3))
        XCTAssertEqual(ModelPricing.rate(for: "xai/grok-4.7"), .perMillion(2, 6, 0, 0.5))
        XCTAssertEqual(ModelPricing.rate(for: "gemini-3.1-pro"), .perMillion(2, 12, 0, 0.2))
    }

    func testContextTiersSelectPerRequestBand() throws {
        let under = try XCTUnwrap(ModelPricing.estimatedCost(
            model: "xai/grok-4.7", input: 100_000, output: 1_000, cacheWrite: 0, cacheRead: 100_000))
        XCTAssertEqual(under, 0.256, accuracy: 1e-12)
        let over = try XCTUnwrap(ModelPricing.estimatedCost(
            model: "xai/grok-4.7", input: 100_001, output: 1_000, cacheWrite: 0, cacheRead: 100_000))
        XCTAssertEqual(over, 0.512004, accuracy: 1e-12)
    }
}
