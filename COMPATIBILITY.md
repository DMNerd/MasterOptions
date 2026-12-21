# Compatibility log

Every update check (`scripts\check-addons.ps1 -Log`, see UPDATING.md), newest first: the versions of the
addons Master Options works with, which changed since the check before, and what was done about it.

## 2026-12-21 - Master Options 2.37.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 360 | **updated** (was 359) | ok |
| Baganator | 877 | **updated** (was 874) | ok |
| BetterBlizzFrames | v2.2.5 | same | ok |
| BetterBlizzPlates | v2.2.7 | same | ok |
| CraftersJournal | 0.80.6 | **updated** (was 0.78.0) | ok |
| DeleteCheapestItem | v1.14.1 | same | ok |
| Details | #Details.20261210.15472.172 | same | ok |
| DialogKey_Numy | v1.2.63 | same | ok |
| ExtendedVendorForever | 1.8 | same | ok |
| FarmLog | v0.3.0 | same | ok |
| ForeverDungeonJournal | 3.0.14 | **updated** (was 3.0.9) | ok |
| ForeverFishing | 0.9.330 | same | ok |
| GearMatic | 7.5.1 | **updated** (was 7.0.0) | ok |
| Chattynator | 250 | **updated** (was 249) | ok |
| CheapUpgrades | 0.18.26 | **updated** (was 0.18.23) | ok |
| LegacyForever | 2.5.37 | **updated** (was 2.5.35) | ok |
| LFGForever | 4.0.0 | **updated** (was 3.8.0) | ok |
| OpenMap | v0.8.19.2 | **updated** (was v0.8.19) | ok |
| OpenMap_MiniMap | 2.1.3 | **updated** (was 1.6.2) | 1 MISSING: { "wow", L["WOW Default"] } |
| Questie | 12.21.0 | **updated** (was 12.20.0) | ok |
| QuestieDB | 1.1.15 | **updated** (was 1.1.14) | ok |
| ShortestPathForever | 1.59.5 | **updated** (was 1.59.3) | ok |
| Spoken | 3.15.1 | **updated** (was 3.14.0) | ok |
| Spoken_Bosses | 3.15.1 | **updated** (was 3.14.0) | ok |
| Spoken_Places | 3.15.1 | **updated** (was 3.14.0) | ok |
| STBU_OpenMapFlightmap | 1.0.16 | **updated** (was 1.0.13) | ok |
| Syndicator | 296 | **updated** (was 295) | ok |
| WhatsTraining | 12.1.1 | **updated** (was 12.0.0) | ok |

Not installed (skipped): BetterBetterBlizzPlates, OpenMap_Tweaks, Pawn, Pawn_Forever, Sparkles_Forever.

**Notes:** Two things changed here. OpenMap MiniMap 2.1.3: "WOW Default" is now called "WoW Classic" (still the value `wow`; the check's literal and the texts follow; that was the missing name) with a "WoW Forever" look beside it, and named profiles (`db.use`, `db.profiles`) replace the per-character ones: S.OpenMapMiniMapProfile reads the one in use. GearMatic 7.5.1: since 7.1.0 only characters set as alts are asked (`Compat.IsAltSet`), so GearMatic_LootRolls' opt-in Greed waits while there are others and none is set; gear for alts is likewise kept from selling only for the ones set. It also marks the icon on loot rolls (ours is a line under the name), shows a BiS drop alert, and puts its Gear Upgrades tab after Auctionator's. Crafter's Journal 0.80.6: a Farming tab (/cj farm) with gold an hour and spots on the map, beside FarmLog's; Farming spots still reads FarmLog. OpenMap 0.8.19.2 and Questie 12.21.0: Questie's icons placed through its own API. LFG Forever 4.0.0: gamepad fixes, whispers in a popup, ratings to share. Shortest Path 1.59.5: fewer needless flights. QuestieDB 1.1.15: quest data. Auctionator 360, Baganator 877, Chattynator 250, Syndicator 296, WhatsTraining 12.1.1, Legacy Forever 2.5.37: small fixes. Dungeon Journal 3.0.14, Cheap Upgrades 0.18.26, Spoken 3.15.1 and STBU OpenMap Flightmap 1.0.16 come without notes: every name is still there.

## 2026-12-14 - Master Options 2.37.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 359 | same | ok |
| Baganator | 874 | **updated** (was 873) | ok |
| BetterBlizzFrames | v2.2.5 | same | ok |
| BetterBlizzPlates | v2.2.7 | same | ok |
| CraftersJournal | 0.78.0 | same | ok |
| DeleteCheapestItem | v1.14.1 | same | ok |
| Details | #Details.20261210.15472.172 | same | ok |
| DialogKey_Numy | v1.2.63 | same | ok |
| ExtendedVendorForever | 1.8 | same | ok |
| FarmLog | v0.3.0 | same | ok |
| ForeverDungeonJournal | 3.0.9 | **updated** (was 3.0.8) | ok |
| ForeverFishing | 0.9.330 | **updated** (was 0.9.315) | ok |
| GearMatic | 7.0.0 | **updated** (was 6.21.0) | ok |
| Chattynator | 249 | **updated** (was 248) | ok |
| CheapUpgrades | 0.18.23 | same | ok |
| LegacyForever | 2.5.35 | **updated** (was 2.5.33) | ok |
| LFGForever | 3.8.0 | **updated** (was 3.7.0) | ok |
| OpenMap | v0.8.19 | **updated** (was v0.8.18) | ok |
| OpenMap_MiniMap | 1.6.2 | **updated** (was 1.6.0) | ok |
| Questie | 12.20.0 | same | ok |
| QuestieDB | 1.1.14 | same | ok |
| ShortestPathForever | 1.59.3 | **updated** (was 1.59.1) | ok |
| Spoken | 3.14.0 | same | ok |
| Spoken_Bosses | 3.14.0 | same | ok |
| Spoken_Places | 3.14.0 | same | ok |
| STBU_OpenMapFlightmap | 1.0.13 | same | ok |
| Syndicator | 295 | same | ok |
| WhatsTraining | 12.0.0 | same | ok |

Not installed (skipped): BetterBetterBlizzPlates, OpenMap_Tweaks, Pawn, Pawn_Forever, Sparkles_Forever.

**Notes:** Nothing to change. GearMatic 7.0.0 is mostly Retail (a GearMatic Score, Best in Slot map, Gear Upgrades at the auction house); on Forever: the Score under your level and in the inspect window, Gear Map fixes, weights re-measured past the hit cap (CheapUpgrades_GearMatic passes them on as they change), and its "GearMatic: iLvl N" unit tooltip line removed (Master Options doesn't read it). Chattynator 249 marks its saved variables private (`## PrivateSavedVariables: 1`); this client ignores the directive (the word isn't in Wow.exe), so CHATTYNATOR_CONFIG stays global and Master Options' Chattynator settings still apply. If a client ever honours it, Chattynator keeps its settings in its own table and those rows go unavailable. Chattynator also fixed last names hiding in instances. Baganator 874: an open/close error fix. OpenMap 0.8.19: Hyjal Summit and Barrow Deeps entrances, the mouse wheel zooms again, the window keeps its size with the quest log, and Shortest Path's destination pin no longer covered. Shortest Path 1.59.2 and 1.59.3: faster map with town services, trainer pins follow your level, shared code. Legacy Forever 2.5.35: Zephras Isle shows its completion. LFG Forever 3.8.0: a dungeon search box, Compact mode per character, Apply groups in the Raid manager. Dungeon Journal 3.0.9, Forever Fishing 0.9.330 and OpenMap MiniMap 1.6.2 come without notes: every name is still there.

## 2026-12-12 - Master Options 2.36.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 359 | same | ok |
| Baganator | 873 | **updated** (was 872) | ok |
| BetterBlizzFrames | v2.2.5 | same | ok |
| BetterBlizzPlates | v2.2.7 | same | ok |
| CraftersJournal | 0.78.0 | same | ok |
| DeleteCheapestItem | v1.14.1 | same | ok |
| Details | #Details.20261210.15472.172 | same | ok |
| DialogKey_Numy | v1.2.63 | same | ok |
| ExtendedVendorForever | 1.8 | same | ok |
| FarmLog | v0.3.0 | same | ok |
| ForeverDungeonJournal | 3.0.8 | **updated** (was 3.0.7) | ok |
| ForeverFishing | 0.9.315 | same | ok |
| GearMatic | 6.21.0 | **updated** (was 6.18.2) | ok |
| Chattynator | 248 | same | ok |
| CheapUpgrades | 0.18.23 | same | ok |
| LegacyForever | 2.5.33 | same | ok |
| LFGForever | 3.7.0 | same | ok |
| OpenMap | v0.8.18 | same | ok |
| OpenMap_MiniMap | 1.6.0 | same | ok |
| Questie | 12.20.0 | **updated** (was 12.19.1) | ok |
| QuestieDB | 1.1.14 | **updated** (was 1.1.13) | ok |
| ShortestPathForever | 1.59.1 | same | ok |
| Spoken | 3.14.0 | same | ok |
| Spoken_Bosses | 3.14.0 | same | ok |
| Spoken_Places | 3.14.0 | same | ok |
| STBU_OpenMapFlightmap | 1.0.13 | **updated** (was 1.0.12) | ok |
| Syndicator | 295 | same | ok |
| WhatsTraining | 12.0.0 | same | ok |

Not installed (skipped): BetterBetterBlizzPlates, OpenMap_Tweaks, Pawn, Pawn_Forever, Sparkles_Forever.

**Notes:** GearMatic 6.18.2 to 6.21.0: a Pre-raid list in the Gear Map, upgrade percents measured against the best reachable gear, the Naxxramas tier sets for every class that can wear them, dual-spec off-spec upgrades kept from the sell and disenchant icons, and a Main spec per talent set (`SI.SetMainSpec(token, group)`). Its settings page calls its own copy of SetMainSpec, which Master Options' wrapper never saw, so a Main spec picked there didn't reach Cheap Upgrades until the next talent event: CheapUpgrades_GearMatic now follows `SI.InvalidateSpecLogicCache`, which every pick ends in (and the hit cap changing, which GearMatic folds into its weights); the check's name moved with it. `BestGoldVariant` can now say pending: Master Options doesn't call it. Baganator 873: bag slot fixes and "Spell Targeting Item" as a reason to open the bags; nothing Master Options sets. Questie 12.20.0, QuestieDB 1.1.14, Dungeon Journal 3.0.8 and STBU OpenMap Flightmap 1.0.13 come without notes: every name is still there.

## 2026-12-12 - Master Options 2.36.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 359 | same | ok |
| Baganator | 872 | same | ok |
| BetterBlizzFrames | v2.2.5 | same | ok |
| BetterBlizzPlates | v2.2.7 | same | ok |
| CraftersJournal | 0.78.0 | **updated** (was 0.77.0) | ok |
| DeleteCheapestItem | v1.14.1 | same | ok |
| Details | #Details.20261210.15472.172 | same | ok |
| DialogKey_Numy | v1.2.63 | same | ok |
| ExtendedVendorForever | 1.8 | same | ok |
| FarmLog | v0.3.0 | same | ok |
| ForeverDungeonJournal | 3.0.7 | same | ok |
| ForeverFishing | 0.9.315 | same | ok |
| GearMatic | 6.18.2 | same | ok |
| Chattynator | 248 | same | ok |
| CheapUpgrades | 0.18.23 | same | ok |
| LegacyForever | 2.5.33 | same | ok |
| LFGForever | 3.7.0 | same | ok |
| OpenMap | v0.8.18 | same | ok |
| OpenMap_MiniMap | 1.6.0 | same | ok |
| Questie | 12.19.1 | same | ok |
| QuestieDB | 1.1.13 | same | ok |
| ShortestPathForever | 1.59.1 | **updated** (was 1.59.0) | ok |
| Spoken | 3.14.0 | same | ok |
| Spoken_Bosses | 3.14.0 | same | ok |
| Spoken_Places | 3.14.0 | same | ok |
| STBU_OpenMapFlightmap | 1.0.12 | same | ok |
| Syndicator | 295 | same | ok |
| WhatsTraining | 12.0.0 | same | ok |

Not installed (skipped): BetterBetterBlizzPlates, OpenMap_Tweaks, Pawn, Pawn_Forever, Sparkles_Forever.

**Notes:** Crafter's Journal 0.78.0: recipes from Forever's latest patch, route switches for vendor and auction house recipes, AH sales from the mail into Investments, and its button over the auction house now scans only when prices are old (with their age written above it). Its community prices gained a `ladders` field after `community = true`: the check's literal was shortened to match, as Master Options only reads the `community` flag. The Scan and Shopping list buttons Master Options moves to Auctionator's page keep their names (`CraftersJournalAHButton`, `ahListButton`, `PlaceScanButtons`). It now names the addon behind another addon's scan (Cheap Disenchants' shows as MasterOptions) and starts Auctionator's 15-minute wait with its own scan, which Cheap Disenchants already asks. Shortest Path 1.59.1: later walks drawn as walked paths again; nothing Master Options hands it changed.

