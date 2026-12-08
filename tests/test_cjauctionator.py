# CraftersJournal_Auctionator: what's still to buy on the auction house in Crafter's Journal's shopping list (its
# Shopping.Status: every list it shows, what's left of each item) as Auctionator's shopping list "Crafter's Journal" -
# exact names, how many, a max price where it has one; vendor buys left out; a button over the auction house, /mo cjlist.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (the tests' folder: run with -I)
import shared_lua
MODULE = sys.argv[1]
lua = shared_lua.module_test(MODULE)
shared_lua.fake_frames(lua, timers_now=True)
check = shared_lua.Checks()
lua.execute(r'''
  PRINTS = {}
  print = function(line) table.insert(PRINTS, line) end
  NAMES = { [2589] = "Linen Cloth", [2321] = "Fine Thread", [2996] = "Bolt of Linen Cloth", [4306] = "Silk Cloth" }
  C_Item = { GetItemNameByID = function(id) return NAMES[id] end }
  STATUS = { lists = {
    { items = {
      { it = { itemID = 2589, need = 40, source = "ah" }, left = 20 },
      { it = { itemID = 2321, need = 12, source = "vendor" }, left = 12 },      -- (bought at a vendor)
      { it = { itemID = 2996, need = 5, source = "ah" }, left = 0 } } },        -- (have them all)
    { items = {
      { it = { itemID = 2589, need = 10, source = "ah", max = 30 }, left = 10 }, -- (the same item, another list)
      { it = { itemID = 4306, need = 8, source = "ah" }, left = 8 },
      { it = { itemID = 9999, need = 2, source = "ah" }, left = 2 } } } } }    -- (no name yet)
  CraftersJournal = { Shopping = { Status = function() return STATUS end }, PlaceScanButtons = function() end }
  hooksecurefunc = function(t, k, fn) local o = t[k]; t[k] = function(...) o(...); fn(...) end end
  LISTS = {}
  Auctionator = { API = { v1 = {
    ConvertToSearchString = function(caller, t)
      assert(caller == "Master Options")
      return ('"%s"%s;q%d%s'):format(t.searchString, t.isExact and "!" or "", t.quantity or 0, t.maxPrice and (";max" .. t.maxPrice) or "") end,
    CreateShoppingList = function(caller, name, strings) LISTS[name] = table.concat(strings, " | ") end } } }
  -- the auction house and Crafter's Journal's buttons over it
  local function Frame() local f = { scripts = {}, shown = false }
    function f:SetSize() end function f:SetText(t) self.text = t end
    function f:SetScript(k, fn) self.scripts[k] = fn end
    function f:ClearAllPoints() self.point = nil end function f:SetPoint(...) self.point = { ... } end
    function f:Show() self.shown = true end function f:IsShown() return self.shown end
    function f:SetParent(p) self.parent = p end
    return f end
  AuctionHouseFrame = Frame()
  CraftersJournal.ahListButton = Frame(); CraftersJournal.ahListButton.shown = true
  local plain = CreateFrame
  CreateFrame = function(kind, name, parent, template) if kind == "Button" then local b = Frame(); if name then _G[name] = b end; return b end
    return plain(kind, name, parent, template) end
  GameTooltip = { Hide = function() end }
''')
lua.eval("function(s) local f, e = load(s, '=cjauc'); if not f then error(e) end; return f end")(shared_lua.module_source(MODULE))("MasterOptions_CraftersJournal_Auctionator")
E, L = lua.eval, lua.execute

L('Fire("AUCTION_HOUSE_SHOW")')
check("a To Auctionator button over the auction house, left of Crafter's Journal's Shopping list button",
      (E("MasterOptionsCJToAuctionator.shown"), E("MasterOptionsCJToAuctionator.point[2] == CraftersJournal.ahListButton")), (True, True))
L('MasterOptionsCJToAuctionator.scripts.OnClick()')
check("its click: Auctionator's list \"Crafter's Journal\" - exact names, what's left of each (one item's lists added up, its max price), not what's bought at a vendor nor what you have",
      E("LISTS[\"Crafter's Journal\"]"), '"Linen Cloth"!;q30;max30 | "Silk Cloth"!;q8')
check("...chat says how many, and that one hasn't its name yet", (lambda p: ("2 items" in p, "1 not yet" in p))(E("PRINTS[#PRINTS]") or ""), (True, True))
# what's in your bank (Syndicator's record) isn't bought again
L('''UnitName = function() return "Me" end; GetRealmName = function() return "" end; time = function() return 1000000 end
  MasterOptionsDB = { bankSeen = { ["Me-"] = 1000000 - 2 * 86400 } }
  BANK = { [2589] = 12, [4306] = 8 }
  Syndicator = { API = { GetCurrentCharacter = function() return "Me" end, GetInventoryInfoByItemID = function(id)
    return { characters = { { character = "Me", realmNormalized = "", bank = BANK[id] or 0 } } } end } }
  MasterOptions_CraftersJournalAuctionator.ToAuctionator()''')
