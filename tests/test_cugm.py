# CheapUpgrades_GearMatic: CheapUpgrades gets a "GearMatic" weights profile per spec from GearMatic's own spec
# weights, in its units (ratings -> per 1%), used unless you picked a profile of your own; kept up to date.
import sys
src = open(sys.argv[1], encoding="utf-8").read()
import os as _os, sys as _sys; _sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))  # (run with -I)
from shared_lua import module_test; lua = module_test(_sys.argv[1])
from shared_lua import fake_frames; fake_frames(lua)
lua.execute(r'''
  -- GearMatic: a druid's spec lines (+ a Pawn copy: not used while GearMatic is on its own weights - BUILTIN)
  GM_SCALES = {
    { name = "Pawn copy", spec = "Balance", weights = { spellpower = 99 } },
    { speclogic = true, specToken = "Balance", weights = { spellpower = 6, spelldamage = 6, critrating = 3, hitrating = 7,
      intellect = 1.2, weaponskill_mh_1 = 5 } },
    { speclogic = true, specToken = "Feral_DPS", weights = { agility = 6, strength = 5, critrating = 4.2, feralattackpower = 2 } },
    { speclogic = true, specToken = "Feral_Tank", weights = { stamina = 4, agility = 2, dodgerating = 1, armor = 0.1 } },
    { bundled = true, spec = "Restoration", weights = { healing = 2, intellect = 1, mp5 = 2 } },
  }
  GearMatic = { Compat = { CurrentCharKey = function() return "R-Me" end },
                ScaleImport = { GetScalesForClass = function() return GM_SCALES end,
                                IsBuiltinChosen = function() return BUILTIN end } }
  BUILTIN = true
  -- CheapUpgrades: the profile API (Profiles.lua) as it behaves
  PROFILES, EVALS, CREATES = {}, 0, 0
  CheapUpgrades = { chardb = { profile = { BEAR = "My bear" } }, db = {} }
  function CheapUpgrades:GetClass() return "DRUID" end
  function CheapUpgrades:Evaluate() EVALS = EVALS + 1 end
  CheapUpgrades.Profiles = {
    Known = function() local k = {} for _, s in ipairs({ "STRENGTH", "AGILITY", "STAMINA", "INTELLECT", "SPELL_POWER", "HEALING",
      "CRIT", "HIT", "DODGE", "ARMOR", "MP5", "FERAL_ATTACK_POWER" }) do k[s] = true end return k end,
  }
  local P = CheapUpgrades.Profiles
  function P:Get(class, spec, name) for _, p in ipairs(PROFILES) do if p.class == class and p.spec == spec and p.name == name then return p end end end
  function P:Create(spec, name, weights, class) CREATES = CREATES + 1
    local p = { spec = spec, name = name, weights = weights, class = class }; PROFILES[#PROFILES + 1] = p; return p end
  function P:SetActive(spec, name) CheapUpgrades.chardb.profile[spec] = name end
  function Prof(spec) return P:Get("DRUID", spec, "GearMatic") end
  -- CheapUpgrades' welcome box (Options:MaybeAskSpec) and GearMatic's Main spec pick
  ASKED = 0
  CheapUpgrades.Options = { MaybeAskSpec = function() ASKED = ASKED + 1 end, Load = function() end }
  -- (as GearMatic: every pick ends in InvalidateSpecLogicCache, through its table; its settings call their own copy of SetMainSpec)
  local SI = GearMatic.ScaleImport
  SI.InvalidateSpecLogicCache = function() end
  SI.SetMainSpec = function() SI.InvalidateSpecLogicCache() end
  SETTINGS_PICK = SI.SetMainSpec
  if not hooksecurefunc then function hooksecurefunc(t, n, fn) local old = t[n]; t[n] = function(...) local r = old(...); fn(...); return r end end end
  -- the player, and dual spec: the talent set in use
  function UnitName() return "Me" end; function GetRealmName() return "" end; function UnitClass() return "Druid", "DRUID" end
  SET = 1; C_SpecializationInfo = { GetActiveSpecGroup = function() return SET end }
''')
lua.eval("function(s) return load(s, '=p') end")(src)("MasterOptions_CheapUpgrades_GearMatic")
E, L = lua.eval, lua.execute
L('Fire("PLAYER_LOGIN"); RunTimers()')
close = lambda a, b: a is not None and abs(a - b) < 1e-3
res = {
    "a profile per spec GearMatic has": all(E('Prof("%s") ~= nil' % k) for k in ("BALANCE", "CAT", "BEAR", "RESTO")),
    "Balance: shown against spell power (1.0), not doubled with spell damage": close(E('Prof("BALANCE").weights.SPELL_POWER'), 1.0),
    "Balance: crit per rating -> per 1% (3 x 14 / 6)": close(E('Prof("BALANCE").weights.CRIT'), 7.0),
    "Balance: hit per rating -> per 1% (7 x 10 / 6)": close(E('Prof("BALANCE").weights.HIT'), 11.6667),
    "Balance: from GearMatic's spec line, not the Pawn copy": not close(E('Prof("BALANCE").weights.SPELL_POWER'), 99 / 6),
    "weapon skill left out (no such stat)": E('next(Prof("BALANCE").weights, nil) ~= nil and Prof("BALANCE").weights.WEAPONSKILL_MH_1 == nil'),
    "Feral_DPS -> Cat, against its largest main stat (agility, not strength)": close(E('Prof("CAT").weights.AGILITY'), 1.0) and close(E('Prof("CAT").weights.STRENGTH'), 5 / 6),
    "Feral_Tank -> Bear, dodge per 1% (x12)": close(E('Prof("BEAR").weights.DODGE'), 12 / 2),
    "Restoration from the bundled pool": close(E('Prof("RESTO").weights.HEALING'), 1.0),
    "used where you had nothing": all(E('CheapUpgrades.chardb.profile.%s' % k) == "GearMatic" for k in ("BALANCE", "CAT", "RESTO")),
    "your own Bear profile stays in use": E('CheapUpgrades.chardb.profile.BEAR') == "My bear",
    "CheapUpgrades re-evaluated": E("EVALS") == 1,
}
L('CREATES, EVALS = 0, 0; Fire("PLAYER_LEVEL_UP"); RunTimers()')
res["nothing changed: nothing rewritten, no re-evaluation"] = E("CREATES") == 0 and E("EVALS") == 0
L('GM_SCALES[2].weights.critrating = 6; Fire("PLAYER_TALENT_UPDATE"); RunTimers()')
res["GearMatic's weights changed: the profile follows"] = close(E('Prof("BALANCE").weights.CRIT'), 14.0) and E("CREATES") == 0 and E("EVALS") == 1
L('EVALS = 0; GearMatic.ScaleImport.PawnLiveScaleName = function() return "Pawn Forever: Balance" end; Fire("PLAYER_TALENT_UPDATE"); RunTimers()')
res["GearMatic on Pawn's scale: stands aside (CheapUpgrades follows Pawn), your own kept"] = (
    all(E('CheapUpgrades.chardb.profile.%s' % k) is None for k in ("BALANCE", "CAT", "RESTO"))
    and E('CheapUpgrades.chardb.profile.BEAR') == "My bear" and E("EVALS") == 1 and E('Prof("BALANCE") ~= nil'))
