# MinimapButtons: LibDBIcon's buttons and the hand-made ones get one ring, the icon on its middle and cut round; "Each
# addon's own" puts every size, anchor, crop and colour back.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (the tests' folder, for -I)
from shared_lua import module_test, fake_frames, Checks
lua = module_test(sys.argv[1])
fake_frames(lua)
lua.execute(r'''
unpack = unpack or table.unpack
MasterOptionsDB = {}
function UnitName() return "Testchar" end
function GetRealmName() return "" end
function hooksecurefunc(t, k, fn) local orig = t[k]; t[k] = function(...) orig(...); fn(...) end end
local function Tex(file, size, ...)
  local t = { file = file, w = size, h = size, points = { { ... } }, coords = { 0, 1, 0, 1 }, colour = { 1, 1, 1, 1 }, grey = false, masks = 0 }
  function t:IsObjectType(k) return k == "Texture" end
  function t:GetTexture() return self.file end
  function t:SetTexture(f) self.file = f end
  function t:GetWidth() return self.w end
  function t:GetHeight() return self.h end
  function t:SetSize(w, h) self.w, self.h = w, h end
  function t:GetNumPoints() return #self.points end
  function t:GetPoint(i) return unpack(self.points[i], 1, 5) end
  function t:GetParent() return 'the button' end
  function t:ClearAllPoints() self.points = {} end
  function t:SetPoint(...) self.points[#self.points + 1] = { ... } end
  function t:GetTexCoord() return unpack(self.coords) end
  function t:SetTexCoord(...) self.coords = { ... } end
  function t:GetVertexColor() return unpack(self.colour) end
  function t:SetVertexColor(r, g, b, a) self.colour = { r, g, b, a or 1 } end
  function t:IsDesaturated() return self.grey end
  function t:SetDesaturated(v) self.grey = v end
  function t:AddMaskTexture() self.masks = self.masks + 1 end
  function t:RemoveMaskTexture() self.masks = self.masks - 1 end
  return t
end
NewTex = Tex
function Button(regions, light)
  local b = { regions = regions }
  function b:GetRegions() return unpack(self.regions) end
  function b:GetHighlightTexture() return light end
  function b:CreateMaskTexture() return Tex(nil, 0) end
  return b
end
OBJ, ORDER = {}, {}
function LibButton(name)
  local ring, back, icon = Tex(136430, 50, "TOPLEFT", nil, "TOPLEFT", 0, 0), Tex(136467, 24, "CENTER", nil, "CENTER", 0, 0), Tex("art", 18, "CENTER", nil, "CENTER", 0, 0)
  local badge = Tex("badge", 10, "TOPRIGHT", nil, "TOPRIGHT", -1, -1)
  local b = Button({ badge, ring, back, icon })
  b.icon, b.ring, b.back, b.badge = icon, ring, back, badge
  OBJ[name] = b; ORDER[#ORDER + 1] = name; _G["LibDBIcon10_" .. name] = b
  return b
end
function HandMade(name, size, withBack)
  local light = Tex("light", 31)
  local ring, icon = Tex("Interface\\Minimap\\MiniMap-TrackingBorder", 53, "TOPLEFT", nil, "TOPLEFT", 0, 0), Tex("art", size, "TOPLEFT", nil, "TOPLEFT", 7, -6)
  local back = withBack and Tex("Interface\\Minimap\\UI-Minimap-Background", 20, "TOPLEFT", nil, "TOPLEFT", 7, -5) or nil
  local b = Button(back and { light, back, icon, ring } or { light, icon, ring }, light)
  b.ring, b.art, b.back, b.light = ring, icon, back, light
  _G[name] = b
  return b
end
LIB = { GetButtonList = function() return ORDER end, GetMinimapButton = function(_, n) return OBJ[n] end,
  RegisterCallback = function(_, e, fn) if e == "LibDBIcon_IconCreated" then CREATED = fn end end }
LibStub = function(n) return n == "LibDBIcon-1.0" and LIB or nil end
Minimap = { HookScript = function(_, k, fn) if k == "OnEnter" then ENTER = fn end end }
OpenMapMiniMapDB = { profile = {} }
BetterBlizzFramesDB = { darkModeUi = false, darkModeMinimap = true }
BBF = { TintForeverMinimap = function() for _, b in pairs(OBJ) do b.ring.grey = true; b.ring.colour = { 1, 0.671, 0.349, 1 } end end }
CJ, GM, DJ = LibButton("CraftersJournal"), LibButton("GearMatic"), LibButton("ForeverDungeonJournal")
CU, SP = HandMade("CheapUpgradesMinimapButton", 24), HandMade("SparklesMinimapButton", 17, true)
PLAIN = Button({ NewTex("art", 20) }); OBJ.Plain = PLAIN; PLAIN.icon = PLAIN.regions[1]; PLAIN.ring = NewTex("x", 1); ORDER[#ORDER + 1] = "Plain"
function Mid(t) local p = t.points; return #p == 1 and p[1][1] == "CENTER" and p[1][3] == "TOPLEFT" and p[1][4] == 15.8 and p[1][5] == -15.4 end
function Looks(b, icon, size) return b.ring.w == 50 and Mid(icon) and icon.w == size and icon.masks == 1 end
function IsGold(b) return b.ring.grey == false and b.ring.colour[2] == 1 end
BBF.TintForeverMinimap()
''')
lua.execute(open(sys.argv[1], encoding="utf-8").read())
L, E = lua.execute, lua.eval
check = Checks()
L('Fire("PLAYER_LOGIN"); Run()')
check("LibDBIcon's button: the ring, the icon on its middle, filling it, cut round", E("Looks(CJ, CJ.icon, 22) and Mid(CJ.back)"), True)
check("a cut-out figure: whole inside the ring", E("Looks(GM, GM.icon, 18)"), True)
check("a badge on the button left alone", E("CJ.badge.w == 10 and CJ.badge.masks == 0 and CJ.badge.points[1][1] == 'TOPRIGHT'"), True)
check("hand-made: the same ring and icon, its highlight left alone", E("Looks(CU, CU.art, 22) and CU.light.masks == 0 and CU.light.w == 31"), True)
check("Sparkles: its empty margin cropped", E("Looks(SP, SP.art, 22) and SP.art.coords[1] == 0.11"), True)
check("a button with no ring left alone", E("PLAIN.icon.w == 20 and PLAIN.icon.masks == 0"), True)
check("BetterBlizzFrames' tint off the rings", E("IsGold(CJ) and IsGold(GM)"), True)
L("BBF.TintForeverMinimap(); Run()")
check("...and again when it tints them again", E("IsGold(CJ)"), True)
L("MasterOptions_MinimapButtons.Apply(); MasterOptions_MinimapButtons.Apply()")
check("applied again: one mask still", E("CJ.icon.masks == 1 and CU.art.masks == 1"), True)
L('NEW = LibButton("Newcomer"); CREATED(); Run()')
check("a button made later", E("Looks(NEW, NEW.icon, 22)"), True)
L('OM = HandMade("OpenMapMinimapButton", 17, true); ENTER(); Run()')
check("a hand-made one switched on later: as the mouse comes to the map", E("Looks(OM, OM.art, 22)"), True)
L('DJ.icon:SetDesaturated(true); DJ.fdjWhite = NewTex("pale", 18); Run()')
check("Dungeon Journal's pale copy cut round too", E("DJ.fdjWhite.masks"), 1)
L("MasterOptionsDB.buttonStyle = 'own'; MasterOptions_MinimapButtons.Apply()")
check("Each addon's own: LibDBIcon's as it was", E("CJ.icon.w == 18 and CJ.icon.points[1][3] == 'CENTER' and CJ.icon.points[1][2] == 'the button' and CJ.back.w == 24 and CJ.icon.masks == 0 and CJ.ring.grey == true"), True)
check("...the hand-made as they were", E("CU.ring.w == 53 and CU.art.w == 24 and CU.art.points[1][4] == 7 and SP.art.coords[1] == 0 and SP.art.masks == 0 and SP.back.w == 20"), True)
check("...and Dungeon Journal's pale copy", E("DJ.fdjWhite.masks"), 0)
L('LATE = LibButton("Late"); CREATED(); ENTER(); Run()')
check("...a new one left alone", E("LATE.icon.w == 18 and LATE.icon.masks == 0"), True)
L("MasterOptionsDB.buttonStyle = nil; MasterOptions_MinimapButtons.Apply()")
check("Matching again", E("Looks(CJ, CJ.icon, 22) and Looks(SP, SP.art, 22) and Looks(LATE, LATE.icon, 22) and DJ.fdjWhite.masks == 1"), True)
L("MasterOptionsDB.buttonStyle = 'own'; MasterOptions_MinimapButtons.Apply(); BetterBlizzFramesDB.darkModeUi = true; MasterOptionsDB.buttonStyle = nil; BBF.TintForeverMinimap(); Run()")
check("BetterBlizzFrames' dark mode on the minimap: the rings' colour is its own", E("CJ.ring.grey == true and Looks(CJ, CJ.icon, 22)"), True)
check("no errors", E("ERRS"), 0)
check.done()
