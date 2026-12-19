# Gold Goblin 1.5.0 beta 4

## Reporting stops

- **Empty** means you checked and found nothing. The usual first retry is 75 seconds. An earlier return within two minutes can shorten that to 30–75 seconds at the same spot. Repeated misses within ten minutes double the delay up to five minutes. Other active waits still apply. Ready spots within 120 yards of you get a 15% ranking boost for the first three minutes after a miss.
- If a herb appears after Empty, gather it normally. The original miss stays recorded. The next visit provides an upper bound on when it returned. Intelligence → Route results includes quick returns and four follow-up intervals. Only routed follow-ups train the interval estimates, weighted against 12 prior observations. The HUD shows +30s and +60s estimates for recent misses with other conditions held fixed. Sparse data can give identical estimates.
- **Taken** is for a harvest you saw another player complete within 30 yards of the target. It starts the normal depletion wait and advances the route without counting a find, miss or personal loot. The next observation is flagged after_taken in CSV. Toggle Heat in Goblin Vision to see lifetime witnessed harvest counts by grid cell. No other players are tracked automatically.
- **Skip** leaves the outcome unknown. **Found** confirms availability when automatic gathering detection misses it.

With Auto mark enabled, Gold Goblin learns Swiftthistle quantities for Briarthorn and Mageroyal separately. Matching uses the same gathering cast or bonus loot within three seconds after the primary item. Estimated route value includes the current Swiftthistle estimate times observed bonus units divided by gathers plus three to limit early overestimates. See Resource stats for the bonus. Session earnings still use actual loot only.

## First visit to a zone

1. Open Goblin Vision outdoors. On an empty map it tries a compatible loaded GatherMate2 database once per map entry in this panel. Select Herbs or Ore to focus the route.
2. If you need candidates, open Insights and click **Starter**. This optional import considers the nearest 200 matching Classic records within the map bounds. Coordinate projection requires player world position and map dimensions on Kalimdor or Eastern Kingdoms. Zone rectangles overlap and Forever spawns can differ. Asterisks indicate unconfirmed locations. Use CSV or manual marks if projection is unavailable.
3. Go Back and click **Start Discovery**. This appears below 50% checked coverage or while Discovery is selected. It sets the account route preference and starts navigation. Choose another mode in Insights → Intelligence when done. Coverage measures checked locations among known spots, not the proportion of all possible spawns.
4. Gather or use Found, record confirmed misses with Empty, and Skip unchecked sites. **Share** replaces the Insights text box with confirmed coordinates for the selected filter. Copy manually for another player's CSV import. No automatic transmission or sharing of character or visit history.

### Forecasts and route results

Recorded routed checks supply a profession-wide rate, then a resource rate from other zones, then local profession and resource rates. Each step uses the previous rate as a prior. This correction fades as node visits accumulate. Recent nearby harvests can reduce estimates after at least five local nearby checks with a lower observed rate and repeated observations for specific neighbor pairs also inform the node baseline. Return checks are grouped into three-minute intervals. Three or more mostly unsuccessful checks just after the normal wait can extend it by up to 90 seconds within the existing cap.

Each model receives a bounded correction for past overprediction or underprediction. Six consecutive misses within ten minutes temporarily reduce estimates by 15%. A dry streak cannot establish player competition. Route results shows retained routed finds, elapsed time to empty stops, nearby outcomes and ranking AUC. AUC measures how often a find scored above a miss, counting ties as half. An undefined score appears as a dash. The last 250 scored stops can include predictions made by older versions.

The separate Classic starter dataset in Data/Starter.lua is derived from the Classic DB Project under GPLv3. See Data/AUTHORS, Data/COPYRIGHT.md and Data/LICENSE.md. The data file identifies the original version and regeneration command. The package includes scripts/starter.py for reproducibility. WoW does not execute that script.

## Goblin Intelligence

Open **Goblin Vision → Insights → Intelligence** in the zone you want to review. Select Herbs or Ore. Use Refresh stats after checking more stops. Training works without Developer Mode and stays on your computer. WoW saves the learned parameters across characters with GoldGoblinDB on logout or reload. No network, external program, account token or AI subscription is required.

1. Start a session, leave Auto mark enabled, and choose Navigate. Check each stop before recording its outcome.
2. Gather a resource or click Found if automatic detection misses it. Click Empty for a checked miss. Skip unchecked locations. A second strike or loot following Found within one minute does not train twice.
3. Each new observation updates a Bayesian model and a regularized online logistic regression model for that map and profession. On upgrade, retained timestamped observations with day and period are processed in chronological order per map. Previously trained visits are skipped for model updates. Replay never counts as a routed check.
4. Only exact routed stops with a prediction saved before the outcome count toward model selection. Pausing discards the pending prediction. Times measure elapsed seconds from route selection to confirmation, including interruptions. Incidental gathers still train the models. Incomplete miss reporting can inflate estimates.

The Bayesian model combines the baseline with a zone prior and outcomes for similar harvest age, empty age and nearby activity. Logistic regression also uses the item, map cell, weekday, four-hour time slot and baseline history. Quantity and price influence route value separately. The app uses straight-line travel estimates. Prediction quality and hourly earnings are separate metrics.

**Always Learn** defaults on. With Auto mark enabled, a recognized gathering cast and matching loot can teach the model outside a session, even with the window closed. This adds no session income. Paused sessions suspend automatic marking. Explicit navigation confirmations remain independent. **Resource stats** shows found counts and visits by item for this map and across maps. The Bayesian estimate borrows evidence for the same resource from other zones, with less influence as local samples accumulate.

