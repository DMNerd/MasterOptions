-- luacheck config for Master Options (WoW Forever client, Lua 5.1). Run: .\scripts\lint.ps1 (CI runs it too).
std = "lua51"
max_line_length = false       -- long tooltip strings and comments are the house style
exclude_files = { "addons/MasterOptions/Libs/**", ".venv/**", ".tools/**", "dist/**", "tests/**" }

-- WoW callbacks get arguments they don't use (self, event, ...); not worth a warning each
unused_args = false

-- Deliberate, one name in one file each:
-- WoW's Lua 5.1 has unpack; the sandbox tests' newer Lua only table.unpack (`unpack or table.unpack`)
files["addons/MasterOptions/Modules/Style/OpenMapMiniMap_Border.lua"] = { ignore = { "143/table" } }
-- the reward pre-select writes the game's own choice field, QuestInfoFrame.itemChoice
files["addons/MasterOptions/Modules/Gear/DialogKey_Pawn.lua"] = { ignore = { "122/QuestInfoFrame" } }

-- Globals Master Options defines (saved variables, its slash command, what modules share)
globals = {
    "MasterOptionsDB", "MasterOptions_DialogKeyPawnDB", "MasterOptions_DJOpenMapDB", "MasterOptions_GearMaticForeverDB",
    "MasterOptions_CraftersJournalKeep", "MasterOptions_CheapDisenchantsDB", "MasterOptions_CheapDisenchants", "MasterOptions_CheapConsumables", "MasterOptions_RunningLow", "MasterOptions_BestMacros", "MasterOptions_LegacyRoute", "MasterOptions_FarmSpots", "GetBindingAction", "GetNumBindings", "GetBinding", "SetBinding", "SaveBindings", "GetCurrentBindingSet", "MasterOptions_PatternMarket", "MasterOptions_WhatsTrainingTotal", "MasterOptions_TrainerSpells", "MasterOptions_LootRolls", "MasterOptions_DungeonJournalUpgrades", "MasterOptions_LFGForeverUpgrades", "MasterOptions_LFGForeverFindGroup", "MasterOptions_WhatsTrainingSpecIgnore", "C_LFGList", "SetItemRef", "GetLootRollItemLink", "GetLootRollItemInfo", "RollOnLoot","WT_API", "C_CurrencyInfo", "WhatsTrainingFrame", "MasterOptions_AuctionHouseTabOverflow",
    "MasterOptions_CraftersJournalBank", "MasterOptions_CraftersJournalBaganator", "MasterOptions_CraftersJournalTooltip", "MasterOptions_CraftersJournalAuctionator", "MasterOptions_CraftersJournalVendorSell", "MasterOptions_RepairGuard",
    "MasterOptions_MinimapBorderDB",
    "MasterOptions_Module", "MasterOptions_Modules", "MasterOptions_KeepFood", "MasterOptions_KeepCooking", "MasterOptions_AmmoRestock", "IsPlayerSpell", "UnitAttackSpeed", "IsSpellKnown","GetMerchantNumItems", "GetMerchantItemLink", "GetMerchantItemID","MasterOptions_KeepRecipes", "MasterOptions_ExtendedVendorSellGuard", "MasterOptions_CheapUpgradesGearMatic","MasterOptions_ErrorLog", "MasterOptions_ReportError",
    "MasterOptions_MinimapBorder", "MasterOptions_MinimapButtons", "MasterOptions_GameWindows", "MasterOptions_AddonWindows", "MasterOptions_GearSlots", "MasterOptions_ForeverFishing_Icons",
    "MasterOptions_NeverSell", "MasterOptions_AddonWhispers", "MasterOptions_GMRefreshBagIcons",
    "MasterOptions_Pawn", "MasterOptions_QuestieChattynator", "MasterOptions_OpenMapTownsfolk", "MasterOptions_LibraryBooks", "MasterOptions_ExploreRoute", "MasterOptions_DungeonJournalQuestRoute", "MasterOptions_PawnKeeps", "MasterOptions_PawnKeepsMany",
    "MasterOptions_GearKeeps", "MasterOptions_GearKeepsMany", "MasterOptions_GearMaticSpecKeeps", "MasterOptions_Shared", "MasterOptions_DJSpoken",
    "SLASH_MASTEROPTIONS1", "SLASH_MASTEROPTIONS2",
    -- Blizzard tables we add entries to
    "SlashCmdList", "UISpecialFrames",
}

