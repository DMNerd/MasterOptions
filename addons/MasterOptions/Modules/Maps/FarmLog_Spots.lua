-- Master Options module: runs when FarmLog is loaded (Shortest Path Forever for the way back).
MasterOptions_Module("FarmLog_Spots", { "FarmLog" }, function(ADDON)

-- Your best farming spots: /mo farm lists the zones of your FarmLog sessions, most gold an hour first, and takes you back
-- to where you farmed there ([Go], with Shortest Path).
--
-- FarmLog adds up each stopped session to its zone (FarmLogCharDB.zones[zone name]: time, money, items, best session)
-- and its Zones window ranks them, but it keeps no place: just the zone's name, and a zone is big.
--
-- Here: while a FarmLog session runs (not paused, not flying, not in a dungeon), where you are every 20 seconds. When you
-- stop it and FarmLog adds it to its zone, those places are kept for the zone (a reset or a session with no loot: not).
-- The spot: the 5% square of the map you were in most, the middle of your places in it.
-- Gold an hour: the zone's money and items (each at the more of its vendor price and Auctionator's), over its time - as
-- FarmLog counts it, without its crafted view.
-- MasterOptionsDB.farmSpots[character] = { zones = { [zone] = { {map, x, y}, ... } }, session = { started, zone, places } }

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON)

local OWNER = "Master Options: farming"
local LINK = "addon:MasterOptions:farm:"
local EVERY, KEEP_SESSION, KEEP_ZONE, CELL = 20, 540, 600, 20 -- (s; places; places; squares across a map)

local function Say(text) print("|cffffd200Master Options:|r " .. text) end

local function Store()
    MasterOptionsDB = MasterOptionsDB or {}
    MasterOptionsDB.farmSpots = MasterOptionsDB.farmSpots or {}
    local key = S.CharacterKey()
    local s = MasterOptionsDB.farmSpots[key] or { zones = {} }
    MasterOptionsDB.farmSpots[key] = s
    s.zones = s.zones or {}
    return s
end

local function FarmLog()
    local db = _G.FarmLogCharDB
    return type(db) == "table" and db or nil
end

---------------------------------------------------------------------------
-- Where you farm
---------------------------------------------------------------------------
local function Here()
    if (UnitOnTaxi and UnitOnTaxi("player")) or (IsInInstance and IsInInstance()) then return nil end
    local map = C_Map.GetBestMapForUnit("player")
    local pos = map and C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(map, "player")
    if not pos then return nil end
    local x, y = pos:GetXY()
    if not (x and y) or (x == 0 and y == 0) then return nil end
    return { map, math.floor(x * 1000 + 0.5) / 1000, math.floor(y * 1000 + 0.5) / 1000 }
end

