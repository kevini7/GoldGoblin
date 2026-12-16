# Gold Goblin

A farming and economy assistant for WoW Forever. Planning stage. No installable build yet.

## Client compatibility

Record both chat results verbatim and confirm the active Interface/AddOns directory on the game machine before implementation. Keep personal paths out of Git.

    /run print(GetBuildInfo())
    /run print(type(C_AuctionHouse), type(QueryAuctionItems))

Use the build's interface number for GoldGoblin.toc. If absent, inspect the Interface field in a working Forever addon. API presence alone cannot establish whether scanning works. Manual prices must work with both auction APIs unavailable.

## Proposed release scope

1.0 covers personal item and coin loot, a pauseable dashboard, manual account-wide unit prices, and live estimated gold per hour. Save character, realm, active time, item counts, and coin by zone from day one so early runs can inform comparisons. 1.1 exposes account history and zone rankings. Future milestones include auction scans, gathering nodes, crafting, greenhouse and camp returns, and personalized recommendations.

## Design

Core initializes the addon. Database owns versioned account-wide SavedVariables. Events isolates client-specific event signatures and localized loot messages. Modules separate loot recognition, session timing, pricing and zone aggregation. Dashboard, History and Prices read those modules.

Store money as integer copper and identify items by ID. Estimated gross value equals looted coins plus quantities times manual unit prices. Flag missing prices and exclude them from the subtotal. Show no rate at zero active seconds. Freeze valuations when a session ends. Compare zones by dividing total value by total active hours across visits. Display sample time and missing prices beside each result. Fees, expenses and actual sales are outside this estimate.

## Acceptance checks

- Start in Wetlands. Loot 12 Swiftthistle at 950 copper each and 14 Kingsblood at 285 copper each. Add 10 copper in coins. At 30 active minutes expect 1g 54s and 3g 8s per hour.
- Pause for five minutes. Ignore loot and zone time while paused. Resume in Westfall and attribute subsequent loot there. Closing the dashboard should leave tracking active.
- Verify single items, stacks, gathering and shared coins against chat. Exclude party members' loot, trades, mail and vendor purchases.
- Add an unpriced item. Verify its count remains visible. Set its price and confirm immediate recalculation. End once and verify a second End cannot duplicate the record.
- Log in on another character. Verify shared prices and saved records after a clean logout. Change a price and confirm completed totals stay fixed.
- Compare two visits to one zone yielding 1g in 10 minutes and 2g in 50 minutes. Expect 3g per hour across both visits.
