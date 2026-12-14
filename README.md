# forRealsforReals

See what a Damaged Undermine Supply Crate was worth when you opened it in WoW Forever. The addon prices the loot using your local Auctionator cache and prints the estimated total and gold per Tarnished Undermine Real in chat.

Type `/frfr` or click the crate icon by the minimap to see this session, all-time totals, and the history of individual crates. Each crate keeps its estimated value from when it was opened. The addon marks items without a cached price and uses five Reals per crate for the gold-per-Real calculation.

## Install

Install the latest ZIP from [GitHub Releases](https://github.com/iltGames/forRealsforReals/releases) by extracting it into `World of Warcraft/_forever_/Interface/AddOns`. Keep the `UndermineCrateValue` folder name to retain saved data from existing installations. Enable Auctionator and use its normal auction tools to populate your local price cache.

## Publish a release

1. Update `## Version` in `UndermineCrateValue/UndermineCrateValue.toc` and push the commit.
2. Publish a GitHub Release from that commit with a matching tag, such as `v1.2.0`. Use the release body as the player-facing changelog.
3. The [release workflow](.github/workflows/release.yml) builds the ZIP, attaches it to the GitHub Release, and submits the same file to CurseForge for WoW Forever 1.60.1. A GitHub prerelease is uploaded as a CurseForge beta.

The workflow reads the CurseForge project's numeric ID from the repository Actions variable `CF_PROJECT_ID` and the CurseForge upload token from the Actions secret `CF_API_TOKEN`.

© 2026 iltGames. All rights reserved.