local function Keep(list, place, most)
    list[#list + 1] = place
    while #list > most do table.remove(list, 1) end
end

-- what FarmLog's session is doing now: one running is watched; one stopped and added to its zone, kept
local function Look()
    local db, s = FarmLog(), Store()
    if not db then return end
    local cur, had = db.current, s.session
    if had and not (cur and cur.started == had.started) then -- (stopped, or reset: a new one)
        local key = had.zone ~= "" and had.zone or "?"
        local z = type(db.zones) == "table" and db.zones[key] -- (Stop adds to it; a reset doesn't)
        if type(z) == "table" and (z.last or 0) >= had.started then
            s.zones[key] = s.zones[key] or {}
            for _, p in ipairs(had.places) do Keep(s.zones[key], p, KEEP_ZONE) end
        end
        s.session, had = nil, nil
    end
    if not (type(cur) == "table" and cur.runSince) then return end
    if not had then
        had = { started = cur.started, zone = cur.zone or "", places = {} }
        s.session = had
    end
    local here = Here()
    if here then Keep(had.places, here, KEEP_SESSION) end
end

local function Tick()
    Check("noting where you farm", pcall(Look))
    C_Timer.After(EVERY, Tick)
end

-- the spot of a zone's places: the middle of those in the square you were in most
local function Spot(places)
    local cells, best = {}, nil
    for _, p in ipairs(places or {}) do
        local key = p[1] .. ":" .. math.floor(p[2] * CELL) .. ":" .. math.floor(p[3] * CELL)
        local c = cells[key] or { map = p[1], n = 0, x = 0, y = 0 }
        cells[key] = c
        c.n, c.x, c.y = c.n + 1, c.x + p[2], c.y + p[3]
        if not best or c.n > best.n then best = c end
    end
    if not best then return nil end
    return { map = best.map, x = best.x / best.n, y = best.y / best.n }
end

---------------------------------------------------------------------------
-- The zones, best first
---------------------------------------------------------------------------
local function Worth(id)
    local info = S.GetItemInfo or (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo
    local vendor = info and select(11, info(id)) or 0
    local ah = S.AuctionPrice(id, nil, {}) or 0
    return math.max(vendor, ah)
end

local function Zones()
    local db, s, list = FarmLog(), Store(), {}
    for name, z in pairs(db and type(db.zones) == "table" and db.zones or {}) do
        if type(z) == "table" and (z.time or 0) >= 60 then
            local value = z.money or 0
            for id, n in pairs(z.items or {}) do value = value + Worth(id) * n end
            list[#list + 1] = { name = name, perHour = value * 3600 / z.time, time = z.time, sessions = z.sessions or 0,
                                best = type(z.best) == "table" and z.best.perHour or nil, spot = Spot(s.zones[name]) }
        end
    end
    table.sort(list, function(a, b)
        if a.perHour ~= b.perHour then return a.perHour > b.perHour end
        return a.name < b.name
    end)
    return list
end

local shown = {} -- the list as last said: [Go] links name its place in it

local function Go(n)
    local z = shown[n]
    if not z then Say("say /mo farm first: then [Go] by a zone.") return end
    if not z.spot then Say(("no spot for %s yet: farm there with a FarmLog session going, then stop it."):format(z.name)) return end
    local api = S.PathAPI()
    if not api then Say(("%s: you farmed around %.1f, %.1f."):format(z.name, z.spot.x * 100, z.spot.y * 100)) return end
    if api.NavigateRoute(OWNER, { { map = z.spot.map, x = z.spot.x, y = z.spot.y, title = "Farming: " .. z.name } }) then
        Say(("on the way to where you farmed in %s."):format(z.name))
    else
        Say("Shortest Path didn't take the way there (in a fight, or its journeys turned off?).")
    end
end

local function List(word)
    shown = Zones()
    if word == "go" then Go(1) return end
    if tonumber(word) then Go(tonumber(word)) return end
    if #shown == 0 then Say("no farming yet: start a session in FarmLog (/farm), farm, then stop it.") return end
    Say("your best farming, most gold an hour first (FarmLog's zones):")
    for i, z in ipairs(shown) do
        if i > 5 then break end
        local go = z.spot and (" |cff71d5ff|H" .. LINK .. i .. "|h[" .. (S.PathAPI() and "Go" or "Where") .. "]|h|r") or ""
        print(("  %d. %s: %s an hour (%d session%s, %s)%s%s"):format(i, z.name, S.Money(math.floor(z.perHour)), z.sessions,
            z.sessions == 1 and "" or "s", S.Duration(z.time),
            z.best and (", best " .. S.Money(math.floor(z.best)) .. " an hour") or "", go))
    end
end

S.Command("farm", function(rest)
    local word = (rest or ""):lower():match("^%s*(%S*)")
    Check("your best farming spots", pcall(List, word))
end, "farm [go | N] - your best farming zones (FarmLog), and the way back to where you farmed")
-- the menu: the best five zones you have a spot in, the way back to each
S.MenuItem("farm", { text = "Back to where you farmed", order = 50,
    items = function()
        local out = {}
        shown = Zones()
        for i, z in ipairs(shown) do
            if z.spot and #out < 5 then
                out[#out + 1] = { text = ("%s (%s an hour)"):format(z.name, S.Money(math.floor(z.perHour))),
                                  run = function() Check("the way to where you farmed", pcall(Go, i)) end }
            end
        end
        return out
    end })

if type(SetItemRef) == "function" then
    hooksecurefunc("SetItemRef", function(link)
        local n = type(link) == "string" and tonumber(link:match("^" .. LINK:gsub("%p", "%%%0") .. "(%d+)$"))
        if n then Check("the way to where you farmed", pcall(Go, n)) end
    end)
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function() C_Timer.After(EVERY, Tick) end)

MasterOptions_FarmSpots = { Look = Look, Zones = Zones, Spot = Spot, Go = Go }
end)
