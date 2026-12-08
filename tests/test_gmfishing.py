# GearMatic_FishingQuiet: GearMatic says nothing when fishing gear goes on and what you wore goes back, and everything else.
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (run with -I)
from shared_lua import module_test, module_source, fake_frames, Checks
src = module_source(sys.argv[1])
check = Checks()
POLE, POLE2, SWORD, SHIELD, AXE, HAT, HELM, BOOTS = 6256, 6365, 1, 2, 3, 4, 5, 6

def game(worn, ff="nil"):
    lua = module_test(sys.argv[1])
    fake_frames(lua)
    lua.execute(r"""
      NOW, WORN, SAID = 100, {}, {}
      function GetTime() return NOW end
      function GetInventoryItemID(_, slot) return WORN[slot] end
      function GetItemInfoInstant(id) return id, "", "", "", 1, 2, (id == 6256 or id == 6365) and 20 or 7 end
      local function Part(name) -- as GearMatic's: what it last saw in each slot, silent on an empty one and on no change
        local last, p = {}, {}
        function p.SeedFromCurrentEquipment() last = {} for s, id in pairs(WORN) do last[s] = id end end
        local function Swap(slot) local was = last[slot]; last[slot] = WORN[slot]
          if WORN[slot] and was ~= WORN[slot] then SAID[#SAID + 1] = name .. WORN[slot] end end
        p[name == "a" and "OnEquipSwap" or "OnEquipChange"] = Swap
        return p
      end
      GearMatic = { Alert = Part("a"), Social = Part("s") }
      -- slots changed, then GearMatic's event for each, as its Core.lua does it
      function Put(...)
        local l = { ... }
        for i = 1, #l, 2 do WORN[l[i]] = l[i + 1] or nil end
        for i = 1, #l, 2 do GearMatic.Social.OnEquipChange(l[i]); GearMatic.Alert.OnEquipSwap(l[i]) end
      end
      function Said() local s = table.concat(SAID, " "); SAID = {}; return s end
    """)
    lua.execute("WORN = { %s }; ForeverFishing = %s" % (", ".join("[%d] = %d" % p for p in worn.items()), ff))
    lua.eval("function(s) return load(s, '=quiet') end")(src)()
    lua.execute('GearMatic.Alert.SeedFromCurrentEquipment(); GearMatic.Social.SeedFromCurrentEquipment(); Fire("PLAYER_LOGIN")')
    return lua.eval, lua.execute

E, L = game({16: SWORD, 17: SHIELD, 1: HELM})
L("Put(16, 6256, 17, false)")
check("a pole on: quiet", E("Said()"), "")
L("NOW = 900; Put(16, 1); NOW = 901; Put(17, 2)")
check("...your weapon and the off-hand back, minutes later: quiet", E("Said()"), "")
L("Put(17, false); Put(16, 6256); NOW = 1000; Put(16, false); NOW = 1100; Put(16, 1); Put(17, 2)")
check("the off-hand off first, the pole off into an empty hand: quiet too", E("Said()"), "")
L("Put(16, 6256, 17, false); Put(16, 6365); Put(16, 1); Put(17, 2)")
check("another pole in between: quiet, your weapon still known", E("Said()"), "")
L("Put(16, 3)")
check("a new weapon, no fishing: announced, banner and post", E("Said()"), "s3 a3")
L("Put(16, 6256, 17, false); Put(16, 1); Said(); Put(17, 2)")
check("...another weapon than before fishing: the off-hand still quiet", E("Said()"), "")
L("Put(16, 6256, 17, false); Put(16, 3)")
check("a new weapon straight over the pole: announced", E("Said()"), "s3 a3")
L("Put(17, 2); Said(); Put(17, false); NOW = NOW + 60; Put(17, 2)")
check("the off-hand off and on without fishing: GearMatic's as always", E("Said()"), "s2 a2")
check("no errors", E("ERRS"), 0)

E, L = game({16: SWORD, 17: SHIELD, 1: HELM, 8: BOOTS}, "{ db = { gearItems = { [1] = { id = 4 }, [8] = { id = 6 } } } }")
L("Put(1, 4)")
check("a fishing hat put on by hand, not by Forever Fishing: announced", E("Said()"), "s4 a4")
L("Put(1, 5); Said(); ForeverFishing.db.gearSwapActive = true; Put(16, 6256, 17, false); Put(1, 4)")
check("Forever Fishing's swap: pole and hat quiet", E("Said()"), "")
L("ForeverFishing.db.gearSwapActive = nil; Put(16, 1); Put(17, 2); Put(1, 5)")
check("...and back: quiet, also when its swap is already over", E("Said()"), "")
check("no errors", E("ERRS"), 0)

E, L = game({16: POLE}, "{ db = { gearSwapActive = true, gearItems = { [1] = { id = 4 } }, gearRestore = { [1] = { id = 5 } } } }")
L("Put(16, 1); Put(17, 2); Put(1, 5)")
check("logged in (or reloaded) with the pole on: what goes back is quiet", E("Said()"), "")
L("ForeverFishing.db.gearSwapActive = nil; Put(16, 3)")
check("...the next one announced", E("Said()"), "s3 a3")
check("no errors", E("ERRS"), 0)
check.done()
