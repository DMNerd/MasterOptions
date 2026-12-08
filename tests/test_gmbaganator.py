# GearMatic_Baganator: Baganator's junk coin on exactly what GearMatic's vendor sweep sells - not on what it keeps back: what a
# quest needs or teaches you something, your keep amounts, TSM's ignore list, a profession tool you need.
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (run with -I)
from shared_lua import module_test, module_source, fake_frames, Checks
lua = module_test(sys.argv[1])
fake_frames(lua)
check, L, E = Checks(), lua.execute, lua.eval
L(r"""
  BAGS = { [0] = {}, [1] = {}, [2] = {}, [3] = {}, [4] = {} }
  QUALITY, SET, IGNORED, JUNK, MARKED, GEAR, VALUE, QUEST, KEEP, TOOL, TSM = {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}
  local function At(b, s) local i = BAGS[b] and BAGS[b][s]; return i end
  C_Container = { GetContainerNumSlots = function(b) return BAGS[b] and 10 or 0 end,
    GetContainerItemInfo = function(b, s) local i = At(b, s); return i and { itemID = i[1], stackCount = i[2] } end,
    GetContainerItemLink = function(b, s) LINKS = (LINKS or 0) + 1; local i = At(b, s); return i and "item:" .. i[1] end }
  function Count(id) local n = 0; for b = 0, 4 do for _, i in pairs(BAGS[b]) do if i[1] == id then n = n + i[2] end end end return n end
  WORN = { [1] = true, [4] = true, [5] = true }
  C_Item = { IsEquippableItem = function(id) return WORN[id] == true end, GetItemQualityByID = function(id) return QUALITY[id] or 1 end, GetItemCount = Count }
  local function Id(link) return tonumber(link:match("%d+")) end
  GearMatic = { db = { profile = { autoSellGear = true } }, TsmRules = { IsVendorIgnored = function(l) return TSM[Id(l)] == true end },
    VendorAutomation = { IsSellIgnored = function(id) return IGNORED[id] end, IsJunk = function(id) return JUNK[id] end,
      InEquipmentSet = function(_, _, id) SETS = (SETS or 0) + 1; return SET[id] end, IsSellMarked = function(id) return MARKED[id] end,
      MarkSellCheck = function(_, _, id) return MARKED[id] and not SET[id] end,
      GearSellCheck = function(b, s) return GEAR[At(b, s)[1]] end, ValueSellCheck = function(b, s) return VALUE[At(b, s)[1]] end },
    BestGold = { KeptOnPurpose = function(l) return QUEST[Id(l)] and "a quest needs it" end,
      KeepFor = function(id) return KEEP[id] end, ToolKept = function(id) return TOOL[id] == true end } }
  Baganator = { API = { RegisterJunkPlugin = function(_, _, fn) JUNKFN = fn end } }
  function Coin(b, s) return JUNKFN(b, s, BAGS[b][s][1], "link") end
  function Put(id) BAGS[0] = { { id, 1 } }; return Coin(0, 1) end
""")
L_ = lua.eval("function(s) return load(s, '=gmb') end")(module_source(sys.argv[1]))("MasterOptions_GearMatic_Baganator")
L("QUALITY[1] = 0; QUALITY[2] = 0; QUEST[2] = true")
check("a grey: the coin", E("Put(1)"), True)
check("a grey a quest needs: kept, no coin", E("Put(2)"), False)
L("JUNK[2] = true")
check("...on your junk list: sold all the same", E("Put(2)"), True)
L("SET[1] = true")
check("a grey in an equipment set: none", E("Put(1)"), False)
L("MARKED[3] = true; QUEST[3] = true")
check("marked to sell: the coin, whatever it's for", E("Put(3)"), True)
L("GEAR[4] = true; GEAR[5] = true; TOOL[5] = true; VALUE[6] = true; VALUE[7] = true; QUEST[7] = true")
check("outgrown gear: the coin", E("Put(4)"), True)
check("...a profession tool you need: none", E("Put(5)"), False)
check("low value: the coin", E("Put(6)"), True)
check("...a recipe to learn: none", E("Put(7)"), False)
L("TSM[4] = true")
check("on TSM's vendor ignore list: none", E("Put(4)"), False)
L("LINKS, SETS = 0, 0")
check("nothing GearMatic sells: none, its link not even fetched", (E("Put(8)"), E("LINKS")), (False, 0))
L("QUALITY[10] = 0")
check("a grey that can't be worn: the coin, the equipment sets not read for it", (E("Put(10)"), E("SETS")), (True, 0))
L("MARKED[9] = true; KEEP[9] = 20; BAGS[0] = { { 9, 20 }, { 9, 5 } }; BAGS[1] = { { 9, 20 } }")
check("a keep amount: no coin on any stack, wherever they lie (Baganator's sort moves junk: it must not change the answer)",
      E("tostring(Coin(0, 1)) .. tostring(Coin(0, 2)) .. tostring(Coin(1, 1))"), "falsefalsefalse")
L("KEEP[9] = 0")
check("...a keep amount of 0: the coin on all", E("tostring(Coin(0, 1)) .. tostring(Coin(0, 2)) .. tostring(Coin(1, 1))"), "truetruetrue")
L("""local own = GearMatic.BestGold.KeptOnPurpose -- (as GearMatic: the first stack is enough for the quest, the others aren't kept)
  GearMatic.BestGold.KeptOnPurpose = function(l, b, s) if l == "item:11" then return (b == nil or (b == 0 and s == 1)) and "needed for a quest" or nil end return own(l) end
  QUALITY[11] = 0; BAGS[0] = { { 11, 5 }, { 11, 5 } }""")
check("a quest needs one of two grey stacks: the same for both", E("tostring(Coin(0, 1)) .. tostring(Coin(0, 2))"), "falsefalse")
L("BAGS[0] = { { 9, 20 }, { 9, 5 } }")
L("MARKED[9] = nil; MasterOptions_CraftersJournalVendorSell = { WouldSell = function(_, _, id) return id == 9 end }; KEEP[9] = 60")
check("what Crafter's Journal says to vendor: kept back too", E("Coin(0, 1)"), False)
L("KEEP[9] = nil")
check("...no keep amount: the coin", E("Coin(0, 1)"), True)
check("no errors", E("ERRS"), 0)
L("""SOLD = GearMatic.VendorAutomation.IsJunk
  GearMatic.VendorAutomation.IsJunk = function(id) if id == 12 or id == 1 then error("broken") end return SOLD(id) end
  SET = {}; QUALITY[12] = 1; BAGS[0] = { { 12, 1 }, { 10, 1 }, { 1, 1 } }
  function Sorted(s) return select(2, pcall(JUNKFN, 0, s, BAGS[0][s][1])) and "junk" or "kept" end -- (as Baganator's sort asks)""")
check("an error while judging an item: not junk to Baganator's sort, the other items judged as always",
      E('Sorted(1) .. " " .. Sorted(2) .. " " .. Sorted(3)'), "kept junk kept")
check("...false to its icons; reported once, not for every slot and redraw", (E("Coin(0, 1)"), E("ERRS")), (False, 1))
L("GearMatic.VendorAutomation.IsJunk = SOLD")
check("...judged again once it works", E("Sorted(3)"), "junk")
check.done()