## 2026-12-12 - Master Options 2.36.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 359 | same | ok |
| Baganator | 872 | same | ok |
| BetterBlizzFrames | v2.2.5 | same | ok |
| BetterBlizzPlates | v2.2.7 | same | ok |
| CraftersJournal | 0.77.0 | same | ok |
| DeleteCheapestItem | v1.14.1 | same | ok |
| Details | #Details.20261210.15472.172 | same | ok |
| DialogKey_Numy | v1.2.63 | same | ok |
| ExtendedVendorForever | 1.8 | same | ok |
| FarmLog | v0.3.0 | same | ok |
| ForeverDungeonJournal | 3.0.7 | **updated** (was 3.0.6) | ok |
| ForeverFishing | 0.9.315 | same | ok |
| GearMatic | 6.18.2 | same | ok |
| Chattynator | 248 | **updated** (was 246) | ok |
| CheapUpgrades | 0.18.23 | **updated** (was 0.18.22) | ok |
| LegacyForever | 2.5.33 | same | ok |
| LFGForever | 3.7.0 | - | ok |
| OpenMap | v0.8.18 | **updated** (was v0.8.17) | ok |
| OpenMap_MiniMap | 1.6.0 | **updated** (was 1.5.0) | ok |
| Questie | 12.19.1 | same | ok |
| QuestieDB | 1.1.13 | same | ok |
| ShortestPathForever | 1.59.0 | **updated** (was 1.58.1) | ok |
| Spoken | 3.14.0 | same | ok |
| Spoken_Bosses | 3.14.0 | same | ok |
| Spoken_Places | 3.14.0 | same | ok |
| STBU_OpenMapFlightmap | 1.0.12 | **updated** (was 1.0.11) | ok |
| Syndicator | 295 | same | ok |
| WhatsTraining | 12.0.0 | same | ok |

Not installed (skipped): BetterBetterBlizzPlates, OpenMap_Tweaks, Pawn, Pawn_Forever, Sparkles_Forever.

**Notes:** Nothing to change. Shortest Path 1.58.0 to 1.59.0: FojjiCore's /way starts journeys, routes show sooner, a later walk is drawn as a straight hint until you reach it, and Thunder Bluff's lifts go to their own landing. Master Options' journeys (Explore this zone, Pick up all, library books) hand Shortest Path their stops, and it draws them as it likes, so nothing changes for them. OpenMap 0.8.18: "Find a place" can come off the title bar, and an opt-in "Highlight quest in log on click". Also fixed: capitals' townsfolk with "Only places you've found", townsfolk icons no longer flash, and no "Scale must be > 0" errors. Nothing Master Options sets or reads changed; Town NPC icons and Flight masters work as before. OpenMap_MiniMap 1.6.0 has no notes: the six settings Master Options writes (shape, border, gatherPins, pinFlights, buttonTray, hoverButtons) are still used there. Chattynator 248: name and realm display fixes; the skin Master Options sets is as it was. Dungeon Journal 3.0.7, CheapUpgrades 0.18.23 and STBU OpenMap Flightmap 1.0.12 come without notes: every name is still there.

## 2026-12-11 - Master Options 2.36.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 359 | same | ok |
| Baganator | 872 | same | ok |
| BetterBlizzFrames | v2.2.5 | same | ok |
| BetterBlizzPlates | v2.2.7 | same | ok |
| Chattynator | 246 | same | ok |
| CheapUpgrades | 0.18.22 | same | ok |
| CraftersJournal | 0.77.0 | same | ok |
| DeleteCheapestItem | v1.14.1 | same | ok |
| Details | #Details.20261210.15472.172 | same | ok |
| DialogKey_Numy | v1.2.63 | same | ok |
| ExtendedVendorForever | 1.8 | same | ok |
| FarmLog | v0.3.0 | same | ok |
| ForeverDungeonJournal | 3.0.6 | same | ok |
| ForeverFishing | 0.9.315 | same | ok |
| GearMatic | 6.18.2 | **updated** (was 6.18.1) | ok |
| LegacyForever | 2.5.33 | **updated** (was 2.5.32) | ok |
| OpenMap | v0.8.17 | same | ok |
| OpenMap_MiniMap | 1.5.0 | same | ok |
| Questie | 12.19.1 | same | ok |
| QuestieDB | 1.1.13 | same | ok |
| ShortestPathForever | 1.58.1 | **updated** (was 1.57.1) | ok |
| Sparkles_Forever | 0.6.2-beta | - | ok |
| Spoken | 3.14.0 | same | ok |
| Spoken_Bosses | 3.14.0 | same | ok |
| Spoken_Places | 3.14.0 | same | ok |
| STBU_OpenMapFlightmap | 1.0.11 | same | ok |
| Syndicator | 295 | same | ok |
| WhatsTraining | 12.0.0 | same | ok |

Not installed (skipped): BetterBetterBlizzPlates, LFGForever, OpenMap_Tweaks, Pawn, Pawn_Forever.

**Notes:** GearMatic 6.18.1 to 6.18.2: tank and TBC item values, no alt upgrade marker on grey items, the gear map profiler leaves script profiling alone: nothing we use. LegacyForever 2.5.33: shared Forever code only: nothing we use. ShortestPathForever 1.58.0 to 1.58.1: FojjiCore /way points start journeys, a RestedXP looping-step fix: nothing we use (Master Options doesn't touch /way). No fixes needed; touchpoint headings updated.

## 2026-12-10 - Master Options 2.35.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 359 | same | ok |
| Baganator | 872 | same | ok |
| BetterBlizzFrames | v2.2.5 | same | ok |
| BetterBlizzPlates | v2.2.7 | same | ok |
| CraftersJournal | 0.77.0 | same | ok |
| DeleteCheapestItem | v1.14.1 | same | ok |
| Details | #Details.20261210.15472.172 | same | ok |
| DialogKey_Numy | v1.2.63 | same | ok |
| ExtendedVendorForever | 1.8 | same | ok |
| FarmLog | v0.3.0 | same | ok |
| ForeverDungeonJournal | 3.0.6 | **updated** (was 3.0.5) | ok |
| ForeverFishing | 0.9.315 | same | ok |
| GearMatic | 6.18.1 | **updated** (was 6.18.0) | ok |
| Chattynator | 246 | same | ok |
| CheapUpgrades | 0.18.22 | same | ok |
| LegacyForever | 2.5.32 | same | ok |
| LFGForever | 3.7.0 | - | ok |
| OpenMap | v0.8.17 | same | ok |
| OpenMap_MiniMap | 1.5.0 | same | ok |
| Questie | 12.19.1 | **updated** (was 12.19.0) | ok |
| QuestieDB | 1.1.13 | **updated** (was 1.1.12) | ok |
| ShortestPathForever | 1.57.1 | **updated** (was 1.57.0) | ok |
| Spoken | 3.14.0 | same | ok |
| Spoken_Bosses | 3.14.0 | same | ok |
| Spoken_Places | 3.14.0 | same | ok |
| STBU_OpenMapFlightmap | 1.0.11 | same | ok |
| Syndicator | 295 | same | ok |
| WhatsTraining | 12.0.0 | same | ok |

Not installed (skipped): BetterBetterBlizzPlates, OpenMap_Tweaks, Pawn, Pawn_Forever, Sparkles_Forever.

**Notes:** Nothing to change. This was checked on the second computer, which has LFGForever and no Sparkles. GearMatic 6.18.1 scores more gear with special effects and counts tank set bonuses in full; Master Options shows GearMatic's own judgement, so it follows. Shortest Path 1.57.1 fixes its Follow Zygor; Master Options doesn't use it. LFGForever 3.7.0 (last checked at 3.6.0): the nine class boxes are back, plus a "Dungeon distance" filter, opt-in advanced messaging, and a taller window. The rows and filter panel Master Options reads are as they were, so its two LFG modules stay. Its whisper text is still sent only on your click, so Annoying mode leaves it. QuestieDB 1.1.13 has Forever quest data fixes, among them Blackrock Mountain's quests placed in Burning Steppes, which "Pick up all" uses as Questie's quest-giver fallback. Dungeon Journal 3.0.6 and Questie 12.19.1 come without notes: every name is still there.

## 2026-12-10 - Master Options 2.35.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 359 | same | ok |
| Baganator | 872 | same | ok |
| BetterBlizzFrames | v2.2.5 | same | ok |
| BetterBlizzPlates | v2.2.7 | same | ok |
| Chattynator | 246 | same | ok |
| CheapUpgrades | 0.18.22 | same | ok |
| CraftersJournal | 0.77.0 | same | ok |
| DeleteCheapestItem | v1.14.1 | same | ok |
| Details | #Details.20261210.15472.172 | **updated** (was #Details.20261208.15471.172) | ok |
| DialogKey_Numy | v1.2.63 | same | ok |
| ExtendedVendorForever | 1.8 | same | ok |
| FarmLog | v0.3.0 | same | ok |
| ForeverDungeonJournal | 3.0.5 | **updated** (was 3.0.4) | ok |
| ForeverFishing | 0.9.315 | same | ok |
| GearMatic | 6.18.0 | **updated** (was 6.17.5) | ok |
| LegacyForever | 2.5.32 | **updated** (was 2.5.30) | ok |
| OpenMap | v0.8.17 | same | ok |
| OpenMap_MiniMap | 1.5.0 | same | ok |
| Questie | 12.19.0 | same | ok |
| QuestieDB | 1.1.12 | same | ok |
| ShortestPathForever | 1.57.0 | **updated** (was 1.56.2) | ok |
| Sparkles_Forever | 0.6.2-beta | - | ok |
| Spoken | 3.14.0 | same | ok |
| Spoken_Bosses | 3.14.0 | same | ok |
| Spoken_Places | 3.14.0 | same | ok |
| STBU_OpenMapFlightmap | 1.0.11 | **updated** (was 1.0.10) | ok |
| Syndicator | 295 | same | ok |
| WhatsTraining | 12.0.0 | **updated** (was 11.4.11) | ok |

Not installed (skipped): BetterBetterBlizzPlates, LFGForever, OpenMap_Tweaks, Pawn, Pawn_Forever.

**Notes:** GearMatic 6.18.0 (new raid and effect items valued, Gear Map loot, 142 lines translated), Shortest Path 1.57.0 (opt-in "Take the flight automatically": Master Options flies nothing, its flight map module only marks the route, so no doubling), Legacy Forever 2.5.31-32 (hide a zone at 100%; nothing Master Options sets), WhatsTraining 12.0.0 (recipe sources, collapsing sections), Details (spec icon check, no raid check on Forever), Dungeon Journal 3.0.5 and STBU OpenMap Flightmap 1.0.11 (no changelog; every name still there): nothing to change. Sparkles back at 0.6.2-beta: its minimap markers are switched off in its code (AVAILABLE = false) and its skinnable-creature and name plate settings removed; Master Options stopped reading those long ago, so four stale lines for them (sparkleBobber, minimapResources, minimapAutoAlternate, masterEnabled) left touchpoints.txt. Its corpse enemy plates setting is still there, so the Problems check for it stays. LFGForever not installed: its two modules stay off.

## 2026-12-10 - Master Options 2.35.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 359 | same | ok |
| Baganator | 872 | same | ok |
| BetterBlizzFrames | v2.2.5 | same | ok |
| BetterBlizzPlates | v2.2.7 | same | ok |
| CraftersJournal | 0.77.0 | same | ok |
| DeleteCheapestItem | v1.14.1 | same | ok |
| Details | #Details.20261208.15471.172 | same | ok |
| DialogKey_Numy | v1.2.63 | same | ok |
| ExtendedVendorForever | 1.8 | same | ok |
| FarmLog | v0.3.0 | - | ok |
| ForeverDungeonJournal | 3.0.4 | same | ok |
| ForeverFishing | 0.9.315 | same | ok |
| GearMatic | 6.17.5 | same | ok |
| Chattynator | 246 | same | ok |
| CheapUpgrades | 0.18.22 | same | ok |
| LegacyForever | 2.5.30 | - | ok |
| LFGForever | 3.6.0 | same | ok |
| OpenMap | v0.8.17 | same | ok |
| OpenMap_MiniMap | 1.5.0 | same | ok |
| Questie | 12.19.0 | same | ok |
| QuestieDB | 1.1.12 | same | ok |
| ShortestPathForever | 1.56.2 | same | ok |
| Spoken | 3.14.0 | same | ok |
| Spoken_Bosses | 3.14.0 | same | ok |
| Spoken_Places | 3.14.0 | same | ok |
| STBU_OpenMapFlightmap | 1.0.10 | same | ok |
| Syndicator | 295 | same | ok |
| WhatsTraining | 11.4.11 | same | ok |

Not installed (skipped): BetterBetterBlizzPlates, OpenMap_Tweaks, Pawn, Pawn_Forever, Sparkles_Forever.

**Notes:** Addons swapped. New: LegacyForever 2.5.30, FarmLog 0.3.0, ForeverQuestTint 0.7.6, ForeverLootSparkles, QuestieNoBG and QuestieTrace 1.15.0. Sparkles_Forever removed: Master Options skips its rows when it isn't loaded. Legacy Forever and OpenMap both marked dungeon entrances and places left to explore. Two Maps rows now pick one, and OpenMap is picked where both show (AddonSettings.lua: ENTRANCE_SOURCES, EXPLORE_SOURCES). FarmLog's folded bar has no name, so it's found by its fields and its gold border greyed under Style > Addon windows. ForeverQuestTint (it marks quests new to Forever, Dungeon Journal's too), ForeverLootSparkles (keeps the loot sparkle setting on), QuestieNoBG (Questie's icon pictures) and QuestieTrace (Questie's data collection, after your consent) touch nothing Master Options does. FarmLog prices by vendor or Auctionator, not Crafter's Journal: left as it is, since only a price hook from its author would fix that cleanly.

