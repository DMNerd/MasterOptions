# CraftersJournal_BankMats: Store mats / Take mats under the bank window, as many of each material as Crafter's
# Journal's started routes and shopping lists still need (CraftersJournal_Keep's Need) - into the bank up to that
# less what's there, out of it what you don't carry; a stack split when only part of it goes.
import os as _os, sys as _sys; _sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))  # (run with -I)
from shared_lua import module_test, module_source, Checks
lua = module_test(_sys.argv[1]); check = Checks()
lua.execute(r'''
FR, TM, PRINTS, ERRS = {}, {}, {}, 0; function UnitName() return "Me" end; function GetRealmName() return "" end; function time() return 1000000 end
function MasterOptions_ReportError(_, _, e) ERRS = ERRS + 1; io.write("ERR ", tostring(e), "\n") end
function CreateFrame(kind, name) local f = { ev = {}, scripts = {} }; if name then _G[name] = f end
  function f:RegisterEvent(e) self.ev[e] = true end function f:SetScript(k, fn) self[k] = fn; self.scripts[k] = fn end
  for _, m in ipairs({ "SetSize", "SetText" }) do f[m] = function() end end
  function f:ClearAllPoints() self.point = nil end function f:SetPoint(...) self.point = { ... } end
  function f:SetParent(p) self.parent = p end function f:SetFrameLevel(l) self.level = l end
  function f:SetFrameStrata(s) self.strata = s end
  function f:Show() self.shown = true end function f:Hide() self.shown = false end
  FR[#FR+1] = f return f end
C_Timer = { After = function(d, fn) TM[#TM+1] = fn end }
function Run(n) for _ = 1, (n or 80) do local t = TM; TM = {}; for _, fn in ipairs(t) do fn() end end end
function Fire(e, ...) for _, f in ipairs(FR) do if f.ev[e] and f.OnEvent then f.OnEvent(f, e, ...) end end end
function InCombatLockdown() return COMBAT == true end
function print(s) PRINTS[#PRINTS+1] = s end
UIParent = {}
GameTooltip = { Hide = function() end }
Enum = { BankType = { Character = 0, Account = 2 } }
BankFrame = { IsVisible = function() return true end, GetActiveBankType = function() return 0 end }
-- what Crafter's Journal's plans need (CraftersJournal_Keep)
NEED = { [2589] = 30, [2321] = 12, [2996] = 5 }
REFRESHED = 0
MasterOptions_CraftersJournalKeep = { Need = function(id) return NEED[id] or 0 end, Refresh = function() REFRESHED = REFRESHED + 1 end }
-- bags (bag 0) and bank (bag -1): { itemID, count } per slot
function World(bags, bank) SLOTS = { [0] = {}, [-1] = {} }
  for i, e in ipairs(bags) do SLOTS[0][i] = { e[1], e[2] } end
  for i, e in ipairs(bank) do SLOTS[-1][i] = { e[1], e[2] } end
  SIZE = { [0] = 16, [-1] = 16 }; CURSOR = nil; PRINTS = {}; TM = {}
end
local function Count(id, where) local n = 0; for _, s in pairs(SLOTS[where]) do if s[1] == id then n = n + s[2] end end return n end
function Has(where) local t = {} for _, s in pairs(SLOTS[where]) do if s[2] > 0 then t[s[1]] = (t[s[1]] or 0) + s[2] end end
  local o = {} for id, n in pairs(t) do o[#o + 1] = id .. "x" .. n end table.sort(o) return table.concat(o, ",") end
local function Free(where) local n = 0; for i = 1, SIZE[where] do local s = SLOTS[where][i]; if not s or s[2] == 0 then n = n + 1 end end return n end
local function Put(where, id, n)   -- (the game: onto a stack of it with room, else a free slot)
  for i = 1, SIZE[where] do local s = SLOTS[where][i]; if s and s[1] == id and s[2] > 0 and s[2] + n <= 20 then s[2] = s[2] + n; return end end
  for i = 1, SIZE[where] do local s = SLOTS[where][i]; if not s or s[2] == 0 then SLOTS[where][i] = { id, n }; return end end
end
C_Item = { GetItemCount = function(id, withBank) return Count(id, 0) + (withBank and Count(id, -1) or 0) end,
           GetItemMaxStackSizeByID = function() return 20 end }
C_Container = {
  GetContainerNumSlots = function(b) return SIZE[b] or 0 end,
  GetContainerItemInfo = function(b, i) local s = SLOTS[b] and SLOTS[b][i]; if s and s[2] > 0 then return { itemID = s[1], stackCount = s[2] } end end,
  GetContainerNumFreeSlots = function(b) if SLOTS[b] then return Free(b), 0 end return 0, 0 end,
  UseContainerItem = function(b, i) local s = SLOTS[b][i]; Put(b == 0 and -1 or 0, s[1], s[2]); s[2] = 0 end,
  SplitContainerItem = function(b, i, n) local s = SLOTS[b][i]; s[2] = s[2] - n; CURSOR = { s[1], n } end,
  PickupContainerItem = function(b, i) if CURSOR then local s = SLOTS[b][i]
    if s and s[2] > 0 then s[2] = s[2] + CURSOR[2] else SLOTS[b][i] = { CURSOR[1], CURSOR[2] } end; CURSOR = nil end end,
}
function CursorHasItem() return CURSOR ~= nil end
function ClearCursor() CURSOR = nil end
NUM_BAG_SLOTS, NUM_BANKBAGSLOTS = 0, 0
function Click(name) PRINTS = {}; _G[name].scripts.OnClick(); Run() end
''')
lua.eval("function(s) local f, e = load(s, '=cjbank'); if not f then error(e) end; return f end")(module_source(_sys.argv[1]))("MasterOptions_CraftersJournal_BankMats")
L, E = lua.execute, lua.eval

