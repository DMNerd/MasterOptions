# Master Options

**A meta settings manager and compatibility layer for WoW Forever addons** (Interface 16001).

The goal: make interesting and useful addons cooperate, for a vanilla-plus experience. The game keeps its classic
feel, and the addons on top of it work as one.

As a settings manager, `/mo` is one window for the settings that overlap between installed addons: vendor
automation, gathering pins, stat weights, bag icons, UI style and so on. As a compatibility layer, its modules make
those addons work together. They live in
`addons/MasterOptions/Modules/` (until 2.0 they were separate `MasterOptions_<Addon>_<Addon>` addons): each runs only
when the addons it works with are loaded, and can be turned off under /mo > Modules. They only read other addons'
public data and settings (Crafter's Journal, which has no API for other addons, is read from its addon table, every
call guarded); the third-party addons themselves are never edited.

## Layout

| Path | What |
|---|---|
| `addons/MasterOptions/` | The addon as it goes into `Interface\AddOns` |
| `addons/MasterOptions/*.lua` | In the `.toc`'s order: `ErrorLog.lua`, `Modules.lua` (the module loader and its `/mo` command registry), `Shared.lua` (`MasterOptions_Shared`: what the modules share - OpenMap pins, GearMatic / Baganator access; no Pawn), then the core files sharing one addon table (`local _, MO = ...`): `MasterOptions.lua` (access to each addon), `Pawn.lua` (every Pawn thing: the upgrade judge, Pawn's weights in GearMatic, spec following, gear to keep - `MasterOptions_Pawn` for the modules), `AddonSettings.lua` (Annoying mode, bag icons, profiles, UI style), `Options.lua` (the rows; the module list), `Problems.lua` (the health check: one named check each), `Settings.lua` (the recommended setup, the same choices on every character, what's available), `Window.lua` (/mo), `Startup.lua` (the game's Options page, login, `/mo`) |
| `addons/MasterOptions/Modules/` | One file per module, in a folder by theme: `CraftersJournal/`, `AuctionHouse/`, `Gear/`, `Vendor/` (selling, repair, the never-sell list), `DungeonJournal/`, `Maps/`, `Chat/`, `Style/` (the look of the game and other addons: window colours, minimap borders and buttons, Forever Fishing's bar - /mo > Modules: style). A new module goes in the folder its feature belongs to and into the `.toc` (a test checks every file is listed). Each file: `MasterOptions_Module(name, { needed addons }, function(ADDON) ... end)`, run by `Modules.lua`. A module's `/mo` command: `MasterOptions_Shared.Command(word, fn, usage)`. Every addon a module needs must be in the `.toc`'s OptionalDeps (a test checks), or it loads after Master Options and the module never starts |
| `tests/` | Sandbox tests: Lua run through lupa with stubbed WoW APIs |
| `tests/fixtures/` | Copies of real SavedVariables and the installed-addon list, used by the tests |
| `scripts/` | test / deploy / pack / pull; `migrate.ps1` (once, WoW closed: the 1.x patches' saved data into MasterOptions) |
| `INSTALL.txt` | Install notes shipped in the pack |

## Workflow

```powershell
.\scripts\test.ps1      # all sandbox tests (first run creates .venv with lupa)
.\scripts\deploy.ps1    # copy addons\* into the game's AddOns folder, then /reload in game
.\scripts\pack.ps1      # dist\MasterOptionsPack.zip
.\scripts\pull.ps1      # copy changes made directly in AddOns back into the repo
.\scripts\lint.ps1      # luacheck (.luacheckrc); first run downloads luacheck 1.2.0 into .tools\ (checksum pinned)
.\scripts\dedup.ps1     # copy-paste check (jscpd, .jscpd.json): fails on a clone not in .jscpd-baseline.json; -Update rewrites it
.\scripts\check-addons.ps1  # after updating other addons: every name we use still there? missing dependencies, old patches?
```

Edit in `addons/`, run the tests, deploy, then check in game.

After other addons update, follow [UPDATING.md](UPDATING.md).

**macOS:** the same scripts run under PowerShell 7. One-time setup: `brew install powershell python luacheck`.
Then run them as `pwsh scripts/test.ps1` and so on. On a Mac, the default AddOns folder is
`/Applications/World of Warcraft/_forever_/Interface/AddOns` (pass `-AddOns` to use another one), and `lint.ps1`
uses the `luacheck` on your PATH.

## Thanks

Master Options only makes these addons work together: everything it connects is their authors' work. Thank you to:

| Addon | By |
|---|---|
| GearMatic | the GearMatic team |
| Questie and QuestieDB | Aero, Logon, Muehe, TheCrux (BreakBB), Drejjmit, Dyaxler, Cheeq, TechnoHunter, Yttrium and everyone else |
| Baganator, Syndicator, Chattynator | plusmouse |
| Auctionator | plusmouse, Borjamacare |
| CheapUpgrades | KanIkkeKodeUI |
| Crafter's Journal | Bruno |
| Pawn | Vger |
| Pawn Forever | turlockmike |
| OpenMap, OpenMap MiniMap | the OpenMap contributors |
| OpenMap Tweaks | Austin |
| Dungeon Journal (ForeverDungeonJournal) | Exehn |
| Spoken, Spoken Places | rustykey |
| Spoken Bosses | Nucabe |
| Shortest Path Forever | cjber |
| DeleteCheapestItem Reloaded | Sander Vispoel (sandervspl) |
| DialogKey - Numy Edition | Numy (earlier versions: Foxthorn, N01ch, FuriousProgrammer) |
| Sparkles [Forever] | Crogin / CGN |
| BetterBlizzFrames, BetterBlizzPlates | Bodify |
| Details! Damage Meter | Terciob |

And to the libraries Master Options ships with: LibStub (Kaelten, Cladhaire, ckknight, Mikk, Ammo, Nevcairiel,
joshborke), CallbackHandler and AceSerializer (the Ace3 team), LibDataBroker (tekkub), LibDBIcon (funkehdude), LibAHTab
(plusmouse) and LibDeflate (Haoqian He) - each under its own license, listed with its source in `Libs/LICENSES.txt` -
and to the WoWSims Forever and Wowhead Forever data GearMatic and CheapUpgrades are built on.

And to the authors of the library book guides, who found out where the 39 books are and how to get them:

| Guide | By |
|---|---|
| [Collecting Library Books](https://www.wowhead.com/forever/guide/library-book-locations-and-rewards) | Serenal, Wowhead |
| [All Library Books Locations and Rewards](https://www.method.gg/wow-forever/wow-forever-all-library-books-locations-and-rewards) | Method |
| [Library Books Guide](https://www.warcrafttavern.com/forever/guides/library-books/) | Warcraft Tavern |
| [Library books](https://foreverchanges.pro/library-books) | Vektor, ForeverChanges |
| [Library Books Map & Tracker](https://foreverspec.com/secrets/hidden-library-books/) | Geery, ForeverSpec |
| [Library Books](https://warcraftmaps.com/guides/library-books) | Miisuto, WarcraftMaps |
| [WoW Forever Library Books](https://space4games.com/en/games-en/wow-forever-library-books/) | Kevin Link, SPACE4GAMES |

## Releases

GitHub Actions (`.github/workflows/release.yml`) runs the tests on every push to `main` and on pull requests.
To publish a release, move what's under `## [Unreleased]` in [CHANGELOG.md](CHANGELOG.md) into a new
`## [X.Y.Z] - date` section (and add its compare link at the bottom), bump `## Version:` in `MasterOptions.toc`,
commit, then tag that commit with the same version:

```powershell
git tag v2.0.1
git push origin main v2.0.1
```

The workflow checks that the tag matches the `.toc` version, builds the pack, and attaches
`MasterOptions-<version>.zip` to a new GitHub Release. Its notes are that version's section of CHANGELOG.md; a tag
without one fails the release, so nothing goes out without notes. The zip carries CHANGELOG.md too.

The same tag also publishes to **CurseForge** (project 1834365): the workflow builds a CurseForge zip with only the
`MasterOptions` folder (`scripts/pack.ps1 -CurseForge`) and uploads it through CurseForge's upload API, with the same
changelog section as its notes, for the WoW Forever game version that matches `## Interface:` (16001 -> 1.60.1).
This needs the repository secret `CF_API_TOKEN` (a CurseForge API token); CurseForge's own packager is left off on
purpose (no `.pkgmeta`).

**Test data:** `tests/fixtures/` holds anonymised settings tables (characters renamed Testchar Alpha / Testchar Beta, realm
"Test Realm", logs and other players' names removed).

## Modules

| Module | Needs | Does |
|---|---|---|
| GearMatic / Baganator | GearMatic, Baganator | Junk coin from GearMatic's sell rules; loadouts as equipment sets |
| GearMatic / Forever | GearMatic | Separate GearMatic data per character (Forever has no realm name) |
| CheapUpgrades / Baganator | CheapUpgrades, Baganator | "+23%" badges on bag slots |
| CheapUpgrades / GearMatic | CheapUpgrades, GearMatic | CheapUpgrades values items with GearMatic's stat weights: a "GearMatic" weights profile per spec (ratings converted to CheapUpgrades' per-1% units), kept up to date and used unless you picked a profile of your own. It watches the spec GearMatic says you play and your off-spec (Upgrades > Your off-spec: your other talent set's, or one you pick) |
| DungeonJournal / Upgrades | ForeverDungeonJournal | Dungeon Journal's loot marked: an upgrade arrow and its size (Pawn with Pawn Forever, else GearMatic + CheapUpgrades' size), your off-spec's upgrades in blue, GearMatic's best-in-slot skull, and a scroll on recipes you (or an alt) don't know yet (Crafter's Journal) |
| GearMatic / Loot rolls | GearMatic | A line under each Need / Greed roll's item: upgrade +N% for you, for another spec of yours, for an alt, not an upgrade and its vendor price; opt-in Greed on gear none of your characters wants |
| GearMatic / Fishing quiet | GearMatic (Forever Fishing says what is fishing gear) | No GearMatic alerts when your fishing gear goes on and what you wore before goes back |
| LevelUpGear | — (GearMatic or Pawn judges) | A chat line at a level up: the gear in your bags that needed this level and is an upgrade for you or your off-spec, and how big |
| LFGForever / Upgrades | LFGForever, ForeverDungeonJournal | Each group in LFG Forever's list says how many upgrades for you its dungeon drops (Dungeon Journal's count), and how many for your off-spec |
| DialogKey / Pawn | DialogKey | Pre-selects the best quest reward (Pawn / GearMatic) |
| DeleteCheapestItem / Protect | DeleteCheapestItem | Never offers upgrades, sets, tools or needed materials |
| OpenMapMiniMap / Border | OpenMap_MiniMap | Square minimap framed with the action bar buttons' border (rounded corners), and a coordinates plate on its edge that moves clear of minimap buttons |
| MinimapButtons | — | Every addon's minimap button in the same ring, its icon centred and cut round (Style > Minimap button style) |
| GameWindows | — | The bronze off the metal border of the game's own windows, and of addons that use the game's frame (Style > Game windows: Classic grey) |
| ForeverFishing_Icons | ForeverFishing | Forever Fishing's bar in the game's own look: the game's icons on it and its tools, the dialog background, a slot for its icon and a red game button for its key |
| GearSlots | — | Item level on the gear slots of your character window and an inspected player's, and a durability bar on yours once an item is worn (Upgrade markers > Gear slots show) |
| AddonWindows | — | Dungeon Journal, Crafter's Journal, the flight map, Forever Fishing (and its fishing bar), Sparkles and GearMatic's bag frame in classic grey: each gold, bronze and brown they paint as the grey of the same brightness (Style > Addon windows) |
| ShortestPathForever / OpenMapPins | ShortestPathForever, OpenMap | One trip, one pin: every journey has an OpenMap pin at its destination, cleared however the trip ends; Shortest Path's own goal marker hidden meanwhile; Shift-click on an OpenMap pin journeys there (chat box open: shares it) |
| DungeonJournal / SpokenBosses | ForeverDungeonJournal, Spoken_Bosses | Spoken_Bosses' dungeon and boss stories beside Dungeon Journal's map on the world map; `/mo story` tells what the last try did |
| DungeonJournal / OpenMap | ForeverDungeonJournal, OpenMap | Map inside dungeons (OpenMap's own switch); Dungeon entrance click: Dungeon Journal's map, its page, or OpenMap's map (written to OpenMap's option too), closed again when the world map moves on |
| DungeonJournal / QuestRoute | ForeverDungeonJournal, ShortestPathForever | Pick up all beside Dungeon Journal's Track button (or `/mo djquests`): one Shortest Path journey through the quest givers of every dungeon you track, in the shortest order; a quest's earlier steps first; a giver off the journey once you have its quests |
| DungeonJournal / ShowOnMap | ForeverDungeonJournal, OpenMap | Dungeon Journal's Show on Map puts an OpenMap pin there, gone when Dungeon Journal clears its mark |
| AuctionHouse / TabOverflow | — | The auction house's tab row kept to the window's width: the tabs that don't fit go into a More tab that lists them |
| Chat / AddonWhispers | — | Hides "No player named ..." when an addon's hidden whisper went to someone who just logged off; `/mo whispers` lists which addon whispered whom |
| ShortestPathForever / OpenMapMiniMap | ShortestPathForever, OpenMap_MiniMap | Shortest Path's journey goal stays visible on OpenMap's painted minimap, and its route line fills the whole minimap when zoomed far out |
| ShortestPathForever / OpenMapFlightmap | ShortestPathForever, STBU_OpenMapFlightmap | At a flight master, OpenMap Flightmap shows the flight your journey wants next: destination lit and named, route drawn, both ends in view |
| ShortestPathForever / NpcMark | ShortestPathForever (Questie finds more NPCs) | Shortest Path's arrows at the NPC your journey goes to, seen with friendly nameplates off: they're turned on near that NPC and off again when the journey ends; Questie's waypoints to an NPC are marked too |
| ShortestPathForever / Questie | ShortestPathForever, Questie | Shift-click on a Questie icon starts a journey there, as on the map around it, instead of asking to hide the quest (that's Alt-Shift-click now) |
| TrainerSpells | — (GearMatic or CheapUpgrades says your spec) | Stars on the spells in the class trainer's window: gold for your spec's own and the ones your talents use, silver for what the whole class wants, blue for only your off-spec; for every class; from Method's and Warcraft Tavern's WoW Forever guides |
| ForeverFishing / Training | ForeverFishing (ShortestPathForever for the journey) | A chat line when the next Fishing rank can be learned and at your cap: trainer, Expert book or Nat Pagle's quest, with a link to a journey there |
| Questie / Chattynator | Questie, Chattynator | Shift-clicking a Questie quest link in Chattynator's chat puts Questie's fresh link in the chat box, keeping what you typed |
| OpenMap / QuestieTownsfolk | OpenMap, Questie | One townsfolk menu: the kinds Questie's menu has too are taken out of OpenMap's Townsfolk menu, so none shows twice (back with Town NPC icons on OpenMap + game's tracking) |
| OpenMap / LibraryBooks | OpenMap | The 39 library books you still miss as icons on OpenMap's map (where, how to get it, what it looks like, who takes it); click: Shortest Path's journey there. `/mo books route`: the shortest way through them by Shortest Path's travel times, as one journey ending at your librarian; Shift-click a book on it, or `/mo books skip`, to have it later. A book you carry: a question mark on its slot in Baganator's bags, who takes it in its tooltip. Coming into a zone with books you miss: a chat line with a link to a journey through them |
| OpenMap / ExploreRoute | OpenMap, ShortestPathForever | `/mo explore` (or Explore this zone in OpenMap's menu): the shortest way through the places the zone's Explore achievement still wants, by Shortest Path's travel times, as one journey; a place is off it as soon as it's explored |
| LegacyForever / Route | LegacyForever, ShortestPathForever | `/mo legacy` (or Legacy route through this zone in OpenMap's menu): the shortest way through the zone's unfinished Legacy objectives that have a place, as one Shortest Path journey; Legacy Forever hands out five at a time, so one done comes off the journey and the next ones join it; objectives with no place (a level, a skill) only counted |
| FarmLog / Spots | FarmLog (ShortestPathForever for the way back) | `/mo farm`: FarmLog's zones, most gold an hour first, with [Go] back to where you farmed there - while a FarmLog session runs, where you are is noted every 20 seconds and kept for its zone when you stop it (FarmLog keeps only the zone's name) |
| CraftersJournal / Keep | CraftersJournal | What the routes and the Earn money batch you started in Crafter's Journal and your shopping lists there need: kept from GearMatic's selling (SellGuard) and DeleteCheapestItem (Protect), and a cog in Dungeon Journal's loot |
| CraftersJournal / BankMats | CraftersJournal | Take mats at the bank (beside Baganator's Deposit Reagents, else under the bank window): what your Crafter's Journal plans still need and you don't carry, out of the bank; a stack split when only part of it goes. With Syndicator, Crafter's Journal counts your bank: its routes have you take from it before buying, and its Shopping list notes what your other characters have (Vendor and bank > Crafter's Journal counts your bank) |
| CraftersJournal / Baganator | Baganator, CraftersJournal | What Crafter's Journal's Inventory tab says to do with each item you carry, as an icon on Baganator's bag slots: kept for a route, disenchant, auction house, vendor (Bags > Crafter's Journal advice in bags); GearMatic's best-gold badges off - one verdict per slot |
| CraftersJournal / Tooltip | CraftersJournal | Item tooltips: how many your Crafter's Journal plans need, what to do with what you carry (auction house and for how much, vendor, disenchant, kept) and what it disenchants into |
| CraftersJournal / VendorSell | CraftersJournal, GearMatic | Opt-in (Vendor and bank > Also sell what Crafter's Journal says to vendor): GearMatic's junk selling also sells what Crafter's Journal's Inventory sends to a vendor whole - never what it keeps some of, auctions or hasn't priced, nor anything protected; `/mo cjvendor` explains |
| CraftersJournal / Auctionator | CraftersJournal, Auctionator | A To Auctionator button on Auctionator's page (Crafter's Journal's Scan and Shopping list buttons moved there too, from over the window) and `/mo cjlist`: what's still to buy on the auction house in Crafter's Journal's shopping list (how many, its max price) as Auctionator's shopping list "Crafter's Journal", searched in its Shopping tab |
| CraftersJournal / CheapDisenchants | CraftersJournal | A Cheap Disenchants tab in the auction house: green (and blue) gear that disenchants into more than its buyout, by Crafter's Journal's disenchant value (its scan's prices; Auctionator's for a material it hasn't priced), the biggest profit first - or, as the Cheapest list, everything that can be disenchanted, the cheapest first; a click opens it in Buy. With Auctionator its quick and full scans are used, and Crafter's Journal's scans too |
| GearMatic / RepairGuard | GearMatic | GearMatic's automatic repair held back while an upgrade in your bags (Pawn's or GearMatic's) would replace a damaged piece you wear - chat names it; equip it at the vendor and the repair runs; never held back once something you wear is below 30% durability (Vendor and bank > Repair waits for upgrades in your bags) |
| GearMatic / SellGuard | GearMatic | GearMatic's gear and low-value selling keeps the never-sell list, what Crafter's Journal's plans need, and gear Pawn calls an upgrade or your best for a spec, or that GearMatic rates your best or 2nd best for any spec (GearMatic's own sell guard) |
| GearMatic / SpecKeep | GearMatic | Gear that is your best or 2nd best in GearMatic for any of your specs (off-spec pieces too) is kept from selling and from DeleteCheapestItem. GearMatic alone only looks at the spec you play now; with this, Pawn isn't needed for it |
| NeverSell | any of GearMatic, CraftersJournal, DeleteCheapestItem | One never-sell list, the same in GearMatic (never auto-sold), Crafter's Journal (never offered for selling) and DeleteCheapestItem (never offered for deletion): change it in any of them - chat says the others followed - or with `/mo never <item>` / `/mo never remove <item>`. `/mo never` lists it, /mo > Never sell shows it (add by shift-click, drag or item ID; Remove per item), and a lock marks its items in Baganator's bags. Protect's automatic entries aren't part of it |
| KeepFood | (none) | Your best food kept from selling and deleting (Vendor and bank > Keep your best food: how many, 20 by default). The best food you can eat first until that many are covered; a worse food you carry more of than of every better one is kept too. On a mana user, the best drink the same way (Keep your best drink). Health potions, and mana potions on a mana user, too (Keep your best potions, 10 by default). Also the best buff food for your spec, bandages and cures, and what's made for your class, like Thistle Tea (20 of each by default). GearMatic doesn't sell it, Crafter's Journal's vendor selling doesn't take it, DeleteCheapestItem doesn't offer it |
| RunningLow | (none; counts with KeepFood) | In a city or at the auction house, a chat line when something you normally carry is nearly used up: "Thistle Tea: 3 left (you keep 20, 40 in your bank)" (Vendor and bank > Tell me when I'm running low). With Cheap Consumables, [Restock list] makes what's missing Auctionator's shopping list |
| BestMacros | (none; the best of each from KeepFood) | This character's macros MO Potion, MO Mana, MO Food, MO Drink, MO Bandage (on yourself) and, for a rogue, MO Lockbox (Pick Lock on the first locked box in your bags your Lockpicking opens), written again after every bag change with your best; with none left a macro keeps the last one (its count shows 0). Made once there's something to put in it; `/mo macros` makes deleted ones again and says what each uses |
| KeepCooking | CraftersJournal | The raw fish, meat and other materials the Cooking recipes you know still give skill-ups from (orange or yellow) kept from selling and deleting (Vendor and bank > Keep what your Cooking still levels from): enough for a craft per point up to green, at most 20. Raw fish count as food in the game, so they aren't crafting materials to the sell rules |
| KeepRecipes | CraftersJournal | One copy of a recipe you or one of your other characters doesn't know yet kept from selling and deleting (Vendor and bank > Keep recipes your characters don't know); a copy in the bank is the one kept |
| ExtendedVendor / SellGuard | ExtendedVendorForever | Extended Vendor Forever's sell buttons and auto-sell keep what Master Options protects (never-sell list, Crafter's Journal plans, best food and drink, recipes your characters miss, gear Pawn or GearMatic keeps); its blacklist is one of the synced never-sell lists |

## Commands

`/mo` opens the window; `/mo help` lists every command there is now. Each module brings its own, so a module that's
off takes its command with it.

| Command | What |
|---|---|
| `/mo never [remove] <item>` | The never-sell list (no item: list it) |
| `/mo story` | Why a dungeon's story did or didn't show beside the world map |
| `/mo whispers` | Which addon whispered whom (the hidden "No player named" lines) |
| `/mo books [route \| route all \| skip \| stop \| show \| hide]` | Library books: what's left, and the shortest way through them |
| `/mo restock` | What you're short of, up to how many you keep, as Auctionator's shopping list "Consumables"; chat says what to take from your bank, buy from a vendor and make |
| `/mo legacy [stop]` | The shortest way through the Legacy objectives you haven't done in this zone (Legacy Forever) |
| `/mo farm [go \| N]` | Your best farming zones by gold an hour (FarmLog); `go`/`N`: the way back to where you farmed there |
| `/mo macros` | The MO macros made again where you deleted one, and what each uses now (your best potion, food, drink, bandage; a lockbox) |
| `/mo fishing [go]` | Your Fishing skill and what the next rank needs; `go`: the journey there |
| `/mo djquests [stop]` | The shortest way to pick up the quests of the dungeons you track in Dungeon Journal |
| `/mo explore [stop]` | The shortest way through what you haven't explored in the zone you're in |
| `/mo arrow` | Unlock or lock Shortest Path's direction arrow |
| `/mo minimap`, `/mo options`, `/mo errors` | The minimap button (click: open; right-click: the routes - explore, Legacy, dungeon quests, library books, farming, Fishing trainer - and hide); Master Options in the game's Options; caught errors, to copy |

## Supported addons

Every one is optional: Master Options works with whatever is installed and greys out the rest.
Links go to each addon's CurseForge page and, where it has a public one, its source repository; "—" means none
was found.

| Addon | Get it | What Master Options does with it |
|---|---|---|
| Pawn | [CurseForge](https://www.curseforge.com/wow/addons/pawn) · — | Stat weights that GearMatic, CheapUpgrades, the quest reward pick and Baganator's arrows all follow; Quest reward marker (Pawn's or GearMatic's, not both on one button) |
| **Pawn Forever** | [CurseForge](https://www.curseforge.com/wow/addons/pawn-forever) · [GitHub](https://github.com/turlockmike/pawn-forever) | **Strongly recommended with Pawn.** Stat weights made for WoW Forever. Without it everything above uses Pawn's stock Classic scales, and /mo > Problems says so |
| GearMatic | [CurseForge](https://www.curseforge.com/wow/addons/gearmatic) · — | Junk selling, never-sell list, auto-equip, stat weights; its spec (from your talents) is the one Pawn and CheapUpgrades follow ("Spec for Pawn and CheapUpgrades") |
| CheapUpgrades | [CurseForge](https://www.curseforge.com/wow/addons/cheap-upgrades) · — | Upgrade badges and tooltip lines |
| OpenMap | [CurseForge](https://www.curseforge.com/wow/addons/openmap) · [GitHub](https://github.com/openmap-world/openmap) | Dungeon entrances, the stitched map our modules draw on |
| OpenMap_Tweaks | [CurseForge](https://www.curseforge.com/wow/addons/openmap-tweaks) · — | Gathering pins (world map, minimap; one size) |
| OpenMap_MiniMap | [CurseForge](https://www.curseforge.com/wow/addons/openmap-minimap-the-openmap-companion) · — | Square minimap and its border; Minimap (it or BetterBlizzFrames' classic minimap, not both) |
| ForeverDungeonJournal (Exehn's "DungeonJournal") | [CurseForge](https://www.curseforge.com/wow/addons/dungeonjournal) · — | Dungeon maps opened from OpenMap |
| Spoken (rustykey) with Spoken_Places and Spoken_Bosses (Nucabe) | [CurseForge](https://www.curseforge.com/wow/addons/spoken) · [GitHub](https://github.com/rusty-key/spoken-wow) | Its dungeon and boss stories beside Dungeon Journal's map on the world map |
| Baganator | [CurseForge](https://www.curseforge.com/wow/addons/baganator) · [GitHub](https://github.com/TheMouseNest/Baganator) | Junk coin and upgrade arrows in bags |
| Syndicator (Baganator's backend) | [CurseForge](https://www.curseforge.com/wow/addons/syndicator) · [GitHub](https://github.com/TheMouseNest/Syndicator) | Counts on your characters |
| Crafter's Journal (CraftersJournal) | [CurseForge search](https://www.curseforge.com/wow/search?search=Crafter%27s%20Journal) · — | Its disenchant values for Cheap Disenchants; what its started routes and shopping lists need, kept from selling and deletion, and moved to and from the bank; its advice as icons in Baganator's bags and lines in item tooltips; its never-sell marks in the one never-sell list |
| Auctionator | [CurseForge](https://www.curseforge.com/wow/addons/auctionator) · [GitHub](https://github.com/TheMouseNest/Auctionator) | Price tooltips |
| Chattynator | [CurseForge](https://www.curseforge.com/wow/addons/chattynator) · [GitHub](https://github.com/TheMouseNest/Chattynator) | Questie quest links re-linked; Details chat-tab clash check |
| Questie | [CurseForge](https://www.curseforge.com/wow/addons/questie) · [GitHub](https://github.com/Questie/Questie) | Town NPC icons, quest icons on nameplates and the target frame |
| BetterBlizzPlates | [CurseForge](https://www.curseforge.com/wow/addons/betterblizzplates) · — | Quest icons on nameplates |
| BetterBlizzFrames | [CurseForge](https://www.curseforge.com/wow/addons/betterblizzframes) · — | Quest icon on the target frame, dark mode, Minimap (OpenMap_MiniMap or its classic minimap, not both), chat clash check |
| DeleteCheapestItem (Reloaded) | [CurseForge](https://www.curseforge.com/wow/addons/delete-cheapest-item-reloaded) · [GitHub](https://github.com/sandervspl/DeleteCheapestItemReloaded) | Protects upgrades, sets, tools and needed materials |
| DialogKey (Numy Edition, DialogKey_Numy) | [CurseForge](https://www.curseforge.com/wow/addons/dialogkey-numy-edition) · [GitHub](https://github.com/NumyAddon/DialogKey_Numy) | Pre-selects the best quest reward |
| Details | [CurseForge](https://www.curseforge.com/wow/addons/details) · [GitHub](https://github.com/Tercioo/Details-Damage-Meter) | Chat-tab clash check with Chattynator |
| Sparkles_Forever | [CurseForge](https://www.curseforge.com/wow/addons/sparkles) · — | Problems flags its corpse enemy plates clashing with BetterBlizzPlates' nameplate toggles |
| STBU_OpenMapFlightmap ("OpenMap Flightmap \| Forever") | [CurseForge search](https://www.curseforge.com/wow/search?search=OpenMap%20Flightmap) · — | Module ShortestPathForever_OpenMapFlightmap: the flight your Shortest Path journey wants next shown on its map. Flight master window only, no overlap with OpenMap's or Questie's map icons |
| WhatsTraining ("What's Training?") | [CurseForge](https://www.curseforge.com/wow/addons/whats-training) · [GitHub](https://github.com/fusionpit/WhatsTraining) | Module WhatsTraining_TotalCost: "Everything left" beside its Available total, and a chat line when there's something to train; module WhatsTraining_SpecIgnore: its ignore list kept per spec |
| LFG Forever (LFGForever, Artefius) | [CurseForge search](https://www.curseforge.com/wow/search?search=LFG%20Forever) · — | Module LFGForever_Upgrades: each group's dungeon says how many upgrades for you it drops; LFGForever_FindGroup: shift-click Dungeon Journal's eye to find a group for that dungeon in LFG Forever |
| ForeverLootRollMover | — · — | Works alongside: GearMatic_LootRolls' line sits on the game's roll frames wherever it moves them, clear of its vote counts |
| ShortestPathForever | [CurseForge](https://www.curseforge.com/wow/addons/shortest-path-forever) · [GitHub](https://github.com/cjber/shortest-path-forever) | Draws on OpenMap's stitched map itself (OpenMapAPI); its minimap goal kept visible by a module. While TomTom isn't installed it answers TomTom calls, so waypoints from Questie and OpenMap's Ctrl-click start a journey (its own setting) |

## Client facts worth knowing

- `UnitName("player")` returns first and last name. `GetRealmName()` returns "".
- SavedVariables are written only at logout or `/reload`.
- An addon a module needs has to load before Master Options (the `.toc`'s OptionalDeps); one that loads after it
  is "not loaded" when the modules start, and /mo > Problems says so.

## License

MIT - see [LICENSE](LICENSE).
