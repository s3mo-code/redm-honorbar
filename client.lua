-- redm-honorbar - the original RDR2 honor bar: press the key and the game's own HUD shows the honor bar, the money,
-- a bigger minimap and plays the sound of the game - for 3 seconds, like ALT in the original game.
-- Data path and HUD contexts: github.com/draobrehtom/redm-uiapps (examples/snippets/honor_level.lua, docs/hud.md, docs/radar.md).

---------------------------------------------------------------------------
-- Value the HUD shows: 1 = lowest honor ... 16 = highest honor
---------------------------------------------------------------------------

local root = DatabindingAddDataContainerFromPath("", "RPGStatusIcons")
local icon = DatabindingAddDataContainer(root, "HonorIcon")
local state = DatabindingAddDataInt(icon, "State", 12)

local SHOW_TIME = 3000 -- ms the HUD stays visible, like in the original game
local REVEAL_MAP = 2 -- minimap type while it is shown (expanded)

local lastPress = 0
local mapBefore = nil -- minimap type before (0 off, 1 regular, 2 expanded, 3 simple)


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
-- Show for 3 seconds: /honor or the key
---------------------------------------------------------------------------

RegisterCommand("honor", function()
    -- only when it opens, not again while it is already shown
    if not mapBefore then
        mapBefore = GetMinimapType()
        SetMinimapType(REVEAL_MAP)

        PlaySoundFrontend("show_info", "Study_Sounds", true, 0)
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
