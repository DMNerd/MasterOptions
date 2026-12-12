# Runs every sandbox test (Lua via lupa, with stubbed WoW APIs) against the addons in this repo.
# First run creates .venv and installs lupa. Exit code 1 if any test fails.
$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
$py = if ($IsMacOS -or $IsLinux) { Join-Path $root ".venv/bin/python" } else { Join-Path $root ".venv\Scripts\python.exe" }
if (-not (Test-Path $py)) {
    Write-Host "Creating .venv ..."
    # macOS: prefer Homebrew python3 (the system one is 3.9); Windows: python
    $base = if ($IsMacOS -or $IsLinux) { (Get-Command python3.13, python3.12, python3 -ErrorAction SilentlyContinue | Select-Object -First 1).Source } else { "python" }
    & $base -m venv (Join-Path $root ".venv")
    & $py -m pip install --quiet lupa==2.8
}
$a = Join-Path $root "addons"
$t = Join-Path $root "tests"
# a module's file, in whichever theme folder of Modules\ it sits
function F($addon) {
    $n = ($addon -replace "^MasterOptions_","") + ".lua"
    $f = Get-ChildItem (Join-Path $a "MasterOptions\Modules") -Recurse -File -Filter $n | Select-Object -First 1
    if (-not $f) { throw "no module file $n" }
    $f.FullName
}
$mo = Join-Path $a "MasterOptions\MasterOptions.lua"