L('GearMatic.ScaleImport.PawnLiveScaleName = function() return nil end; Fire("PLAYER_TALENT_UPDATE"); RunTimers()')
res["GearMatic back on its own weights: the profiles in use again"] = E('CheapUpgrades.chardb.profile.BALANCE') == "GearMatic"
# a scale imported into GearMatic: followed while GearMatic uses imports; its own spec line once it's on built-in
L('BUILTIN = false; Fire("PLAYER_TALENT_UPDATE"); RunTimers()')
res["GearMatic scoring with an imported scale: CheapUpgrades follows the import"] = (
    close(E('Prof("BALANCE").weights.SPELL_POWER'), 1.0) and E('Prof("BALANCE").weights.CRIT') is None and E('Prof("BALANCE").weights.HIT') is None)
L(r'''
  BUILTIN = true
  -- the import takes Balance's line in GetScalesForClass: GearMatic's own Balance weights aren't listed there
  BALANCE_LINE = table.remove(GM_SCALES, 2)
  GearMatic.ResolveSpecToken = function(flavor, class, idx, role)
    if idx == 1 then return "Balance" elseif idx == 2 then return role == "dps" and "Feral_DPS" or role == "tank" and "Feral_Tank" or nil
    elseif idx == 4 then return "Restoration" end end
  GearMatic.SpecLogicWeights = { BuildForChar = function(flavor, class, tok)
    if tok == "Balance" then return { spellpower = 5, critrating = 5 } end end }
  Fire("PLAYER_TALENT_UPDATE"); RunTimers()
''')
res["GearMatic on its own weights, its Balance line hidden by an import: built from its spec logic"] = close(E('Prof("BALANCE").weights.CRIT'), 14.0) and close(E('Prof("BALANCE").weights.SPELL_POWER'), 1.0)
L('table.insert(GM_SCALES, 2, BALANCE_LINE); GearMatic.SpecLogicWeights = nil')
# CheapUpgrades follows GearMatic's spec: its welcome box answered from GearMatic
L('CUR = nil; GearMatic.ScaleImport.IsCurrentSpecScale = function(s) return CUR ~= nil and s.specToken == CUR end')
L('CheapUpgrades.Options:MaybeAskSpec()')
res["GearMatic not sure yet (no talents): no box, CheapUpgrades' own first spec for now"] = (
    E("ASKED") == 0 and E("CheapUpgrades.chardb.specAsked") is True and E("CheapUpgrades.chardb.spec") is None)
