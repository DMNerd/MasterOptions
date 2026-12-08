# ShortestPathForever_Questie: Shift-click on a Questie icon journeys there; Alt-Shift-click and the rest stay Questie's.
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (run with -I)
import shared_lua
lua = shared_lua.module_test(sys.argv[1])
shared_lua.fake_frames(lua)
check = shared_lua.Checks()
lua.execute(r"""
  KEYS, CHAT, COMBAT, WENT, HIDES, SAID, REFUSE = "", false, false, nil, 0, 0, false
  function IsShiftKeyDown() return KEYS:find("S") ~= nil end
  function IsAltKeyDown() return KEYS:find("A") ~= nil end
  function IsControlKeyDown() return KEYS:find("C") ~= nil end
  function InCombatLockdown() return COMBAT end
  function ChatEdit_GetActiveWindow() return CHAT or nil end
  function print() SAID = SAID + 1 end
  ShortestPathForeverDB = { journeyKey = "shift", journey = true }
  ShortestPathForever = { API = { Estimate = function() end, NavigateRoute = function(_, s)
    if REFUSE then return false end
    WENT = ("%s %d %.2f %.2f"):format(tostring(s[1].title), s[1].map, s[1].x, s[1].y); return true end } }
  local function Button(t) t.scripts = { OnClick = function() HIDES = HIDES + 1 end }
    function t:GetScript(k) return self.scripts[k] end
    function t:SetScript(k, fn) self.scripts[k] = fn; SETS = (SETS or 0) + 1 end
    return t end
  ICON = Button { frameId = 1, miniMapIcon = false, UiMapID = 1429, x = 42, y = 65, data = { Name = "Marshal Dughan", Type = "available" } }
  OTHER = Button { data = {} }
  FOCUS = ICON
  function GetMouseFoci() return { FOCUS } end
  function Press(keys) KEYS, WENT, HIDES, SAID = keys, nil, 0, 0; Fire("GLOBAL_MOUSE_DOWN", "LeftButton"); FOCUS.scripts.OnClick(FOCUS, "LeftButton")
    return (WENT or "-") .. " / " .. HIDES end
""")
lua.eval("function(s) return load(s, '=spfq') end")(shared_lua.module_source(sys.argv[1]))()
press = lua.eval("Press")
check("a plain click: Questie's", press(""), "- / 1")
check("Shift-click: a journey, the quest not hidden", press("S"), "Marshal Dughan 1429 0.42 0.65 / 0")
check("...again: the same, its click put in front once", (press("S"), lua.eval("SETS")), ("Marshal Dughan 1429 0.42 0.65 / 0", 1))
check("a plain click afterwards: still Questie's", press(""), "- / 1")
check("Alt-Shift-click: Questie's hide", press("SA"), "- / 1")
check("Ctrl-Shift-click: Questie's", press("SC"), "- / 1")
lua.execute("ICON.miniMapIcon = true")
check("on the minimap too", press("S"), "Marshal Dughan 1429 0.42 0.65 / 0")
lua.execute("CHAT = true")
check("a chat box open: Questie's link", press("S"), "- / 1")
lua.execute("CHAT = false; COMBAT = true")
check("in a fight: said, the quest not hidden", (press("S"), lua.eval("SAID")), ("- / 0", 1))
lua.execute("COMBAT = false; REFUSE = true")
check("no journey possible: said", (press("S"), lua.eval("SAID")), ("- / 0", 1))
lua.execute("REFUSE = false; ShortestPathForeverDB.journeyKey = 'alt'")
check("Alt is the journey key: Shift is Questie's", press("S"), "- / 1")
lua.execute("ShortestPathForeverDB.journeyKey = 'shift'; ShortestPathForeverDB.journey = false")
check("journeys off: Questie's", press("S"), "- / 1")
lua.execute("ShortestPathForeverDB.journey = true; FOCUS = OTHER; SETS = 0")
check("another button: not touched", (press("S"), lua.eval("SETS")), ("- / 1", 0))
check("no errors", lua.eval("ERRS"), 0)
check.done()
