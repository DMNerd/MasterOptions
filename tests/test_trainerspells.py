# TrainerSpells: a gold star on the trainer's spells your spec or your talents use, silver on what the whole class wants, blue for the
# off-spec; none on known or ignored ones; a talent naming too many spells counts for none of them.
import os, re, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (run with -I)
from shared_lua import module_test, module_source, fake_frames, Checks
lua = module_test(sys.argv[1], unpack_returned_tuples=True)
check = Checks()
fake_frames(lua)
L, E = lua.execute, lua.eval
L(r"""
  CLASS, TAB, CUSPEC, OFF, IGNORED, WEAPON, TRADE = "ROGUE", 2, nil, nil, {}, nil, false
  function UnitClass() return CLASS, CLASS end
  GearMatic = { ScaleImport = { GetActiveSpecIndex = function() return TAB end } }
  CheapUpgrades = { GetSpec = function() return CUSPEC and { key = CUSPEC } end }
  MasterOptions_Shared.OffSpec = function() return OFF end
  MasterOptions_Shared.GetItemInfoInstant = function(id) return id, "", "", "", 0, 2, id end -- (the fake weapon's ID: its subclass)
  function GetInventoryItemID() return WEAPON end
  function IsTradeskillTrainer() return TRADE end
  NAMES = { [1757] = "Finsterer Stoss", [1758] = "Finsterer Stoss", [53] = "Meucheln", [2589] = "Meucheln", [8647] = "Ruestung", [6760] = "Ausweiden", [1943] = "Blutung",
    [5221] = "Shred", [6808] = "Maul", [703] = "Erdrosseln", [1776] = "Solarplexus", [1833] = "Fieser Trick" }
  C_Spell = { GetSpellName = function(id) if LATE then return nil end return NAMES[id] or ("spell " .. id) end }
  Enum = { TooltipDataType = { Spell = 1, Item = 0 } }
  STATE, KIND = "available", 1
  SERVICES, TALENTS = {}, {}
  function GetTrainerServiceInfo(i) return SERVICES[i] or "x", STATE end
  function GetNumTrainerServices() return #SERVICES end
  function GetNumTalentTabs() return 1 end
  function GetNumTalents() return #TALENTS end
  function GetTalentInfo(_, i) return TALENTS[i][1], "", 1, 1, TALENTS[i][3] or 1, 5 end
  C_TooltipInfo = { GetTrainerService = function(i) return { type = KIND, id = i } end, -- (a row's index here: its spell)
    GetTalent = function(_, i) return { lines = { { leftText = TALENTS[i][1] }, { leftText = TALENTS[i][2] } } } end }
  WT_API = { IsIgnored = function(id) return IGNORED[id] == true end }
  GameTooltip = { SetTrainerService = function() end, AddLine = function(_, s) LINE = s end, Show = function() end }
  function hooksecurefunc(t, n, fn) if type(t) == "string" then t, n, fn = _G, t, n end local old = t[n]; t[n] = function(...) old(...); fn(...) end end
  MADE = 0
  ROW = { icon = {}, CreateTexture = function() MADE = MADE + 1
    local t = { shown = true }
    function t:Show() self.shown = true end function t:Hide() self.shown = false end
    function t:SetVertexColor(r, _, b) self.color = r == 1 and "yellow" or b == 1 and "blue" or "silver" end
    for _, k in ipairs({ "SetTexture", "SetSize", "SetPoint", "SetDesaturated" }) do t[k] = function() end end
    STAR = t; return t end }
  function Star(id) ClassTrainerFrame_InitServiceButton(ROW, { data = { skillIndex = id } })
    return not (STAR and STAR.shown) and "-" or STAR.color end
  function Line(id) LINE = nil; GameTooltip:SetTrainerService(id); return LINE end
""")
lua.eval("function(s) return load(s, '=trainer') end")(module_source(sys.argv[1]))()
star, line = E("function(id) return Star(id) end"), E("function(id) return Line(id) end")
L("function ClassTrainerFrame_InitServiceButton() end; Fire('ADDON_LOADED', 'Blizzard_Other')")
check("another addon of the game's loaded: nothing yet", star(1757), "-")
L("Fire('ADDON_LOADED', 'Blizzard_TrainerUI')")
check("Combat: Sinister Strike, its later rank by its name", (star(1757), star(1758)), ("yellow", "yellow"))
check("...said in the tooltip", line(1758), "Recommended for Combat")
check("...what the whole class wants: silver", (star(6760), line(6760)), ("silver", "Good for every ROGUE"))
check("...not Expose Armor; the row's star is taken away again", (star(8647), line(8647)), ("-", None))
check("Backstab without a dagger: none", star(2589), "-")
L("WEAPON = 15")
check("...with one: yes", star(2589), "yellow")
L("WEAPON = 7; OFF = 'SUB'")
check("...for the off-spec: blue", (star(2589), line(2589)), ("blue", "Recommended for your off-spec, Subtlety"))
check("...one both use: yellow", star(1943), "yellow")
check("one star made for the row", E("MADE"), 1)
L("IGNORED[1757] = true")
check("ignored in What's Training: none", star(1757), "-")
L("IGNORED = {}; STATE = 'used'")
check("known already: none", star(1757), "-")
L("STATE = 'unavailable'")
check("a later level's: marked", star(1757), "yellow")
L("STATE = 'available'; KIND = 0")
check("not a spell: none", star(1757), "-")
L("KIND = 1; TRADE = true")
check("a profession trainer: none", star(1757), "-")
L("""TRADE = false; OFF = nil; WEAPON = nil
  SERVICES = { "Finsterer Stoss", "Meucheln", "Erdrosseln", "Solarplexus", "Fieser Trick" }
  TALENTS = { { "Verbessertes Meucheln", "Meucheln macht mehr Schaden." }, { "Schmutzige Tricks", "Fieser Trick und Erdrosseln kosten weniger." },
    { "Toedlichkeit", "Finsterer Stoss, Solarplexus, Meucheln: mehr kritischer Schaden." }, { "Verbesserter Finsterer Stoss", "", 1 },
    { "Ungelernt", "Solarplexus", 0 } }
  Fire("PLAYER_TALENT_UPDATE")""")
