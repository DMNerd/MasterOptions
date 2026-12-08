# DeleteCheapestItem_Protect: what must not be offered for deletion (here: a profession tool) goes on
# DeleteCheapestItem's ignore list, listed as ours, and comes off again when no longer needed; your own entries stay.
# Equipment set pieces aren't ours to protect any more: DeleteCheapestItem hides them itself (1.14.0).
import sys
from lupa import LuaRuntime

protect_path = sys.argv[1]
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute("function MasterOptions_Module(name, needs, body) body('MasterOptions_' .. name) end")  # (module files: run at once, as their old addon did)
lua.execute(r'''
function print(...) local t = {} for i = 1, select("#", ...) do t[#t+1] = tostring((select(i, ...))) end io.write(table.concat(t, " "), "\n") end
FRAMES, TIMERS, POSTCALLS = {}, {}, {}
function UnitGUID() return "Player-6943-00A6A3F9" end
function time() return 1000 end
Enum = { TooltipDataType = { Item = 0 } }
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) POSTCALLS[#POSTCALLS+1] = fn end }
-- bags: fishing pole (tool), an upgrade, a grey, a material, a user-ignored item
BAG = {
  { itemID = 6256, hyperlink = "item:6256", quality = 1 },  -- Fishing Pole
  { itemID = 1111, hyperlink = "item:1111", quality = 2 },  -- an upgrade (Pawn)
  { itemID = 2222, hyperlink = "item:2222", quality = 0 },  -- grey junk
  { itemID = 2589, hyperlink = "item:2589", quality = 1 },  -- Linen Cloth
  { itemID = 3333, hyperlink = "item:3333", quality = 1 },  -- ignored by the player
  { itemID = 5555, hyperlink = "item:5555", quality = 2 },  -- a piece of an equipment set
}
C_Container = { GetContainerNumSlots = function(b) return b == 0 and #BAG or 0 end,
                GetContainerItemInfo = function(b, s) return b == 0 and BAG[s] or nil end }
C_Item = { IsEquippableItem = function(link) return link == "item:1111" or link == "item:2222" or link == "item:5555" end }
GearMatic = { VendorAutomation = { InEquipmentSet = function(_, _, id) return id == 5555 end } }
function PawnGetItemData(link) return { link = link } end
function PawnIsItemAnUpgrade(item) if item.link == "item:1111" then return { { PercentUpgrade = 0.12 } } end return nil end
GearMaticDB = { sellIgnore = { [4444] = true }, sellMark = {} }
DCI_CharDB = { IgnoredItems = { 3333 } }
function list(t) local o = {} for k, v in pairs(t) do o[#o+1] = tostring(type(k) == "number" and k > 100 and k or v) end table.sort(o) return table.concat(o, ",") end
function arr(t) local o = {} for _, v in ipairs(t) do o[#o+1] = tostring(v) end table.sort(o) return table.concat(o, ",") end
''')
load = lua.eval("function(src, name) local f, e = load(src, '=' .. name); if not f then error(e) end; return f end")
import os as _os, sys as _sys; _sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))  # (run with -I)
from shared_lua import load_shared; load_shared(lua, protect_path)
from shared_lua import fake_frames; fake_frames(lua)
load(open(protect_path, encoding="utf-8").read(), "protect")("MasterOptions_DeleteCheapestItem_Protect")
L, E = lua.execute, lua.eval
from shared_lua import Checks; check = Checks()
L('Fire("PLAYER_LOGIN"); RunTimers()')
check("after login: the fishing pole protected, your own entry kept", E("arr(DCI_CharDB.IgnoredItems)"), "3333,6256")
check("...listed as ours (yours isn't)", E("list(DCI_CharDB.moProtected)"), "6256")
check("a piece of an equipment set: left to DeleteCheapestItem's own Hide equipment set items (1.14.0)", "5555" not in E("arr(DCI_CharDB.IgnoredItems)"), True)
check("grey junk and a plain material not protected", "2222" not in E("arr(DCI_CharDB.IgnoredItems)") and "2589" not in E("arr(DCI_CharDB.IgnoredItems)"), True)
L('table.remove(BAG, 1); RunTimers(); Fire("BAG_UPDATE_DELAYED"); RunTimers()')
check("the pole gone from the bags: taken off again, your entry stays", E("arr(DCI_CharDB.IgnoredItems)"), "3333")
L('MasterOptions_CraftersJournalKeep = { IsNeeded = function(id) return id == 2589 end }; Fire("BAG_UPDATE_DELAYED"); RunTimers()')
check("Linen Cloth needed by a Crafter's Journal route: protected too", E("arr(DCI_CharDB.IgnoredItems)"), "2589,3333")
L('''ASKS = 0; MasterOptions_CraftersJournalKeep = { IsNeeded = function(id) if id == 9999 then ASKS = ASKS + 1 end return id == 2589 end }
  for _ = 1, 3 do BAG[#BAG + 1] = { itemID = 9999, hyperlink = "item:9999", quality = 1, stackCount = 20 } end
  Fire("BAG_UPDATE_DELAYED"); RunTimers()''')
