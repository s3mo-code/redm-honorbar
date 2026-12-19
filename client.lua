-- redm-honorbar - the original RDR2 HUD reveal: press the key and the game's own HUD shows the honor bar, the money,
-- the location banner and a bigger minimap and plays the sound of the game - for 3 seconds, like ALT in the original game.
-- HUD contexts and data path: github.com/draobrehtom/redm-uiapps; zone names and artworks: github.com/femga/rdr3_discoveries.

---------------------------------------------------------------------------
-- Value the HUD shows: 1 = lowest honor ... 16 = highest honor
---------------------------------------------------------------------------

local root = DatabindingAddDataContainerFromPath("", "RPGStatusIcons")
local icon = DatabindingAddDataContainer(root, "HonorIcon")
local state = DatabindingAddDataInt(icon, "State", 12)

local SHOW_TIME = 3000 -- ms the HUD stays revealed, like in the original game
local REVEAL_MAP = 2 -- minimap type while it is shown (expanded)

local lastPress = 0
local mapBefore = nil -- minimap type before the reveal (0 off, 1 regular, 2 expanded, 3 simple)


---------------------------------------------------------------------------
-- Hide again (after 3 seconds or when the resource stops)
---------------------------------------------------------------------------

local function HideHud()
    Citizen.InvokeNative(0x8BC7C1F929D07BF3, `HUD_CTX_HONOR_SHOW`) -- disable: honor bar
    Citizen.InvokeNative(0x8BC7C1F929D07BF3, `HUD_CTX_MONEY_ANIMATION_PLAYING`) -- disable: money

    -- the minimap back - unless it was changed meanwhile (e.g. with redm-mapmenu)
    if mapBefore and GetMinimapType() == REVEAL_MAP then
        SetMinimapType(mapBefore)
    end

    mapBefore = nil
end


---------------------------------------------------------------------------
-- Location banner (top center): the game's own artwork of the town / district / state,
-- below it the time and the temperature - like revealing the HUD in the original game.
-- Zone names: femga/rdr3_discoveries (zones); artworks: game texture dictionary feed_location.
---------------------------------------------------------------------------

local ZONE_STATE = 0
local ZONE_TOWN = 1
local ZONE_DISTRICT = 10

-- zone name (as the game calls it) = artwork
local TOWNS = {
    AguasdulcesFarm = "settlement_aguasdulces",
    AguasdulcesRuins = "settlement_aguasdulces",
    AguasdulcesVilla = "settlement_aguasdulces",
    Annesburg = "town_annesburg",
    Armadillo = "town_armadillo",
    BeechersHope = "settlement_beechers_hope",
    Blackwater = "town_blackwater",
    Braithwaite = "settlement_braithwaite_manor",
    Butcher = "settlement_butcher_creek",
    Caliga = "settlement_caliga_hall",
    cornwall = "settlement_cornwall_kerosene_tar",
    Emerald = "settlement_emerald_ranch",
    lagras = "settlement_lagras",
    Manicato = "town_manicato",
    Manzanita = "settlement_manzanita_post",
    Rhodes = "town_rhodes",
    Siska = "settlement_sisika_penitentiary",
    StDenis = "town_saintdenis",
    Strawberry = "town_strawberry",
    Tumbleweed = "town_tumbleweed",
    valentine = "town_valentine",
    VANHORN = "town_vanhorn",
    wapiti = "settlement_wapiti"
}

local DISTRICTS = {
    BayouNwa = "district_bayou_nwa",
    bigvalley = "district_big_valley",
    BluewaterMarsh = "district_bluewater_marsh",
    ChollaSprings = "district_cholla_springs",
    Cumberland = "district_cumberland_forest",
    GaptoothRidge = "district_gaptooth_ridge",
    greatPlains = "district_great_plains",
    GrizzliesEast = "district_grizzlies",
    GrizzliesWest = "district_grizzlies",
    GuarmaD = "district_guarma",
    Heartlands = "district_heartlands",
    HennigansStead = "district_hennigans_stead",
    RioBravo = "district_rio_bravo",
    roanoke = "district_roanoake_ridge",
    scarlettMeadows = "district_scarlett_meadows",
    TallTrees = "district_tall_trees"
}

local STATES = {
    Ambarino = "state_ambarino",
    Guarma = "state_guarma",
    Lemoyne = "state_lemoyne",
    LowerWestElizabeth = "state_west_elizabeth",
    UpperWestElizabeth = "state_west_elizabeth",
    WestElizabeth = "state_west_elizabeth",
    NewAustin = "state_new_austin",
    NewHanover = "state_new_hanover"
}

