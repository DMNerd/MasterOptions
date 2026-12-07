# CraftersJournal_VendorSell: at a vendor, what Crafter's Journal's Inventory sends to the vendor whole goes on
# GearMatic's "always sell" list for that visit and into its sell pass - on by default (Goods); never what it keeps
# some of, puts on the auction house, nor anything protected - its verdict followed as the bag icon shows it (no
# second guess by Auctionator's price or its "no price" note); gear only in "Goods and gear", never kept
# gear; the marks taken off when the vendor closes; /mo cjvendor explains.
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (run with -I: shared_lua beside this file)
from shared_lua import module_test, module_source, fake_frames, Checks
cjv = module_test(sys.argv[1])
fake_frames(cjv, timers_now=True)
check = Checks()
cjv.execute(r'''
  OUT = {}
  function print(s) OUT[#OUT + 1] = s end
  function GetTime() return 100 end
  -- bag 0, one slot each
  BAG = {
    { itemID = 2589, hyperlink = "item:2589", quality = 1, stackCount = 5 },   -- linen: all to the vendor
    { itemID = 2589, hyperlink = "item:2589", quality = 1, stackCount = 3 },   -- (a second stack of it)
    { itemID = 2321, hyperlink = "item:2321", quality = 1, stackCount = 8 },   -- thread: keep some for a route
    { itemID = 2592, hyperlink = "item:2592", quality = 1, stackCount = 4 },   -- wool: auction house
    { itemID = 4306, hyperlink = "item:4306", quality = 1, stackCount = 2 },   -- silk: no auction price (Crafter's Journal says vendor all the same)
    { itemID = 3300, hyperlink = "item:3300", quality = 0, stackCount = 1 },   -- a grey
    { itemID = 765,  hyperlink = "item:765",  quality = 1, stackCount = 6 },   -- herb: GearMatic's never-sell
    { itemID = 2488, hyperlink = "item:2488", quality = 2, stackCount = 1 },   -- a sword (gear)
    { itemID = 2961, hyperlink = "item:2961", quality = 2, stackCount = 1 },   -- boots (gear, kept: an upgrade)
    { itemID = 2996, hyperlink = "item:2996", quality = 1, stackCount = 2 },   -- bolt: a shopping list needs it
    { itemID = 4234, hyperlink = "item:4234", quality = 1, stackCount = 3 },   -- leather: Crafter's Journal says vendor, Auctionator pays 4x (overruled: auction)
  }
  GEAR = { [2488] = true, [2961] = true }
  C_Container = {
    GetContainerNumSlots = function(b) return b == 0 and #BAG or 0 end,
    GetContainerItemInfo = function(b, s) return b == 0 and BAG[s] or nil end }
  C_Item = { IsEquippableItem = function(l) return GEAR[tonumber(l:match("%d+"))] == true end }
  MasterOptions_GearKeeps = function(l) if l == "item:2961" then return true, "Pawn: an upgrade" end return false end
  E = function(id, t) t.itemID = id; return t end
  ENTRIES = {
    E(2589, { count = 8, keep = 0, vendorN = 8, ahN = 0, vendorUnit = 10 }),
    E(2321, { count = 8, keep = 3, vendorN = 5, ahN = 0 }),
    E(2592, { count = 4, keep = 0, vendorN = 0, ahN = 4 }),
    E(4306, { count = 2, keep = 0, vendorN = 2, ahN = 0, noAH = true }),
    E(3300, { count = 1, keep = 0, vendorN = 1, ahN = 0 }),
    E(765,  { count = 6, keep = 0, vendorN = 6, ahN = 0 }),
    E(2488, { count = 1, keep = 0, vendorN = 1, ahN = 0 }),
    E(2961, { count = 1, keep = 0, vendorN = 1, ahN = 0 }),
    E(2996, { count = 2, keep = 0, vendorN = 2, ahN = 0 }),
    E(4234, { count = 3, keep = 0, vendorN = 3, ahN = 0, vendorUnit = 15 }),
  }
  -- (a fresh list each time, as Crafter's Journal's Inventory:List builds one)
  CraftersJournal = { db = {}, Inventory = { List = function()
    local out = {}
    for _, e in ipairs(ENTRIES) do local c = {}; for k, v in pairs(e) do c[k] = v end; out[#out + 1] = c end
    return out
  end } }
  MasterOptions_CraftersJournalKeep = { IsNeeded = function(id) return id == 2996 end }
  -- GearMatic: Sell junk on, its sell pass and queue
  PASSES, QUEUE = 0, {}
  GearMaticDB = { sellIgnore = { [765] = true }, sellMark = { [9999] = true } }
  GearMatic = { db = { profile = { autoSellJunk = true } },
    VendorAutomation = { SellJunk = function() PASSES = PASSES + 1 end, _Queue = function() return QUEUE end } }
  MasterOptionsDB = {}
  Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function(_, id) return ({ [4234] = 60, [2589] = 5 })[id] end } } }
  function Marked() local t = {} for id in pairs(GearMaticDB.sellMark) do t[#t + 1] = id end table.sort(t) return table.concat(t, ",") end
  function Queued() local t = {} for _, q in ipairs(QUEUE) do t[#t + 1] = q.itemID .. "@" .. q.slot end return table.concat(t, ",") end
''')
cjv.eval("function(s) local f, e = load(s, '=cjvendor'); if not f then error(e) end; return f end")(module_source(sys.argv[1]))("MasterOptions_CraftersJournal_VendorSell")
E, L = cjv.eval, cjv.execute

