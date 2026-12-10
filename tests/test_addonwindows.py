# AddonWindows: the colours Dungeon Journal, Crafter's Journal, the flight map, Forever Fishing and Sparkles paint as the grey
# of the same brightness while Style > Addon windows says Classic grey - frames there before the pick and frames made after
# it - backgrounds only where set, Forever Fishing's own pictures, its bar's gold border and dark fills without colour,
# GearMatic's bag border (LibMatic) without colour, other addons' frames left; Their own:
# the colours they asked for back.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (the tests' folder, for -I)
from shared_lua import frames_test, Checks
lua = frames_test(sys.argv[1], r'''
function hooksecurefunc(t, k, fn) local orig = t[k]; t[k] = function(...) local r = { orig(...) }; fn(...); return unpack(r) end end
-- the backdrop template's two colours; a frame copies the mixin's functions when it's made (Mixin)
BackdropTemplateMixin = {
  SetBackdropBorderColor = function(self, r, g, b, a) self.border = { r, g, b, a } end,
  GetBackdropBorderColor = function(self) if self.border then return unpack(self.border) end end,
  SetBackdropColor = function(self, r, g, b, a) self.back = { r, g, b, a } end,
  GetBackdropColor = function(self) if self.back then return unpack(self.back) end end,
}
function Tex(file, atlas)
  local t = { file = file, atlas = atlas, grey = false }
  function t:GetTexture() return self.file end
  function t:GetAtlas() return self.atlas end
  function t:SetDesaturated(v) self.grey = v end
  return t
end
function Win(name, parent, regions)
  local f = { name = name, parent = parent, kids = {}, regions = regions or {}, shown = {} }
  for k, v in pairs(BackdropTemplateMixin) do f[k] = v end
  function f:GetName() return self.name end
  function f:GetParent() return self.parent end
  function f:GetChildren() return unpack(self.kids) end
  function f:GetRegions() return unpack(self.regions) end
  function f:HookScript(k, fn) self.shown[#self.shown + 1] = fn end
  function f:Show() for _, fn in ipairs(self.shown) do fn(self) end end
  if parent then parent.kids[#parent.kids + 1] = f end
  if name then _G[name] = f end
  return f
end
-- there before the pick
DJ = Win("ForeverDungeonJournalFrame"); DJ:SetBackdropBorderColor(0.57, 0.43, 0.20, 1); DJ:SetBackdropColor(0.3, 0.2, 0.1, 1)
ROW = Win(nil, DJ); ROW:SetBackdropBorderColor(1, 0.82, 0.25, 1)
EDGE, PAPER, ICON = Tex("Interface\\AddOns\\ForeverFishing\\Media\\Journal\\Layout\\Frames\\E06_Clean_Bronze_Edge.tga"), Tex(nil, "QuestBG-Parchment"), Tex("Interface\\Icons\\INV_Fish")
FISH = Win("ForeverFishingJournal", nil, { EDGE, PAPER, ICON }); FISH:SetBackdropColor(0.2, 0.12, 0.05, 1)
OTHER = Win("DetailsBaseFrame1"); OTHER:SetBackdropBorderColor(1, 0.82, 0, 1)
-- the textures' shared functions (their metatable), as a flat colour fill sets them
TEXAPI = { SetColorTexture = function(self, r, g, b, a) self.fill = { r, g, b, a } end,
  SetDesaturated = function(self, v) self.grey = v end, GetParent = function(self) return self.parent end }
function Fill(parent) return setmetatable({ parent = parent, grey = false }, { __index = TEXAPI }) end
UIParent = { CreateTexture = function(self) return Fill(self) end }
-- LibMatic's bag border on a GearMatic window, and the frames the game lists
LIBMATIC = { BagBorder = function(self, frame)
  frame.bagBorder = frame.bagBorder or { pieces = { TL = Tex("bag-frame-corners"), Top = Tex("bag-frame-edges-h") } }
  return frame.bagBorder end }
LibStub = { GetLibrary = function(self, name) if name == "LibMatic-UI-1.0" then return LIBMATIC end end }
ALL = {}
function EnumerateFrames(f) if not f then return ALL[1] end for i, x in ipairs(ALL) do if x == f then return ALL[i + 1] end end end
GM = Win("GearMaticSettingsWindow"); LIBMATIC:BagBorder(GM); ALL[#ALL + 1] = GM
-- Forever Fishing's bar: its gold dialog border (a backdrop's pieces) on a frame in it
BAR = Win("ForeverFishingBar"); ORNATE = Win(nil, BAR); ORNATE.TopEdge, ORNATE.LeftEdge = Tex(), Tex()
ORNATE:SetBackdropBorderColor(0.95, 0.76, 0.43, 0.95)
-- FarmLog's folded bar: no name, its own fields, the gold dialog border's pieces; made the first time it's folded
C_AddOns = { IsAddOnLoaded = function(name) return name == "FarmLog" end }
BackdropTemplateMixin.SetBackdrop = function(self, b) self.TopLeftCorner, self.TopEdge = Tex(), Tex() end
function FarmBar()
  local m = Win(nil); for k, v in pairs(BackdropTemplateMixin) do m[k] = v end
  m:SetBackdrop({ edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border" })
  m.clock, m.perHour, m.expandButton = {}, {}, {}
  return m
end
LOOKALIKE = Win(nil); LOOKALIKE:SetBackdrop({ edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border" }); ALL[#ALL + 1] = LOOKALIKE
''')
lua.execute(open(sys.argv[1], encoding="utf-8").read())
L, E = lua.execute, lua.eval
check = Checks()
def c(expr): return tuple(round(x, 3) for x in E("{ %s }" % expr).values())
L('Fire("PLAYER_LOGIN")')
check("Their own: nothing changed", c("unpack(DJ.border)"), (0.57, 0.43, 0.2, 1))
L('MasterOptionsDB.addonWindows = "classic"; MasterOptions_AddonWindows.Apply()')
g = round(0.3 * 0.57 + 0.59 * 0.43 + 0.11 * 0.2, 3)
check("Classic grey: Dungeon Journal's border the grey of its brightness", c("unpack(DJ.border)"), (g, g, g, 1))
check("...its background its own (each dungeon's colour)", c("unpack(DJ.back)"), (0.3, 0.2, 0.1, 1))
check("...a row in it: a brighter grey", E("ROW.border[1] > DJ.border[1] and ROW.border[1] == ROW.border[3]"), True)
check("Forever Fishing: its background grey, its edge and parchment without colour, its icons as they are",
      (E("FISH.back[1] == FISH.back[2]"), E("EDGE.grey"), E("PAPER.grey"), E("ICON.grey")), (True, True, True, False))