L('CUR = "Feral_Tank"; Fire("CHARACTER_POINTS_CHANGED"); RunTimers()')
res["talents in Feral, GearMatic's bear: CheapUpgrades on Bear"] = (
    E("CheapUpgrades.chardb.spec") == "BEAR" and E("CheapUpgrades.chardb.watchSpecs.BEAR") is True)
L('CUR = "Balance"; Fire("PLAYER_TALENT_UPDATE"); RunTimers()')
res["GearMatic's spec changes: followed, the old one no longer watched"] = (
    E("CheapUpgrades.chardb.spec") == "BALANCE" and E("CheapUpgrades.chardb.watchSpecs.BEAR") is None)
L('CheapUpgrades.chardb.spec = "RESTO"; CUR = "Feral_DPS"; Fire("PLAYER_TALENT_UPDATE"); RunTimers()')
res["a spec you picked in CheapUpgrades stays yours"] = E("CheapUpgrades.chardb.spec") == "RESTO"
L('CheapUpgrades.chardb.spec = "BALANCE"; SETTINGS_PICK("Feral_DPS"); RunTimers()')
res["a Main spec picked in GearMatic, in its settings too (their own copy of SetMainSpec): followed"] = E("CheapUpgrades.chardb.spec") == "CAT"
# dual spec: each set's spec remembered; the other set's is the off-spec - exactly the two watched, a third unticked
L('SET = 2; CUR = "Balance"; Fire("ACTIVE_TALENT_GROUP_CHANGED"); RunTimers()')
W = lambda: ",".join(sorted(k for k, v in E("CheapUpgrades.chardb.watchSpecs").items() if v))
res["dual spec: the other set's spec (Cat) watched beside this one's (Balance)"] = E("CheapUpgrades.chardb.spec") == "BALANCE" and W() == "BALANCE,CAT"
L('CheapUpgrades.chardb.watchSpecs.RESTO = true; SET = 1; CUR = "Feral_DPS"; Fire("ACTIVE_TALENT_GROUP_CHANGED"); RunTimers()')
res["...switching back swaps them, a third spec unticked"] = E("CheapUpgrades.chardb.spec") == "CAT" and W() == "BALANCE,CAT"
L('MasterOptions_Shared.SetOffSpec("RESTO"); Fire("PLAYER_TALENT_UPDATE"); RunTimers()')
res["an off-spec picked in /mo: that one instead"] = W() == "CAT,RESTO"
L('CheapUpgrades.chardb.spec = "RESTO"; CheapUpgrades.chardb.watchSpecs.BALANCE = true; Fire("PLAYER_TALENT_UPDATE"); RunTimers()')
res["CheapUpgrades moved to the off-spec by itself: not taken for your pick"] = E("CheapUpgrades.chardb.spec") == "CAT" and W() == "CAT,RESTO"
# CheapUpgrades' own spec for the bag slots, per talent set (0.18.21): the one you play; one you chose there stays
L('function CheapUpgrades:BagSpecKey() end; Fire("PLAYER_TALENT_UPDATE"); RunTimers()')
res["bag slots show the spec you play, in this talent set only"] = E("CheapUpgrades.chardb.bagSpec[1]") == "CAT" and E("CheapUpgrades.chardb.bagSpec[2]") is None
L('CheapUpgrades.chardb.bagSpec[1] = nil; Fire("PLAYER_TALENT_UPDATE"); RunTimers()')
res["...Every ticked spec chosen in CheapUpgrades: left"] = E("CheapUpgrades.chardb.bagSpec[1]") is None
L('''CheapUpgrades.ctx = {}
  function CheapUpgrades:WatchedInfo() return { { info = { state = "upgrade", pct = 99 } }, { info = { state = "upgrade", pct = 5 } } } end''')
