# forRealsforReals

See what a Damaged Undermine Supply Crate was worth when you opened it in WoW Forever. The addon prices the loot using your local Auctionator cache and prints the estimated total and gold per Tarnished Undermine Real in chat.

Type `/frfr` or click the crate icon by the minimap to see this session, all-time totals, and the history of individual crates. Each crate keeps its estimated value from when it was opened. The addon marks items without a cached price and uses five Reals per crate for the gold-per-Real calculation.

## Crate purchases

Enable **Auto-confirm crate purchases** in `/frfr` to skip the confirmation when you buy Damaged Undermine Supply Crates. This account-wide option is off by default. It accepts the quantity you select, including stacks, and leaves other purchases alone.

## Daily Reals

Open **Daily Reals** in `/frfr` or type `/frfr daily`. Select an instance or wing to see which bosses you have looted since the last daily reset. Each encounter counts once, even when it awards several Reals.

Progress is per character. The tracker matches personal loot messages or positive currency changes to the source of the Real. If the source is unavailable, it uses the most recent eligible boss kill within 15 minutes in the same instance. It also reads matching records from ForeverDungeonJournal when available. Unlooted means no gain was recorded today. Earlier runs may be missing if neither addon tracked them.

## Install

Install the latest ZIP from [GitHub Releases](https://github.com/iltGames/forRealsforReals/releases) by extracting it into `World of Warcraft/_forever_/Interface/AddOns`. Keep the `UndermineCrateValue` folder name to retain saved data from existing installations. Enable Auctionator and use its normal auction tools to populate your local price cache.

## Publish a release

1. Update `## Version` in `UndermineCrateValue/UndermineCrateValue.toc` and push the commit.
2. Publish a GitHub Release from that commit with a matching tag, such as `v1.2.0`. Use the release body as the player-facing changelog.
3. The [release workflow](.github/workflows/release.yml) builds the ZIP, attaches it to the GitHub Release, and submits the same file to CurseForge for WoW Forever 1.60.1. A GitHub prerelease is uploaded as a CurseForge beta.

The workflow reads the CurseForge project's numeric ID from the repository Actions variable `CF_PROJECT_ID` and the CurseForge upload token from the Actions secret `CF_API_TOKEN`.

© 2026 iltGames. All rights reserved.