## 2026-12-10 - Master Options 2.35.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 359 | same | ok |
| Baganator | 872 | same | ok |
| BetterBlizzFrames | v2.2.5 | same | ok |
| BetterBlizzPlates | v2.2.7 | same | ok |
| CraftersJournal | 0.77.0 | same | ok |
| DeleteCheapestItem | v1.14.1 | same | ok |
| Details | #Details.20261208.15471.172 | same | ok |
| DialogKey_Numy | v1.2.63 | same | ok |
| ExtendedVendorForever | 1.8 | same | ok |
| ForeverDungeonJournal | 3.0.4 | same | ok |
| ForeverFishing | 0.9.315 | same | ok |
| GearMatic | 6.17.5 | **updated** (was 6.17.3) | ok |
| Chattynator | 246 | same | ok |
| CheapUpgrades | 0.18.22 | same | ok |
| LFGForever | 3.6.0 | **updated** (was 3.5.0) | ok |
| OpenMap | v0.8.17 | same | ok |
| OpenMap_MiniMap | 1.5.0 | same | ok |
| Questie | 12.19.0 | **updated** (was 12.18.0) | ok |
| QuestieDB | 1.1.12 | **updated** (was 1.1.11) | ok |
| ShortestPathForever | 1.56.2 | **updated** (was 1.54.2) | ok |
| Sparkles_Forever | 0.6.2-beta | same | ok |
| Spoken | 3.14.0 | same | ok |
| Spoken_Bosses | 3.14.0 | same | ok |
| Spoken_Places | 3.14.0 | same | ok |
| STBU_OpenMapFlightmap | 1.0.10 | **updated** (was 1.0.09) | ok |
| Syndicator | 295 | same | ok |
| WhatsTraining | 11.4.11 | same | ok |

Not installed (skipped): BetterBetterBlizzPlates, OpenMap_Tweaks, Pawn, Pawn_Forever.

**Notes:** Nothing to change. GearMatic 6.17.4 and 6.17.5: a fix for its RepMatic window, new Forever best-in-slot lists (Retribution, Subtlety, Enhancement, Feral) and Enhancement's stat order - the skull Master Options shows in bags and Dungeon Journal is GearMatic's, so it follows. LFGForever 3.6.0: hide a player or group, an armory link; the rows and filter panel Master Options reads are as they were. ShortestPathForever 1.55.0 to 1.56.2: cooking fires in Nearby services, boat countdowns from Voyager Forever, routes along walked trails, and a new RegisterPortalProvider for addons. Nothing Master Options calls changed. Questie 12.19.0, QuestieDB 1.1.12 and STBU_OpenMapFlightmap 1.0.10 come without notes: every name is still there.

## 2026-12-08 - Master Options 2.34.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 359 | same | ok |
| Baganator | 872 | same | ok |
| BetterBlizzFrames | v2.2.5 | same | ok |
| BetterBlizzPlates | v2.2.7 | same | ok |
| CraftersJournal | 0.77.0 | same | ok |
| DeleteCheapestItem | v1.14.1 | same | ok |
| Details | #Details.20261208.15471.172 | same | ok |
| DialogKey_Numy | v1.2.63 | same | ok |
| ExtendedVendorForever | 1.8 | same | ok |
| ForeverDungeonJournal | 3.0.4 | same | ok |
| ForeverFishing | 0.9.315 | same | ok |
| GearMatic | 6.17.3 | **updated** (was 6.17.1) | ok |
| Chattynator | 246 | same | ok |
| CheapUpgrades | 0.18.22 | **updated** (was 0.18.21) | ok |
| LFGForever | 3.5.0 | **updated** (was 2.12.0) | ok |
| OpenMap | v0.8.17 | same | ok |
| OpenMap_MiniMap | 1.5.0 | same | ok |
| Questie | 12.18.0 | same | ok |
| QuestieDB | 1.1.11 | same | ok |
| ShortestPathForever | 1.54.2 | same | ok |
| Sparkles_Forever | 0.6.2-beta | same | ok |
| Spoken | 3.14.0 | **updated** (was 3.13.2) | ok |
| Spoken_Bosses | 3.14.0 | **updated** (was 3.13.2) | ok |
| Spoken_Places | 3.14.0 | **updated** (was 3.13.2) | ok |
| STBU_OpenMapFlightmap | 1.0.09 | same | ok |
| Syndicator | 295 | same | ok |
| WhatsTraining | 11.4.11 | same | ok |

Not installed (skipped): BetterBetterBlizzPlates, OpenMap_Tweaks, Pawn, Pawn_Forever.

**Notes:** GearMatic 6.17.2 ranks your owned gear once per bag change again: an item without an item ID (a caged pet) made it rebuild the ranking on every question. Master Options asks the same functions, so it gains too. 6.17.3: windows bigger than the screen shrink to fit. Found while looking into its shared library, LibMatic (its route and chat parts): LibMatic-Route (since 6.13.0) posts each travel step of the Drop Map arrow in /party or as an emote, with no setting - Annoying mode off stops that now (AddonSettings.lua, QuietRoutes). LibMatic is All Rights Reserved: called where GearMatic loads it, never copied. LFGForever 3.4.0 and 3.5.0: filters, settings and ratings rearranged; the window, rows and filter panel Master Options uses are as they were. Its auto-whispers go out only on your click, so Annoying mode leaves them. CheapUpgrades 0.18.22 and Spoken 3.14.0 come without notes: every name is still there.

## 2026-12-08 - Master Options 2.33.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 359 | same | ok |
| Baganator | 872 | same | ok |
| BetterBlizzFrames | v2.2.5 | same | ok |
| BetterBlizzPlates | v2.2.7 | same | ok |
| CraftersJournal | 0.77.0 | same | ok |
| DeleteCheapestItem | v1.14.1 | same | ok |
| Details | #Details.20261208.15471.172 | same | ok |
| DialogKey_Numy | v1.2.63 | same | ok |
| ExtendedVendorForever | 1.8 | same | ok |
| ForeverDungeonJournal | 3.0.4 | same | ok |
| ForeverFishing | 0.9.315 | same | ok |
| GearMatic | 6.17.1 | **updated** (was 6.17.0) | ok |
| Chattynator | 246 | same | ok |
| CheapUpgrades | 0.18.21 | same | ok |
| LFGForever | 2.12.0 | same | ok |
| OpenMap | v0.8.17 | same | ok |
| OpenMap_MiniMap | 1.5.0 | same | ok |
| Questie | 12.18.0 | same | ok |
| QuestieDB | 1.1.11 | same | ok |
| ShortestPathForever | 1.54.2 | same | ok |
| Sparkles_Forever | 0.6.2-beta | same | ok |
| Spoken | 3.13.2 | same | ok |
| Spoken_Bosses | 3.13.2 | same | ok |
| Spoken_Places | 3.13.2 | same | ok |
| STBU_OpenMapFlightmap | 1.0.09 | - | ok |
| Syndicator | 295 | same | ok |
| WhatsTraining | 11.4.11 | same | ok |

Not installed (skipped): BetterBetterBlizzPlates, OpenMap_Tweaks, Pawn, Pawn_Forever.

**Notes:** Nothing to change. GearMatic 6.17.1 is looks only: its settings window, Gear Map, Drop Map and drop export have the bags' metal border, its change log a paper look, and there are new logos in the addon list. Master Options draws on none of those windows. STBU_OpenMapFlightmap is in the check for the first time (ShortestPathForever_OpenMapFlightmap).

## 2026-12-08 - Master Options 2.33.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 359 | same | ok |
| Baganator | 872 | same | ok |
| BetterBlizzFrames | v2.2.5 | same | ok |
| BetterBlizzPlates | v2.2.7 | same | ok |
| CraftersJournal | 0.77.0 | same | ok |
| DeleteCheapestItem | v1.14.1 | same | ok |
| Details | #Details.20261208.15471.172 | same | ok |
| DialogKey_Numy | v1.2.63 | same | ok |
| ExtendedVendorForever | 1.8 | same | ok |
| ForeverDungeonJournal | 3.0.4 | **updated** (was 3.0.3) | ok |
| ForeverFishing | 0.9.315 | same | ok |
| GearMatic | 6.17.0 | same | ok |
| Chattynator | 246 | same | ok |
| CheapUpgrades | 0.18.21 | same | ok |
| LFGForever | 2.12.0 | - | ok |
| OpenMap | v0.8.17 | same | ok |
| OpenMap_MiniMap | 1.5.0 | same | ok |
| Questie | 12.18.0 | same | ok |
| QuestieDB | 1.1.11 | same | ok |
| ShortestPathForever | 1.54.2 | same | ok |
| Sparkles_Forever | 0.6.2-beta | same | ok |
| Spoken | 3.13.2 | same | ok |
| Spoken_Bosses | 3.13.2 | same | ok |
| Spoken_Places | 3.13.2 | same | ok |
| Syndicator | 295 | **updated** (was 294) | ok |
| WhatsTraining | 11.4.11 | same | ok |

