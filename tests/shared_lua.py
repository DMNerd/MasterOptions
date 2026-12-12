# Shared.lua (MasterOptions_Shared) is loaded before MasterOptions.lua and the modules in game (.toc): tests that
# load one of those files on its own load it first, from the addon folder the tested file is in.
import os, sys


def load_shared(lua, tested_path):
    d = os.path.dirname(os.path.abspath(tested_path))
    for _ in range(3):
        p = os.path.join(d, "Shared.lua")
        if os.path.exists(p):
            f = lua.eval("function(s) local f, e = load(s, '=Shared.lua'); if not f then error(e) end; return f end")
            f(open(p, encoding="utf-8").read())()
            return
        d = os.path.dirname(d)
    raise FileNotFoundError("Shared.lua not found above " + tested_path)


def load_pawn(lua, tested_path):
    """Pawn.lua (Master Options' Pawn code: MasterOptions_Pawn, MasterOptions_GearKeeps ...) for a module's test, with
    the few core accessors it takes from MasterOptions.lua: Loaded (IsAddOnLoaded, or C_AddOns'), GM, PAWN."""
    d = os.path.dirname(os.path.abspath(tested_path))
    for _ in range(3):
        p = os.path.join(d, "Pawn.lua")
        if os.path.exists(p):
            break
        d = os.path.dirname(d)
    else:
        raise FileNotFoundError("Pawn.lua not found above " + tested_path)
    ns = lua.eval(r'''function()
      local function Loaded(n)
        local f = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
        if f then return f(n) and true or false end
        return n == "Pawn" and type(PawnCommon) == "table" or n == "GearMatic" and type(GearMatic) == "table"
      end
      return { Loaded = Loaded,
        GM = function() local g = GearMatic; return type(g) == "table" and g.db and g.db.profile or nil end,
        PAWN = function() return type(PawnCommon) == "table" and PawnCommon or nil end }
    end''')()
    # (a test that makes its frame stubs later: a plain one for Pawn.lua's event frames meanwhile)
    lua.execute("if not CreateFrame then CreateFrame = function() return { RegisterEvent = function() end, "
                "SetScript = function() end } end; PAWN_TEMP_FRAMES = true end")
    load = lua.eval("function(s, n) local f, e = load(s, '=' .. n); if not f then error(e) end; return f end")
    load(open(p, encoding="utf-8").read(), "Pawn.lua")("MasterOptions", ns)
    lua.execute("if PAWN_TEMP_FRAMES then CreateFrame, PAWN_TEMP_FRAMES = nil, nil end")
    return ns


def load_master_options(lua, mo_path):
    """MasterOptions.lua and the files that follow it in the .toc (AddonSettings.lua ... Startup.lua), in that order,
    sharing one addon table as the game gives them (local _, ns = ...)."""
    d = os.path.dirname(os.path.abspath(mo_path))
    toc = open(os.path.join(d, "MasterOptions.toc"), encoding="utf-8").read().splitlines()
    files = [l.strip() for l in toc if l.strip() and not l.startswith("#")]
    start = files.index("MasterOptions.lua")
    core = []
    for f in files[start:]:
        if "\\" in f or "/" in f:
            break  # (Modules\... : the modules come after the core files)
        core.append(f)
    ns = lua.table()
    load = lua.eval("function(s, n) local f, e = load(s, '=' .. n); if not f then error(e) end; return f end")
    for f in core:
        load(open(os.path.join(d, f), encoding="utf-8").read(), f)("MasterOptions", ns)
    return ns