# linen 2589 needed 30, thread 2321 needed 12
L('World({}, {}); Fire("BANKFRAME_OPENED"); Run()')
check("Take mats at the bank (no Store mats: Deposit Reagents puts materials away)", (E("MasterOptionsTakeMats.shown"), E("MasterOptionsStoreMats")), (True, None))
check("...under the game's bank window, above the action bars", (E("MasterOptionsTakeMats.point[2] == BankFrame"), E("MasterOptionsTakeMats.strata")), (True, "HIGH"))
# the game's bank window on the account's bank: its tabs are looked in, not yours
L('''ASKED = nil; BankFrame.GetActiveBankType = function() return 2 end
  C_Bank = { FetchPurchasedBankTabIDs = function(t) ASKED = t; return {} end }; Click("MasterOptionsTakeMats")''')
check("the account's bank open in the game's window: taken from that one", E("ASKED"), 2)
L("C_Bank = nil; BankFrame.GetActiveBankType = function() return 0 end")
L(r'''Fire("BANKFRAME_CLOSED")
  -- Baganator's bank window, its Deposit Reagents in the bottom bar
  BankFrame.IsVisible = function() return false end
  DEP = { IsVisible = function() return true end, GetParent = function() return VIEW end, GetFrameStrata = function() return "MEDIUM" end, GetFrameLevel = function() return 7 end }
  VIEW = { DepositReagentsButton = DEP }
  BAGWIN = { IsVisible = function() return true end, GetChildren = function() return VIEW end }
  Baganator = { API = { Skins = { GetCurrentSkin = function() return "blizzard" end } } }
  Baganator_SingleViewBankViewFrameblizzard = BAGWIN
  Fire("BANKFRAME_OPENED"); Run()''')
check("Baganator's bank: right of Deposit Reagents, in its bar", (E("MasterOptionsTakeMats.point[1]"), E("MasterOptionsTakeMats.point[2] == DEP"), E("MasterOptionsTakeMats.parent == VIEW"), E("MasterOptionsTakeMats.level")), ("LEFT", True, True, 8))
L('Fire("BANKFRAME_CLOSED"); Baganator = nil; BankFrame.IsVisible = function() return true end; Fire("BANKFRAME_OPENED"); Run()')
L('World({ { 2589, 5 } }, { { 2589, 20 }, { 2321, 20 }, { 2592, 8 } }); Click("MasterOptionsTakeMats")')
check("Take mats: what they need and you don't carry - 20 linen (25 still short), 12 thread; not the wool",
      (E('Has(0)'), E('Has(-1)')), ("2321x12,2589x25", "2321x8,2592x8"))
