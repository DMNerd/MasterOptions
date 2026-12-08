# NeverSell: one never-sell list kept the same in GearMatic (sellIgnore) and DeleteCheapestItem (IgnoredItems, per
# character) - both ways, our own modules' automatic entries (and the retired Mastercraft_Keep's) left out.
import sys
src = open(sys.argv[1], encoding="utf-8").read()
import os as _os, sys as _sys; _sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))  # (run with -I)
from shared_lua import module_test; lua = module_test(_sys.argv[1])
lua.execute(r'''
  FRAMES, TIMERS, TICKERS = {}, {}, {}
  function CreateFrame() local f = { RegisterEvent = function() end, SetScript = function(self, k, fn) self[k] = fn end }; FRAMES[#FRAMES + 1] = f; return f end
  C_Timer = { After = function(d, fn) TIMERS[#TIMERS + 1] = fn end, NewTicker = function(d, fn) TICKERS[#TICKERS + 1] = fn end }
  function RunTimers() local t = TIMERS; TIMERS = {}; for _, fn in ipairs(t) do fn() end end
  function Fire(ev) for _, f in ipairs(FRAMES) do if f.OnEvent then f.OnEvent(f, ev) end end end
  function Tick() for _, fn in ipairs(TICKERS) do fn() end end
  function InCombatLockdown() return false end
  CHAR = "Testchar Alpha"
  function UnitName() local a, b = CHAR:match("^(%S+) (%S+)$"); return a, b end
  LOADED = { GearMatic = true, DeleteCheapestItem = true, CraftersJournal = true }
  C_AddOns = { IsAddOnLoaded = function(n) return LOADED[n] == true end }
  REFRESHED = 0
  GearMatic = { RefreshSellIgnoreSurfaces = function() REFRESHED = REFRESHED + 1 end }
  -- 101, 201: yours in GearMatic; 102: the retired Mastercraft_Keep's automatic entry
  GearMaticDB = { sellIgnore = { [101] = true, [102] = true, [201] = true }, moKeep = { [102] = true } }
  -- 801: yours in Crafter's Journal; 6256: a tool you sell there (false: not an entry)
  CraftersJournalDB = { neverSell = { [801] = true, [6256] = false } }
  -- 301: yours in DeleteCheapestItem; 302: the Protect module's automatic entry
  CHARDB = { ["Testchar Alpha"] = { IgnoredItems = { 301, 302 }, moProtected = { [302] = true } },
             ["Testchar Beta"] = { IgnoredItems = { 401 } } }
  DCI_CharDB = CHARDB[CHAR]
  function Has(list, id) for _, v in ipairs(list) do if v == id then return true end end return false end
  function Everywhere(id)
    return GearMaticDB.sellIgnore[id] == true and Has(DCI_CharDB.IgnoredItems, id) and CraftersJournalDB.neverSell[id] == true
  end
  function Nowhere(id)
    return not GearMaticDB.sellIgnore[id] and not Has(DCI_CharDB.IgnoredItems, id) and CraftersJournalDB.neverSell[id] == nil
  end
  function Login(char) CHAR = char; DCI_CharDB = CHARDB[char]; Fire("PLAYER_LOGIN"); RunTimers() end
''')
lua.execute('CORNER, BAGREFRESH = {}, 0; Baganator = { API = { RegisterCornerWidget = function(label, id, onUpdate, onInit, pos) CORNER[id] = { onUpdate = onUpdate, pos = pos } end, RequestItemButtonsRefresh = function() BAGREFRESH = BAGREFRESH + 1 end } }')
lua.eval("function(s) return load(s, '=p') end")(src)("MasterOptions_NeverSell")
L, E = lua.execute, lua.eval
res = {}
L('SAID = {}; function print(...) SAID[#SAID + 1] = table.concat({ ... }, " ") end')
def said(): s = "\n".join(lua.eval("SAID").values()); lua.execute("SAID = {}"); return s
L('Login("Testchar Alpha")')
res["looked at by one timer, nothing every frame"] = E("#TICKERS == 1 and FRAMES[1].OnUpdate == nil")
res["first sync (lists seen for the first time): nothing said"] = said() == ""
res["first sync: union of your entries, everywhere"] = E("Everywhere(101) and Everywhere(201) and Everywhere(301) and Everywhere(801)")
res["Crafter's Journal's 'do sell this tool' (false) not an entry, left alone"] = E("MasterOptionsDB.neverSell[6256] == nil and CraftersJournalDB.neverSell[6256] == false and not GearMaticDB.sellIgnore[6256]")
res["Keep's and Protect's automatic entries not taken in"] = E("MasterOptionsDB.neverSell[102] == nil and MasterOptionsDB.neverSell[302] == nil and not Has(DCI_CharDB.IgnoredItems, 102) and not GearMaticDB.sellIgnore[302]")
res["their automatic entries left where they were"] = E("GearMaticDB.sellIgnore[102] == true and GearMaticDB.moKeep[102] == true and Has(DCI_CharDB.IgnoredItems, 302)")
res["GearMatic's surfaces refreshed after a change"] = E("REFRESHED > 0")
L('GearMaticDB.sellIgnore[500] = true; Tick()')
res["added in GearMatic -> everywhere"] = E("Everywhere(500)")
s = said()
res["...and said: put on in GearMatic, also in the others"] = (
    "item 500 put on the never-sell list in GearMatic - also in Crafter's Journal and DeleteCheapestItem" in s)
