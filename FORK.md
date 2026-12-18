# PokeTokenBar — Personal Fork Notes

This fork extends [`chattymin/PokeTokenBar`](https://github.com/chattymin/PokeTokenBar) on the `feat/antigravity-cost-estimate` branch. `README.md` and `main` are intentionally left unchanged to avoid conflicts when syncing with `upstream/main`.

## Changes vs. `upstream/main`

1. **Self-refreshing `models.dev` pricing catalog**
   - Bundles an offline text-token pricing snapshot at `Sources/PokeTokenBar/Resources/model-prices.json` (generated via `scripts/update-bundled-pricing.py`) covering `openai`, `anthropic`, `google`, `xai`, `moonshotai`, and `deepseek`.
   - Refreshes `https://models.dev/api.json` every 24 hours (1h failure backoff) and stores a compacted cache in `~/Library/Application Support/PokeTokenBar/model-pricing-cache.json` without sending usage logs, model names, or credentials.
   - Raises the HTTP response cap to `16 MB` (live `models.dev/api.json` is ~6.73 MB, exceeding the `4 MB` limit proposed in upstream PR `#499`).

2. **Multi-provider prefixes & unlocked Devin estimates**
   - Normalizes `xai/`, `moonshotai/`, `deepseek/`, and `github-copilot/` prefixes, dotted Claude minor versions (e.g. `claude-sonnet-4.6`), and `gemini-3.1-pro` fallback aliasing (`gemini-3.1-pro-preview`).
   - Removes the hardcoded `costUnavailable: true` flag on `devinEntries` so per-message Devin token buckets price known models (`Unavailable` stays intact for unknown models such as `swe-2-max`, as well as providers without per-request token splits: Kiro, local Cursor SQLite fallback, Hermes, and Aside).

3. **Opt-out Antigravity API-equivalent cost estimation**
   - Adds `AntigravityModelNormalizer` (stripping `antigravity/`, nested provider prefixes, `-tiered-*`/effort/`-trial` suffixes, single-letter routing suffixes on `gemini-*` only, and explicit aliases) while keeping raw `Entry.model` strings for UI and falling back from `1.19` to `1.21` when needed.
   - Applies explicit UTC effective-date overrides (`2026-12-01` for `gemini-4-carbon`/`argon`, `2027-01-01` for `gemini-3.6-flash`/`3.8-flash`) and avoids double-counting `thinking_output_tokens` (`1.4.9`).
   - Adds the `estimateAntigravityCost` toggle in Settings (`API-equivalent (estimated)`, enabled by default). Cost is display-only and does not affect Pokémon growth or Shop currency.

4. **Fork CI workflow**
   - Adds `.github/workflows/fork-check.yml` to run `swift build` and the full `XCTest` suite on `macos-15` for `feat/**` pushes and manual `workflow_dispatch` runs.

## Local Build & Homebrew Note

Build and install locally on Apple Silicon:

```bash
PTB_NATIVE_ARCH_ONLY=1 ./scripts/build-app.sh
```

> **Note:** If `poke-token-bar` is also installed via Homebrew (`brew install --cask chattymin/tap/poke-token-bar`), running `brew upgrade --cask poke-token-bar` will overwrite `/Applications/PokeTokenBar.app` with the upstream release. Re-run the build script above to restore the fork build.