L('World({}, { { 2592, 8 } }); Click("MasterOptionsTakeMats")')
check("nothing needed in the bank: says so", "nothing your Crafter's Journal plans need" in (E("PRINTS[1]") or ""), True)
L('World({}, { { 2589, 20 } }); SIZE[0] = 0; Click("MasterOptionsTakeMats")')
check("bags full: nothing taken, says so", (E('Has(-1)'), "bags are full" in (E("PRINTS[1]") or "")), ("2589x20", True))
L('World({}, { { 2589, 20 } }); COMBAT = true; Click("MasterOptionsTakeMats"); COMBAT = false')
check("in a fight: nothing moves", E('Has(0)'), "")
L('World({}, { { 2589, 20 } }); CURSOR = { 1, 1 }; Click("MasterOptionsTakeMats")')
check("something on the cursor: nothing moves", E('Has(-1)'), "2589x20")
L('local k = MasterOptions_CraftersJournalKeep; MasterOptions_CraftersJournalKeep = nil; World({}, { { 2589, 20 } }); Click("MasterOptionsTakeMats"); MasterOptions_CraftersJournalKeep = k')
check("CraftersJournal_Keep off: nothing moves, says which module to turn on", (E('Has(-1)'), "CraftersJournal_Keep" in (E("PRINTS[1]") or "")), ("2589x20", True))
L('Fire("BANKFRAME_CLOSED"); BankFrame.IsVisible = function() return LATE end; Fire("BANKFRAME_OPENED"); Run(1); LATE = true; Run()')
check("a bank window that shows late: the button still comes", E("MasterOptionsTakeMats.shown"), True)
L('Fire("BANKFRAME_CLOSED")')
check("bank closed: the button goes", E("MasterOptionsTakeMats.shown"), False)
check("no errors", E("ERRS"), 0)
# Crafter's Journal counts your bank: its own step, switched off in it, with Syndicator's record
L('''
  UnitName = function() return "Me" end; GetRealmName = function() return "" end; NOW = 1000000; time = function() return NOW end
  REFRESHES = 0
  function Assistant(on) return { BANK = on, BankCount = function() return 0 end, BankOpen = function() return "its own" end,
    TakeFromBank = function() OWN = true end, Refresh = function() REFRESHES = REFRESHES + 1 end } end
  CraftersJournal = { Data = {}, db = {}, Assistant = Assistant(false) }
  A = CraftersJournal.Assistant
  QuestieLoader = { ImportModule = function(_, n) return n == "Townsfolk" and { townsfolk = { Banker = { 2455, 2456 } } } or nil end }
  MasterOptions_CraftersJournalBank.Refresh()
''')
check("without Syndicator: Crafter's Journal's bank step stays off", (E("A.BANK"), E("A.BankCount(2589)")), (False, 0))
L('''Syndicator = { API = { GetCurrentCharacter = function() return "Me" end, GetInventoryInfoByItemID = function(id)
    return { warband = { 5 }, characters = { { character = "Me", realmNormalized = "", bank = id == 2589 and 30 or 0 }, { character = "Alt", bank = 99 } } } end } }
  MasterOptions_CraftersJournalBank.Refresh()''')
check("with it: on, your bank and the account's counted (not an alt's)", (E("A.BANK"), E("A.BankCount(2589)")), (True, 35))
check("...the nearest banker from Questie's list", E("CraftersJournal.Data.Bankers[1]"), 2455)
L('Fire("BANKFRAME_CLOSED"); N = REFRESHES')
check("away from the bank: not open", E("A.BankOpen()"), False)
L('World({}, { { 2589, 20 }, { 2589, 20 }, { 2321, 5 } }); Fire("BANKFRAME_OPENED"); Run()')
check("the bank open: said so, its steps worked out again", (E("A.BankOpen()"), E("REFRESHES > N")), (True, True))
L("PRINTS = {}; A.TakeFromBank({ { itemID = 2589, quantity = 25 }, { itemID = 4306, quantity = 3 } }); Run()")
check("its step's click: what it asks for, a stack split, nothing else", (E("Has(0)"), E("Has(-1)")), ("2589x25", "2321x5,2589x15"))
check("...what this bank tab doesn't have: said", any("3 more should be in your other bank" in (E("PRINTS[%d]" % n) or "") for n in range(1, 4)), True)
# its Shopping list: what's in the bank isn't left to buy, the rows say so (the tab, and the panel at the auction house)
L('''
  function hooksecurefunc(t, k, fn) local o = t[k]; t[k] = function(...) o(...); fn(...) end end
  local function It(id, need, unit, source) return { it = { itemID = id, need = need, unit = unit, source = source }, bought = 0, left = need } end
  function NewStatus() return { cost = 20 * 10 + 40 * 10 + 8 * 2 + 5 * 1, total = 4, done = 0,
    bySource = { ah = { total = 3, done = 0, cost = 616 }, vendor = { total = 1, done = 0, cost = 5 } },
    lists = { { cost = 221, items = { It(2589, 20, 10, "ah"), It(2321, 5, 1, "vendor"), It(4306, 8, 2, "ah") } }, { cost = 400, items = { It(2589, 40, 10, "ah") } } } } end
  CraftersJournal = { Data = {}, db = {}, SEP = " / ", Assistant = Assistant(false), shoppingPage = {},
    Shopping = { Status = function() return NewStatus() end }, UI = { RenderLines = function(page, lines) DRAWN = lines end } }
  local function Row(line) local r = { line = line, sub = {}, value = {} }
    for _, k in ipairs({ "sub", "value" }) do r[k].SetText = function(self, t) self.text = t end end
    function r:IsShown() return true end return r end
  function CraftersJournal:RenderShopping()
    local st, lines, ah = self.Shopping.Status(), {}, {}
    for _, s in ipairs(st.lists) do
      lines[#lines + 1] = { section = "list" }
      for _, e in ipairs(s.items) do
        local line = { item = e.it.itemID, sub = "price", value = e.left == 0 and "tick" or tostring(e.left) }
        lines[#lines + 1] = line
        if e.it.source == "ah" then ah[#ah + 1] = Row(line) end
      end
      lines[#lines + 1] = { total = true, item = nil }
    end
    MINI = { rows = ah, IsShown = function() return true end }
    self.UI.RenderLines(self.shoppingPage, lines)
  end
  function CraftersJournal.ShoppingMini() return MINI end
''')
L("FIRST = MasterOptions_CraftersJournalBank"); src = module_source(_sys.argv[1])
lua.eval("function(s) return load(s, '=bank2') end")(src)("MasterOptions_CraftersJournal_BankMats")
L("local all = Syndicator.API.GetInventoryInfoByItemID; Syndicator.API.GetInventoryInfoByItemID = function(id) local i = all(id); i.characters[2] = nil; return i end")
L("ST = CraftersJournal.Shopping.Status()")  # (the bank: 35 linen, 5 of everything on the account's)
check("Shopping list: left to buy, less the bank; a material on two lists shares it",
      E("(function() local o = {} for _, s in ipairs(ST.lists) do for _, r in ipairs(s.items) do o[#o + 1] = r.left .. '+' .. (r.moBank or 0) end end return table.concat(o, ' ') end)()"),
      "0+20 0+5 3+5 25+15")