**Route** cycles through Profit (expected value and travel time), Balanced (up to 30% extra ranking weight for uncertain, rarely checked locations) Research (stronger exploration with less emphasis on price) and Discovery (prioritize unchecked spots). New installs start on Balanced. An explicit older Explore off setting maps to Profit. Changes apply at the next route decision. Research can reduce earnings. No mode detects live spawns.

**Model: Auto** compares mean squared probability errors over the latest 250 routed checks per map and profession. The best challenger needs an advantage of at least 0.010 over baseline and a ranking AUC above both the baseline and 0.5. Its weight rises to 15%, 35% and 100% at 25, 50 and 100 checks respectively, requiring at least 5, 10 and 15 of each outcome. Baseline supplies the remaining weight. The bar shows progress to 100 checks. Remaining counts are minimums, and eligibility can drop as old checks leave the window. **Model: Baseline** keeps learning with zero challenger weight.

**Export training CSV** selects one page of up to 100 retained observations for copying with Ctrl+C. Next page selects the next set with the column header repeated. Rows are grouped by spot and limited to the last 60 visits per spot. Older rows may have blank fields. Timestamps and coordinates are included. Periods 0–5 represent four-hour windows starting at local midnight. Day 1 is Sunday. For routed checks the three probabilities are the original route estimates. Other observations contain pre-update estimates at visit time. No export is sent automatically.

## Learning from visits

Start a farming session and leave Auto mark on. Gather normally, use Empty for a checked miss, and use Skip for an unchecked spot. Found manually confirms a success. Reports and observations are saved locally across characters separately from diagnostics. The latest 60 checks per spot retain timestamps, source, quantity when available, elapsed time, nearby activity and the estimate made before the outcome. Repeated strikes within 60 seconds count as one visit. Older totals remain available but cannot recreate past timestamps.

After three checks the HUD displays estimated find chance. Low (3–9), Medium (10–29) and High (30+) describe the number of checks, not a guarantee of accuracy. The model starts with two successes and two misses as a neutral prior. It adjusts for local weekday, four-hour window and elapsed time since harvest when each group has at least four observations. A recent gather at a particular neighbour 15–120 yards away within three minutes reduces the estimate only after at least five checks with and five without that neighbour and a success gap above 20 percentage points. This cannot establish a shared spawn pool or identify other players.

Goblin Vision → Insights shows local time patterns and nearby comparisons. Forecast error is the mean squared difference between forecasts and outcomes. Compare against 0.250 for a constant 50% guess. Recording only successful gathers biases the results upward.

Route estimates multiply expected quantity by the current estimated unit value and find probability. Ranking considers the top twelve direct stops and one onward leg, assuming seven yards per second and six seconds per stop. The preview sums up to five stops. Terrain and combat can make travel slower. Compare actual saved circuit rates before changing routes.

## Optional location imports

In Insights, import from a loaded GatherMate2 addon with compatible Classic node IDs and zone maps. Import GatherMate2_Data into GatherMate2 first if you use it. Alternatively paste CSV rows from a source you can use, one per line, e.g. `1437,3356,23.37,48.58` for Wetlands, Kingsblood and percentage coordinates. Only supported Classic herb and ore IDs in the current map are accepted. Each click adds up to 500 unique spots. Imported spots are faded and marked with an asterisk until confirmed. They receive a routing discount and never seed successful visits.

## Farming circuits

Use Find Herbs for nearby resources. Historical minimap icons default to off. Goblin Vision has separate Map and Minimap toggles. Your saved spots and session history carry over.

Use Circuit to label a run A, B or C. For example, choose A for your northern loop and B for the southern loop. The selection applies to the entire current session and future runs until changed. End and save before switching loops. Labels describe routes you follow yourself. They do not constrain the navigation arrow.

Goblin Vision compares completed runs in the current zone using total estimated value divided by total active hours for each label. It suggests a circuit once two labels have at least ten minutes each. Unpriced items contribute zero. Past prices and different amounts of travel can affect comparisons.

## Navigation

Choose Show to filter herbs or ore, then Navigate. The five numbered spots preview a continuous route. The next target is recalculated after each gather, Skip or Empty. The ranking balances straight-line distance, estimated unit price, observed quantity and successful visits relative to reported misses. Unpriced and manual spots remain eligible.

Skip ignores a spot for 90 seconds on this route. Empty works within 30 yards, records a miss and temporarily delays revisiting the spot. A confirmed gather starts a five-minute wait until there is return history. Subsequent waits use the median observed successful return (using a legacy interval until new observations exist), bounded between two and fifteen minutes. These are estimates. When every spot is resting, the HUD counts down and automatically checks again.

The arrow follows character facing and ignores terrain. Drag the HUD to move it. Size and Fade cycle through display settings. Sound defaults off and can play once per stop inside 15 yards. Pause affects navigation only. X closes navigation without ending the farming session. Direct self loot matching the target within 20 yards advances navigation even outside a session. Use Found within 30 yards to confirm manually. It records a successful stop without adding items or money. Resume navigation first if paused.

## Goblin Vision

Open Goblin Vision next to Mini on the Dashboard. With Auto mark enabled, Gold Goblin saves player positions when a recognized gathering cast is followed within eight seconds by matching Classic herb or ore loot. Auto mark can be switched off. Use Mark Herb or Mark Ore at your feet for custom resources or missed casts. Manual marking also works outside sessions. Locations persist across characters independently of session history and diagnostics.

The north-up grid represents your current zone map. Cyan marks you, green marks herbs and amber marks ore. Larger dots indicate more visits. Warmer grid cells show more confirmed harvest visits since Beta 9. Faded dots indicate a temporary wait. The addon cannot verify respawns, detect live nodes or illuminate 3D objects. Missing position APIs disable mapping only.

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
