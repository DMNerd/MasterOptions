# RunningLow: a chat line in a city or at the auction house about what you normally carry and have nearly used up.
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (run with -I)
import shared_lua
lua = shared_lua.module_test(sys.argv[1])
shared_lua.fake_frames(lua)
E, L, check = lua.eval, lua.execute, shared_lua.Checks()
L(r"""
  NOW, MAP, TAXI, CLASS, MANA, SAID, BANK = 100000, 1429, false, "ROGUE", false, {}, {}
  function time() return NOW end
  function print(s) SAID[#SAID + 1] = s end
  function Said() local s = table.concat(SAID, "|"); SAID = {}; return (s:gsub("|c%x+Master Options|r: ", "")) end
  function UnitName() return "Test", "Char" end
  function GetRealmName() return "" end
  function UnitClass() return CLASS, CLASS end
  function UnitOnTaxi() return TAXI end
  C_Map = { GetBestMapForUnit = function() return MAP end }
  C_Item = { GetItemCount = function(id, bank) return bank and (BANK[id] or 0) or 0 end }
  KEEP, FOOD, TEA, STONE, ARROWS, KINDS, GUESS = { keepFood = 20, keepDrink = 20, keepPotion = 10, keepAmmo = 1000, keepClass = 20, keepAid = 20 }, {}, 0, 0, 0, {}, nil
  MasterOptions_KeepFood = { Amount = function(k) return KEEP[k] or 0 end, UsesMana = function() return MANA end, AmmoKinds = function() return KINDS, GUESS end,
    Lists = function()
      local more = {}
      if TEA > 0 then more["class:Thistle Tea"] = { option = "keepClass", kind = "Rogue consumables", { id = 7676, count = TEA, value = 5 } } end
      if STONE > 0 then more.healthstones = { option = "keepAid", kind = "healthstones", { id = 5512, count = STONE, value = 120 } } end
      return FOOD, {}, { arrow = ARROWS > 0 and { { id = 3030, count = ARROWS, value = 7 } } or {}, bullet = {} }, { health = {}, mana = {} }, more end }
  function Eat(...) FOOD = {}; local l = { ... }; for i = 1, #l, 2 do FOOD[#FOOD + 1] = { id = l[i], count = l[i + 1], value = l[i] } end end -- (value = ID)
  function Away() MAP = 1429; Fire("ZONE_CHANGED_NEW_AREA"); Run(3) end
  function City() Away(); MAP = 1453; Fire("ZONE_CHANGED_NEW_AREA"); Run(3); return Said() end
  function Shop() Fire("MERCHANT_CLOSED"); Run(3) end
""")
L("MasterOptionsDB = {}")
lua.eval("function(s) return load(s, '=low') end")(shared_lua.module_source(sys.argv[1]))()
L('Eat(500, 3); TEA = 2; Fire("PLAYER_LOGIN"); Run(5)')
check("never carried many: nothing said", E("City()"), "")
L("TEA = 10; Eat(500, 20); Shop(); TEA = 6; Eat(500, 8)")
check("a quarter or more left: nothing", E("City()"), "")
L("TEA = 3; BANK[7676] = 40")
check("Thistle Tea nearly used up: said, with what's in the bank", E("City()"), "running low - Thistle Tea: 3 left (you keep 20, 40 in your bank).")
check("...coming back soon: not again", E("City()"), "")
L("Eat(61, 40)")
check("old bread isn't the food you use: that's new, so said", E("City()"), "running low - Thistle Tea: 3 left (you keep 20, 40 in your bank); food: none left (you keep 20).")
L("NOW = NOW + 3600; TEA = 0; BANK = {}")
check("an hour later, none at all: said again", E("City()"), "running low - Thistle Tea: none left (you keep 20); food: none left (you keep 20).")
L("NOW = NOW + 3600")
check("three times without restocking: no more about it", E("City()"), "running low - food: none left (you keep 20).")
L("NOW = NOW + 3600; TEA = 12; Eat(700, 10); Shop(); TEA = 1; Eat(700, 1, 61, 40); MAP = 1434; Fire('AUCTION_HOUSE_SHOW')")
check("restocked since: told again, also at an auction house outside a city", E("Said()"), "running low - Thistle Tea: 1 left (you keep 20); food: 1 left (you keep 20).")
L("NOW = NOW + 3600; Away(); TAXI = true; MAP = 1453; Fire('ZONE_CHANGED_NEW_AREA'); Run(3); OVER = Said(); TAXI = false; Fire('PLAYER_CONTROL_GAINED'); Run(3)")
check("flying over a city: nothing; landed there: said", (E("OVER"), "Thistle Tea" in E("Said()")), ("", True))
L("NOW = NOW + 3600; KEEP.keepClass = 0; KEEP.keepFood = 0")
check("not kept (Off): not said", E("City()"), "")
L("KEEP.keepClass = 20; KEEP.keepFood = 20; MasterOptionsDB.runningLow = false")
check("switched off: nothing", E("City()"), "")
L("MasterOptionsDB = {}; TEA = 0; FOOD = {}; KINDS = { arrow = true }; ARROWS = 1000; STONE = 10; Shop(); ARROWS = 200; STONE = 0; NOW = NOW + 3600")
check("ammo by its own number; healthstones are conjured: not said", E("City()"), "running low - arrows: 200 left (you keep 1000).")
L("NOW = NOW + 3600; KINDS = { bullet = true }")
check("a gun now: nothing about arrows", E("City()"), "")
L("KINDS = {}; CLASS = 'MAGE'; MasterOptionsDB = {}; Eat(500, 20); Shop(); FOOD = {}")
check("a mage conjures food: nothing", E("City()"), "")
L("CLASS = 'ROGUE'; MasterOptionsDB = {}; Eat(500, 20); Shop(); FOOD = {}; NOW = NOW + 3600; OWNKF = MasterOptions_KeepFood")
check("what you normally carry: there for Restock", E("MasterOptions_RunningLow.Habits().food.value"), 500)
L("KF, MasterOptions_KeepFood, MasterOptions_CheapConsumables = MasterOptions_KeepFood, OWNKF, {}")
L("MasterOptionsDB = { runningLow = false }; Eat(500, 20); Shop()")
check("...also with the line off", E("MasterOptions_RunningLow.Habits().food.value .. Said()"), "500")
L("MasterOptionsDB.runningLow = nil; FOOD = {}; NOW = NOW + 3600")
check("with Cheap Consumables: the link to the restock list", "|Haddon:MasterOptions:restock|h[Restock list]|h" in E("City()"), True)
L("NOW = NOW + 3600; MasterOptions_KeepFood, MasterOptions_CheapConsumables = nil, nil")
check("without KeepFood: nothing", E("City()"), "")
check("no errors", E("ERRS"), 0)
check.done()