check("a talent named after a spell: gold, though no dagger", (star(53), line(53)), ("yellow", "Recommended: your talent Verbessertes Meucheln uses it"))
check("a talent naming two of the trainer's: both gold", (star(703), star(1833)), ("yellow", "yellow"))
check("one naming more (Lethality), or without points: nothing from it", star(1776), "silver")
check("your spec's and a talent's: both said", line(1757), "Recommended for Combat, and your talent Verbesserter Finsterer Stoss uses it")
L("TALENTS = {}; Fire('CHARACTER_POINTS_CHANGED')")
check("talents unlearned: worked out again", star(53), "-")
L("TRADE = false; OFF = nil; TAB = nil; CUSPEC = 'SUB'")
check("without GearMatic's answer: CheapUpgrades' spec", (star(53), line(53)), ("yellow", "Recommended for Subtlety"))
L("CUSPEC = nil")
check("no spec known: none", star(1757), "-")
L("CLASS = 'DRUID'; TAB = 2; CUSPEC = 'BEAR'; LATE = true")
check("Feral, bear by CheapUpgrades: bear's, not the cat's; by ID while the names load", (star(6808), star(5221)), ("yellow", "-"))
L("LATE = false; CUSPEC = 'CAT'")
check("...cat", (star(6808), star(5221)), ("-", "yellow"))
gaps = E(r"""(function() local m, bad = MasterOptions_TrainerSpells, {}
  for class, tabs in pairs(m.TABS) do
    for _, key in ipairs(tabs) do if not (m.SPELLS[class] and m.SPELLS[class][key] and m.NAMES[key]) then bad[#bad + 1] = class .. key end end
    for _, specs in pairs(MasterOptions_Shared.GM_TO_CU_SPECS[class]) do for _, key in ipairs(specs) do
      if not (m.SPELLS[class][key] and m.NAMES[key]) then bad[#bad + 1] = class .. key end end end
  end return table.concat(bad, " ") end)()""")
check("every class and every spec CheapUpgrades knows has a list and a name", gaps, "")
check("no errors", E("ERRS"), 0)
check.done()
