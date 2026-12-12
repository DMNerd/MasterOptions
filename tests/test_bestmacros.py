# BestMacros: this character's MO macros written again with your best potion, food, drink, bandage (and a lockbox).
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (run with -I)
import shared_lua
check, lua = shared_lua.Checks(), shared_lua.module_test(sys.argv[1])
shared_lua.fake_frames(lua)
L, E = lua.execute, lua.eval
L(r"""
  SAID, MACROS, COMBAT, ROGUE, MANA, SKILL = {}, {}, false, false, false, 1
  print = function(s) table.insert(SAID, s) end
  function Said() local s = table.concat(SAID, "|"); SAID = {}; return (s:gsub("|c%x+Master Options|r: ", "")) end
  function UnitName() return "Test", "" end
  function GetRealmName() return "" end
  function InCombatLockdown() return COMBAT end
  function IsPlayerSpell(id) return ROGUE and id == 1804 end
  MAX_CHARACTER_MACROS = 18
  function GetNumMacros() return 0, #MACROS end
  function GetMacroIndexByName(n) for i, m in ipairs(MACROS) do if m.name == n then return i end end return 0 end
  function GetMacroInfo(i) local m = MACROS[i]; return m.name, m.icon, m.body end
  function EditMacro(i, n, icon, body) MACROS[i].body = body; EDITS = (EDITS or 0) + 1 end
  function CreateMacro(n, icon, body, mine) assert(mine); MACROS[#MACROS + 1] = { name = n, icon = icon, body = body } end
  function Body(n) local i = GetMacroIndexByName(n); return i > 0 and MACROS[i].body or nil end
  function Delete(n) table.remove(MACROS, GetMacroIndexByName(n)) end
  POT, FOOD, DRINK, BAND = {}, {}, {}, {}
  MasterOptions_KeepFood = { UsesMana = function() return MANA end,
    Lists = function() return FOOD, DRINK, {}, { health = POT, mana = {} }, { bandages = BAND } end }
  function GetNumSkillLines() return 1 end
  function GetSkillLineInfo() return "Lockpicking", false, nil, SKILL end
  BAG = {} -- [slot] = { locked, need }
  C_Container = { GetContainerNumSlots = function(b) return b == 0 and 4 or 0 end,
    GetContainerItemInfo = function(b, s) return BAG[s] and { hasLoot = true } or nil end }
  C_TooltipInfo = { GetBagItem = function(b, s) local x = BAG[s]; local lines = { { leftText = "Box" } }
    if x.locked then lines[#lines + 1] = { leftText = "Locked" } end
    lines[#lines + 1] = { leftText = "Requires Lockpicking (" .. x.need .. ")" }
    return { lines = lines } end }
  CMDS = FakeCommands()
  function Bag() Fire("BAG_UPDATE_DELAYED"); Run(3) end
""")
L("MasterOptionsDB = {}")
lua.eval("function(s) return load(s, '=macros') end")(shared_lua.module_source(sys.argv[1]))()
L('Fire("PLAYER_LOGIN"); Run(3)')
check("nothing in your bags: no macros", E("#MACROS"), 0)
L("POT[1] = { id = 858 }; FOOD[1] = { id = 4540 }; DRINK[1] = { id = 159 }; Bag()")
check("a potion and food: MO Potion and MO Food; no drink without mana", (E("Body('MO Potion')"), E("Body('MO Food')"), E("Body('MO Drink')")),
      ("#showtooltip\n/use item:858", "#showtooltip\n/use item:4540", None))
L("POT[1] = { id = 929 }; Bag()")
check("a better potion: the macro edited", E("Body('MO Potion')"), "#showtooltip\n/use item:929")
L("EDITS = 0; Bag()")
check("...the same again: not edited", E("EDITS"), 0)
L("POT[1] = nil; Bag()")
check("none left: keeps the last one", E("Body('MO Potion')"), "#showtooltip\n/use item:929")
L("COMBAT = true; POT[1] = { id = 1710 }; Bag()")
check("in a fight: waits", E("Body('MO Potion')"), "#showtooltip\n/use item:929")
L("COMBAT = false; Fire('PLAYER_REGEN_ENABLED'); Run(3)")
check("...done when it's over", E("Body('MO Potion')"), "#showtooltip\n/use item:1710")
L("BAND[1] = { id = 1251 }; Bag()")
check("a bandage: on yourself", E("Body('MO Bandage')"), "#showtooltip\n/use [@player] item:1251")
L("Delete('MO Food'); Bag()")
check("a macro you deleted isn't made again", E("Body('MO Food')"), None)
L("CMDS.macros()")
check("...until /mo macros, which says what each uses", (E("Body('MO Food')"), "MO Food: item 4540" in E("Said()")), ("#showtooltip\n/use item:4540", True))
L("ROGUE = true; BAG[1] = { locked = false, need = 1 }; BAG[2] = { locked = true, need = 150 }; BAG[3] = { locked = true, need = 25 }; SKILL = 100; Bag()")
check("a rogue: the first locked box your Lockpicking opens", E("Body('MO Lockbox')"), "#showtooltip Pick Lock\n/cast Pick Lock\n/use 0 3")
L("BAG = {}; Bag()")
check("no box: just Pick Lock", E("Body('MO Lockbox')"), "#showtooltip Pick Lock\n/cast Pick Lock")
L("MASTER = MACROS; MACROS = {}; for i = 1, 18 do MACROS[i] = { name = 'x' .. i } end; CMDS.macros()")
check("no room: said, nothing made", ("no room for" in E("Said()"), E("#MACROS")), (True, 18))
L("MACROS = {}; MasterOptions_KeepFood = nil; ROGUE = false; MasterOptionsDB = {}; Bag()")
check("without KeepFood (and not a rogue): none", E("#MACROS"), 0)
check("no errors", E("ERRS"), 0)
check.done()