check("...what's left costs, and what there is to buy at the auction house", (E("ST.cost"), E("ST.lists[1].cost"), E("ST.bySource.ah.cost"), E("ST.bySource.ah.total"), E("ST.done")), (256, 6, 256, 2, 0))
L("CraftersJournal:RenderShopping()")
check("...the rows say so: all in the bank (no tick), or beside the price", (E("DRAWN[2].sub .. '|' .. DRAWN[2].value"), E("DRAWN[4].sub .. '|' .. DRAWN[4].value")),
      ("|cff66ccff20 in your bank|r|", "|cff66ccff5 in your bank|r / price|3"))
check("...the panel at the auction house too (no vendor rows there)", (E("MINI.rows[1].sub.text"), E("MINI.rows[3].sub.text")), ("|cff66ccff20 in your bank|r", "|cff66ccff15 in your bank|r / price"))
# what your other characters have: a note on what's still to buy, named in its tooltip
L('''
  LOCALIZED_CLASS_NAMES_MALE = { WARRIOR = "Warrior" }
  Syndicator.API.GetInventoryInfoByItemID = function(id, _, faction)
    local c = { { character = "Me", realmNormalized = "", bags = 1, bank = id == 2589 and 30 or 0 } }
    if id == 4306 then c[2] = { character = "Small", realmNormalized = "", className = "MAGE", bags = 2 }
      c[3] = { character = "Big One", realmNormalized = "", className = "WARRIOR", bags = 10, bank = 25, mail = 5 } end
    return { warband = { 5 }, characters = c } end
  CraftersJournal:RenderShopping()
''')
check("your other characters: the one with the most, how many more have some; not taken off",
      (E("DRAWN[4].sub"), E("DRAWN[4].value"), E("DRAWN[2].sub")),
      ("|cff66ccff5 in your bank|r / |cffffd10040 on your Warrior (+1)|r / price", "3", "|cff66ccff20 in your bank|r"))
check("...in the auction house's panel too", E("MINI.rows[2].sub.text"), "|cff66ccff5 in your bank|r / |cffffd10040 on your Warrior (+1)|r / price")
check("...all of them, the most first", E("(function() local o = {} for _, a in ipairs(MasterOptions_Shared.AltCounts(4306)) do o[#o + 1] = a.name .. a.count end return table.concat(o, ' ') end)()"), "Big One40 Small2")
L("MasterOptionsDB.cjBank = false; CraftersJournal:RenderShopping()")
check("...the row off: as Crafter's Journal has it", E("DRAWN[2].sub .. '|' .. DRAWN[2].value"), "price|20")
L("MasterOptionsDB.cjBank = nil; CraftersJournal = { Assistant = A }; MasterOptions_CraftersJournalBank = FIRST")
L("NOW = NOW + 3 * 86400 + 10")
check("when the bank was last open here", E("MasterOptions_Shared.BankSeenText()"), "3 days ago")
L("MasterOptionsDB.cjBank = false; MasterOptions_CraftersJournalBank.Refresh(); A.TakeFromBank({})")
check("the row off: as Crafter's Journal has it", (E("A.BANK"), E("A.BankCount(2589)"), E("A.BankOpen()"), E("OWN")), (False, 0, "its own", True))
check("no errors", E("ERRS"), 0)
check.done()