res["before 0.18.21: the biggest over the ticked specs"] = E('MasterOptions_Shared.CheapUpgradesBest("item:1").pct') == 99
L('function CheapUpgrades:BagInfo() return { { info = { state = "upgrade", pct = 5 } } } end')
res["...since: the bag spec's, not the off-spec's bigger one"] = E('MasterOptions_Shared.CheapUpgradesBest("item:1").pct') == 5
L('MasterOptions_Shared.SetOffSpec(nil)')
L('MasterOptionsDB.cuFollowSpec = false; CheapUpgrades.chardb.specAsked = nil; CheapUpgrades.Options:MaybeAskSpec()')
res["row off: CheapUpgrades asks itself"] = E("ASKED") == 1
L('MasterOptionsDB.cuFollowSpec = nil')
# levelling: CheapUpgrades makes percent stats (and Agility's crit share) smaller below 60; GearMatic's are for your level
L(r"""
  CheapUpgrades.Scoring = {
    LevelFactor = function(l) return math.max(0.3, math.min(1, l / 60)) end,
    AddLevelKeys = function(w) if (w.FERAL_ATTACK_POWER or 0) < (w.AGILITY or 0) and not w.AGILITY_NONCRIT then w.AGILITY_NONCRIT = w.FERAL_ATTACK_POWER end return w end,
    LevelWeight = function(w, s, f) if s == "CRIT" or s == "HIT" or s == "DODGE" then return w[s] * f end
      if s == "AGILITY" and w.AGILITY_NONCRIT then return w.AGILITY_NONCRIT + (w.AGILITY - w.AGILITY_NONCRIT) * f * 1.2 end return w[s] or 0 end }
  function Counted(spec, s) local w = {} for k, v in pairs(Prof(spec).weights) do w[k] = v end
    CheapUpgrades.Scoring.AddLevelKeys(w); return CheapUpgrades.Scoring.LevelWeight(w, s, CheapUpgrades.Scoring.LevelFactor(30)) end
  LEVEL = 30; function UnitLevel() return LEVEL end
  Fire("PLAYER_LEVEL_UP"); RunTimers()
""")
res["at 30: crit as CheapUpgrades counts it is GearMatic's (4.2 x 14 / 6)"] = close(E('Counted("CAT", "CRIT")'), 9.8) and close(E('Prof("CAT").weights.CRIT'), 19.6)
res["...Agility too (its crit share)"] = close(E('Counted("CAT", "AGILITY")'), 1.0) and not close(E('Prof("CAT").weights.AGILITY'), 1.0)
res["...strength, with no level rule: as it is"] = close(E('Prof("CAT").weights.STRENGTH'), 5 / 6)
L('LEVEL = 60; Fire("PLAYER_LEVEL_UP"); RunTimers()')
res["at 60: GearMatic's as they are"] = close(E('Prof("CAT").weights.CRIT'), 9.8) and close(E('Prof("CAT").weights.AGILITY'), 1.0)
L('CheapUpgrades.Scoring = nil')
L('GearMatic.ScaleImport = nil; Fire("PLAYER_LEVEL_UP"); RunTimers()')
res["GearMatic not ready: nothing done, no error"] = E("ERRS") == 0
for k, v in res.items():
    print(("ok   " if v else "FAIL ") + k)
print("ERRORS:", sum(1 for v in res.values() if not v))
