# Gold Goblin 1.4.0 beta 8

## Shift-hover targeting (experimental)

If a hover fails, release Shift and retry. The chat warning identifies the failed step. The option stays enabled.

In Goblin Vision, turn on Shift-hover herbs. Enable Find Herbs in the game. Center the cursor on a native yellow minimap dot, wait for its English herb name to appear, then hold Shift briefly. Release Shift before selecting another dot. The HUD estimates the location from the cursor, minimap radius and rotation. Edge dots and overlapping tooltips can be inaccurate. Only recognized Classic herb names work.

Return cancels the detour. With an active farming session and Auto mark on, gathering the matching herb within 20 yards of the estimate resumes your previous route. Hover estimates stay out of saved spots. Developer Mode logs the matched item ID, map and estimated coordinates.

All coin displays hide leading zero denominations. Zero shows as 0 copper.

## Navigation

In Goblin Vision, cycle Show to choose herbs, ore or both. Pins toggles saved spots on the zone map and minimap. Choose Navigate to lock in up to five stops and close the main window. The arrow follows character facing, independent of camera rotation. Distance is horizontal and ignores terrain. The arrow disappears within one yard. Green means under 15 yards, yellow under 50, orange under 100 and red at least 100.

Drag the HUD to move it. Size and Fade cycle through display settings. Sound defaults off and can play once per stop inside 15 yards. Settings and position persist. Pause affects navigation only. Skip advances past an empty location. X closes navigation without ending the farming session. Start a farming session and keep Auto mark enabled for automatic advancement after a matching gather. Choose New route after the final stop to plan again from your current position.

The HUD uses saved locations even when a resource is absent. Check that your arrow turns left as you turn right, the distance falls when walking toward a stop, and pins line up at different minimap zoom levels. Minimap scale uses approximate zoom radii when the client lacks a view radius API. Map pins require compatible map frames.

## Goblin Vision

Open Goblin Vision next to Mini on the Dashboard. Start a session to automatically save nearby player positions when a recognized gathering cast is followed within eight seconds by matching Classic herb or ore loot. Auto mark can be switched off. Use Mark Herb or Mark Ore at your feet for custom resources or missed casts. Manual marking also works outside sessions. Locations persist across characters independently of session history and diagnostics.

The north-up grid represents your current zone map. Cyan marks you, green marks herbs and amber marks ore. Larger dots indicate more visits. Cycle Show to filter. Numbers suggest up to five nearby stops by straight-line map distance, ignoring obstacles. Timers use the shortest observed return between one minute and one hour. Zero means that interval elapsed. The addon cannot verify respawns, detect live nodes or illuminate 3D objects. Missing position APIs disable mapping only.

City pause is optional. Entering a recognized English capital during a run stops active time and loot until manual resume or finish. History shows this pause separately. Travel outside capitals still counts. The percentage compares estimated hourly value to the last positive run for the same character label and primary zone.

## Developer Mode

In Settings, open Developer Mode and turn logging on before reproducing an issue. Export diagnostics refreshes the preview and selects the report. Copy with Ctrl+C, inspect it and paste it into a bug report. Nothing is uploaded automatically. Back returns to Settings.

Logging defaults to off. The latest 2000 entries are shared across characters and saved locally by WoW at logout or reload. Turning logging off retains existing entries. Clear log and confirm to erase only the diagnostic entries. The report includes times, zones, item IDs, quantities, prices in copper, fee and valuation decisions, session totals, auction results, gather coordinates, quote timestamps, scan elapsed time and a frame-rate sample when available. Lua error summaries cover instrumented event and auction paths only. The report omits player names, raw messages and full error text.
## Beta 2 changes

- Click a table heading to sort, click again to reverse, or use the mouse wheel to turn pages. Prices has a Show button that cycles through all, live AH, stale, missing, manual and cached quotes. Combine it with the search field.
- Stale quotes remain visible for reference after 24 hours. They do not count toward earnings. The addon requests missing item data and uses positive vendor values when available. Unknown means the client has not supplied a vendor value. Missing means no usable quote or vendor proceeds. Click a loot row to price it manually.
- Share shows each stack's percentage of the total including coins. Coins have no item row, so shares can add up to less than 100%. Hover over loot to compare current units per active hour with all saved runs and the best saved zone.
- History shows the zone with the most active time and the hourly estimate. Placeholder realms are hidden. Select a session, then Delete session and Confirm delete to permanently remove only that run from account history and analytics. Cancel keeps it.
- Start, pause, resume or end and save directly from Mini. Saving opens the full summary.

WoW Forever 1.60.1, build 71427, interface 16001. The client reports C_AuctionHouse as a table and QueryAuctionItems as nil. Full scanning depends on client support. Open the AH and wait for the scan, or search for your materials. By default each AH visit requests one scan. Use Scan AH or `/gg scan` again as soon as it finishes. Forever may limit requests. Unanswered requests expire after 45 seconds without automatic retries. Use `/gg cached` to read older listings explicitly. Quotes expire after 24 hours and are scoped to the realm. Prices includes named items from full scans. Use `/gg ah` for progress and fresh quote count. Use AH removes a manual override. Automatic prices use the lowest observed buyout per unit or the browse minimum. Item variants share an ID. These are estimates, not guaranteed sales.

## Price history and item tooltips

Hover over a Dashboard or Prices item, a bag item or an item link. Native tooltip integration depends on Forever supporting a standard tooltip hook. The AH price is gross. The estimate uses the same manual override, auction fee and vendor comparison as the farming dashboard. Supply counts observed units when provided by browse results or a scan.