Not installed (skipped): BetterBetterBlizzPlates, OpenMap_Tweaks, Pawn, Pawn_Forever.

**Notes:** Nothing to change. ForeverDungeonJournal 3.0.4: a Raids tab (Barrow Deeps, Hyjal Summit, Onyxia's Lair); its raid pages list bosses without loot so far, so no upgrade marks there, and clicking Onyxia's Lair on OpenMap opens her page now. Track Reals' marks sit at the bottom right of the dungeon cards and the right of the boss list: clear of our upgrade counts (top left). Its Show on Map still goes through SetWaypointArrow, hooked as before. Show path (Wailing Caverns, Blackrock Depths), reputation in Character Logs: not used. Syndicator 295: bags searched by damage school, its global locales table gone: not used. LFGForever is installed on this computer only. The rest: see the check before this one.

## 2026-12-08 - Master Options 2.33.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 359 | same | ok |
| Baganator | 872 | same | ok |
| BetterBlizzFrames | v2.2.5 | same | ok |
| BetterBlizzPlates | v2.2.7 | same | ok |
| Chattynator | 246 | same | ok |
| CheapUpgrades | 0.18.21 | same | ok |
| CraftersJournal | 0.77.0 | same | ok |
| DeleteCheapestItem | v1.14.1 | same | ok |
| Details | #Details.20261208.15471.172 | **updated** (was #Details.20261206.15465.172) | ok |
| DialogKey_Numy | v1.2.63 | same | ok |
| ExtendedVendorForever | 1.8 | same | ok |
| ForeverDungeonJournal | 3.0.3 | same | ok |
| ForeverFishing | 0.9.315 | **updated** (was 0.9.300) | ok |
| GearMatic | 6.17.0 | **updated** (was 6.16.0) | ok |
| OpenMap | v0.8.17 | same | ok |
| OpenMap_MiniMap | 1.5.0 | same | ok |
| Questie | 12.18.0 | same | ok |
| QuestieDB | 1.1.11 | same | ok |
| ShortestPathForever | 1.54.2 | same | ok |
| Sparkles_Forever | 0.6.2-beta | same | ok |
| Spoken | 3.13.2 | same | ok |
| Spoken_Bosses | 3.13.2 | same | ok |
| Spoken_Places | 3.13.2 | same | ok |
| Syndicator | 294 | same | ok |
| WhatsTraining | 11.4.11 | same | ok |

Not installed (skipped): BetterBetterBlizzPlates, LFGForever, OpenMap_Tweaks, Pawn, Pawn_Forever.

**Notes:** Nothing to change. GearMatic 6.17.0 keeps its bag verdicts, weights and prices until something says they changed (no more wipe every minute), and saves the verdicts between sessions: what Master Options switches (Pawn's or its own weights) is in the signatures it checks, and its Pawn import clears them itself. Its weight list per class is shared now, read only: GearMatic_SpecKeep and CheapUpgrades_GearMatic only read it. Its character key is held, still by first name: GearMatic_Forever replaces the function, so it's still needed and not affected. New look for its settings, FAQ, Gear Map and Drop Map: not used. ForeverFishing 0.9.315: active bonuses shown, gamepad fixes; its Fast Auto Loot, turned off, follows the game's Auto Loot. The fishing gear and lures Master Options keeps are read as before. Details: border thickness and retail fixes, nothing Master Options uses.

## 2026-12-07 - Master Options 2.29.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 359 | **updated** (was 358) | ok |
| Baganator | 872 | **updated** (was 871) | ok |
| BetterBlizzFrames | v2.2.5 | same | ok |
| BetterBlizzPlates | v2.2.7 | same | ok |
| CraftersJournal | 0.77.0 | **updated** (was 0.76.0) | ok |
| DeleteCheapestItem | v1.14.1 | same | ok |
| Details | #Details.20261206.15465.172 | **updated** (was #Details.20261124.15450.172) | ok |
| DialogKey_Numy | v1.2.63 | same | ok |
| ExtendedVendorForever | 1.8 | same | ok |
| ForeverDungeonJournal | 3.0.3 | same | ok |
| ForeverFishing | 0.9.300 | same | ok |
| GearMatic | 6.16.0 | same | ok |
| Chattynator | 246 | same | ok |
| CheapUpgrades | 0.18.21 | **updated** (was 0.18.20) | ok |
| LFGForever | 2.12.0 | - | ok |
| OpenMap | v0.8.17 | same | ok |
| OpenMap_MiniMap | 1.5.0 | **updated** (was 1.4.1) | ok |
| Questie | 12.18.0 | same | ok |
| QuestieDB | 1.1.11 | same | ok |
| ShortestPathForever | 1.54.2 | **updated** (was 1.54.0) | ok |
| Sparkles_Forever | 0.6.2-beta | same | ok |
| Spoken | 3.13.2 | same | ok |
| Spoken_Bosses | 3.13.2 | same | ok |
| Spoken_Places | 3.13.2 | same | ok |
| Syndicator | 294 | same | ok |
| WhatsTraining | 11.4.11 | same | ok |

Not installed (skipped): BetterBetterBlizzPlates, OpenMap_Tweaks, Pawn, Pawn_Forever.

**Notes:** Crafter's Journal 0.77.0: it works from `ES:CurrentScan()` now, your scan or the community's when that's an hour newer (its members' app); Master Options' auction tabs and disenchant values read the same one. Earn money has Start batch: its materials are worked out live, not in the saved shopping lists, so CraftersJournal_Keep reads the batch too (they could have been sold or deleted). CheapUpgrades 0.18.21 (no notes; read from its code): a spec for the bag slots and alerts per talent set. With an off-spec, Master Options sets it to the spec you play, and its own "+N%" follows it. OpenMap_MiniMap 1.5.0 (no notes; names and settings checked): its townsfolk pins stand aside for Questie's and the game's tracking. Auctionator 359, Baganator 872 (its global locales table gone: not used), Details and ShortestPathForever 1.54.2 (TomTom and RestedXP fixes): nothing Master Options uses. LFGForever 2.12.0: logged for the first time.

## 2026-12-06 - Master Options 2.29.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 358 | same | ok |
| Baganator | 871 | same | ok |
| BetterBlizzFrames | v2.2.5 | same | ok |
| BetterBlizzPlates | v2.2.7 | same | ok |
| CraftersJournal | 0.76.0 | same | ok |
| DeleteCheapestItem | v1.14.1 | same | ok |
| Details | #Details.20261124.15450.172 | same | ok |
| DialogKey_Numy | v1.2.63 | same | ok |
| ExtendedVendorForever | 1.8 | same | ok |
| ForeverDungeonJournal | 3.0.3 | **updated** (was 3.0.2) | ok |
| ForeverFishing | 0.9.300 | same | ok |
| GearMatic | 6.16.0 | **updated** (was 6.15.7) | ok |
| Chattynator | 246 | same | ok |
| CheapUpgrades | 0.18.20 | same | ok |
| OpenMap | v0.8.17 | same | ok |
| OpenMap_MiniMap | 1.4.1 | same | ok |
| Questie | 12.18.0 | same | ok |
| QuestieDB | 1.1.11 | **updated** (was 1.1.10) | ok |
| ShortestPathForever | 1.54.0 | same | ok |
| Sparkles_Forever | 0.6.2-beta | same | ok |
| Spoken | 3.13.2 | same | ok |
| Spoken_Bosses | 3.13.2 | same | ok |
| Spoken_Places | 3.13.2 | same | ok |
| Syndicator | 294 | same | ok |
| WhatsTraining | 11.4.11 | - | ok |

Not installed (skipped): BetterBetterBlizzPlates, OpenMap_Tweaks, Pawn, Pawn_Forever.

**Notes:** GearMatic 6.16.0: its upgrade arrow and best-in-slot skull are always Medium now; its Bag icon size sizes only the corner badge - Master Options' Bag icon size row's tooltip says so (left as GearMatic chose). Character names show the last name, for display only: GearMatic still keys characters by first name, so GearMatic_Forever is still needed. Very big upgrade percents flattened, settings in their own window, drop data export restyled, auto-equip fix: nothing Master Options uses. ForeverDungeonJournal 3.0.3 (no notes) and QuestieDB 1.1.11 (quest data): every name still there.

## 2026-12-06 - Master Options 2.28.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 358 | same | ok |
| Baganator | 871 | same | ok |
| BetterBlizzFrames | v2.2.5 | **updated** (was v2.2.4d) | ok |
| BetterBlizzPlates | v2.2.7 | **updated** (was v2.2.6e) | ok |
| CraftersJournal | 0.76.0 | **updated** (was 0.75.1) | ok |
| DeleteCheapestItem | v1.14.1 | same | ok |
| Details | #Details.20261124.15450.172 | same | ok |
| DialogKey_Numy | v1.2.63 | same | ok |
| ExtendedVendorForever | 1.8 | same | ok |
| ForeverDungeonJournal | 3.0.2 | same | ok |
| ForeverFishing | 0.9.300 | - | ok |
| GearMatic | 6.15.7 | **updated** (was 6.15.6) | ok |
| Chattynator | 246 | same | ok |
| CheapUpgrades | 0.18.20 | same | ok |
| OpenMap | v0.8.17 | same | ok |
| OpenMap_MiniMap | 1.4.1 | same | ok |
| OpenMap_Tweaks | 1.5.5 | same | ok |
| Questie | 12.18.0 | same | ok |
| QuestieDB | 1.1.10 | same | ok |
| ShortestPathForever | 1.54.0 | **updated** (was 1.52.3) | ok |
| Sparkles_Forever | 0.6.2-beta | same | ok |
| Spoken | 3.13.2 | same | ok |
| Spoken_Bosses | 3.13.2 | same | ok |
| Spoken_Places | 3.13.2 | same | ok |
| Syndicator | 294 | same | ok |

Not installed (skipped): BetterBetterBlizzPlates, Pawn, Pawn_Forever.

**Notes:** Nothing to change. GearMatic 6.15.7 re-simmed Hunter and Rogue weights for the December 4 class tuning -
CheapUpgrades / GearMatic carries them into CheapUpgrades' "GearMatic" profiles at the next login (it rewrites a
profile whose weights changed); its off-hand-under-a-two-hander verdict fix needs nothing from us. ShortestPathForever
1.53.0-1.54.0: `/path clear`, faster Follow-roads planning, the journey key's right-click on map pins for road marks
(a right-click: OpenMap's flight master Shift-click wrapper takes left clicks only), a display-bar launcher.
Crafter's Journal 0.76.0 (CurseForge notes; nothing in WhatsNew.lua): route assistant, shopping-by-trip, Make money
batch profit and % minimum, equipped bags no longer counted as items you have, class-only recipes - its Inventory
verdicts, keep and functions Master Options reads are unchanged. BetterBlizzFrames 2.2.5: a new Forever "Extra Bronze
Tints: Player Buffs" (classicFramesBronzeTintBuffs, off by default, under the opt-in extra tints - the bronze-off row
needs nothing new). BetterBlizzPlates 2.2.7: faction/quest indicator options, Forever fixes.