$tests = @(
    @("syntax: MasterOptions",       "check.py",       @($mo)),
    @("syntax: modules",             "check_modules.py", @((Join-Path $a "MasterOptions\Modules"))),
    @("syntax: core files",          "check_modules.py", @((Join-Path $a "MasterOptions"))),
    @("MasterOptions window + setup", "test_mo.py",     @($mo)),
    @("module loader",               "test_modules.py", @((Join-Path $a "MasterOptions\Modules.lua"))),
    @("module list in the options",  "test_moduleslist.py", @((Join-Path $a "MasterOptions\Options.lua"))),
    @("error log",                   "test_errlog.py", @((Join-Path $a "MasterOptions\ErrorLog.lua"))),
    @("GearMatic off Pawn's weights once Pawn is gone", "test_offpawn.py", @((Join-Path $a "MasterOptions\Pawn.lua"))),
    @("Pawn scales / stat weights",  "test_pawn.py",   @($mo)),
    @("recommended defaults: upgrade", "test_defaults.py", @($mo)),
    @("every value of every row",     "test_everychoice.py", @($mo)),
    @("Share setup (codes)",          "test_share.py",  @($mo)),
    @("UI style (bronze, classic, dark)", "test_uistyle.py", @($mo)),
    @("GearMatic_Forever",           "test_forever.py", @((Join-Path $t "fixtures\sv\GearMatic.lua"), (F "MasterOptions_GearMatic_Forever"))),
    @("DeleteCheapestItem_Protect",  "test_protect.py", @((F "MasterOptions_DeleteCheapestItem_Protect"))),
    @("OpenMapMiniMap_Border",       "test_border.py", @((F "MasterOptions_OpenMapMiniMap_Border"))),
    @("MinimapButtons (one frame for every button)", "test_minimapbuttons.py", @((F "MasterOptions_MinimapButtons"))),
    @("GameWindows (the bronze off the game's windows)", "test_gamewindows.py", @((F "MasterOptions_GameWindows"))),
    @("GearSlots (item level and durability on the slots)", "test_gearslots.py", @((F "MasterOptions_GearSlots"))),
    @("AddonWindows (classic grey for addons' own windows)", "test_addonwindows.py", @((F "MasterOptions_AddonWindows"))),
    @("DungeonJournal_ShowOnMap pins", "test_djpin.py",  @((F "MasterOptions_DungeonJournal_ShowOnMap"))),
    @("DungeonJournal_OpenMap map",  "test_dmap.py",   @((F "MasterOptions_DungeonJournal_OpenMap"))),
    @("DungeonJournal_Upgrades (loot marks)", "test_djupgrades.py", @((F "MasterOptions_DungeonJournal_Upgrades"))),
    @("LFGForever_Upgrades (each group's dungeon: its upgrades)", "test_lfgupgrades.py", @((F "MasterOptions_LFGForever_Upgrades"))),
    @("LFGForever_FindGroup (shift-click Dungeon Journal's eye)", "test_lfgfindgroup.py", @((F "MasterOptions_LFGForever_FindGroup"))),
    @("DungeonJournal_SpokenBosses (stories)", "test_djspoken.py", @((F "MasterOptions_DungeonJournal_SpokenBosses"))),
    @("ExtendedVendor_AmmoRestock (best ammo on the Restock list)", "test_ammorestock.py", @((F "MasterOptions_ExtendedVendor_AmmoRestock"))),
    @("WhatsTraining_TotalCost (everything left to train)", "test_whatstraining.py", @((F "MasterOptions_WhatsTraining_TotalCost"))),
    @("WhatsTraining_SpecIgnore (an ignore list per spec)", "test_wtspecignore.py", @((F "MasterOptions_WhatsTraining_SpecIgnore"))),
    @("ShortestPathForever_OpenMapPins (one trip, one pin)", "test_spfpins.py", @((F "MasterOptions_ShortestPathForever_OpenMapPins"))),
    @("ShortestPathForever_OpenMapMiniMap", "test_spfgoal.py", @((F "MasterOptions_ShortestPathForever_OpenMapMiniMap"))),
    @("ShortestPathForever_OpenMapFlightmap (the journey's flight)", "test_spfflightmap.py", @((F "MasterOptions_ShortestPathForever_OpenMapFlightmap"))),
    @("ShortestPathForever_NpcMark (the journey's NPC marked)", "test_spfnpcmark.py", @((F "MasterOptions_ShortestPathForever_NpcMark"))),
    @("ShortestPathForever_Questie (Shift-click on a Questie icon)", "test_spfquestie.py", @((F "MasterOptions_ShortestPathForever_Questie"))),
    @("ForeverFishing_Icons (the game's icons on its bar)", "test_fishingicons.py", @((F "MasterOptions_ForeverFishing_Icons"))),
    @("ForeverFishing_Training (the next Fishing rank)", "test_fishingtraining.py", @((F "MasterOptions_ForeverFishing_Training"))),
    @("TrainerSpells (your spec's spells at the trainer)", "test_trainerspells.py", @((F "MasterOptions_TrainerSpells"))),
    @("NeverSell (shared never-sell list)", "test_neversell.py", @((F "MasterOptions_NeverSell"))),
    @("DialogKey_Pawn (quest reward picked)", "test_questreward.py", @((F "MasterOptions_DialogKey_Pawn"))),
    @("RunningLow (what you normally carry, nearly used up)", "test_runninglow.py", @((F "MasterOptions_RunningLow"))),
    @("BestMacros (macros with your best potion, food, drink, bandage, lockbox)", "test_bestmacros.py", @((F "MasterOptions_BestMacros"))),
    @("KeepFood (your best food kept)", "test_keepfood.py", @((F "MasterOptions_KeepFood"))),
    @("ExtendedVendor_SellGuard (its selling keeps what's protected)", "test_evfguard.py", @((F "MasterOptions_ExtendedVendor_SellGuard"))),
    @("KeepCooking (what your Cooking levels from kept)", "test_keepcooking.py", @((F "MasterOptions_KeepCooking"))),
    @("KeepRecipes (a recipe your characters miss kept)", "test_keeprecipes.py", @((F "MasterOptions_KeepRecipes"))),
    @("GearMatic_Baganator (the junk coin: what GearMatic sells)", "test_gmbaganator.py", @((F "MasterOptions_GearMatic_Baganator"))),
    @("GearMatic_SellGuard",          "test_sellguard.py", @((F "MasterOptions_GearMatic_SellGuard"))),
    @("GearMatic_LootRolls (what a loot roll's item is to you)", "test_lootrolls.py", @((F "MasterOptions_GearMatic_LootRolls"))),
    @("GearMatic_FishingQuiet (no alerts for fishing gear)", "test_gmfishing.py", @((F "MasterOptions_GearMatic_FishingQuiet"))),
    @("LevelUpGear (what a new level lets you wear)", "test_levelupgear.py", @((F "MasterOptions_LevelUpGear"))),
    @("GearMatic_SpecKeep (off-spec gear kept)", "test_speckeep.py", @((F "MasterOptions_GearMatic_SpecKeep"))),
    @("CheapUpgrades_GearMatic (weights profile)", "test_cugm.py", @((F "MasterOptions_CheapUpgrades_GearMatic"))),
    @("Questie_Chattynator (re-linked quest links)", "test_questiechatty.py", @((F "MasterOptions_Questie_Chattynator"))),
    @("OpenMap_QuestieTownsfolk (one townsfolk menu)", "test_omtownsfolk.py", @((F "MasterOptions_OpenMap_QuestieTownsfolk"))),
    @("OpenMap_LibraryBooks (books on the map, the route)", "test_librarybooks.py", @((F "MasterOptions_OpenMap_LibraryBooks"))),
    @("OpenMap_ExploreRoute (the way through the unexplored)", "test_exploreroute.py", @((F "MasterOptions_OpenMap_ExploreRoute"))),
    @("LegacyForever_Route (the way through the Legacy objectives)", "test_legacyroute.py", @((F "MasterOptions_LegacyForever_Route"))),
    @("FarmLog_Spots (best farming spots, the way back)", "test_farmspots.py", @((F "MasterOptions_FarmLog_Spots"))),
    @("the minimap button's right-click menu", "test_minimapmenu.py", @($mo)),
    @("DungeonJournal_QuestRoute (the way to the dungeon quests)", "test_djquestroute.py", @((F "MasterOptions_DungeonJournal_QuestRoute"))),
    @("Chat_AddonWhispers (not-online lines)", "test_addonwhispers.py", @((F "MasterOptions_Chat_AddonWhispers"))),
    @("CraftersJournal_Keep (plan materials kept)", "test_cjkeep.py", @((F "MasterOptions_CraftersJournal_Keep"))),
    @("CraftersJournal_BankMats (bank buttons)", "test_cjbank.py", @((F "MasterOptions_CraftersJournal_BankMats"))),
    @("CraftersJournal_Baganator + _Tooltip (advice)", "test_cjadvice.py", @((F "MasterOptions_CraftersJournal_Baganator"))),
    @("CraftersJournal_Auctionator (shopping list)", "test_cjauctionator.py", @((F "MasterOptions_CraftersJournal_Auctionator"))),
    @("CraftersJournal_VendorSell (opt-in)", "test_cjvendor.py", @((F "MasterOptions_CraftersJournal_VendorSell"))),
    @("GearMatic_RepairGuard (repair waits for upgrades)", "test_repairguard.py", @((F "MasterOptions_GearMatic_RepairGuard"))),
    @("CraftersJournal_CheapDisenchants", "test_cheapde.py", @((F "MasterOptions_CraftersJournal_CheapDisenchants"))),
    @("CraftersJournal_CheapConsumables + _PatternMarket", "test_cheapcons.py", @((F "MasterOptions_CraftersJournal_CheapConsumables"))),
    @("AuctionHouse_TabOverflow (More tab)", "test_ahtaboverflow.py", @((F "MasterOptions_AuctionHouse_TabOverflow")))
)

# macOS/Linux: run Lua in the C locale, as WoW does. Under a UTF-8 locale macOS treats bytes 0x80-0x9F as
# %c (control) in Lua patterns, which breaks multi-byte characters such as long dashes.
if ($IsMacOS -or $IsLinux) { $env:LC_ALL = "C"; $env:PYTHONCOERCECLOCALE = "0" }
$failed = @()
foreach ($x in $tests) {
    $name, $script, $args2 = $x
    $out = & $py -I (Join-Path $t $script) @args2 2>&1 | Out-String
    $bad = $LASTEXITCODE -ne 0 -or $out -match "Traceback|ERRORS: [1-9]"
    if ($bad) { $failed += $name; Write-Host "FAIL  $name" -ForegroundColor Red; Write-Host $out }
    else { Write-Host "ok    $name" -ForegroundColor Green; if ($env:VERBOSE_TESTS) { Write-Host $out } }
}
if ($failed.Count) { Write-Host "`n$($failed.Count) failed: $($failed -join ', ')" -ForegroundColor Red; exit 1 }
Write-Host "`nAll $($tests.Count) passed." -ForegroundColor Green