def master_options_test(mo_path, setup="", extra_addons=()):
    """A logged-in Master Options in the fake game (fixtures' saved variables): setup (Lua) run first for the other
    addons' fakes, then ErrorLog, Modules, Shared and the core files, MO global, ADDON_LOADED + PLAYER_LOGIN."""
    from lupa import LuaRuntime
    from wow_harness import fake_wow
    lua = LuaRuntime(unpack_returned_tuples=True)
    fake_wow(lua, os.path.dirname(os.path.abspath(__file__)), extra_addons=extra_addons)
    lua.execute(setup)
    d = os.path.dirname(os.path.abspath(mo_path))
    run = lua.eval("function(s, n) local f, e = load(s, '=' .. n); if not f then error(e) end; return f end")
    run(open(os.path.join(d, "ErrorLog.lua"), encoding="utf-8").read(), "ErrorLog.lua")("MasterOptions")
    run(open(os.path.join(d, "Modules.lua"), encoding="utf-8").read(), "Modules.lua")()
    load_shared(lua, mo_path)
    lua.globals().MO = load_master_options(lua, mo_path)
    lua.execute('Fire("ADDON_LOADED", "MasterOptions"); Fire("PLAYER_LOGIN"); RunTimers(); RunTimers()')
    return lua


MODULE_STUB = "function MasterOptions_Module(name, needs, body) body('MasterOptions_' .. name) end"


def module_test(tested_path, **runtime_args):
    """A Lua runtime for a test of one file: Shared.lua loaded (load_shared), and MasterOptions_Module running a
    module's body at once, as its old addon did."""
    from lupa import LuaRuntime
    lua = LuaRuntime(**runtime_args)
    load_shared(lua, tested_path)
    lua.execute(MODULE_STUB)
    return lua


# The small fakes most module tests need (each test adds or overrides what it needs after them):
# frames with events (FRAMES, CreateFrame, Fire), timers (queued: RunTimers() runs one round, Run(n) up to n rounds;
# or run at once with timers_now), and errors counted (ERRS).
FAKE_FRAMES = r'''
unpack = unpack or table.unpack
FRAMES, TIMERS, ERRS = {}, {}, 0
function CreateFrame() local f = { ev = {} }
  function f:RegisterEvent(e) self.ev[e] = true end
  function f:SetScript(k, fn) self[k] = fn end
  FRAMES[#FRAMES + 1] = f; return f end
C_Timer = { After = function(d, fn) if TIMERS_NOW then fn() else TIMERS[#TIMERS + 1] = fn end end }
function RunTimers() local t = TIMERS; TIMERS = {}; for _, fn in ipairs(t) do fn() end end
function Run(n) for _ = 1, (n or 10) do RunTimers() end end
function Fire(e, ...) for _, f in ipairs(FRAMES) do if f.ev[e] and f.OnEvent then f.OnEvent(f, e, ...) end end end
function MasterOptions_ReportError(_, _, e) ERRS = ERRS + 1; io.write("ERR ", tostring(e), "\n") end
-- a fake Shortest Path journey API (Estimate: the test's): ROUTE (the stops handed over), OWNER, AT (its stop now), SENT (how
-- many handed), WHY (Ended); none taken in a fight (COMBAT)
function FakePath(estimate) ROUTE, AT, SENT, WHY = nil, 1, 0, nil
  ShortestPathForever = { API = { Estimate = estimate,
    NavigateRoute = function(owner, stops) if COMBAT then return false end ROUTE, OWNER, AT, SENT = stops, owner, 1, SENT + 1; return true end,
    CurrentStop = function(owner) return ROUTE and owner == OWNER and AT or nil end, Ended = function() return WHY end,
    Cancel = function(owner) local had = ROUTE ~= nil and owner == OWNER; ROUTE = nil; return had end } } end
-- the /mo commands modules register: the table returned, by word; their minimap menu lines: MENU, by id
function FakeCommands() local r = {}; MENU = {}
  MasterOptions_Modules = { RegisterCommand = function(w, fn) r[w] = fn end, RegisterMenuItem = function(id, item) MENU[id] = item end }
  return r end
'''


def fake_frames(lua, timers_now=False):
    lua.globals().TIMERS_NOW = timers_now
    lua.execute(FAKE_FRAMES)