-- The game's API and frames, and other addons' globals we read (their saved variables are read through _G.X)
read_globals = {
    -- Lua extras in WoW
    "date", "time", "debugstack", "geterrorhandler", "seterrorhandler", "tinsert", "wipe", "hooksecurefunc",
    -- C_ namespaces and Enum
    "C_AddOns", "C_Bank", "C_Container", "C_Item", "C_Map", "C_Minimap", "C_Spell", "C_Texture", "C_Timer", "Enum",
    -- API functions
    "CreateFrame", "DisableAddOn", "EnableAddOn", "GetAddOnDependencies", "GetAddOnEnableState", "GetAddOnInfo",
    "GetAddOnMetadata", "GetBuildInfo", "GetCVar", "GetCoinTextureString", "GetInventoryItemDurability", "GetInventoryItemID","GetItemInfo", "GetItemInfoInstant", "GetMoney", "GetNumAddOns",
    "GetNumQuestChoices", "GetNumSkillLines", "GetNumMacros", "GetMacroIndexByName", "GetMacroInfo", "EditMacro", "CreateMacro", "GetProfessionInfo", "GetProfessions", "GetQuestItemInfo",
    "GetQuestItemLink", "GetLocale", "GetRealmName", "GetSkillLineInfo", "GetSpellInfo", "GetTime", "IsShiftKeyDown", "strsplit", "ChatEdit_GetActiveWindow", "ChatFrameMixin","IsAltKeyDown", "IsControlKeyDown", "EnumerateFrames", "GetMouseFoci", "C_QuestLog", "C_TooltipInfo", "GetTrainerServiceInfo", "GetNumTrainerServices", "GetNumTalentTabs", "GetNumTalents", "GetTalentInfo", "IsTradeskillTrainer","GetTrackingTexture",
    "HideUIPanel", "InCombatLockdown", "IsAddOnLoadOnDemand", "IsAddOnLoaded", "IsEquippableItem", "IsInInstance",
    "IsInRaid", "GetNumGroupMembers", "UnitIsUnit", "UnitOnTaxi", "UnitPosition", "C_CVar", "IsModifierKeyDown", "IsResting", "ReloadUI", "UnitClass", "UnitFactionGroup", "UnitLevel", "UnitPowerMax", "UnitGUID", "UnitName", "UseContainerItem",
    "GameTooltip_Hide", "QuestInfoItem_OnClick", "QuestInfo_GetRewardButton",
    "GetCursorInfo", "ERR_CHAT_PLAYER_NOT_FOUND_S", "ChatFrame_AddMessageEventFilter", "C_ChatInfo", "SendChatMessage", "ClearCursor", "CursorHasItem", "GetInventoryItemLink", "C_AuctionHouse", "GetMoneyString", "GetItemCount", "GetItemIcon", "ChatEdit_InsertLink", "ChatFrameUtil",
    "CreateSettingsButtonInitializer", "CreateSettingsListSectionHeaderInitializer",
    -- frames and other game objects
    "AuctionFrame", "AuctionHouseFrame", "BankFrame", "ChatFontNormal", "ChatFrame1", "GameTooltip", "ItemRefTooltip", "ItemLocation",
    "Minimap", "MinimapCluster", "QuestFrameRewardPanel", "QuestInfoFrame", "Settings", "SettingsPanel",
    "TooltipDataProcessor", "UIParent", "WorldFrame", "WorldMapFrame",
    -- constants
    "BANK_CONTAINER", "NUM_BAG_SLOTS", "NUM_BANKBAGSLOTS", "NUM_TOTAL_EQUIPPED_BAG_SLOTS",
    -- libraries and other addons
    "GetAchievementInfo", "GetAchievementNumCriteria", "GetAchievementCriteriaInfo", "C_MapExplorationInfo", "CreateVector2D",
    "LibStub", "Baganator", "Chattynator",
}
