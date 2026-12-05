# Pawn.lua's GearMaticOffPawn: Pawn uninstalled while GearMatic was on "Pawn's weights" - its flags go off, and each
# character whose active GearMatic scale is the copy GearMatic made of a Pawn scale ('"PawnForever":ROGUE2') goes back
# on GearMatic's own weights; a Pawn string imported by hand stays; with Pawn installed nothing changes.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (the tests' folder, for -I)
import shared_lua
lua = shared_lua.module_test(sys.argv[1])
shared_lua.fake_frames(lua)
lua.execute(r'''
  LOADED = { GearMatic = true }
  C_AddOns = { IsAddOnLoaded = function(n) return LOADED[n] == true end }
  PROFILE = { usePawnWeights = true, pawnAutoImport = true }
  BUILTINS = 0
  GearMatic = { Compat = { CurrentCharKey = function() return KEY end },
    ScaleImport = { UseBuiltinScale = function() BUILTINS = BUILTINS + 1; GearMaticDB.scales[KEY]._builtin = true end } }
  GearMaticDB = { scales = {
    ["-Rogue"] = { _active = '"PawnForever":ROGUE2', ['"PawnForever":ROGUE2'] = { source = "pawn" } },
    ["-Warrior"] = { _active = '"Classic":WARRIOR2', ['"Classic":WARRIOR2'] = { source = "pawn" } },
    ["-Mine"] = { _active = "My Pawn string", ["My Pawn string"] = { source = "pawn" } },
  } }
  MO = { Loaded = function(n) return LOADED[n] == true end, GM = function() return PROFILE end, PAWN = function() return nil end }
''')
lua.eval("function(s) return load(s, '=Pawn') end")(shared_lua.module_source(sys.argv[1]))("MasterOptions", lua.eval("MO"))
E, L = lua.eval, lua.execute
check = shared_lua.Checks()
L('KEY = "-Rogue"; R1 = MO.GearMaticOffPawn()')
check("Pawn gone: GearMatic's Pawn flags off, the rogue's Pawn copy left for GearMatic's own weights",
      (E("R1"), E("PROFILE.usePawnWeights"), E("PROFILE.pawnAutoImport"), E("BUILTINS")), (True, False, False, 1))
L('KEY = "-Warrior"; R2 = MO.GearMaticOffPawn()')
check("another character (flags already off): its own Pawn copy reset too", (E("R2"), E("BUILTINS")), (True, 2))
L('KEY = "-Mine"; R3 = MO.GearMaticOffPawn()')
check("a Pawn string imported by hand stays", (E("R3"), E("BUILTINS")), (False, 2))
L('KEY = "-Rogue"; R4 = MO.GearMaticOffPawn()')
check("the next login: nothing to do", E("R4"), False)
L('LOADED.Pawn = true; KEY = "-Warrior"; GearMaticDB.scales["-Warrior"]._builtin = nil; PROFILE.usePawnWeights = true; R5 = MO.GearMaticOffPawn()')
check("Pawn installed: left alone", (E("R5"), E("PROFILE.usePawnWeights")), (False, True))
check.done()
