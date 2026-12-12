# The minimap button's right-click menu (Modules.lua's FillMenu): the running modules' lines by their order; a route as a
# check box (ticked while under way: unticking stops it), an action as a button, a list as a submenu; hidden ones left out.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (run with -I)
from lupa import LuaRuntime
from shared_lua import Checks
mo = sys.argv[1]
lua = LuaRuntime()
lua.execute(r'''
  LOG, CALLED = {}, {}
  print = function(s) LOG[#LOG + 1] = s end
  CreateFrame = function() return { RegisterEvent = function() end, SetScript = function() end } end
  -- Blizzard's menu, written down: each line "kind:text", a submenu's lines under it with "> "
  function Root(prefix)
    local r = { lines = {} }
    local function add(kind, text, a, b) local line = { kind = kind, text = prefix .. text, a = a, b = b }
      r.lines[#r.lines + 1] = line; LINES[#LINES + 1] = line; return line end
    function r:CreateButton(text, fn) local line = add("button", text, fn); local sub = Root(prefix .. "> ")
      line.sub = sub; return sub end
    function r:CreateCheckbox(text, get, set) add("check", text, get, set) end
    return r end
''')
lua.eval("function(s) return load(s, '=Modules.lua') end")(open(os.path.join(os.path.dirname(os.path.abspath(mo)), "Modules.lua"), encoding="utf-8").read())()
E, L, check = lua.eval, lua.execute, Checks()
L(r'''
  local M = MasterOptions_Modules
  ON = false
  M.RegisterMenuItem("fish", { text = "Fish", order = 60, run = function() CALLED[#CALLED + 1] = "fish" end })
  M.RegisterMenuItem("route", { text = "Route", order = 10, on = function() return ON end,
    run = function() ON = true; CALLED[#CALLED + 1] = "start" end, stop = function() ON = false; CALLED[#CALLED + 1] = "stop" end })
  M.RegisterMenuItem("farm", { text = "Farm", order = 50, items = function() return { { text = "Here", run = function() CALLED[#CALLED + 1] = "here" end } } end })
  M.RegisterMenuItem("gone", { text = "Gone", order = 1, shown = function() return false end, run = function() end })
  M.RegisterMenuItem("bad", { text = "Bad", order = 70, run = function() error("boom") end })
  function Fill() LINES = {}; N = M.FillMenu(Root("")) end
  function Kinds() local t = {} for _, l in ipairs(LINES) do t[#t + 1] = l.kind .. ":" .. l.text end return table.concat(t, ", ") end
  function Line(text) for _, l in ipairs(LINES) do if l.text == text then return l end end end
''')
L("Fill()")
check("by order, the hidden one left out; how many said", (E("Kinds()"), E("N")),
      ("check:Route, button:Farm, button:> Here, button:Fish, button:Bad", 4))
L("Line('Route').b(); TICK = Line('Route').a(); Fill(); Line('Route').b()")
check("the route's box: ticking starts it, ticked while under way, unticking stops it", (E("TICK"), E("table.concat(CALLED, ' ')")), (True, "start stop"))
L("CALLED = {}; Line('> Here').a(); Line('Fish').a()")
check("a submenu's line and a button run theirs", E("table.concat(CALLED, ' ')"), "here fish")
L("Line('Bad').a()")
check("one that fails: said, the menu not broken", E("LOG[#LOG]:find('boom', 1, true) ~= nil"), True)
check.done()
