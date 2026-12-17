#!/usr/bin/env python3
"""Refresh the offline subset of the public models.dev catalog bundled with the app."""

import json
from pathlib import Path
from urllib.request import Request, urlopen

CATALOG = "https://models.dev/api.json"
LICENSE = "https://raw.githubusercontent.com/anomalyco/models.dev/dev/LICENSE"
DESTINATION = (
    Path(__file__).resolve().parents[1]
    / "Sources"
    / "PokeTokenBar"
    / "Resources"
    / "model-prices.json"
)
PROVIDERS = ("openai", "anthropic", "google", "xai", "moonshotai", "deepseek")


def main():
    with urlopen(Request(CATALOG, headers={"User-Agent": "PokeTokenBar"}), timeout=30) as response:
        catalog = json.load(response)
    with urlopen(Request(LICENSE, headers={"User-Agent": "PokeTokenBar"}), timeout=30) as response:
        license_text = response.read().decode().strip()

    sections = ['  "_source": ' + json.dumps({"url": CATALOG, "license": license_text})]
    for provider in PROVIDERS:
        provider_obj = catalog.get(provider)
        if not isinstance(provider_obj, dict):
            continue
        rows = []
        for model, row in sorted(provider_obj.get("models", {}).items()):
            if not isinstance(row, dict) or not row.get("cost"):
                continue
            modalities = row.get("modalities") or {}
            if modalities.get("output") != ["text"]:
                continue
            fields = {key: row[key] for key in ("id", "modalities", "cost") if key in row}
            rows.append("    " + json.dumps(model) + ": " + json.dumps(fields, sort_keys=True))
        if not rows:
            raise ValueError(f"No priced text models for {provider}")
        sections.append(
            f'  "{provider}": {{"id": "{provider}", "models": {{\n'
            + ",\n".join(rows)
            + "\n  }}"
        )
    DESTINATION.parent.mkdir(parents=True, exist_ok=True)
    DESTINATION.write_text("{\n" + ",\n".join(sections) + "\n}\n", encoding="utf-8")
    print(f"Wrote {DESTINATION} ({DESTINATION.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
