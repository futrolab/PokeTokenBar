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

    func testContextTiersSelectPerRequestBand() throws {
        let under = try XCTUnwrap(ModelPricing.estimatedCost(
            model: "gemini-3.1-pro-preview", input: 100_000, output: 1_000, cacheWrite: 0, cacheRead: 100_000))
        XCTAssertEqual(under, 0.232, accuracy: 1e-12)
        let over = try XCTUnwrap(ModelPricing.estimatedCost(
            model: "gemini-3.1-pro-preview", input: 100_001, output: 1_000, cacheWrite: 0, cacheRead: 100_000))
        XCTAssertEqual(over, 0.458004, accuracy: 1e-12)
    }
}