Live AH results save one closing observation per item per realm per UTC day. Today is excluded from both averages. Each sampled day within the previous 7 or 30 days has equal weight. Gaps are skipped. The percentage compares a current live quote with the prior 7-day average. Old addon data is retained but history begins with new observations. Manual prices and explicit cache reads never count as samples. Cached listings cannot overwrite a current quote.

Best yield compares units per active hour across completed account sessions, counting all recorded time in each zone. The duration is sample time. Hourly earnings cover that item alone at its current estimate. Short visits can distort rankings.

## Install and try it

1. Exit WoW. Extract the ZIP directly into the active `_forever_\Interface\AddOns` directory. Check that `AddOns\GoldGoblin\GoldGoblin.toc` exists without an extra nested folder.
2. Enable Gold Goblin on the character selection screen. Enter the world and type `/gg` or `/goldgoblin`. Drag the panel to move it. Closing it leaves recording active.
3. Press Start and loot an item. Click its row to edit the gold, silver and copper fields. Blank denominations count as zero. Save price and return to Dashboard. You can also enter a numeric item ID directly under Prices.
4. Pause for breaks. Resume before gathering. End & save stores a snapshot. Normal logout or UI reload also ends an active run. A crash may lose unsaved changes.
5. Check History and Zones on another character on the same account. History shows the saved total per run. Zones pools active time and value across completed runs.

## Farming controls

Click the minimap coin and choose Settings. Toggle automatic scans, request a scan, read cached listings, print diagnostics, apply the estimated AH fee, or open and reposition the mini tracker. Auto scan and fee preferences are account-wide. The toggle affects future AH visits. Slash commands remain optional.

- Click Mini or type `/gg mini` for a draggable tracker. Open restores the full window. Drag the minimap coin around the rim. Left-click toggles the full window and right-click opens Mini.
- Dashboard sorts by stack value. AH means estimated proceeds after a configurable fee (5% by default). Use `/gg cut 0` for gross or `/gg cut 5` to restore 5%. Enter an integer from 0 to 100. This account-wide setting affects live and future estimates only. Actual Forever fees are unverified. Deposits and unsold inventory are excluded.
- The higher of estimated AH proceeds and the NPC sell price wins. Vendor also fills missing and expired quotes when the client supplies a positive sell price. Manual prices override both and are taken as final. Prices displays gross AH quotes or overrides. Search by known name or ID. Items without cached data may initially display only an ID.
- End & save opens the summary. Click any History session to reopen it. Older sessions keep their totals and quantities but lack individual saved valuations. Zones combines both older and newer sessions, which may use different valuation rules.

## Beta limits

Only recognized personal loot and pushed item chat formats with item links, and supported loot coin messages, count. Some rewards may also generate these messages. Custom formats, currencies, suppressed messages and some localized money formats may be missed. Check actual stacks and coins against chat on your first run. If they differ, record the exact chat line and expected count. Manual prices and history are shared across realms on the same account. Manual prices take priority.

## Development

Run `lua tests/smoke.lua` or `texlua tests/smoke.lua` from the source directory. The test mocks the WoW API. In-game testing is pending.

## Design

Core initializes the addon. Database owns versioned account-wide SavedVariables. Events isolates client-specific event signatures and localized loot messages. Modules separate loot recognition, session timing, pricing and zone aggregation. Dashboard, History and Prices read those modules.

Store money as integer copper and identify items by ID. Estimated earnings equal looted coins plus quantities times the chosen unit values. Flag missing prices and exclude them from the subtotal. Show no rate at zero active seconds. Freeze valuations when a session ends. Compare zones by dividing total value by total active hours across visits. Display sample time and missing prices beside each result. Fees, expenses and actual sales are outside this estimate.

## Acceptance checks

- Start in Wetlands. Loot 12 Swiftthistle at 950 copper each and 14 Kingsblood at 285 copper each. Add 10 copper in coins. At 30 active minutes expect 1g 54s and 3g 8s per hour.
- Pause for five minutes. Ignore loot and zone time while paused. Resume in Westfall and attribute subsequent loot there. Closing the dashboard should leave tracking active.
- Verify single items, stacks, gathering and shared coins against chat. Exclude party members' loot, trades, mail and vendor purchases.
- Add an unpriced item. Verify its count remains visible. Set its price and confirm immediate recalculation. End once and verify a second End cannot duplicate the record.
- Log in on another character. Verify shared prices and saved records after a clean logout. Change a price and confirm completed totals stay fixed.
- Compare two visits to one zone yielding 1g in 10 minutes and 2g in 50 minutes. Expect 3g per hour across both visits.

## Builds and releases

Download the GoldGoblin ZIP under [Releases](https://github.com/kevini7/GoldGoblin/releases). GitHub's automatic source archives have a different directory layout.

Pushes to main, pull requests and manual Actions runs test the source and extracted ZIP with Lua 5.1. The build artifact contains the installable ZIP. To build locally from a clean commit, run `bash scripts/package.sh` with Lua 5.1, Git and unzip installed. Set `LUA=texlua` to use TeX Lua locally.

For a release, commit the new version in GoldGoblin.toc and push the matching tag with a leading v. The tag must include the workflow. A tag such as `v1.4.0-beta2` creates a prerelease. A tag such as `v1.4.0` creates a stable release. For an older tag, run the workflow on main with release_tag set to that existing tag. Leave the field empty to test without publishing.

## Contributing

Start a `feature/<topic>` branch from the latest `origin/main`. Open a pull request into `main` and wait for passing checks and owner approval before merging through GitHub. For addon changes, publish a beta from the feature branch for in-game testing first. Increment the beta number for each revision. Once approved, finalize the stable TOC version on the branch and rerun checks. Tag stable releases only on the merged main commit.

Run `git config --local core.hooksPath .githooks` in a new clone to block accidental direct pushes to main. If you already use custom hooks, integrate the pre-push check with them.