L('MasterOptionsDB.cjVendorSell = "off"; Fire("MERCHANT_SHOW")')
check("Off (your choice): nothing marked, no sell pass", (E("Marked()"), E("PASSES")), ("9999", 0))
L('Fire("MERCHANT_CLOSED"); MasterOptionsDB.cjVendorSell = nil; Fire("MERCHANT_SHOW")')
check("Goods, the default (nothing chosen): what goes to the vendor whole - linen (both stacks), the unpriced silk; not kept-some, auction, grey, never-sell, gear, needed, nor the leather Auctionator clearly prices higher",
      E("Marked()"), "2589,4306,9999")
check("...GearMatic's sell pass run, the stacks in its queue", (E("PASSES"), E("Queued()")), (1, "2589@1,2589@2,4306@5"))
L('Fire("MERCHANT_CLOSED")')
check("vendor closed: our marks off again, yours kept", E("Marked()"), "9999")
L('MasterOptionsDB.cjVendorSell = "all"; QUEUE = {}; Fire("MERCHANT_SHOW")')
check("Goods and gear: the sword too, not the kept boots", E("Marked()"), "2488,2589,4306,9999")
L('Fire("MERCHANT_CLOSED"); GearMatic.db.profile.autoSellJunk = false; PASSES = 0; Fire("MERCHANT_SHOW")')
check("GearMatic's Sell junk off: nothing sold", (E("Marked()"), E("PASSES")), ("9999", 0))
L('GearMatic.db.profile.autoSellJunk = true; Fire("MERCHANT_CLOSED"); OUT = {}; MasterOptions_CraftersJournalVendorSell.Explain()')
explain = "\n".join(E("table.concat(OUT, '\\n')").split("\n"))
check("/mo cjvendor: each item, sold or why not",
      ("item:2589 x8 - |cff40ff40sold" in explain, "keeps some for a route" in explain, "item:4306 x2 - |cff40ff40sold" in explain,
       "GearMatic's never-sell" in explain, "kept gear - Pawn: an upgrade" in explain, "plans need it" in explain, "Auctionator pays more" in explain),
      (True, True, True, True, True, True, True))
# a quest needs it (GearMatic's word: Crafter's Journal doesn't know, and a marked item isn't asked about again)
L("""GearMatic.BestGold = { KeptOnPurpose = function(link, bag, slot) if link == "item:4306" then return "needed for a quest" end end }
  MasterOptionsDB.cjVendorSell = nil; MasterOptions_Shared.CraftersJournalBagsChanged(); QUEUE = {}; Fire("MERCHANT_SHOW")""")
check("an item a quest needs: not marked, not sold", (E("Marked()"), "4306" in E("Queued()")), ("2589,9999", False))
check("...nor greyed as junk", E("MasterOptions_CraftersJournalVendorSell.WouldSell(0, 5, 4306)"), False)
L("GearMatic.BestGold = nil; Fire('MERCHANT_CLOSED')")
# one item ID, two suffixes: GearMatic sells by ID, so neither goes while one is kept
L("""BAG[12] = { itemID = 2488, hyperlink = "item:2488::::::99", quality = 2, stackCount = 1 }
  local keeps = MasterOptions_GearKeeps; MasterOptions_GearKeeps = function(l) if l == "item:2488::::::99" then return true, "an upgrade" end return keeps(l) end
  MasterOptionsDB.cjVendorSell = "all"; MasterOptions_Shared.CraftersJournalBagsChanged(); QUEUE = {}; Fire("MERCHANT_SHOW")""")
