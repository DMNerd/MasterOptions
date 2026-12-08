# ForeverFishing_Training: what the next Fishing rank needs, said once when it can be learned and at the cap; the way there.
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (run with -I)
from shared_lua import module_test, module_source, fake_frames, Checks
lua = module_test(sys.argv[1], unpack_returned_tuples=True)
fake_frames(lua)
check, L, E = Checks(), lua.execute, lua.eval
L(r"""
  SKILL, CAP, LEVEL, BAG, QUESTON, COMBAT, SAID, WENT = 40, 75, 8, {}, false, false, {}, nil
  function print(s) SAID[#SAID + 1] = s end
  function Said() local s = table.concat(SAID, " & "); SAID = {}
    return (s:gsub("|cff4da6ffMaster Options|r: ", ""):gsub("|c%x%x%x%x%x%x%x%x|H[^|]*|h(.-)|h|r", "%1")) end
  function UnitLevel() return LEVEL end
  function UnitName() return "Test", "Char" end
  function GetRealmName() return "" end
  function UnitFactionGroup() return "Alliance" end
  function InCombatLockdown() return COMBAT end
  C_Item = { GetItemCount = function(id) return BAG[id] or 0 end }
  C_QuestLog = { IsOnQuest = function(q) return q == 6607 and QUESTON end }
  function SetItemRef() end
  function hooksecurefunc(n, fn) local old = _G[n]; _G[n] = function(...) old(...); fn(...) end end
  MasterOptions_Modules = { RegisterCommand = function(w, fn) if w == "fishing" then CMD = fn end end }
  ForeverFishing = { fishingRankInfo = { [75] = { name = "Apprentice", nextCap = 150 }, [150] = { name = "Journeyman", minSkill = 50, minLevel = 10, nextCap = 225 },
      [225] = { name = "Expert", minSkill = 125, minLevel = 20, nextCap = 300 }, [300] = { name = "Artisan", minSkill = 225, minLevel = 35 } },
    GetJournalSkills = function() return { Fishing = SKILL and { base = SKILL, trainedCap = CAP, value = SKILL + 5 } or { value = 0 } } end,
    GetFishingTrainingSources = function(_, rank, faction) return { { name = "Near", label = "Near, Over the hill", mapID = 1, x = 0.1, y = 0.2 },
      { name = "Lost", label = "Lost, Nowhere", x = 0.1, y = 0.2 }, { name = "Quick", label = "Quick, By the road", mapID = 2, x = 0.3, y = 0.4 } } end,
    OpenGuideMapPoint = function(_, p) SHOWN = p.name end }
  TIMES = { 900, 300 }
  PATH = { API = { Estimate = function(_, _, _, map) return TIMES[map] or (map > 1000 and 1200) or nil, "none" end,
    NavigateRoute = function(_, s) WENT = ("%s %d %.2f %.2f"):format(s[1].title, s[1].map, s[1].x, s[1].y); return true end } }
  ShortestPathForever = PATH
  function Event(e) Fire(e or "SKILL_LINES_CHANGED"); Run(3); return Said() end
  function Now() CMD(""); return Said() end
  function Click() WENT = nil; SetItemRef("addon:MasterOptions:fishing"); Run(10); return (WENT or "-") .. " / " .. Said() end
""")
lua.eval("function(s) return load(s, '=fishing') end")(module_source(sys.argv[1]))()
check("not enough skill or level: nothing said", E("Event('PLAYER_ENTERING_WORLD')"), "")
check("/mo fishing: what's missing", E("Now()"), "Fishing 40/75: Journeyman (up to 150) needs skill 50 and level 10.")
L("SKILL = 75")
check("at the cap below the level: said", E("Event()"), "Fishing 75/75: Journeyman (up to 150) needs level 10.")
check("...once", E("Event()"), "")
L("LEVEL = 10")
check("the level: it can be learned", E("Event('PLAYER_LEVEL_UP')"), "Fishing 75/75: you can learn Journeyman now (up to 150): at a Fishing trainer. [Take me there]")
check("...once", E("Event()"), "")
check("the link: the trainer reached soonest", E("Click()"), "Quick 2 0.30 0.40 / to Quick, By the road (5 min).")
L("COMBAT = true")
check("in a fight: no journey", E("Click()").startswith("- / not in a fight"), True)
L("COMBAT = false; TIMES = {}")
check("no way there: said", E("Click()"), "- / Shortest Path found no way to Near, Over the hill.")
L("ShortestPathForever = nil")
check("without Shortest Path: Forever Fishing's map mark", (E("Click()"), E("SHOWN")), ("- / Near, Over the hill.", "Near"))
L("ShortestPathForever = PATH; CAP = 150; SKILL = 126; LEVEL = 20")
HEMING = "you can learn Expert now (up to 225): buy the book Expert Fishing - The Bass and You from Old Man Heming in Booty Bay. [Take me there]"
check("Expert: the book", E("Event()"), "Fishing 126/150: " + HEMING)
L("SKILL = 140")
check("...more skill: not again", E("Event()"), "")
L("SKILL = 150")
check("...at the cap: once more", (E("Event()"), E("Event()")), ("Fishing 150/150: " + HEMING, ""))
check("the link: Booty Bay", E("Click()"), "Old Man Heming 1434 0.27 0.77 / to Old Man Heming, Booty Bay (20 min).")
L("BAG[16083] = 1")
check("the book in your bags: read it", E("Now()"), "Fishing 150/150: you can learn Expert now (up to 225): read the book in your bags, Expert Fishing - The Bass and You.")
L("CAP = 225; SKILL = 225; LEVEL = 35")
check("Artisan: Nat Pagle's quest", E("Event()"), "Fishing 225/225: you can learn Artisan now (up to 300): do Nat Pagle's quest in Dustwallow Marsh, Nat Pagle, Angler Extreme. [Take me there]")
L("QUESTON = true; BAG[16967] = 1; BAG[16968] = 1; BAG[16969] = 1")
check("...with the quest, fish missing: nothing by itself", E("Event('BAG_UPDATE_DELAYED')"), "")
check("...asked: the fish still to catch, no journey", E("Click()"), "- / Fishing 225/225: you can learn Artisan now (up to 300): still to catch for Nat Pagle: Misty Reed Mahi Mahi (Swamp of Sorrows).")
L("BAG[16970] = 1")
check("...the last fish: said once", (E("Event('BAG_UPDATE_DELAYED')"), E("Event('BAG_UPDATE_DELAYED')")),
      ("Fishing 225/225: you can learn Artisan now (up to 300): you have the fish for Nat Pagle in Dustwallow Marsh. [Take me there]", ""))
L("CAP = 300; SKILL = 250")
check("Artisan learned: nothing left", (E("Event()"), E("Now()")), ("", "Fishing 250/300: no rank left to learn."))
L("SKILL = nil")
check("no Fishing: nothing by itself", (E("Event()"), E("Now()")), ("", "you haven't learned Fishing."))
check("no errors", E("ERRS"), 0)
check.done()