L('GearMaticDB.sellIgnore[201] = nil; Tick()')
res["removed in GearMatic -> removed everywhere"] = E("Nowhere(201) and MasterOptionsDB.neverSell[201] == nil")
res["...and said: taken off in GearMatic, also from the other"] = (
    "item 201 taken off the never-sell list in GearMatic - also from Crafter's Journal and DeleteCheapestItem" in said())
L('for i = #DCI_CharDB.IgnoredItems, 1, -1 do if DCI_CharDB.IgnoredItems[i] == 101 then table.remove(DCI_CharDB.IgnoredItems, i) end end; Tick()')
res["removed in DeleteCheapestItem -> removed everywhere"] = E("Nowhere(101)")
s = said()
res["...and said: taken off in DeleteCheapestItem"] = "item 101 taken off the never-sell list in DeleteCheapestItem" in s
L('MasterOptions_NeverSell.Set(600, true)')
res["/mo never <item> -> everywhere at once"] = E("Everywhere(600)")
res["...nothing more said for it (the command says it itself)"] = said() == ""
L('MasterOptions_NeverSell.Set(102, true)')
res["you add Keep's item yourself: yours now (Keep lets go of it)"] = E("Everywhere(102) and GearMaticDB.moKeep[102] == nil")
L('MasterOptions_NeverSell.Set(600, false)')
res["/mo never remove -> gone everywhere"] = E("Nowhere(600)")
res["Baganator lock: first in the top right, on listed items only"] = (E("CORNER.masteroptions_never_sell.pos.corner .. CORNER.masteroptions_never_sell.pos.priority") == "top_right1"
    and E("CORNER.masteroptions_never_sell.onUpdate(nil, { itemID = 500 })") is True and E("CORNER.masteroptions_never_sell.onUpdate(nil, { itemID = 600 })") is False)
L("RunTimers()")  # (the shared refresh: a moment after the change)
res["Baganator refreshed when the list changes"] = E("BAGREFRESH") > 0
L('Tick(); Tick()')
res["steady: nothing changes by itself"] = E("Everywhere(500) and Everywhere(102) and Everywhere(301) and Nowhere(201)")
# another character: its own DeleteCheapestItem list catches up; its own entry joins in
L('Login("Testchar Beta")')
res["other character: its list catches up and its entry (401) joins everywhere"] = E("Everywhere(500) and Everywhere(301) and Everywhere(401) and Nowhere(201)")
L('Login("Testchar Alpha")')
res["back on the first character: Beta's entry arrives in its list"] = E("Has(DCI_CharDB.IgnoredItems, 401)")
# DeleteCheapestItem 1.9's one-time migration replaces a character's list (schemaVersion appears): the entries
# that vanish must not be taken as removals everywhere
L('DCI_CharDB.IgnoredItems = { 301 }; DCI_CharDB.schemaVersion = 1; Tick()')
res["DeleteCheapestItem migration: its replaced list isn't read as removals"] = E("Everywhere(500) and Everywhere(102) and Everywhere(401) and Has(DCI_CharDB.IgnoredItems, 500)")
L('LOADED.DeleteCheapestItem = false; DCI_CharDB.IgnoredItems = { }; GearMaticDB.sellIgnore[700] = true; Tick()')
res["an addon not loaded is left alone (not wiped, not read)"] = E("GearMaticDB.sellIgnore[700] == true and GearMaticDB.sellIgnore[500] == true and next(DCI_CharDB.IgnoredItems) == nil")
# Extended Vendor Forever's blacklist (this character's): joins the list, and what's blacklisted there goes everywhere
L('LOADED.ExtendedVendorForever = true; EVF = { charBlacklist = { ["900"] = true }, InvalidateSellPreviews = function() end }; Tick()')
res["Extended Vendor: its blacklist gets the whole list"] = E("EVF.charBlacklist[500] == true and EVF.charBlacklist[700] == true")
res["...and its entry (a string key, as its Bags tab writes) goes everywhere"] = E("GearMaticDB.sellIgnore[900] == true and MasterOptionsDB.neverSell[900] == true")
L('EVF.charBlacklist[500] = nil; Tick()')
res["...taken off there: gone everywhere"] = E("GearMaticDB.sellIgnore[500] == nil and MasterOptionsDB.neverSell[500] == nil")
# an addon's settings reset (Extended Vendor's own Reset: a new, empty list) isn't you taking everything off
L('EVF.charDB = { blacklist = EVF.charBlacklist }; Tick(); MasterOptions_NeverSell.Sync()')
L('EVF.charBlacklist = {}; EVF.charDB = { blacklist = EVF.charBlacklist }; Tick()')
res["Extended Vendor reset: the list stays everywhere, and comes back there"] = E(
    "GearMaticDB.sellIgnore[700] == true and GearMaticDB.sellIgnore[900] == true and EVF.charBlacklist[700] == true and EVF.charBlacklist[900] == true")
res["...our mark isn't in its list"] = E("EVF.charBlacklist.moNeverSell == nil and EVF.charDB.moNeverSell == true")
L('GearMaticDB = { sellIgnore = {} }; Tick()')
res["GearMatic's saved settings gone: the same"] = E("GearMaticDB.sellIgnore[700] == true and MasterOptionsDB.neverSell[900] == true")
L('for id in pairs(GearMaticDB.sellIgnore) do GearMaticDB.sellIgnore[id] = nil end; Tick()')
res["GearMatic's own Clear (its list emptied, nothing reset): cleared everywhere"] = E("next(MasterOptionsDB.neverSell) == nil and next(EVF.charBlacklist) == nil")
for k, v in res.items():
    print(("ok   " if v else "FAIL ") + k)
print("ERRORS:", sum(1 for v in res.values() if not v))