def frames_test(tested_path, setup=None):
    """module_test with the small fakes (fake_frames) and an empty MasterOptionsDB already in, then setup (Lua) run."""
    lua = module_test(tested_path)
    fake_frames(lua)
    lua.execute("MasterOptionsDB = {}")
    if setup:
        lua.execute(setup)
    return lua


# GameTooltip, as the hidden reads use it: lines LEFT[i] / RIGHT[i] (RIGHTCOL[i]: a right text's colour), its
# GameTooltipTextLeft/Right1..12 font strings; never on screen. A test adds the Set... that fills LEFT and RIGHT.
FAKE_TOOLTIP = r'''
LEFT, RIGHT, RIGHTCOL = {}, {}, {}
GameTooltip = {}
function GameTooltip:GetName() return "GameTooltip" end
function GameTooltip:NumLines() return #LEFT end
function GameTooltip:SetOwner(o) self.owner = o end
function GameTooltip:GetOwner() return self.owner end
function GameTooltip:IsShown() return false end
function GameTooltip:GetItem() return nil end
function GameTooltip:Hide() end
function GameTooltip:Show() end
function GameTooltip:AddLine() end
for i = 1, 12 do
  _G["GameTooltipTextLeft" .. i] = { GetText = function() return LEFT[i] end }
  _G["GameTooltipTextRight" .. i] = { GetText = function() return RIGHT[i] end, IsShown = function() return RIGHT[i] ~= nil end,
    GetTextColor = function() local c = RIGHTCOL[i] or { 1, 1, 1 }; return c[1], c[2], c[3] end }
end
'''


def fake_tooltip(lua):
    lua.execute(FAKE_TOOLTIP)


# Crafter's Journal's recipe data, added to the test's CraftersJournal (made when missing): Tailoring, your skill
# SKILL (nil: you haven't the profession); recipe items 300 (Red Linen Robe, trains at 25), 301 (trains at 200),
# 302 (one you know); your alt "Alt" knows only the robe; 303 is a Horde recipe
FAKE_CJ_RECIPES = r'''
  CraftersJournal = CraftersJournal or {}
  SKILL = 100
  CraftersJournal.PROFESSIONS = { { key = "Tailoring" } }
  CraftersJournal.Data = { Tailoring = { skillLine = 197, recipes = {
    [2389] = { name = "Red Linen Robe", scroll = 300, train = 25 },
    [2390] = { name = "Deep Robe", scroll = 301, train = 200 },
    [2391] = { name = "Known Robe", scroll = 302, train = 10 },
    [2392] = { name = "Horde Robe", scroll = 303, train = 10, faction = "Horde" } } } }
  CraftersJournal.db = CraftersJournal.db or {}
  CraftersJournal.db.known = { ["Me-1"] = { Tailoring = { 2391 } }, ["Alt-2"] = { Tailoring = { 2389 } } }
  function CraftersJournal:IsRecipeKnown(s) return s == 2391 end
  function CraftersJournal:HasSpecialization() return false end
  function CraftersJournal:GetProfessionSkill() return SKILL end
  function CraftersJournal:ProfLabel(k) return k end
  function CraftersJournal:CharKey() return "Me-1" end
  function UnitFactionGroup() return "Alliance" end
'''


def fake_cj_recipes(lua):
    lua.execute(FAKE_CJ_RECIPES)


def module_source(tested_path):
    return open(tested_path, encoding="utf-8").read()


class Checks:
    """check(name, got, want) prints ok / FAIL (with what it got); done() prints the ERRORS line and exits 1 on any."""
    def __init__(self):
        self.fails = []

    def __call__(self, name, got, want):
        ok = got == want
        print(("ok   " if ok else "FAIL ") + name + ("" if ok else "  got %r want %r" % (got, want)))
        if not ok:
            self.fails.append(name)

    def done(self):
        print("ERRORS: %d" % len(self.fails))
        if self.fails:
            sys.exit(1)
