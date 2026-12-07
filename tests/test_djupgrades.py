# DungeonJournal_Upgrades: Dungeon Journal's loot rows get an upgrade arrow, its size and GearMatic's BiS skull,
# by the one judge (Pawn with Pawn Forever, else GearMatic + CheapUpgrades' size); a late item is marked when it
# arrives; a reused row is cleared.
import sys
from lupa import LuaRuntime
src = open(sys.argv[1], encoding="utf-8").read()
lua = LuaRuntime()
import os as _os, sys as _sys; _sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))  # (run with -I)
from shared_lua import load_shared; load_shared(lua, _sys.argv[1]); from shared_lua import load_pawn; load_pawn(lua, _sys.argv[1])
from shared_lua import fake_frames; fake_frames(lua)
lua.execute("function MasterOptions_Module(name, needs, body) body('MasterOptions_' .. name) end")
lua.execute(r'''
  function hooksecurefunc(t, k, fn) local orig = t[k]; t[k] = function(...) local r = orig(...); fn(...); return r end end
  LOADED = { GearMatic = true, CheapUpgrades = true, ForeverDungeonJournal = true }
  C_AddOns = { IsAddOnLoaded = function(n) return LOADED[n] == true end }
  CACHED = { [100] = true, [101] = true, [102] = true, [103] = true, [200] = true }
  C_Item = { GetItemInfo = function(id) if CACHED[id] then return "x", "|Hitem:" .. id .. "|h" end end }
  local function ID(link) return tonumber(link:match("item:(%d+)")) end
  -- GearMatic: 100 upgrade, 101 an alt's upgrade, 102 best in slot (not an upgrade), 103 nothing
  VERDICTS = 0
  GearMatic = { BagOverlay = { MarkerVerdict = function(link) VERDICTS = VERDICTS + 1; local id = ID(link)
      return { upgrade = id == 100 or id == 104 or id == 107, alt = id == 101, skull = id == 102 or id == 107 } end },
    ApplyUpgradeArrow = function(tex, kind) tex.kind = "gm-" .. kind end,
    ApplyBiSSkull = function(tex) tex.kind = "skull" end }
  CheapUpgrades = { ctx = {}, Bags = { BadgeText = function(info) return "+" .. info.pct .. "%" end } }
  function CheapUpgrades:WatchedInfo(link) local id = ID(link)
    if id == 100 or id == 104 then return { { info = { state = "upgrade", pct = 23 } } } end return {} end
  function PawnGetItemData(link) return { id = ID(link) } end
  function PawnIsItemAnUpgrade(item) if item.id == 200 then return { { PercentUpgrade = 0.12 } } end end
  -- Dungeon Journal
  local function Region(kind) local r = { shown = false, kind = nil }
    function r:Show() self.shown = true end; function r:Hide() self.shown = false end
    function r:SetPoint() end; function r:SetSize() end; function r:SetTexCoord() end
    function r:SetTexture(t) self.kind = t end; function r:SetText(t) self.text = t end
    function r:SetDesaturated(d) self.grey = d end; function r:SetAlpha() end
    function r:ClearAllPoints() end; function r:SetTextColor() end; function r:SetShadowColor() end; function r:SetShadowOffset() end
    function r:IsShown() return true end; function r:GetTexture() return "portrait" end
    return r end
  function NewRow() local row = { icon = { GetObjectType = function() return "Texture" end, GetHeight = function() return 38 end } }
    function row:CreateTexture() return Region() end
    function row:CreateFontString() return Region() end
    function row:IsShown() return true end
    function row:IsVisible() return not JOURNAL_CLOSED end
    return row end
  ForeverDungeonJournal_NS = { UpdateFavouriteIndicator = function(row, id) row.fdjFavouriteItemID = id end,
    StyleHomeCard = function() end, ApplyResultQuestMark = function() end,
    IsDungeonLocked = function(name) return name == LOCKED end,
    DB = { Mines = { bosses = { { loot = { { 100 }, { 101 }, { 103 } } }, { loot = { { 102 }, { 108 } } } } },
           Keep = { bosses = { { loot = { { 107 }, { 103 } } } } },
           Soon = { previewOnly = true, bosses = { { loot = { { 100 } } } } } } }
  function Count(f) local b = f.moUpgradeCount; if not b then return "none" end
    return tostring(b.arrow.shown and b.arrow.kind or "-") .. "|" .. tostring(b.text.shown and b.text.text or "-")
      .. "|" .. tostring(b.skull.shown and b.skull.kind or "-") end
  function Card(name) local c = NewRow(); c.dungeonName = name; c.art = Region(); ForeverDungeonJournal_NS.StyleHomeCard(c, "default", 200, 120); return c end
  function BossButton(boss) local b = NewRow(); b.portrait = Region(); ForeverDungeonJournal_NS.ApplyResultQuestMark(b, boss); return b end
  function Show(row, id) ForeverDungeonJournal_NS.UpdateFavouriteIndicator(row, id); return row.moUpgrade end
  function Desc(p) return tostring(p.arrow.shown and p.arrow.kind or "-") .. "|" .. tostring(p.text.shown and p.text.text or "-")
    .. "|" .. tostring(p.skull.shown and p.skull.kind or "-") .. (p.needed.shown and "|needed" or "")
    .. (p.recipe.shown and (p.recipe.grey and "|recipe-alt" or "|recipe-you") or "") end
  -- CraftersJournal_Keep: 103 needed by a route
  MasterOptions_CraftersJournalKeep = { IsNeeded = function(id) return id == 103 end }
''')
lua.eval("function(s) return load(s, '=p') end")(src)("MasterOptions_DungeonJournal_Upgrades")
E, L = lua.eval, lua.execute
L("R1, R2, R3, R4, R5 = NewRow(), NewRow(), NewRow(), NewRow(), NewRow()")
res = {
    "GearMatic judge, an upgrade: chevron + CheapUpgrades' size": E("Desc(Show(R1, 100))") == "gm-up|+23%|-",
    "an upgrade for an alt only: the alt chevron": E("Desc(Show(R2, 101))") == "gm-alt|-|-",
    "best in slot: GearMatic's skull": E("Desc(Show(R3, 102))") == "-|-|skull",
    "needed by a Crafter's Journal route: the cog (nothing else)": E("Desc(Show(R4, 103))") == "-|-|-|needed",
}
L('Show(R5, 104)')
res["item not sent yet: unmarked"] = E("Desc(R5.moUpgrade)") == "-|-|-"
L('CACHED[104] = true; Fire("GET_ITEM_INFO_RECEIVED"); RunTimers()')
res["...marked when it arrives"] = E("Desc(R5.moUpgrade)") == "gm-up|+23%|-"
L('CACHED[105] = true; Show(R1, 105)')
res["a row reused for another item: cleared"] = E("Desc(R1.moUpgrade)") == "-|-|-"
L('LOADED.Pawn, LOADED.Pawn_Forever = true, true')
p = E("Desc(Show(R1, 200))")
res["Pawn judge (Pawn Forever installed): Pawn's arrow and its percent"] = p.startswith("Interface\\AddOns\\Pawn\\Textures\\UpgradeArrow|") and "+12%" in p and p.endswith("|-")
res["Pawn judge: GearMatic's upgrade isn't shown as Pawn's"] = E("Desc(Show(R2, 100))") == "-|-|-"
L('LOADED.Pawn_Forever = nil')
res["Pawn without Pawn Forever: GearMatic judges again"] = E("Desc(Show(R2, 100))") == "gm-up|+23%|-"
# only what's on screen, and on an item arriving only the rows waiting for one
L('TIMERS = {}; VERDICTS = 0; Fire("GET_ITEM_INFO_RECEIVED"); RunTimers()')
res["an item arriving, no row waiting: nothing marked again"] = E("VERDICTS") == 0
L('CACHED[106] = nil; R6 = NewRow(); Show(R6, 106); JOURNAL_CLOSED = true; VERDICTS = 0; CACHED[106] = true; Fire("GET_ITEM_INFO_RECEIVED"); RunTimers()')
res["journal closed: an item arriving does nothing"] = E("VERDICTS") == 0
L('JOURNAL_CLOSED = false; VERDICTS = 0; Fire("GET_ITEM_INFO_RECEIVED"); RunTimers()')
res["journal open: only the row that was waiting marked again"] = E("VERDICTS") == 1
L('VERDICTS = 0; Fire("PLAYER_EQUIPMENT_CHANGED"); RunTimers()')
res["your gear changing: every row on screen again"] = E("VERDICTS") >= 5
L('CheapUpgrades.ctx = nil; TIMERS = {}; Show(R4, 100)')
res["CheapUpgrades not ready: asked again a few times, not forever"] = E("#TIMERS") == 1
L('for i = 1, 10 do RunTimers() end')
res["...and stops"] = E("#TIMERS") == 0 and E("ERRS") == 0
# recipes you (or an alt) don't know yet: the scroll mark (Crafter's Journal's recipe data)
from shared_lua import fake_cj_recipes; fake_cj_recipes(lua)
L("CheapUpgrades.ctx = {}; for id = 300, 303 do CACHED[id] = true end; R7, R8, R9, R10 = NewRow(), NewRow(), NewRow(), NewRow()")
res["a recipe you don't know: the scroll"] = E("Desc(Show(R7, 300))") == "-|-|-|recipe-you"
res["...one only your alt doesn't know: the scroll greyed"] = E("Desc(Show(R8, 302))") == "-|-|-|recipe-alt"
res["...another faction's recipe: nothing"] = E("Desc(Show(R9, 303))") == "-|-|-"
L("SKILL = nil; Fire('TRADE_SKILL_SHOW'); RunTimers()")
res["without the profession: your alt's missing one greyed, the one your alt knows unmarked"] = (E("Desc(Show(R10, 301))"), E("Desc(R7.moUpgrade)")) == ("-|-|-|recipe-alt", "-|-|-")
# dungeon cards and the boss list: how many upgrades for you their loot holds
L("CACHED[107] = true; CACHED[108] = nil; C1 = Card('Mines')")
res["dungeon card: its upgrades for you counted (not an alt's, not a skull alone); one item not sent yet"] = E("Count(C1)") == "gm-up|1|-"
L("CACHED[108] = true; GearMatic.BagOverlay.MarkerVerdict = (function(f) return function(link) local v = f(link); if link:find('item:108') then v.upgrade = true end; return v end end)(GearMatic.BagOverlay.MarkerVerdict)")
L("Fire('GET_ITEM_INFO_RECEIVED'); RunTimers()")
res["...counted again when it arrives"] = E("Count(C1)") == "gm-up|2|-"
res["an upgrade that is best in slot: the skull beside the count"] = E("Count(Card('Keep'))") == "gm-up|1|skull"
res["a dungeon not out yet: nothing"] = E("Count(Card('Soon'))") == "-|-|-"
L("LOCKED = 'Keep'")
res["a dungeon Dungeon Journal's RPG mode still locks: nothing (no spoilers)"] = E("Count(Card('Keep'))") == "-|-|-"
L("LOCKED = nil")
res["boss list: the boss's own loot counted"] = (E("Count(BossButton(ForeverDungeonJournal_NS.DB.Mines.bosses[1]))"),
    E("Count(BossButton({ loot = { { 103 } } }))")) == ("gm-up|1|-", "-|-|-")
