# GameWindows: the metal border of the game's windows without its colour while Style > Game windows says Classic grey -
# those there at login and those made later - and nothing else: tooltips, forbidden frames, a window with its own row.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (the tests' folder, for -I)
from shared_lua import module_test, fake_frames, Checks
lua = module_test(sys.argv[1])
fake_frames(lua)
lua.execute(r'''
HOOKS, ALL = 0, {}
function hooksecurefunc(t, k, fn) HOOKS = HOOKS + 1; local orig = t[k]; t[k] = function(...) orig(...); fn(...) end end
function Border(atlas, forbidden)
  local f = { IsForbidden = function() return forbidden or false end }
  for _, k in ipairs({ "TopLeftCorner", "TopEdge" }) do
    local t = { grey = false, IsForbidden = function() return false end, GetAtlas = function() return atlas end }
    function t:IsDesaturated() return self.grey end
    function t:SetDesaturated(v) self.grey = v end
    f[k] = t
  end
  ALL[#ALL + 1] = f; return f
end
function EnumerateFrames(f) if not f then return ALL[1] end for i, x in ipairs(ALL) do if x == f then return ALL[i + 1] end end end
NineSliceUtil = { GetLayout = function(n) if n == "PortraitFrameTemplate" then return { TopLeftCorner = { atlas = "Forever-Corner" } } end end,
  ApplyLayout = function() end }
BAG, NAMED, TIP, LOCKED, OURS = Border("UI-Frame-Metal-CornerTopLeft"), Border("forever-corner"), Border("Tooltip-Corner"), Border("UI-Frame-Metal-X", true), Border("UI-Frame-Metal-X")
ALREADY = Border("UI-Frame-Metal-X"); ALREADY.TopEdge.grey = true
ALL[#ALL + 1] = { IsForbidden = function() return false end }
MasterOptionsDB = {}
''')
lua.execute(open(sys.argv[1], encoding="utf-8").read())
L, E = lua.execute, lua.eval
check = Checks()
G = "BAG.TopLeftCorner.grey, NAMED.TopLeftCorner.grey, TIP.TopLeftCorner.grey, LOCKED.TopLeftCorner.grey, OURS.TopLeftCorner.grey"
L('Fire("PLAYER_LOGIN")')
check("Bronze: nothing hooked, nothing changed", (E("HOOKS"),) + E(G), (0,) + (False,) * 5)
L('MasterOptions_GameWindows.Keep(OURS); MasterOptionsDB.gameWindows = "classic"; Fire("PLAYER_LOGIN")')
check("Classic grey: the metal borders, by their art's name or the game's layout; not the rest", E(G), (True, True, False, False, False))
L('LATER = Border("UI-Frame-Metal-X"); NineSliceUtil.ApplyLayout(LATER); NineSliceUtil.ApplyLayout(LOCKED)')
check("a window made later too", (E("LATER.TopEdge.grey"), E("LOCKED.TopEdge.grey")), (True, False))
L('MasterOptions_GameWindows.Keep(LATER)')
check("a window given its own row afterwards: its colour back", E("LATER.TopEdge.grey"), False)
L('MasterOptions_GameWindows.Apply(); MasterOptionsDB.gameWindows = "bronze"; MasterOptions_GameWindows.Apply(); NineSliceUtil.ApplyLayout(BAG)')
check("Bronze again: the colour back at once", E(G), (False,) * 5)
check("...but not where something else had taken it", (E("ALREADY.TopLeftCorner.grey"), E("ALREADY.TopEdge.grey")), (False, True))
check("hooked once, no errors", (E("HOOKS"), E("ERRS")), (1, 0))
check.done()
