# LevelUpGear: at a level up, the upgrades in the bags that needed it: which, how big, after a fight, not judged yet.
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (run with -I)
from shared_lua import module_test, module_source, fake_frames, Checks
lua = module_test(sys.argv[1])
fake_frames(lua)
lua.execute(r"""
  MasterOptionsDB = {}
  LEVEL, COMBAT, SAID, BAG = 20, false, {}, {}
  function print(s) SAID[#SAID + 1] = s end
  function UnitLevel() return LEVEL end
  function InCombatLockdown() return COMBAT end
  -- link = { level it needs, slot, upgrade, off-spec percent }
  ITEMS = { bow = { 20, "INVTYPE_RANGED", true }, robe = { 20, "INVTYPE_ROBE", false, 8 }, vest = { 20, "INVTYPE_CHEST", false },
    ring = { 15, "INVTYPE_FINGER", true }, helm = { 21, "INVTYPE_HEAD", true }, potion = { 20, "", true } }
  function GetItemInfo(l) local i = ITEMS[l]; if i and not i.missing then return l, l, 2, 25, i[1], "", "", 1, i[2] end end
  local S = MasterOptions_Shared
  S.BagSlots = function() local out = {} for n, l in ipairs(BAG) do out[n] = { { 0, n, { hyperlink = l } } } end return out end
  S.GearVerdictNow = function(l) local i = ITEMS[l]; if i.wait then return nil end
    return { upgrade = i[3], off = i[4] and { spec = "Restoration", pct = i[4] } or nil } end
  S.CheapUpgradesBest = function() return { pct = 12 } end
  S.OffSpecShort = function() return "Resto" end
  function Level(n) SAID = {}; LEVEL = n; Fire("PLAYER_LEVEL_UP", n); Run(20) end
""")
lua.eval("function(s) return load(s, '=levelupgear') end")(module_source(sys.argv[1]))()
E, L, check = lua.eval, lua.execute, Checks()
L('BAG = { "ring", "robe", "bow", "vest", "helm", "potion", "bow" }; Level(20)')
check("the upgrades that needed this level, as they lie in the bags, once each", E("#SAID == 1 and SAID[1]"),
      "|cffffd200Master Options:|r in your bags, yours to wear from this level: robe |cff66ccff(+8% Resto)|r, bow |cff1eff00(upgrade +12%)|r.")
L('BAG = { "ring", "vest" }; Level(20)')
check("none: nothing said", E("#SAID"), 0)
L('BAG = { "bow", "helm" }; SAID = {}; LEVEL = 21; Fire("PLAYER_LEVEL_UP", 20); Fire("PLAYER_LEVEL_UP", 21); Run(20)')
check("two levels at once: both levels' gear, one line", E('#SAID == 1 and SAID[1]:find("bow", 1, true) and SAID[1]:find("helm", 1, true) and true'), True)
L('COMBAT = true; BAG = { "bow" }; Level(20); QUIET = #SAID; COMBAT = false; Fire("PLAYER_REGEN_ENABLED"); Run(20)')
check("in a fight: after it", E("QUIET == 0 and #SAID == 1"), True)
L('SAID = {}; Fire("PLAYER_REGEN_ENABLED"); Run(20)')
check("...once, not after every fight", E("#SAID"), 0)
L('ITEMS.bow.wait = true; SAID = {}; LEVEL = 20; Fire("PLAYER_LEVEL_UP", 20); Run(2); QUIET = #SAID; ITEMS.bow.wait = nil; Run(20)')
check("not judged yet: asked again", E("QUIET == 0 and #SAID == 1"), True)
L('ITEMS.vest.missing = true; BAG = { "vest", "bow" }; Level(20)')
check("...one that never loads: the rest said all the same", E("#SAID == 1 and #TIMERS == 0"), True)
L('BAG = {}; for i = 1, 8 do ITEMS["i" .. i] = { 20, "INVTYPE_HEAD", true }; BAG[i] = "i" .. i end; Level(20)')
check("many: six named, the rest counted", E('SAID[1]:find("i6", 1, true) and not SAID[1]:find("i7", 1, true) and SAID[1]:find("2 more", 1, true) and true'), True)
L('MasterOptionsDB.levelUpGear = false; Level(20)')
check("switched off: nothing", E("#SAID"), 0)
L("""MasterOptionsDB.levelUpGear = nil; BAG = { "vest", "bow" }; ITEMS.vest.missing = nil
  MasterOptions_Pawn = { Judge = function() return "Pawn" end, UpgradePercent = function(l) if l == "vest" then return 0.3 end end }; Level(20)""")
check("Pawn judges: its upgrades and sizes", E('SAID[1]:find("vest |cff1eff00(upgrade +30%)|r.", 1, true) and not SAID[1]:find("bow", 1, true) and true'), True)
check("no errors", E("ERRS"), 0)
check.done()