check("in your bank: only the rest of the linen, no silk", E("LISTS[\"Crafter's Journal\"]"), '"Linen Cloth"!;q18;max30')
check("...chat says how many, and when the bank was open", "2 materials are in your bank (last opened here 2 days ago)" in (E("PRINTS[#PRINTS]") or ""), True)
L('MasterOptionsDB.cjBank = false; MasterOptions_CraftersJournalAuctionator.ToAuctionator()')
check("...the row off: all of it", E("LISTS[\"Crafter's Journal\"]"), '"Linen Cloth"!;q30;max30 | "Silk Cloth"!;q8')
L("Syndicator, MasterOptionsDB = nil, nil")
L('STATUS = { lists = { { items = { { it = { itemID = 2589, source = "ah" }, left = 0 } } } } }; LISTS = {}; MasterOptions_CraftersJournalAuctionator.ToAuctionator()')
check("nothing left to buy: no list made, says so", (E("LISTS[\"Crafter's Journal\"]"), "nothing left to buy" in (E("PRINTS[#PRINTS]") or "")), (None, True))
L('CraftersJournal.ahListButton.shown = false; Fire("AUCTION_HOUSE_SHOW")')
check("without Crafter's Journal's button: over the auction house's top right", E("MasterOptionsCJToAuctionator.point[2] == AuctionHouseFrame"), True)
# Auctionator's page (its Auctionator tab: Full Scan and Open Addon Options top right): Crafter's Journal's Scan and
# Shopping list buttons and To Auctionator, a row from its top left - again after Crafter's Journal places its own
L(r'''
  local function Btn() local b = { shown = true }
    function b:SetParent(p) self.parent = p end function b:ClearAllPoints() self.point = nil end
    function b:SetPoint(...) self.point = { ... } end function b:SetWidth(w) self.width = w end
    function b:IsShown() return self.shown end return b end
  CraftersJournalAHButton = Btn(); CraftersJournal.ahListButton = Btn()
  AuctionatorConfigFrame = { ScanButton = {}, OptionsButton = {} }
  Fire("AUCTION_HOUSE_SHOW")
''')
check("on Auctionator's page: Crafter's Journal's Scan from its top left, Shopping list, then To Auctionator",
      (E("CraftersJournalAHButton.parent == AuctionatorConfigFrame and CraftersJournalAHButton.point[1] == 'BOTTOMLEFT' and CraftersJournalAHButton.point[2] == AuctionatorConfigFrame"),
       E("CraftersJournal.ahListButton.point[2] == CraftersJournalAHButton and CraftersJournal.ahListButton.parent == AuctionatorConfigFrame"),
       E("MasterOptionsCJToAuctionator.point[2] == CraftersJournal.ahListButton")), (True, True, True))
L(r'''
  CraftersJournalAHButton:SetParent(AuctionHouseFrame); CraftersJournalAHButton:SetPoint("BOTTOMRIGHT", AuctionHouseFrame, "TOPRIGHT", 0, 2)
  CraftersJournal:PlaceScanButtons()
''')
check("...Crafter's Journal placing its buttons again: back on Auctionator's page", E("CraftersJournalAHButton.parent == AuctionatorConfigFrame"), True)
L(r'''HAD = { CraftersJournalAHButton, CraftersJournal.ahListButton }; CraftersJournalAHButton = nil
  MasterOptionsCJToAuctionator.parent = nil; Fire("AUCTION_HOUSE_SHOW")''')
check("...without Crafter's Journal's Scan button: the other two there",
      (E("CraftersJournal.ahListButton.point[2] == AuctionatorConfigFrame"), E("MasterOptionsCJToAuctionator.parent == AuctionatorConfigFrame")), (True, True))
L('CraftersJournal.ahListButton = nil; Fire("AUCTION_HOUSE_SHOW")')
check("...without both: To Auctionator alone", E("MasterOptionsCJToAuctionator.point[2] == AuctionatorConfigFrame"), True)
L("CraftersJournalAHButton, CraftersJournal.ahListButton = HAD[1], HAD[2]")
L('CraftersJournal.Shopping.Status = function() error("boom") end; MasterOptions_CraftersJournalAuctionator.ToAuctionator()')
check("Crafter's Journal failing: says it couldn't be read, no error", ("couldn't be read" in (E("PRINTS[#PRINTS]") or ""), E("ERRS")), (True, 0))
check.done()