## 2026-12-05 - Master Options 2.27.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 358 | same | ok |
| Baganator | 871 | same | ok |
| BetterBlizzFrames | v2.2.4d | same | ok |
| BetterBlizzPlates | v2.2.6e | same | ok |
| CraftersJournal | 0.75.1 | same | ok |
| DeleteCheapestItem | v1.14.1 | same | ok |
| Details | #Details.20261124.15450.172 | same | ok |
| DialogKey_Numy | v1.2.63 | same | ok |
| ExtendedVendorForever | 1.8 | same | ok |
| ForeverDungeonJournal | 3.0.2 | **updated** (was 3.0.1) | 2 MISSING: function FDJ.SetWaypointArrow(, function FDJ.ClearWaypointArrow( |
| GearMatic | 6.15.6 | **updated** (was 6.15.4) | ok |
| Chattynator | 246 | **updated** (was 245) | ok |
| CheapUpgrades | 0.18.20 | **updated** (was 0.18.19) | ok |
| OpenMap | v0.8.17 | **updated** (was v0.8.16) | ok |
| OpenMap_MiniMap | 1.4.1 | same | ok |
| OpenMap_Tweaks | 1.5.5 | same | ok |
| Questie | 12.18.0 | same | ok |
| QuestieDB | 1.1.10 | same | ok |
| ShortestPathForever | 1.52.3 | **updated** (was 1.52.0) | ok |
| Sparkles_Forever | 0.6.2-beta | **updated** (was 0.6.1-beta) | ok |
| Spoken | 3.13.2 | same | ok |
| Spoken_Bosses | 3.13.2 | same | ok |
| Spoken_Places | 3.13.2 | same | ok |
| Syndicator | 294 | same | ok |

Not installed (skipped): BetterBetterBlizzPlates, Pawn, Pawn_Forever.

**Notes:**

- **ForeverDungeonJournal 3.0.2** (no changelog in its folder; README only): its own waypoint arrow is gone -
  `FDJ.SetWaypointArrow` / `FDJ.ClearWaypointArrow` are no longer defined, but its map marks still call them
  (`if FDJ.SetWaypointArrow then ... end`, Systems\MapMarkers.lua). DungeonJournal_ShowOnMap hooked those, so Show on
  Map no longer put an OpenMap pin down: ours now stand in where they're missing (and post-hook where they exist).
  Touchpoints follow the call sites.
- **GearMatic 6.15.5-6.15.6:** an unlearned recipe kept only while one of your characters can learn it (our Keep
  recipes your characters don't know still keeps one copy for an alt that doesn't know it - not the same rule);
  in a group, gear for another role scores 0 for shared stats; no disenchant marker on gear the game won't let you
  disenchant. Nothing to change.
- **CheapUpgrades 0.18.20** (CurseForge file notes): with dual spec, bag +% and new-gear messages can follow the
  active talent group; armor type from the spec; Gamepad UI dropdown fix; Ret/Enh hit cap with your own profile.
  Our spec following writes the same spec and ticks as before. Nothing to change.
- **OpenMap v0.8.17** (CurseForge file notes; its GitHub CHANGELOG link is gone): "Lock the map window"; classic
  trainer icons again ("Modern trainer icons" brings 0.8.16's back); townsfolk icons side by side stay; dungeon and
  world map no longer swap in combat; BlizzMove drag. Nothing to change.
- **ShortestPathForever 1.52.1-1.52.3:** Stormwind street floors kept; faster login (/way check). Nothing to change.
- **Chattynator 246:** slug option off by default. **Sparkles 0.6.2-beta:** experimental minimap markers and
  skinnable-creature glows switched off; no longer changes your gathering tracking. Nothing of ours.

## 2026-12-04 - Master Options 2.26.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 358 | same | ok |
| Baganator | 871 | same | ok |
| BetterBlizzFrames | v2.2.4d | same | ok |
| BetterBlizzPlates | v2.2.6e | same | ok |
| CraftersJournal | 0.75.1 | same | ok |
| DeleteCheapestItem | v1.14.1 | same | ok |
| Details | #Details.20261124.15450.172 | same | ok |
| DialogKey_Numy | v1.2.63 | same | ok |
| ExtendedVendorForever | 1.8 | same | ok |
| ForeverDungeonJournal | 3.0.1 | same | ok |
| GearMatic | 6.15.4 | same | ok |
| Chattynator | 245 | **updated** (was 244) | ok |
| CheapUpgrades | 0.18.19 | same | ok |
| OpenMap | v0.8.16 | same | ok |
| OpenMap_MiniMap | 1.4.1 | same | ok |
| OpenMap_Tweaks | 1.5.5 | same | ok |
| Questie | 12.18.0 | same | ok |
| QuestieDB | 1.1.10 | same | ok |
| ShortestPathForever | 1.52.0 | **updated** (was 1.51.5) | 1 MISSING: local mode = ns.db.arrowLabel |
| Sparkles_Forever | 0.6.1-beta | same | ok |
| Spoken | 3.13.2 | same | ok |
| Spoken_Bosses | 3.13.2 | same | ok |
| Spoken_Places | 3.13.2 | same | ok |
| Syndicator | 294 | same | ok |

Not installed (skipped): BetterBetterBlizzPlates, Pawn, Pawn_Forever.

**Notes:**

- **ShortestPathForever 1.51.6-1.52.0:** a bearing-only arrow while no route is found (the arrow's label read only
  outside it: `local mode = not bearingOnly and ns.db.arrowLabel or nil`, still every redraw - our Arrow text row's
  write to `arrowLabel` lands as before; touchpoint literal updated); engineering teleporters (Gadgetzan, Everlook;
  its own setting); following OpenXP guides (not installed); the minimap route line to ForeverMinimap's far zoom;
  journeys from Questie's minimap icons with the journey key held (Alt-click when it's Shift); nearby services in
  your faction's towns; less memory with Follow roads; Plan journey from replacement quest trackers. Nothing to
  change.
- **Chattynator 245:** "Hide server name" (not on Forever), an Appearance Collection filter, inactive-tab transparency,
  "Enable slug flag". None of it is ours. Nothing to change.

## 2026-12-03 - Master Options 2.26.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 358 | same | ok |
| Baganator | 871 | same | ok |
| BetterBlizzFrames | v2.2.4d | same | ok |
| BetterBlizzPlates | v2.2.6e | same | ok |
| CraftersJournal | 0.75.1 | same | ok |
| DeleteCheapestItem | v1.14.1 | same | ok |
| Details | #Details.20261124.15450.172 | same | ok |
| DialogKey_Numy | v1.2.63 | same | ok |
| ExtendedVendorForever | 1.8 | same | ok |
| ForeverDungeonJournal | 3.0.1 | same | ok |
| GearMatic | 6.15.4 | **updated** (was 6.15.3) | ok |
| Chattynator | 244 | same | ok |
| CheapUpgrades | 0.18.19 | **updated** (was 0.18.18) | ok |
| OpenMap | v0.8.16 | same | ok |
| OpenMap_MiniMap | 1.4.1 | same | ok |
| OpenMap_Tweaks | 1.5.5 | same | ok |
| Questie | 12.18.0 | same | ok |
| QuestieDB | 1.1.10 | same | ok |
| ShortestPathForever | 1.51.5 | same | ok |
| Sparkles_Forever | 0.6.1-beta | same | ok |
| Spoken | 3.13.2 | same | ok |
| Spoken_Bosses | 3.13.2 | same | ok |
| Spoken_Places | 3.13.2 | same | ok |
| Syndicator | 294 | same | ok |

Not installed (skipped): BetterBetterBlizzPlates, Pawn, Pawn_Forever.

**Notes:**

- **GearMatic 6.15.4:** the vendor grand total is now the money gained over the visit (`GetMoney()` a second after
  MERCHANT_CLOSED minus at MERCHANT_SHOW, repairs and purchases off), and nothing is said when that's zero or less.
  Its "sold items for a grand total of %s." unchanged. One sale total (unreleased) held Extended Vendor's sale line
  for good, so with a net loss no sale line was said at all: it now holds the line and says it as the vendor closes
  when GearMatic won't.
- **CheapUpgrades 0.18.19** (CurseForge file notes; 0.18.17-0.18.18 too, its slug is `cheap-upgrades`): no forbidden
  call when right-clicking a potion or hearthstone with the auction house open (its tabs now lie over the auction
  house instead of changing its view); hit and expertise over the cap no longer counted; school spell damage not at
  0 spell power; the list built in half the time. 0.18.18: the auction house window says which weights it lists by.
  0.18.17: reads an item's "Classes:" line. Its tabs still come through LibAHTab with Auctionator: our More tab
  unchanged. Nothing to change.

## 2026-12-03 - Master Options 2.26.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 358 | same | ok |
| Baganator | 871 | same | ok |
| BetterBlizzFrames | v2.2.4d | **updated** (was v2.2.4c) | ok |
| BetterBlizzPlates | v2.2.6e | **updated** (was v2.2.6d) | ok |
| CraftersJournal | 0.75.1 | **updated** (was 0.74.0) | ok |
| DeleteCheapestItem | v1.14.1 | **updated** (was v1.14.0) | ok |
| Details | #Details.20261124.15450.172 | same | ok |
| DialogKey_Numy | v1.2.63 | same | ok |
| ExtendedVendorForever | 1.8 | same | ok |
| ForeverDungeonJournal | 3.0.1 | same | ok |
| GearMatic | 6.15.3 | **updated** (was 6.15.0) | ok |
| Chattynator | 244 | same | ok |
| CheapUpgrades | 0.18.18 | same | ok |
| OpenMap | v0.8.16 | **updated** (was v0.8.15) | ok |
| OpenMap_MiniMap | 1.4.1 | same | ok |
| OpenMap_Tweaks | 1.5.5 | same | ok |
| Questie | 12.18.0 | **updated** (was 12.17.1) | ok |
| QuestieDB | 1.1.10 | **updated** (was 1.1.9) | ok |
| ShortestPathForever | 1.51.5 | same | ok |
| Sparkles_Forever | 0.6.1-beta | same | ok |
| Spoken | 3.13.2 | same | ok |
| Spoken_Bosses | 3.13.2 | same | ok |
| Spoken_Places | 3.13.2 | same | ok |
| Syndicator | 294 | same | ok |

Not installed (skipped): BetterBetterBlizzPlates, Pawn, Pawn_Forever.

**Notes:** Crafter's Journal 0.75.1 (its GitHub CHANGELOG; 0.75.0 has no notes of its own): a gamepad safe mode for
Auction House purchases and the route assistant out of beta - nothing about its recipe data, never-sell list or vendor
selling, and all 40 names are still there. GearMatic 6.15.3: one "sold items for a grand total" emote per vendor visit
(counting the player's own and other addons' sales, so Crafter's Journal's and Extended Vendor's too) instead of one
line per sell lane; 6.15.1/6.15.2's Drop Map chat lines and guild queue were reverted. DeleteCheapestItem 1.14.1 reads
AuctionMaster's new public price API. OpenMap 0.8.16: follow mode, the game's own map pin as an option, townsfolk icons
making room, terrain view, trainers split by profession, and a new API (HoldWindow, Showing, the OpenMap_Showing event);
nothing renamed. Questie 12.18.0 has no release notes (QuestieDB 1.1.10: Forever class and race requirements).
BetterBlizzFrames 2.2.4d / BetterBlizzPlates 2.2.6e: cast bar and combo point fixes. Nothing to change.

## 2026-12-02 - Master Options 2.26.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 358 | same | ok |
| Baganator | 871 | same | ok |
| BetterBlizzFrames | v2.2.4c | same | ok |
| BetterBlizzPlates | v2.2.6d | same | ok |
| CraftersJournal | 0.74.0 | same | ok |
| DeleteCheapestItem | v1.14.0 | same | ok |
| Details | #Details.20261124.15450.172 | same | ok |
| DialogKey_Numy | v1.2.63 | same | ok |
| ExtendedVendorForever | 1.8 | - | ok |
| ForeverDungeonJournal | 3.0.1 | **updated** (was 3.0.0) | ok |
| GearMatic | 6.15.0 | **updated** (was 6.13.0) | ok |
| Chattynator | 244 | same | ok |
| CheapUpgrades | 0.18.18 | same | ok |
| OpenMap | v0.8.15 | same | ok |
| OpenMap_MiniMap | 1.4.1 | same | ok |
| OpenMap_Tweaks | 1.5.5 | same | ok |
| Questie | 12.17.1 | same | ok |
| QuestieDB | 1.1.9 | same | ok |
| ShortestPathForever | 1.51.5 | same | ok |
| Sparkles_Forever | 0.6.1-beta | same | ok |
| Spoken | 3.13.2 | same | ok |
| Spoken_Bosses | 3.13.2 | same | ok |
| Spoken_Places | 3.13.2 | same | ok |
| Syndicator | 294 | same | ok |

Not installed (skipped): BetterBetterBlizzPlates, Pawn, Pawn_Forever.

**Notes:** GearMatic 6.15.0 (6.14.x was never uploaded) follows Icy Veins first in every verdict
(tooltip, bag arrows, best badge, auto-equip), so the gear Master Options keeps by GearMatic's say follows it with no
change here. It also names Icy's enchant for an unenchanted worn item and marks slots missing an enchant or gem in the
top-left of the character pane (charPaneExtras, on by default); Master Options marks nothing on the character pane, so
nothing overlaps. Its TSM/sell lists tab no longer mentions TradeMatic (not out yet). ForeverDungeonJournal 3.0.1: no
changelog in its folder; a patch on 3.0.0, all 25 names still there. Nothing to change.

## 2026-12-02 - Master Options 2.25.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 358 | same | ok |
| Baganator | 871 | same | ok |
| BetterBlizzFrames | v2.2.4c | **updated** (was v2.2.4b) | ok |
| BetterBlizzPlates | v2.2.6d | **updated** (was v2.2.6c) | ok |
| CraftersJournal | 0.74.0 | same | ok |
| DeleteCheapestItem | v1.14.0 | same | ok |
| Details | #Details.20261124.15450.172 | same | ok |
| DialogKey_Numy | v1.2.63 | **updated** (was v1.2.62) | ok |
| ForeverDungeonJournal | 3.0.0 | **updated** (was 2.1.9) | ok |
| GearMatic | 6.13.0 | **updated** (was 6.12.0) | ok |
| Chattynator | 244 | same | ok |
| CheapUpgrades | 0.18.18 | **updated** (was 0.18.16) | ok |
| OpenMap | v0.8.15 | same | ok |
| OpenMap_MiniMap | 1.4.1 | same | ok |
| OpenMap_Tweaks | 1.5.5 | same | ok |
| Questie | 12.17.1 | **updated** (was 12.16.0) | ok |
| QuestieDB | 1.1.9 | **updated** (was 1.1.7) | ok |
| ShortestPathForever | 1.51.5 | **updated** (was 1.51.4) | ok |
| Sparkles_Forever | 0.6.1-beta | **updated** (was 0.6.0-beta) | ok |
| Spoken | 3.13.2 | same | ok |
| Spoken_Bosses | 3.13.2 | same | ok |
| Spoken_Places | 3.13.2 | same | ok |
| Syndicator | 294 | same | ok |

Not installed (skipped): BetterBetterBlizzPlates, Pawn, Pawn_Forever.

**Notes:** nothing to change; every name Master Options relies on is still there.
- **ForeverDungeonJournal 3.0.0** (no changelog published; CurseForge lists no files): the addon's files moved into
  folders (Core, Systems, Data). `FDJ.UpdateFavouriteIndicator(row, itemID)` is now in Systems\Favourites.lua and is
  still called for every loot row, and the star is still at -8, so DungeonJournal_Upgrades' marks, including 2.25.0's
  missing-recipe scroll, are unaffected. It doesn't mark upgrades or unknown recipes itself: no overlap.
- **GearMatic 6.13.0**: Drop Map routing across the sea, a sound channel setting, route steps said in party chat. Its
  sell markers now keep one copy of anything not learned yet (recipes, books, pets, mounts, toys) and sell the extras,
  and quest items beyond what the quest asks. Our keep lists (Crafter's Journal plans, best food and drink) go through
  its sell guard as before. The sell lists are still in GearMatic (`sellIgnore` and `sellMark` found); the TradeMatic
  move hasn't shipped yet.
- **CheapUpgrades 0.18.17 and 0.18.18**: no changelog found (none in the folder, and its CurseForge page doesn't load).
  All 26 names are found.
- **Questie 12.17.0 and 12.17.1, QuestieDB 1.1.9**: party icon sliders, a quest-starting loot sound, a current-zone
  tracker filter, and loot-bag or cog icons for item and object quest starters; Forever quest data fixes. Questie_Chattynator
  and OpenMap_QuestieTownsfolk are unaffected.
- **Sparkles 0.6.1-beta**: the fishing bobber follows its own switch; "Hide game icons on others" is renamed "Hide
  Blizzard interact icons on NPCs", but its saved key is unchanged; files moved into folders. Master Options doesn't touch
  the bobber.
- **ShortestPathForever 1.51.5**: controller fix for the map button menu. **BetterBlizzFrames 2.2.4c**: Show Second
  Name and Dark Mode tweaks. **BetterBlizzPlates 2.2.6d**: Hide Level split by unit type, fixes. **DialogKey_Numy
  1.2.63**: TOC bump. None of them touch what Master Options sets.

## 2026-12-01 - Master Options 2.23.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 358 | **updated** (was 357) | ok |
| Baganator | 871 | **updated** (was 870) | ok |
| BetterBlizzFrames | v2.2.4b | same | ok |
| BetterBlizzPlates | v2.2.6c | same | ok |
| CraftersJournal | 0.74.0 | **updated** (was 0.73.1) | ok |
| DeleteCheapestItem | v1.14.0 | **updated** (was v1.13.1) | ok |
| Details | #Details.20261124.15450.172 | same | ok |
| DialogKey_Numy | v1.2.62 | same | ok |
| ForeverDungeonJournal | 2.1.9 | same | ok |
| GearMatic | 6.12.0 | **updated** (was 6.11.0) | ok |
| Chattynator | 244 | **updated** (was 243) | ok |
| CheapUpgrades | 0.18.16 | **updated** (was 0.18.15) | ok |
| OpenMap | v0.8.15 | same | ok |
| OpenMap_MiniMap | 1.4.1 | same | ok |
| OpenMap_Tweaks | 1.5.5 | same | ok |
| Questie | 12.16.0 | same | ok |
| QuestieDB | 1.1.7 | same | ok |
| ShortestPathForever | 1.51.4 | same | ok |
| Sparkles_Forever | 0.6.0-beta | same | ok |
| Spoken | 3.13.2 | same | ok |
| Spoken_Bosses | 3.13.2 | same | ok |
| Spoken_Places | 3.13.2 | same | ok |
| Syndicator | 294 | **updated** (was 293) | ok |

Not installed (skipped): BetterBetterBlizzPlates, Pawn, Pawn_Forever.

**Notes:**
- DeleteCheapestItem v1.14.0 adds its own "Hide equipment set items" (`HideEquipmentSetItems`), which **makes part of Master Options' protection redundant**. DeleteCheapestItem_Protect no longer puts equipment set pieces on DeleteCheapestItem's ignore list; DeleteCheapestItem's own option now does it, exact copy by exact copy. A new row, Vendor and bank > "DeleteCheapestItem hides equipment set items" (recommended On, DEFAULTS_VERSION 47), turns that option on. What DeleteCheapestItem doesn't know of stays Master Options' to protect: upgrades, GearMatic's best in slot and loadouts, profession tools, and Crafter's Journal materials.
- GearMatic 6.12.0 brings a drop map (where each enemy or chest that drops an item is, on the world map or GearMatic's own dungeon maps), drop chances in tooltips (the "Where an item drops" row already picks GearMatic's `dropRateTooltip`), and better drop counting. Its never-sell and "always sell" lists move to a TradeMatic tab. Until TradeMatic is released (about a week, GearMatic says) they're greyed out there, but GearMatic still uses the saved `sellIgnore` and `sellMark`. NeverSell and CraftersJournal_VendorSell write those lists, so **check them again when TradeMatic ships**. The lists also redraw the bag marks at once now.
- Crafter's Journal 0.74.0 (its notes are headed 0.73.2): the shopping list asks for nothing for a step until you have its recipe (unless it's a trainer or auction house recipe), and puts extra crafts' materials in the stage that crafts them. Also: bolt and leather steps, the Train row, and reputation on scrolls. CraftersJournal_Auctionator's "To Auctionator" reads that shopping list, so it follows these changes with nothing to do. No API names changed.
- CheapUpgrades 0.18.16: "Gear for a coming level" (a level selector on its Upgrades and Alts tabs, list only), less lag at the auction house with Pawn's stat weights, and `/cu status`. Nothing for Master Options.
- Auctionator 358, Baganator 871, Syndicator 294, Chattynator 244: toc updates for 12.1.7, Auctionator's parts size, and Chattynator closing its config in combat. Nothing for Master Options.

## 2026-11-30 - Master Options 2.23.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 357 | same | ok |
| Baganator | 870 | same | ok |
| BetterBlizzFrames | v2.2.4b | same | ok |
| BetterBlizzPlates | v2.2.6c | same | ok |
| CraftersJournal | 0.73.1 | **updated** (was 0.73.0) | ok |
| DeleteCheapestItem | v1.13.1 | **updated** (was v1.13.0) | ok |
| Details | #Details.20261124.15450.172 | same | ok |
| DialogKey_Numy | v1.2.62 | same | ok |
| ForeverDungeonJournal | 2.1.9 | **updated** (was 2.1.8) | ok |
| GearMatic | 6.11.0 | same | ok |
| Chattynator | 243 | **updated** (was 242) | ok |
| CheapUpgrades | 0.18.15 | **updated** (was 0.18.14) | ok |
| OpenMap | v0.8.15 | **updated** (was v0.8.14) | ok |
| OpenMap_MiniMap | 1.4.1 | same | ok |
| OpenMap_Tweaks | 1.5.5 | same | ok |
| Questie | 12.16.0 | same | ok |
| QuestieDB | 1.1.7 | same | ok |
| ShortestPathForever | 1.51.4 | **updated** (was 1.50.4) | ok |
| Sparkles_Forever | 0.6.0-beta | same | ok |
| Spoken | 3.13.2 | same | ok |
| Spoken_Bosses | 3.13.2 | same | ok |
| Spoken_Places | 3.13.2 | same | ok |
| Syndicator | 293 | same | ok |

Not installed (skipped): BetterBetterBlizzPlates, Pawn, Pawn_Forever.

**Notes:** nothing to change in Master Options, and nothing it does has moved into the originals. Each update below was checked for that.
- ShortestPathForever 1.51.0-1.51.4: Shift-click now journeys to Dungeon Journal's dungeon markers, NeedRoll's markers and OpenMap's entrance and quest icons. Master Options' Shift-click (ShortestPathForever_OpenMapPins) is on OpenMap's own pins: yours, Dungeon Journal's Show on Map pins, shared ones. Shortest Path's check doesn't match those, so the two never both start a journey. Its new "Keep original map icons when routing" draws its journey pins behind other icons. "One trip, one pin" still gives every trip an OpenMap pin and hides Shortest Path's goal marker meanwhile, which the new option doesn't do. Also: travel milestones removed, Mountbound guides, routing fixes.
- Crafter's Journal 0.73.1 (0.73.0's notes read too): Auctionator is optional again, with a new Scan mode (Auctionator or its own). "Crafter's Journal scan buttons" became "Hide the Scan button", which hides only its in-window button; the one CraftersJournal_Auctionator moves onto Auctionator's page stays. In 0.73.1 the clean-up after an auction house scan is spread over frames. OnScanComplete, Inventory and Shopping are unchanged (Cheap Disenchants, the tooltips and the icons read them).
- DeleteCheapestItem v1.13.1: the reagent bag is left out of the free-space count. Nothing for Master Options.
- ForeverDungeonJournal 2.1.9: "Hide Dungeon Map inside the dungeon" moved to Options > Maps, with new switches for boss icons and the "Hide quests" buttons. "Always show dungeon locations" is new, plus quest, loot and map fixes. Master Options' "Map inside dungeons" picks between Dungeon Journal's and OpenMap's map, which is something else. SetWaypointArrow and ClearWaypointArrow (DungeonJournal_ShowOnMap) are still there.
- Chattynator 243: "hide last names" is no longer on by default. Nothing for Master Options.
- CheapUpgrades 0.18.15: the "Best quest reward" chat line now follows "Chat alert for new gear". Nothing for Master Options.
- OpenMap v0.8.15: no "action blocked" when opening the map in combat (pass-through buttons wait for the fight's end again), and "Find a place" sits over the title bar. Nothing for Master Options.

## 2026-11-29 - Master Options 2.22.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 357 | same | ok |
| Baganator | 870 | same | ok |
| BetterBlizzFrames | v2.2.4b | same | ok |
| BetterBlizzPlates | v2.2.6c | same | ok |
| CraftersJournal | 0.73.0 | same | ok |
| DeleteCheapestItem | v1.13.0 | **updated** (was v1.12.0) | ok |
| Details | #Details.20261124.15450.172 | same | ok |
| DialogKey_Numy | v1.2.62 | same | ok |
| ForeverDungeonJournal | 2.1.8 | same | ok |
| GearMatic | 6.11.0 | same | ok |
| Chattynator | 242 | **updated** (was 241) | ok |
| CheapUpgrades | 0.18.14 | same | ok |
| OpenMap | v0.8.14 | same | ok |
| OpenMap_MiniMap | 1.4.1 | same | ok |
| OpenMap_Tweaks | 1.5.5 | same | ok |
| Questie | 12.16.0 | same | ok |
| QuestieDB | 1.1.7 | same | ok |
| ShortestPathForever | 1.50.4 | same | ok |
| Sparkles_Forever | 0.6.0-beta | same | ok |
| Spoken | 3.13.2 | same | ok |
| Spoken_Bosses | 3.13.2 | same | ok |
| Spoken_Places | 3.13.2 | same | ok |
| Syndicator | 293 | same | ok |

Not installed (skipped): BetterBetterBlizzPlates, Pawn, Pawn_Forever.

**Notes:**
- DeleteCheapestItem v1.13.0 adds a Soul Shard limit (keep at most N outside soul bags, with optional automatic deletion), and no longer lists items in soul bags. Its Auction price source (added in 1.12.0) is unchanged: the same `AuctionPriceSource` profile key, `"auto"` and the provider key `"Auctionator"`. Master Options' "DeleteCheapestItem's auction prices" row writes to it, so nothing to change. A change still takes a `/reload`, because DeleteCheapestItem's table is local to it and Master Options can't call its `SetAuctionPriceSource`. The never-sell and keep protections don't touch the shard limit.
- Chattynator 242: fading, tab-flash, last-name and URL fixes, custom tab notification colours, and secret outgoing messages kept out of command history. Nothing Master Options uses changed (its config globals, the dark style and the link handler for Questie links are all still there).

## 2026-11-29 - Master Options 2.22.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 357 | **updated** (was 354) | ok |
| Baganator | 870 | same | ok |
| BetterBlizzFrames | v2.2.4b | **updated** (was v2.2.4) | ok |
| BetterBlizzPlates | v2.2.6c | **updated** (was v2.2.5c) | ok |
| CraftersJournal | 0.73.0 | - | ok |
| DeleteCheapestItem | v1.12.0 | **updated** (was v1.11.0) | ok |
| Details | #Details.20261124.15450.172 | same | ok |
| DialogKey_Numy | v1.2.62 | same | ok |
| ForeverDungeonJournal | 2.1.8 | same | ok |
| GearMatic | 6.11.0 | same | ok |
| Chattynator | 241 | same | ok |
| CheapUpgrades | 0.18.14 | same | ok |
| OpenMap | v0.8.14 | same | ok |
| OpenMap_MiniMap | 1.4.1 | same | ok |
| OpenMap_Tweaks | 1.5.5 | same | ok |
| Questie | 12.16.0 | same | ok |
| QuestieDB | 1.1.7 | same | ok |
| ShortestPathForever | 1.50.4 | **updated** (was 1.50.1) | ok |
| Sparkles_Forever | 0.6.0-beta | same | ok |
| Spoken | 3.13.2 | same | ok |
| Spoken_Bosses | 3.13.2 | same | ok |
| Spoken_Places | 3.13.2 | same | ok |
| Syndicator | 293 | same | ok |

Not installed (skipped): BetterBetterBlizzPlates, Pawn, Pawn_Forever.

**Notes:**
- **Auctionator 357** (its CHANGELOG.md): "More fallbacks for mis-serialized databases". The EventBus scan events
  Cheap Disenchants listens to, LibAHTab and its API v1 are unchanged (5 names ok). Nothing to do.
- **ShortestPathForever 1.50.2 - 1.50.4** (its CHANGELOG.md):
  - It walks routes through cities and caves more accurately.
  - It draws looping tours whole on the world map and shades the covered parts of a route.
  - It sets the minutes a route may add to fly instead of walk.
  - Its tracker keeps the game's font.
  - For addon authors:
    - API minor 14: `NavigateRoute` takes a `loop` option.
    - API minor 15: `PlanRoute(owner, from, to, callback)` plans a route without starting it.
  - Our OpenMapPins and Navigation arrow names are unchanged (26 ok). Nothing to do.
  - Worth knowing for later: PlanRoute could give journey times for, say, the nearest vendor of a Crafter's Journal
    material.
- **DeleteCheapestItem 1.12.0** (its CHANGELOG.md): a choice of auction price source (Automatic or one per provider,
  auxForever too). DCI_CharDB.IgnoredItems, which Protect and NeverSell write, is unchanged (5 ok). Nothing to do.
- **BetterBlizzFrames 2.2.4b** (its CHANGELOG.md): it adds Show Tradeskill Casts and Hide Rep Bar, plus Forever
  PlayerFrame tweaks. The quest indicator, dark mode and minimap keys are unchanged (9 ok). Nothing to do.
- **BetterBlizzPlates 2.2.6 - 2.2.6c** (its CHANGELOG.md):
  - The defaults now match Blizzard's new nameplates.
  - It follows the game's Nameplate Size.
  - New Hide Healthbar and Class Indicator visibility dropdowns replace older settings.
  - It adds its own popup system and Lua error fixes.
  - The keys we use are unchanged (3 ok): questIndicator, avoidCVarPickup and the nameplateToggles_ sets. Nothing
    to do.

## 2026-11-28 - Master Options 2.21.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 354 | same | ok |
| Baganator | 870 | same | ok |
| BetterBlizzFrames | v2.2.4 | same | ok |
| BetterBlizzPlates | v2.2.5c | same | ok |
| DeleteCheapestItem | v1.11.0 | same | ok |
| Details | #Details.20261124.15450.172 | same | ok |
| DialogKey_Numy | v1.2.62 | same | ok |
| ForeverDungeonJournal | 2.1.8 | **updated** (was 2.1.7) | ok |
| GearMatic | 6.11.0 | same | ok |
| Chattynator | 241 | same | ok |
| CheapUpgrades | 0.18.14 | **updated** (was 0.18.13) | ok |
| Mastercraft | 2.1.3 | same | ok |
| OpenMap | v0.8.14 | same | ok |
| OpenMap_MiniMap | 1.4.1 | same | ok |
| OpenMap_Tweaks | 1.5.5 | same | ok |
| Questie | 12.16.0 | same | ok |
| QuestieDB | 1.1.7 | **updated** (was 1.1.6) | ok |
| ShortestPathForever | 1.50.1 | **updated** (was 1.50.0) | ok |
| Sparkles_Forever | 0.6.0-beta | same | ok |
| Spoken | 3.13.2 | same | ok |
| Spoken_Bosses | 3.13.2 | same | ok |
| Spoken_Places | 3.13.2 | same | ok |
| Syndicator | 293 | same | ok |

Not installed (skipped): BetterBetterBlizzPlates, Pawn, Pawn_Forever.

**Notes:**
- **QuestieDB 1.1.7** (its CHANGELOG.md):
  - It publishes pet food data under contract 5 (`config.contractVersion = 5`; minSupportedContract is still 1).
  - That fixes the mismatch with Questie 12.16.0 noted in the entry below. Questie's contract check passes again,
    and the Problems entry "questiedb:contract" goes away.
  - The rest is quest, NPC and translation data. Nothing to do.
- **ShortestPathForever 1.50.1** (its CHANGELOG.md): it fixes two things. The arrival pin and objectives now show
  when a journey starts inside a guide stop's area, and walking surfaces that had been cut off from the map are
  connected again. Our ShortestPathForever_OpenMapPins and Navigation arrow use the same names as before (33 ok).
  Nothing to do.
- **CheapUpgrades 0.18.14** (CurseForge file notes): it needs a game restart, not just /reload, because it adds a
  new file (QuestingData.lua).
  - It adds a "Questing" weights choice for tanks: Protection Paladin, Protection Warrior and Bear. It's a third
    scoring model beside old and puresim, picked in CheapUpgrades' Stat weights.
  - It fixes a Gamepad UI taint (SetPreferredGamepadInteractTarget). With the Gamepad UI on, CheapUpgrades' options
    open its own window.
  - **Nothing to do:**
    - Master Options sets no scoring model.
    - CheapUpgrades_GearMatic creates its profile with `Profiles:Create` and no model argument.
    - FollowSpec uses `CU:SetSpec`, `Scoring.SPECS` and `watchSpecs`, all still there (26 ok).
- **ForeverDungeonJournal 2.1.8** (CurseForge file notes): it adds Dark mode, breadcrumb quests with a crumbs icon,
  and Character Logs Best Timer and Full Stats.
  - It fixes its own errors: "Cannot anchor to a region dependent on it" on quest clicks, and a Character Logs
    tooltip error.
  - Our four DungeonJournal modules use the same 25 names as before. Nothing to do.
  - **Watch:** Dark mode greys the journal. Our "Where an item drops" row and loot marks were drawn for the light
    journal, so check how they look with Dark mode on.

## 2026-11-28 - Master Options 2.21.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 354 | same | ok |
| Baganator | 870 | same | ok |
| BetterBlizzFrames | v2.2.4 | same | ok |
| BetterBlizzPlates | v2.2.5c | same | ok |
| DeleteCheapestItem | v1.11.0 | same | ok |
| Details | #Details.20261124.15450.172 | same | ok |
| DialogKey_Numy | v1.2.62 | same | ok |
| ForeverDungeonJournal | 2.1.7 | same | ok |
| GearMatic | 6.11.0 | same | ok |
| Chattynator | 241 | same | ok |
| CheapUpgrades | 0.18.13 | same | ok |
| Mastercraft | 2.1.3 | same | ok |
| OpenMap | v0.8.14 | same | ok |
| OpenMap_MiniMap | 1.4.1 | same | ok |
| OpenMap_Tweaks | 1.5.5 | same | ok |
| Questie | 12.16.0 | **updated** (was 12.15.0) | ok |
| QuestieDB | 1.1.6 | same | ok |
| ShortestPathForever | 1.50.0 | same | ok |
| Sparkles_Forever | 0.6.0-beta | same | ok |
| Spoken | 3.13.2 | same | ok |
| Spoken_Bosses | 3.13.2 | same | ok |
| Spoken_Places | 3.13.2 | same | ok |
| Syndicator | 293 | same | ok |

Not installed (skipped): BetterBetterBlizzPlates, Pawn, Pawn_Forever.

**Notes:**
- **Questie 12.16.0** (installed after the 2.21.0 release; read from its diff against 12.15.0, since it has no
  release notes):
  - **What changed in Questie:**
    - Pet food moved out of Townsfolk into a new PetFood module.
    - Food, drink and ammo vendors now depend on your level and are redrawn on level-up.
    - Map-icon show/hide moved out of QuestieQuest into a new MapIconVisibility module.
    - The world map button now hides map icons and no longer turns Questie off.
    - New options: Fade Tracker, Float Icons on Minimap Edge, and only show focused quest objective icons.
    - A tracker quest-log button, for Forever only.
    - The QuestieDB contract goes from 4 to 5.
  - **Effect on Master Options: nothing we use changed.** All 23 names are still there:
    - townsfolkConfig and its keys
    - `Townsfolk.professionTrainers`
    - Questie's HBDPins copy
    - ZoneDB
    - the announce and nameplate keys
    - `GetQuestLinkStringById`
    - X-QuestieDB-Contract
  - **Nothing called the removed functions.** No Master Options code called `QuestieQuest` ToggleQuestNotes,
    ShowQuestIcons or HideQuestIcons. None of our code switches `profile.enabled` or `profile.minimap.hide` either.
  - **OpenMap_QuestieTownsfolk only writes townsfolkConfig.** Questie now redraws the other lists when one is turned
    off, which only helps.
  - **Mismatch: Questie needs QuestieDB contract 5, and QuestieDB 1.1.6 gives 4.**
    - QuestieDB's `contractVersion` is 4 and its `minSupportedContract` is 1.
    - So Questie's own check (`VersionCheckDB`, through `LibQuestieDB.RequireContract(5)`) fails, and Questie may
      show no quests until QuestieDB is updated.
    - Master Options' /mo > Problems already catches this ("questiedb:contract"): "Update Questie and QuestieDB
      together."
    - Nothing to change in Master Options. QuestieDB needs an update to one that gives contract 5.
  - **QuestieTrace** is a separate optional addon listed in Questie's OptionalDeps. It isn't loaded, and its Problems
    entry is ignored. Nothing to do.

## 2026-11-28 - Master Options 2.21.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Auctionator | 354 | same | ok |
| Baganator | 870 | same | ok |
| BetterBlizzFrames | v2.2.4 | same | ok |
| BetterBlizzPlates | v2.2.5c | same | ok |
| DeleteCheapestItem | v1.11.0 | same | ok |
| Details | #Details.20261124.15450.172 | same | ok |
| DialogKey_Numy | v1.2.62 | same | ok |
| ForeverDungeonJournal | 2.1.7 | same | ok |
| GearMatic | 6.11.0 | same | ok |
| Chattynator | 241 | same | ok |
| CheapUpgrades | 0.18.13 | same | ok |
| Mastercraft | 2.1.3 | same | ok |
| OpenMap | v0.8.14 | same | ok |
| OpenMap_MiniMap | 1.4.1 | same | ok |
| OpenMap_Tweaks | 1.5.5 | same | ok |
| Questie | 12.15.0 | **updated** (was ?) | ok |
| QuestieDB | 1.1.6 | same | ok |
| ShortestPathForever | 1.50.0 | same | ok |
| Sparkles_Forever | 0.6.0-beta | same | ok |
| Spoken | 3.13.2 | same | ok |
| Spoken_Bosses | 3.13.2 | same | ok |
| Spoken_Places | 3.13.2 | same | ok |
| Syndicator | 293 | same | ok |

Not installed (skipped): BetterBetterBlizzPlates, Pawn, Pawn_Forever.

**Notes:**
- **Questie 12.15.0**: the check could read its version this time (the last check logged "?"), so "updated" may only
  mean that the check can now read the version. All 23 names we use are still there. Nothing to do.
- No other addon changed since 2.19.0. Everything we rely on is still there.
- New in 2.21.0, worth watching on updates:
  - **AuctionHouse_TabOverflow** hides and re-anchors the tabs of the game and of LibAHTab, which Auctionator,
    CheapUpgrades and Cheap Disenchants use. It relies on two things:
    - LibAHTab chains its tabs from `AuctionHouseFrame.Tabs[#Tabs]`.
    - The tab template `AuctionHouseFrameDisplayModeTabTemplate` adds each tab made with it to its parent's `Tabs`.
      This is why More lives in a frame of its own.
  - **Cheap Disenchants** also listens for two Auctionator EventBus events: `full_incremental_scan_complete` (its
    quick scan) and `replicate_scan_complete` (its full scan).

## 2026-11-28 - Master Options 2.19.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Mastercraft | 2.1.3 | same | ok |
| OpenMap_Tweaks | 1.5.5 | same | ok |
| CheapUpgrades | 0.18.13 | same | ok |
| Baganator | 870 | same | ok |
| Syndicator | 293 | same | ok |
| GearMatic | 6.11.0 | same | ok |
| OpenMap | v0.8.14 | same | ok |
| OpenMap_MiniMap | 1.4.1 | **updated** (was 1.4.0) | ok |
| ForeverDungeonJournal | 2.1.7 | same | ok |
| Questie | ? | same | ok |
| DialogKey_Numy | v1.2.62 | same | ok |
| Chattynator | 241 | same | ok |
| Auctionator | 354 | same | ok |
| BetterBlizzPlates | v2.2.5c | same | ok |
| BetterBlizzFrames | v2.2.4 | same | ok |
| Details | #Details.20261124.15450.172 | same | ok |
| DeleteCheapestItem | v1.11.0 | **updated** (was v1.10.0) | ok |
| Sparkles_Forever | 0.6.0-beta | same | ok |
| ShortestPathForever | 1.50.0 | **updated** (was 1.49.3) | ok |
| QuestieDB | 1.1.6 | same | ok |
| Spoken_Bosses | 3.13.2 | same | ok |
| Spoken | 3.13.2 | same | ok |
| Spoken_Places | 3.13.2 | same | ok |

Not installed (skipped): Pawn, Pawn_Forever, BetterBetterBlizzPlates.

**Notes:**
- **ShortestPathForever 1.49.4 / 1.50.0** (its CHANGELOG.md): 1.49.4 - turning off *Show direction arrow* hides its
  arrow *and the game's waypoint marker* (TomTom's arrow stays). That broke Master Options' "Navigation arrow: Game's
  marker only": nothing was left on screen to follow. Fixed: the choice is now **Destination pin only** - its arrow
  off and its "Show a pin over the destination" (destinationPin, set through its registered Settings entry) on; back
  to its arrow turns the pin off again if Master Options turned it on. The old choice name still works (shared
  choices moved over), and a Problems row catches an arrow left off with no pin and no TomTom ("Turn on the pin").
  1.50.0 - a compass that can stay on screen without a journey, and a TomTom waypoint you remove stays removed: nothing
  Master Options touches.
- **OpenMap_MiniMap 1.4.1** (no changelog in its folder; CurseForge file page,
  https://www.curseforge.com/wow/addons/openmap-minimap-the-openmap-companion/files/9863635): straight or curved zone
  bar on the round map, zone name size, zoom buttons and tracking / calendar / clock can be hidden or shown on
  mouse-over only, painted map in cities can be off, an edge waypoint arrow toggle, stepped dungeon zoom, fixes
  (black outline after flights, Rotate Minimap reset at login, the "not tested" message for OpenMap 0.8.14). Checked
  against Master Options: the border follows the zone bar's real edges (a straight bar or a bigger name is measured,
  not assumed); hidden buttons aren't counted when the coordinates move clear of buttons (only shown ones are);
  ShortestPathForever_OpenMapMiniMap stands aside from 1.4.0 on. Nothing to change.
- **DeleteCheapestItem 1.11.0** (its CHANGELOG.md): reagent bag markers in its loot window, icons inset on Forever.
  Master Options only keeps its IgnoredItems list (DeleteCheapestItem_Protect): nothing to change.

## 2026-11-27 - Master Options 2.16.0

| Addon | Version | Since the last check | Names |
|---|---|---|---|
| Mastercraft | 2.1.3 | same | ok |
| OpenMap_Tweaks | 1.5.5 | same | ok |
| CheapUpgrades | 0.18.13 | **updated** (was 0.18.12) | ok |
| Baganator | 870 | same | ok |
| Syndicator | 293 | same | ok |
| GearMatic | 6.11.0 | same | ok |
| OpenMap | v0.8.14 | **updated** (was v0.8.13) | ok |
| OpenMap_MiniMap | 1.4.0 | same | ok |
| ForeverDungeonJournal | 2.1.7 | same | ok |
| Questie | ? | same | ok |
| DialogKey_Numy | v1.2.62 | same | ok |
| Chattynator | 241 | same | ok |
| Auctionator | 354 | same | ok |
| BetterBlizzPlates | v2.2.5c | same | ok |
| BetterBlizzFrames | v2.2.4 | same | ok |
| Details | #Details.20261124.15450.172 | same | ok |
| DeleteCheapestItem | v1.10.0 | same | ok |
| Sparkles_Forever | 0.6.0-beta | same | ok |
| ShortestPathForever | 1.49.3 | **updated** (was 1.49.1) | ok |
| QuestieDB | 1.1.6 | same | ok |
| Spoken_Bosses | 3.13.2 | **updated** (was 3.13.1) | ok |
| Spoken | 3.13.2 | **updated** (was 3.13.1) | ok |
| Spoken_Places | 3.13.2 | **updated** (was 3.13.1) | ok |

Not installed (skipped): Pawn, Pawn_Forever, BetterBetterBlizzPlates.

**Notes:**

- **ShortestPathForever 1.49.2-1.49.3:** a dot midway on short dotted walks; Follow TomTom's arrow picks your waypoint
  back up. Nothing we use changed.
- **OpenMap v0.8.14:** battleground maps zoom; a "Find a place" search box on the map's title bar; "Waypoint distance in
  meters" and "TomTom waypoint too" options (Master Options sets neither); API 5 (RegisterMenuToggle right-click,
  RefreshMenuToggles - not used by us). Clicking a quest icon no longer tracks it; Ctrl-click waypoints and following a
  pin wait for a fight to end. Townsfolk icons now under Questie's. Dungeon Journal's dungeon maps no longer drawn
  over inside dungeons - fits our Map inside dungeons. Nothing to change.
- **CheapUpgrades 0.18.13:** a green "Top pick" in its Upgrades and Alts tabs, a bigger /cu status, auction house scan lag
  fixed. Its bag badges (ours in Baganator) unchanged.
- **Spoken 3.13.2** (Spoken, Spoken_Places by rustykey; Spoken_Bosses by Nucabe): a voice-feedback invitation at login
  (its own setting), less stutter, narrator API additions (Supports, RegisterNarrator, GetSpeaker, a Pause control).
  Spoken_Places' SelectMap / SelectSubzone and Spoken_Bosses' MapLore, which our story module uses, unchanged.
- Changelogs read online: OpenMap's GitHub CHANGELOG, the CurseForge file pages of CheapUpgrades, Spoken and
  OpenMap_MiniMap. README's credits corrected (Spoken is rustykey's, not Nucabe's: Nucabe made Spoken Bosses).

## 2026-11-27 - Master Options 2.15.0 (before this log was kept)

From the update check then, written down afterwards:

- **ShortestPathForever 1.49.1** dropped `goalEdge` (the minimap goal at the rim): its EDGE_ALPHA fade tells it now -
  Master Options 2.15.1. Its 1.49.0 calmer tour line (`tourLine`) used by farming tours from 2.15.2.
- **OpenMap_MiniMap 1.4.0** (from 1.3.1): new borders (WOW Default - round -, Bronze, Sky Blue), "Show the zone bar",
  "Arrange addon buttons", a curved zone bar on the round minimap. It now keeps Shortest Path's minimap destination
  from fading itself - what our ShortestPathForever_OpenMapMiniMap module does (both together are harmless; the
  module can retire once nobody runs an older OpenMap_MiniMap). Its button slots stay private: the coordinates plate
  moves clear of buttons instead (2.16.0).
- **OpenMap_Tweaks 1.5.5, CheapUpgrades 0.18.12, Spoken 3.13.1:** every name still there.