check("another addon's frame left alone", c("unpack(OTHER.border)"), (1, 0.82, 0, 1))
L('ROW:SetBackdropBorderColor(0.48, 0.40, 0.27, 1)')
check("a colour they set later, on a frame made before: grey", E("ROW.border[1] == ROW.border[2] and ROW.border[2] == ROW.border[3]"), True)
L('''CJ = Win("CraftersJournalMainFrame"); for k, v in pairs(BackdropTemplateMixin) do CJ[k] = v end
  PAGE = Win(nil, CJ); for k, v in pairs(BackdropTemplateMixin) do PAGE[k] = v end
  CJ:SetBackdropColor(0.045, 0.042, 0.037, 0.99); PAGE:SetBackdropBorderColor(0.52, 0.38, 0.17, 1); CJ:SetBackdropBorderColor(1, 1, 1, 1)''')
check("a window made after the pick: its borders and background grey", (E("PAGE.border[1] == PAGE.border[3]"), E("CJ.back[1] == CJ.back[3]")), (True, True))
L('PAGE.border = { 0.9, 0.5, 0.1, 1 }; CJ:Show()')
check("...looked over again as it opens", E("PAGE.border[1] == PAGE.border[3]"), True)
check("Forever Fishing's bar: its gold border's pieces without colour", (E("ORNATE.TopEdge.grey"), E("ORNATE.LeftEdge.grey")), (True, True))
check("GearMatic's bag border (LibMatic): its pieces without colour", (E("GM.bagBorder.pieces.TL.grey"), E("GM.bagBorder.pieces.Top.grey")), (True, True))
L('GM2 = Win("GearMaticDropMap"); LIBMATIC:BagBorder(GM2)')
check("...a bag window made after the pick too", E("GM2.bagBorder.pieces.TL.grey"), True)
L('FARM = FarmBar(); RunTimers()')
check("FarmLog's bar, folded after the pick: its gold border's pieces without colour", (E("FARM.TopLeftCorner.grey"), E("FARM.TopEdge.grey")), (True, True))
check("...a frame in the same border that isn't it left", E("LOOKALIKE.TopEdge.grey"), False)
L('''SURFACE, STRIPE, ELSEWHERE = Fill(BAR), Fill(BAR), Fill(OTHER)
  SURFACE:SetColorTexture(0.035, 0.105, 0.15, 0.98); STRIPE:SetColorTexture(0.18, 0.78, 0.82, 1); ELSEWHERE:SetColorTexture(0.035, 0.105, 0.15, 1)''')
s_ = round(0.3 * 0.035 + 0.59 * 0.105 + 0.11 * 0.15, 3)
check("the bar's dark surface: grey", c("unpack(SURFACE.fill)"), (s_, s_, s_, 0.98))
check("...its bright status stripe keeps its colour", c("unpack(STRIPE.fill)"), (0.18, 0.78, 0.82, 1))
check("...a fill in another addon's frame left", c("unpack(ELSEWHERE.fill)"), (0.035, 0.105, 0.15, 1))
L('MasterOptionsDB.addonWindows = "own"; MasterOptions_AddonWindows.Apply()')
check("Their own: the bar's surface its colour, the borders' pieces their colour",
      (c("unpack(SURFACE.fill)"), E("ORNATE.TopEdge.grey"), E("GM.bagBorder.pieces.TL.grey")), ((0.035, 0.105, 0.15, 0.98), False, False))
check("...FarmLog's bar's too", E("FARM.TopEdge.grey"), False)
check("Their own: the colours they asked for back", (c("unpack(DJ.border)"), c("unpack(ROW.border)"), c("unpack(FISH.back)")),
      ((0.57, 0.43, 0.2, 1), (0.48, 0.4, 0.27, 1), (0.2, 0.12, 0.05, 1)))
check("...the pictures their colour", (E("EDGE.grey"), E("PAPER.grey")), (False, False))
L('ROW:SetBackdropBorderColor(0.6, 0.5, 0.1, 1)')
check("...and what they set now stays theirs", c("unpack(ROW.border)"), (0.6, 0.5, 0.1, 1))
L('MasterOptionsDB.addonWindows = "classic"; MasterOptions_AddonWindows.Apply()')
check("Classic grey again: FarmLog's bar grey again", E("FARM.TopEdge.grey"), True)
check("no errors", E("ERRS"), 0)
check.done()