-- the game returns zone hashes: hash of the zone name -> artwork (compared unsigned)
local function BuildLookup(names)
    local lookup = {}

    for zoneName, artwork in pairs(names) do
        lookup[GetHashKey(zoneName) & 0xFFFFFFFF] = artwork
    end

    return lookup
end

-- the most exact zone first: town, else district, else state
local ZONES = {
    { zoneType = ZONE_TOWN, artworks = BuildLookup(TOWNS) },
    { zoneType = ZONE_DISTRICT, artworks = BuildLookup(DISTRICTS) },
    { zoneType = ZONE_STATE, artworks = BuildLookup(STATES) }
}

local function CurrentArtwork(coords)
    for _, zone in ipairs(ZONES) do
        local hash = Citizen.InvokeNative(0x43AD8FC02B429D33, coords.x, coords.y, coords.z, zone.zoneType, Citizen.ResultAsInteger()) -- _GET_MAP_ZONE_AT_COORDS

        if hash and hash ~= 0 then
            local artwork = zone.artworks[hash & 0xFFFFFFFF]

            if artwork then
                return artwork
            end
        end
    end

    return nil
end

-- time and temperature in the player's game settings (12 / 24 hours, °C / °F)
local function InfoText(coords)
    local hours = GetClockHours()
    local minutes = GetClockMinutes()
    local time

    if Citizen.InvokeNative(0x0177CF20345F44DD, Citizen.ResultAsInteger()) == 1 then -- _SHOULD_USE_24_HOUR_CLOCK
        time = ("%02d:%02d"):format(hours, minutes)
    else
        local suffix = hours < 12 and "AM" or "PM"
        local hours12 = hours % 12

        if hours12 == 0 then
            hours12 = 12
        end

        time = ("%d:%02d %s"):format(hours12, minutes, suffix)
    end

    local celsius = GetTemperatureAtCoords(coords.x, coords.y, coords.z)
    local temperature

    if Citizen.InvokeNative(0xFF4AAF3275BAAB4F, Citizen.ResultAsInteger()) == 1 then -- _SHOULD_USE_METRIC_TEMPERATURE
        temperature = ("%d°C"):format(math.floor(celsius + 0.5))
    else
        temperature = ("%d°F"):format(math.floor(celsius * 9 / 5 + 32 + 0.5))
    end

    return time .. " | " .. temperature
end

-- the banner takes two memory blocks: options (duration) and data (two text pointers)
local function ShowLocation()
    local coords = GetEntityCoords(PlayerPedId())
    local artwork = CurrentArtwork(coords)

    if not artwork then
        return
    end

    local artworkText = CreateVarString(10, "LITERAL_STRING", artwork)
    local infoText = CreateVarString(10, "LITERAL_STRING", InfoText(coords))

    local options = string.pack("<i4", SHOW_TIME) .. string.rep("\0", 8 * 7 - 4)
    local data = string.pack("<i8i8i8i8i8", 0, math.tointeger(artworkText), math.tointeger(infoText), 0, 0)

    Citizen.InvokeNative(0xD05590C1AB38F068, options, data, 0, 1) -- _UI_FEED_POST_LOCATION_SHARD
end


---------------------------------------------------------------------------
-- Show for 3 seconds: /honor or the key
---------------------------------------------------------------------------

RegisterCommand("honor", function()
    -- only when it opens, not again while it is already shown
    if not mapBefore then
        mapBefore = GetMinimapType()
        SetMinimapType(REVEAL_MAP)

        PlaySoundFrontend("show_info", "Study_Sounds", true, 0)
        ShowLocation()
    end

    Citizen.InvokeNative(0x4CC5F2FC1332577F, `HUD_CTX_HONOR_SHOW`) -- enable: honor bar
    Citizen.InvokeNative(0x4CC5F2FC1332577F, `HUD_CTX_MONEY_ANIMATION_PLAYING`) -- enable: money (no ammo)

    lastPress = GetGameTimer()
    local thisPress = lastPress

    SetTimeout(SHOW_TIME, function()
        -- pressed again meanwhile: that press hides it later
        if lastPress ~= thisPress then
            return
        end

        HideHud()
        PlaySoundFrontend("show_info", "Study_Sounds", true, 0)
    end)
end, false)

RegisterKeyMapping(
    "honor",
    "Honor Bar",
    "keyboard",
    "LMENU"
)


---------------------------------------------------------------------------
-- Clean up when the resource stops
---------------------------------------------------------------------------

AddEventHandler("onResourceStop", function(resource)
    if resource ~= GetCurrentResourceName() then
        return
    end

    HideHud()

    DatabindingRemoveDataEntry(state)
    DatabindingRemoveDataEntry(icon)
end)