check("three stacks of one item: asked about once", E("ASKS"), 1)
# GearMatic's budget per frame spent (it redraws the bags as you loot): its "no" isn't taken for one
L('''
  GearMatic.UPGRADE_COLOR_GREEN, GearMatic.UPGRADE_COLOR_YELLOW = { 1 }, { 2 }
  GearMatic.BagOverlay = { MarkerVerdict = function() return { upgrade = false, alt = false, skull = false } end,
    DebugFreshColor = function(link) if link == "item:1111" then return GearMatic.UPGRADE_COLOR_GREEN, false end return nil, false end }
  TIMERS = {}; Fire("PLAYER_EQUIPMENT_CHANGED"); Fire("BAG_UPDATE_DELAYED")
''')
check("gear GearMatic hasn't worked out: protected meanwhile", E("arr(DCI_CharDB.IgnoredItems)"), "1111,2589,3333,5555")
L("for _ = 1, 4 do RunTimers() end")
check("...worked out: the upgrade stays protected, the other piece not", E("arr(DCI_CharDB.IgnoredItems)"), "1111,2589,3333")
check("asked to sell (at once): the upgrade kept, the other not", (E("(MasterOptions_Shared.GearMaticKeeps('item:1111', 0, 1, 1111))"), E("(MasterOptions_Shared.GearMaticKeeps('item:5555', 0, 2, 7002, true))")), (True, False))
L("""GearMatic.BestGold = { KeptOnPurpose = function(link) if link == "item:9999" then return "needed for a quest" end end }; Fire("BAG_UPDATE_DELAYED")""")
check("what a quest needs: protected", E("arr(DCI_CharDB.IgnoredItems)"), "1111,2589,3333,9999")
L("""QASKS = 0; GearMatic.BestGold = { KeptOnPurpose = function(link) if link == "item:9999" then QASKS = QASKS + 1 end end }; Fire("BAG_UPDATE_DELAYED")""")
check("...no quest needs it: GearMatic asked once for its three stacks", (E("QASKS"), E("arr(DCI_CharDB.IgnoredItems)")), (1, "1111,2589,3333"))
L("""GearMatic.BestGold = { KeptOnPurpose = function(link) if link == "item:9998:7" then return "starts a quest" end end }
  BAG[#BAG + 1] = { itemID = 9998, hyperlink = "item:9998:5", quality = 1 }; BAG[#BAG + 1] = { itemID = 9998, hyperlink = "item:9998:7", quality = 1 }
  Fire("BAG_UPDATE_DELAYED")""")
check("...two kinds of one item: each asked about", E("arr(DCI_CharDB.IgnoredItems)"), "1111,2589,3333,9998")
L("""BAG[#BAG] = nil; BAG[#BAG] = nil; GearMatic.BestGold = nil; Fire("BAG_UPDATE_DELAYED")""")
check("...handed in: not any more", E("arr(DCI_CharDB.IgnoredItems)"), "1111,2589,3333")
check("GearMatic's never-sell list untouched", E("list(GearMaticDB.sellIgnore)"), "4444")
# Baganator's redraw: only its corner icons, unless something asked in the same moment needs its categories too
L("""REDRAWS = {}; C_Timer = { After = function(_, fn) TIMERS = { fn } end }
  Baganator = { Constants = { RefreshReason = { ItemWidgets = 3, Searches = 4 } }, API = { RequestItemButtonsRefresh = function(r) REDRAWS[#REDRAWS + 1] = r and r[1] or "all" end } }
  local S = MasterOptions_Shared
  S.RefreshBagButtons(true); S.RefreshBagButtons(true); TIMERS[1]()
  S.RefreshBagButtons(true); S.RefreshBagButtons(); S.RefreshBagButtons(true); TIMERS[1]()
  S.RefreshBagButtons(true); TIMERS[1]()""")
check("Baganator redrawn once for each moment: icons only, everything when one asks for it, icons again", E("table.concat(REDRAWS, ' ')"), "3 all 3")
check.done()