L("VERDICTS = 0; Count(Card('Mines'))")
res["each item judged once (cached)"] = E("VERDICTS") == 0
L("VERDICTS = 0; Fire('PLAYER_EQUIPMENT_CHANGED'); RunTimers()")
res["your gear changing: judged again"] = E("VERDICTS") > 0 and E("ERRS") == 0
# for LFG Forever's groups: dungeons counted together by name (each item once); locked or not out yet: nothing
res["LFG Forever's count: two dungeons together, an item in both once, the skull"] = E(
    "(function(n, s) return n .. tostring(s) end)(MasterOptions_DungeonJournalUpgrades.Count({ 'Mines', 'Keep' }))") == "3true"
res["...a dungeon not out yet, or unknown: nil"] = E("MasterOptions_DungeonJournalUpgrades.Count({ 'Soon', 'Nowhere' })") is None
# your off-spec (Upgrades > Your off-spec), and GearMatic's verdict without its budget per frame: a few items a frame
L(r'''
  function UnitName() return "Me" end; function GetRealmName() return "" end; function UnitClass() return "Druid", "DRUID" end
  MasterOptionsDB = { offSpec = { ["Me-"] = "RESTO" } }
  MasterOptions_GearMaticSpecKeeps = { BestFor = function(link) if link:find("item:103") or link:find("item:100") then return { { spec = "Restoration", pct = 8 } } end return {} end }
  MasterOptions_CraftersJournalKeep = nil
  R11, R12 = NewRow(), NewRow()
  Fire("PLAYER_EQUIPMENT_CHANGED"); RunTimers()
''')
res["an upgrade for your off-spec only: its percent and name in blue, no arrow"] = E("Desc(Show(R11, 103))") == "-|\124cff66ccff+8% Resto\124r|-".replace("\\124", "|").replace("\124", "|")
res["...an upgrade for the spec you play: that, not the off-spec's"] = E("Desc(Show(R12, 100))") == "gm-up|+23%|-"
res["dungeon card: the off-spec's number and name beside yours"] = E("Count(Card('Keep'))") == "gm-up|1  |cff66ccff1 Resto|r|skull"
res["...the boss list: its number alone, without an arrow when there's none for you"] = E("Count(BossButton({ loot = { { 103 } } }))") == "-||cff66ccff1|r|-"
res["LFG Forever's count: the off-spec's fourth"] = E("select(4, MasterOptions_DungeonJournalUpgrades.Count({ 'Keep' }))") == 1
L(r'''
  GearMatic.UPGRADE_COLOR_GREEN, GearMatic.UPGRADE_COLOR_YELLOW = { 1 }, { 2 }
  FRESH = 0
  GearMatic.BagOverlay.MarkerVerdict = function() return { upgrade = false, alt = false, skull = false } end -- (its budget spent)
  GearMatic.BagOverlay.DebugFreshColor = function(link) FRESH = FRESH + 1
    if link:find("item:100") or link:find("item:107") then return GearMatic.UPGRADE_COLOR_GREEN, false end
    if link:find("item:101") then return GearMatic.UPGRADE_COLOR_YELLOW, false end return nil, false end
  TIMERS = {}; Fire("PLAYER_EQUIPMENT_CHANGED"); MasterOptions_Shared.GearVerdictsChanged(); C9 = Card("Mines")
''')
res["GearMatic's budget spent: not counted as no upgrade, worked out on the next frames"] = E("FRESH") == 0 and E("Count(C9)") == "-|-|-"
L("Run(6)")
res["...then counted, each item once"] = E("Count(C9)") == "gm-up|1  |cff66ccff1 Resto|r|-"
L("N = FRESH; Count(Card('Mines')); Run(3)")
res["...and kept"] = E("FRESH == N") is True and E("ERRS") == 0
L("local after = C_Timer.After; C_Timer.After = function(d, fn) DELAYS_OK = DELAYS_OK ~= false and type(d) == 'number'; after(d, fn) end")
L("Fire('PLAYER_EQUIPMENT_CHANGED'); Run(8)")
res["your gear changing: worked out again (timers given a number)"] = E("FRESH > N") is True and E("DELAYS_OK") is True
L("SEEN = 0; local info = C_Item.GetItemInfo; ROW20 = NewRow(); Show(ROW20, 103); Run(4); MasterOptions_DungeonJournalUpgrades.Count({ 'Mines', 'Keep' }); Run(4)")
L("ASKED = 0; local l = ForeverDungeonJournal_NS.IsDungeonLocked; A1 = { MasterOptions_DungeonJournalUpgrades.Count({ 'Mines', 'Keep' }) }; A2 = { MasterOptions_DungeonJournalUpgrades.Count({ 'Mines', 'Keep' }) }")
res["LFG Forever's count kept: the same answer again"] = E("A1[1] == A2[1] and A1[2] == A2[2] and A1[4] == A2[4] and A2[3] == false") is True
L("LOCKED = 'Keep'")
res["...not for a dungeon locked since"] = E("(MasterOptions_DungeonJournalUpgrades.Count({ 'Mines', 'Keep' })) < A1[1]") is True
L("LOCKED = nil")
L("MasterOptions_Shared.GearVerdictsChanged(); Run(8); MasterOptions_Shared.GearVerdictsChanged(); R21 = NewRow(); Show(R21, 100)")
res["a loot row whose verdict is still to come: no arrow yet"] = E("Desc(R21.moUpgrade)") == "-|+23%|-"
L("VISITS = 0; local g = GearMatic.ApplyUpgradeArrow; Run(6)")
res["...marked when it comes"] = E("Desc(R21.moUpgrade)") == "gm-up|+23%|-" and E("R21.moWaiting") is None
L("InCombatLockdown = function() return true end; MasterOptions_Shared.GearVerdictsChanged(); N = FRESH; Card('Keep'); Run(3)")
res["not worked out in a fight"] = E("FRESH == N") is True
L("InCombatLockdown = function() return false end; Run(3)")
res["...after it"] = E("FRESH > N") is True and E("ERRS") == 0
for k, v in res.items():
    print(("ok   " if v else "FAIL ") + k)
print("ERRORS:", sum(1 for v in res.values() if not v))
