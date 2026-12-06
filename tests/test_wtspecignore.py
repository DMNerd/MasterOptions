# WhatsTraining_SpecIgnore: What's Training's ignore list kept per spec (GearMatic's spec) - the spec you leave keeps
# its ignored class spells, the new one's come back; the first time in a spec starts from what you have; recipes
# (not in the class catalog) are never switched; written through What's Training's ignore store.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (the tests' folder, for -I)
import shared_lua
check = shared_lua.Checks()
lua = shared_lua.module_test(sys.argv[1])
go, get = lua.execute, lua.eval
shared_lua.fake_frames(lua, timers_now=True)
go(r'''-- What's Training's ignore store (its library), its API and catalog; GearMatic's spec; the character
  IGNORED = { [11] = true, [9001] = true } -- (11: a class spell; 9001: a recipe)
  NOTES = {}
  STORE = { ignored = IGNORED }
  function STORE:UpdateMany(ids, on)
    local changed = {}
    for _, id in ipairs(ids) do if (self.ignored[id] == true) ~= on then self.ignored[id] = on; changed[#changed + 1] = id end end
    if #changed > 0 and WT_CB then WT_CB() end -- (What's Training's IgnoredChanged, at once)
  end
  function LibStub(name) return name == "FusionIgnoreStore-1.0" and STORE or nil end
  WT_API = { Event = { READY = "Ready", IGNORED_CHANGED = "IgnoredChanged" }, IsReady = function() return true end,
    GetCatalog = function(class) return { { id = 11 }, { id = 12 }, { id = 13 } } end,
    RegisterCallback = function(owner, event, fn) if event == "IgnoredChanged" then WT_CB = fn end end }
  SPEC = 2
  GearMatic = { ScaleImport = { GetActiveSpecIndex = function() return SPEC end } }
  function UnitClass() return "Rogue", "ROGUE" end
  function UnitName() return "Ana", "Tester" end
  function GetRealmName() return "" end
  SAID = {}
  function print(s) SAID[#SAID + 1] = s end
  function Ignored() local t = {} for id, on in pairs(IGNORED) do if on then t[#t + 1] = id end end table.sort(t) return table.concat(t, ",") end
''')
lua.eval("function(s) return load(s, '=si') end")(shared_lua.module_source(sys.argv[1]))("MasterOptions_WhatsTraining_SpecIgnore")
go("Fire('PLAYER_ENTERING_WORLD')")
check("first look: Combat keeps what you have", get("Ignored()"), "11,9001")
check("...nothing said", get("#SAID"), 0)
go("SPEC = 3; Fire('CHARACTER_POINTS_CHANGED')")
check("first time in Subtlety: it starts from what you have", get("Ignored()"), "11,9001")
go("STORE:UpdateMany({ 11 }, false); STORE:UpdateMany({ 12, 13 }, true)")
check("you change Subtlety's list in What's Training", get("Ignored()"), "12,13,9001")
go("SPEC = 2; Fire('CHARACTER_POINTS_CHANGED')")
check("back to Combat: its list comes back; the recipe stays", get("Ignored()"), "11,9001")
check("...and chat says so", get("SAID[1]"), "|cff4da6ffMaster Options|r: What's Training now ignores your Combat spells (1).")
go("SPEC = 3; Fire('CHARACTER_POINTS_CHANGED')")
check("Subtlety again: its own list", get("Ignored()"), "12,13,9001")
go("SPEC = nil; Fire('CHARACTER_POINTS_CHANGED')")
check("GearMatic can't tell the spec: nothing switched", get("Ignored()"), "12,13,9001")
go("SPEC = 2; Fire('PLAYER_LOGOUT'); SPEC = 1; Fire('PLAYER_ENTERING_WORLD')")
check("respecced while away (logout saved Combat): Assassination starts from it", get("Ignored()"), "11,9001")
check("no errors", get("ERRS"), 0)
check.done()