check("two swords of one ID, the second an upgrade: neither sold", (E("Marked()"), "2488" in E("Queued()")), ("2589,4306,9999", False))
check("...nor either greyed as junk", (E("MasterOptions_CraftersJournalVendorSell.WouldSell(0, 8, 2488)"), E("MasterOptions_CraftersJournalVendorSell.WouldSell(0, 12, 2488)")), (False, False))
L("BAG[12] = nil; Fire('MERCHANT_CLOSED'); MasterOptions_Shared.CraftersJournalBagsChanged()")
# Baganator's junk (GearMatic_Baganator's plugin asks): what will be sold is junk - greyed out with the coin
L('MasterOptionsDB.cjVendorSell = nil')
check("will be sold - Baganator's junk: the linen and the unpriced silk yes; the wool (auction), the needed bolt no",
      (E("MasterOptions_CraftersJournalVendorSell.WouldSell(0, 1, 2589)"), E("MasterOptions_CraftersJournalVendorSell.WouldSell(0, 5, 4306)"),
       E("MasterOptions_CraftersJournalVendorSell.WouldSell(0, 4, 2592)"), E("MasterOptions_CraftersJournalVendorSell.WouldSell(0, 10, 2996)")),
      (True, True, False, False))
check("...not in the bank, nor with the selling Off",
      (E("MasterOptions_CraftersJournalVendorSell.WouldSell(-1, 1, 2589)"),
       E("(function() MasterOptionsDB.cjVendorSell = 'off'; local r = MasterOptions_CraftersJournalVendorSell.WouldSell(0, 1, 2589); MasterOptionsDB.cjVendorSell = nil; return r end)()")),
      (False, False))
# Never auto-sell crafting materials (on by default): linen, silk, leather are trade goods (class 7) - none sold
L('''MasterOptions_Shared.GetItemInfoInstant = function(id) return id, "", "", "", 0, (id == 2589 or id == 4306 or id == 4234) and 7 or 15 end
     MasterOptionsDB = {}; MasterOptions_Shared.CraftersJournalBagsChanged(); QUEUE = {}; Fire("MERCHANT_SHOW")''')
check("Never auto-sell crafting materials: the trade goods aren't sold", E("Marked()"), "9999")
check("...and aren't greyed as junk in the bags", E("MasterOptions_CraftersJournalVendorSell.WouldSell(0, 1, 2589)"), False)
L('Fire("MERCHANT_CLOSED"); MasterOptionsDB.keepMats = false; MasterOptions_Shared.CraftersJournalBagsChanged(); Fire("MERCHANT_SHOW")')
check("...off: sold as Crafter's Journal says", E("Marked()"), "2589,4306,9999")
L('Fire("MERCHANT_CLOSED"); MasterOptionsDB = {}')
# Auctionator's price beats Crafter's Journal's vendor: the leather (vendor 15, Auctionator 60 -> 57 after the cut)
L('MasterOptions_Shared.GetItemInfoInstant = nil; MasterOptions_Shared.CraftersJournalBagsChanged()')
check("leather: counted as an auction house item (icon, tooltip and selling agree)",
      E("(function() local e = MasterOptions_Shared.CraftersJournalBags()[4234]; return MasterOptions_Shared.CraftersJournalVerdict(e) .. ' ' .. e.ahN .. ' ' .. e.ahUnit end)()"),
      "auction 3 57")
check("...linen (Auctionator 5, vendor 10) stays the vendor's",
      E("MasterOptions_Shared.CraftersJournalVerdict(MasterOptions_Shared.CraftersJournalBags()[2589])"), "vendor")
L('MasterOptionsDB.aucBeatsVendor = false; MasterOptions_Shared.CraftersJournalBagsChanged(); QUEUE = {}; Fire("MERCHANT_SHOW")')
check("...the row off: Crafter's Journal's vendor again, and sold", E("Marked()"), "2589,4234,4306,9999")
L('Fire("MERCHANT_CLOSED"); MasterOptionsDB = {}; MasterOptions_Shared.CraftersJournalBagsChanged()')
# a week-old Auctionator price isn't trusted
L('Auctionator.API.v1.GetAuctionAgeByItemID = function(_, id) return 9 end; MasterOptions_Shared.CraftersJournalBagsChanged()')
check("...an Auctionator price over a week old: Crafter's Journal's vendor stands",
      E("MasterOptions_Shared.CraftersJournalVerdict(MasterOptions_Shared.CraftersJournalBags()[4234])"), "vendor")
L('Auctionator.API.v1.GetAuctionAgeByItemID = nil; MasterOptions_Shared.CraftersJournalBagsChanged()')
L('GearMaticDB.moSell = { [2589] = true }; GearMaticDB.sellMark[2589] = true; Fire("PLAYER_LOGIN")')
check("a visit cut short (a disconnect): its marks off at the next login", E("Marked()"), "9999")
check("no errors", E("ERRS"), 0)
check.done()
