-- Rupee nameplates (off by default): the health on the game's nameplates drawn
-- as one long rupee, or a row of 5 rupees (each 20% of health), in the unit's
-- color: red for enemies (the rage rupees' red, as in bear form), the energy gold for neutral, green for friendly NPCs,
-- class color for friendly players (and, with Battleground class colors, for
-- enemy players in battlegrounds). Dead units grey, tapped ones light grey.
-- A cosmetic layer: the game's health bar keeps running under it; its art goes
-- see-through (put back when off), and our full art is cut at the right edge of
-- its fill, so the health values (secret on this client) are never read. The
-- game's own color update and target darkening are post-hooked. Forbidden
-- nameplates (friendly ones in dungeons and raids) can't be touched: the game
-- draws those as usual.
local _, addon = ...

local RUPEE_COUNT = 5
local RUPEE_GAP = 2
-- The game darkens the nameplates that are not the target or focus.
local NOT_SELECTED_SHADE = 0.6
local WHITE = { r = 1, g = 1, b = 1 }
local DEAD_COLOR = { r = 0.5, g = 0.5, b = 0.5 }
local TAPPED_COLOR = { r = 0.9, g = 0.9, b = 0.9 }
-- UnitReaction: 1 to 3 hostile, 4 neutral, 5 and up friendly.
local NEUTRAL_REACTION = 4

-- By the game's nameplate unit frame (the game reuses those frames).
local overlays = {}

-- A value the game keeps secret counts as not known.
local function known(value)
    if issecretvalue ~= nil and issecretvalue(value) then return nil end
    return value
end

local function inBattleground()
    local _, instanceType = IsInInstance()
    return instanceType == "pvp"
end

-- The art (file name ending) and color for a unit. A reaction not known counts as hostile.
-- Enemies take the rage rupees' red (PowerBarColor.RAGE, as in bear form).
local function unitLook(unit)
    if known(UnitIsDead(unit)) then return "", DEAD_COLOR end
    if known(UnitIsTapDenied(unit)) and not known(UnitPlayerControlled(unit)) then return "", TAPPED_COLOR end
    if known(UnitIsPlayer(unit)) then
        local _, class = UnitClass(unit)
        local classColor = known(class) and RAID_CLASS_COLORS[class]
        local friend = known(UnitIsFriend("player", unit))
        if classColor and (friend or (addon.Settings().battlegroundClassColors and inBattleground())) then
            return "", classColor
        end
    end
    local reaction = known(UnitReaction(unit, "player"))
    if reaction == nil or reaction < NEUTRAL_REACTION then return "", PowerBarColor.RAGE end
    if reaction == NEUTRAL_REACTION then return addon.POWER_ART.ENERGY .. addon.GoldShadeSuffix(), nil end
    return "", FACTION_BAR_COLORS[5]
end

local function allTextures(overlay)
    return { overlay.emptyBarParts, overlay.fullBarParts, overlay.emptyRupees, overlay.fullRupees }
end

local function paintOverlay(overlay)
    local shade = overlay.selected and 1 or NOT_SELECTED_SHADE
    local color = overlay.color or WHITE
    for _, list in ipairs(allTextures(overlay)) do
        for _, texture in ipairs(list) do
            addon.PaintRupee(texture, overlay)
            texture:SetVertexColor(color.r * shade, color.g * shade, color.b * shade)
        end
    end
end

-- Mirrors the game: every nameplate but the target's and focus' is darker,
-- unless the nameplate style shows no selection.
local function updateSelected(overlay)
    local healthBar = overlay.healthBar
    overlay.selected = not healthBar:ShouldUseSelectedBorder() or healthBar:IsTarget() == true
        or healthBar:IsFocus() == true
    paintOverlay(overlay)
end

local function layoutOverlay(overlay)
    local width, height = overlay.healthBar:GetSize()
    if not width or width <= 0 then return end
    local asRupees = addon.Settings().nameplateRupees
    for _, list in ipairs({ overlay.emptyBarParts, overlay.fullBarParts }) do
        for _, texture in ipairs(list) do texture:SetShown(not asRupees) end
        addon.LayoutRupeeBarParts(list, width, height)
    end
    for _, list in ipairs({ overlay.emptyRupees, overlay.fullRupees }) do
        for index, texture in ipairs(list) do
            texture:SetShown(asRupees)
            addon.PlaceRupee(texture, index, width / RUPEE_COUNT - RUPEE_GAP, height, false)
        end
    end
end

-- The game's health bar art, see-through while ours shows; its alpha is kept to put it back.
local function showGameArt(overlay, shown)
    for _, texture in ipairs(overlay.gameArt) do
        if not shown then
            if overlay.savedAlpha[texture] == nil then overlay.savedAlpha[texture] = texture:GetAlpha() end
            texture:SetAlpha(0)
        elseif overlay.savedAlpha[texture] ~= nil then
            texture:SetAlpha(overlay.savedAlpha[texture])
            overlay.savedAlpha[texture] = nil
        end
    end
end

local function rupeeTextures(list, parent, file, layer)
    for index = 1, RUPEE_COUNT do
        local texture = parent:CreateTexture(nil, layer)
        texture.artName = file
        list[index] = texture
    end
end

local function createOverlay(healthBar)
    local overlay = {
        healthBar = healthBar, art = "", selected = true, savedAlpha = {},
        emptyBarParts = {}, fullBarParts = {}, emptyRupees = {}, fullRupees = {},
        gameArt = { healthBar:GetStatusBarTexture(), healthBar.bgTexture, healthBar.deselectedOverlay },
    }
    overlay.frame = CreateFrame("Frame", nil, healthBar)
    overlay.frame:SetAllPoints()
    local clip = addon.ClipAt(overlay.frame, healthBar, healthBar:GetStatusBarTexture())
    local fullRow = CreateFrame("Frame", nil, clip)
    fullRow:SetAllPoints(overlay.frame)
    addon.CreateRupeeBarParts(overlay, overlay.emptyBarParts, overlay.frame, "rupee-bar-empty", "BACKGROUND")
    addon.CreateRupeeBarParts(overlay, overlay.fullBarParts, fullRow, "rupee-bar-full", "ARTWORK")
    rupeeTextures(overlay.emptyRupees, overlay.frame, "rupee-empty", "BACKGROUND")
    rupeeTextures(overlay.fullRupees, fullRow, "rupee-full", "ARTWORK")
    healthBar:HookScript("OnSizeChanged", function() layoutOverlay(overlay) end)
    hooksecurefunc(healthBar, "UpdateSelectionBorder", function()
        if addon.Settings().nameplates then updateSelected(overlay) end
    end)
    return overlay
end

local function recolor(overlay, unit)
    overlay.art, overlay.color = unitLook(unit)
    paintOverlay(overlay)
end

-- The nameplate's game unit frame, or nil when it is forbidden or has no health bar.
local function usableUnitFrame(namePlate)
    if not namePlate or namePlate:IsForbidden() then return nil end
    local unitFrame = namePlate.UnitFrame
    if not unitFrame or unitFrame:IsForbidden() then return nil end
    if not (unitFrame.HealthBarsContainer and unitFrame.HealthBarsContainer.healthBar) then return nil end
    return unitFrame
end

local function dressNamePlate(namePlate, unit)
    local unitFrame = usableUnitFrame(namePlate)
    if not unitFrame then return end
    local overlay = overlays[unitFrame]
    if not overlay then
        overlay = createOverlay(unitFrame.HealthBarsContainer.healthBar)
        overlays[unitFrame] = overlay
    end
    showGameArt(overlay, false)
    layoutOverlay(overlay)
    overlay.art, overlay.color = unitLook(unit)
    updateSelected(overlay)
    overlay.frame:Show()
end

-- Puts every nameplate in step with the settings: dressed, or the game's art back.
function addon.RefreshNameplates()
    if not addon.Settings().nameplates then
        for _, overlay in pairs(overlays) do
            overlay.frame:Hide()
            showGameArt(overlay, true)
        end
        return
    end
    for _, namePlate in ipairs(C_NamePlate.GetNamePlates()) do
        local unitFrame = usableUnitFrame(namePlate)
        if unitFrame and unitFrame.unit then dressNamePlate(namePlate, unitFrame.unit) end
    end
end

-- The game sets the health color on a new unit, a faction change, tapping, death: ours follows.
hooksecurefunc("CompactUnitFrame_UpdateHealthColor", function(frame)
    local overlay = overlays[frame]
    if overlay and frame.unit and addon.Settings().nameplates then recolor(overlay, frame.unit) end
end)

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("NAME_PLATE_UNIT_ADDED")
eventFrame:SetScript("OnEvent", function(_, _, unit)
    if not addon.Settings().nameplates then return end
    dressNamePlate(C_NamePlate.GetNamePlateForUnit(unit), unit)
end)
