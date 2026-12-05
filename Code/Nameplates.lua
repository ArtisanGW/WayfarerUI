-- Rupee nameplates (off by default): the health on the game's nameplates drawn
-- as one long rupee, or a row of 5 rupees (each 20% of health), in the unit's
-- color: red for enemies (the rage rupees' red, as in bear form), the energy gold for neutral, green for friendly NPCs,
-- class color for friendly players (and, with Battleground class colors, for
-- enemy players in battlegrounds). Dead units grey, tapped ones light grey.
-- A cosmetic layer: the game's health bar keeps running under it; its art goes
-- see-through (put back when off), and our full art is cut at the right edge of
-- its fill, so the health values (secret on this client) are never read. The
-- game's own color update and target darkening are post-hooked. Heals on the
-- way, absorb shields and heal absorbs are redrawn the same way: the game still
-- places its own pieces (see-through) along the bar, and each piece cuts a copy
-- of the rupee art, tinted; the over-absorb glows are copied above our art. Forbidden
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
-- The pieces the game places along its health bar (CompactUnitFrame_UpdateHealPrediction),
-- by their key on the health bar, with our look for each: heals in the game's heal
-- green, absorb shields white, heal absorbs dark purple.
local HEAL_LOOK = { art = "", color = { r = 0, g = 0.659, b = 0.608 }, alpha = 0.75 }
local PIECES = {
    { key = "myHealPrediction", look = HEAL_LOOK },
    { key = "otherHealPrediction", look = HEAL_LOOK },
    { key = "totalAbsorb", look = { art = "", color = { r = 0.9, g = 0.93, b = 1 }, alpha = 0.85 } },
    { key = "myHealAbsorb", look = { art = "", color = { r = 0.35, g = 0.12, b = 0.45 }, alpha = 0.9 } },
}
-- The game's glows at the bar's right end, copied above our art.
local GLOWS = { "overAbsorbGlow", "overHealAbsorbGlow" }
-- The game's own art on the health bar, see-through while ours shows.
local GAME_ART = {
    "bgTexture", "deselectedOverlay", "myHealPrediction", "otherHealPrediction", "totalAbsorb",
    "totalAbsorbOverlay", "myHealAbsorb", "myHealAbsorbLeftShadow", "myHealAbsorbRightShadow",
    "overAbsorbGlow", "overHealAbsorbGlow",
}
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

-- An art set: one long rupee and a row of rupees, drawn in one look.
local function paintSet(set, look, shade)
    local color = look.color or WHITE
    for _, list in ipairs({ set.barParts, set.rupees }) do
        for _, texture in ipairs(list) do
            addon.PaintRupee(texture, look)
            texture:SetVertexColor(color.r * shade, color.g * shade, color.b * shade)
        end
    end
end

-- The empty and full sets in the unit's look, the pieces in their own.
local function paintOverlay(overlay)
    local shade = overlay.selected and 1 or NOT_SELECTED_SHADE
    paintSet(overlay.emptySet, overlay, shade)
    paintSet(overlay.fullSet, overlay, shade)
    for _, piece in ipairs(overlay.pieces) do paintSet(piece.set, piece.look, shade) end
end

-- Mirrors the game: every nameplate but the target's and focus' is darker,
-- unless the nameplate style shows no selection.
local function updateSelected(overlay)
    local healthBar = overlay.healthBar
    overlay.selected = not healthBar:ShouldUseSelectedBorder() or healthBar:IsTarget() == true
        or healthBar:IsFocus() == true
    paintOverlay(overlay)
end

local function allSets(overlay)
    local sets = { overlay.emptySet, overlay.fullSet }
    for _, piece in ipairs(overlay.pieces) do sets[#sets + 1] = piece.set end
    return sets
end

local function layoutOverlay(overlay)
    local width, height = overlay.healthBar:GetSize()
    if not width or width <= 0 then return end
    local asRupees = addon.Settings().nameplateRupees
    for _, set in ipairs(allSets(overlay)) do
        for _, texture in ipairs(set.barParts) do texture:SetShown(not asRupees) end
        addon.LayoutRupeeBarParts(set.barParts, width, height)
        for index, texture in ipairs(set.rupees) do
            texture:SetShown(asRupees)
            addon.PlaceRupee(texture, index, width / RUPEE_COUNT - RUPEE_GAP, height, false)
        end
    end
end

-- Our pieces and glows show while the game's do.
local function syncPieces(overlay)
    for _, piece in ipairs(overlay.pieces) do piece.clip:SetShown(piece.gameTexture:IsShown()) end
    for _, glow in ipairs(overlay.glows) do glow.texture:SetShown(glow.gameTexture:IsShown()) end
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

-- A set on parent: the long rupee's parts and the rupees, from the art named
-- (rupee-bar-<kind>, rupee-<kind>); painted later.
local function createSet(look, parent, kind, layer)
    local set = { barParts = {}, rupees = {} }
    addon.CreateRupeeBarParts(look, set.barParts, parent, "rupee-bar-" .. kind, layer)
    for index = 1, RUPEE_COUNT do
        local texture = parent:CreateTexture(nil, layer)
        texture.artName = "rupee-" .. kind
        set.rupees[index] = texture
    end
    return set
end

-- A full set in a frame as big as the bar, cut by a clip from the bar's left to edge's right.
local function createCutSet(overlay, parent, look, left, edge)
    local clip = addon.ClipAt(parent, left, edge)
    local row = CreateFrame("Frame", nil, clip)
    row:SetAllPoints(overlay.frame)
    row:SetAlpha(look.alpha or 1)
    return createSet(look, row, "full", "ARTWORK"), clip
end

-- Draw order, bottom to top: empty art, full art (cut at the health fill), the
-- pieces, the glows. The pieces' layer is set above the health cut.
local function placeLayers(overlay)
    local level = overlay.frame:GetFrameLevel()
    overlay.piecesLayer:SetFrameLevel(level + 3)
    overlay.glowLayer:SetFrameLevel(level + 6)
end

local function createOverlay(healthBar)
    local overlay = {
        healthBar = healthBar, art = "", selected = true, savedAlpha = {}, pieces = {}, glows = {},
        gameArt = { healthBar:GetStatusBarTexture() },
    }
    for _, key in ipairs(GAME_ART) do
        if healthBar[key] then overlay.gameArt[#overlay.gameArt + 1] = healthBar[key] end
    end
    overlay.frame = CreateFrame("Frame", nil, healthBar)
    overlay.frame:SetAllPoints()
    overlay.emptySet = createSet(overlay, overlay.frame, "empty", "BACKGROUND")
    overlay.fullSet = createCutSet(overlay, overlay.frame, overlay, healthBar, healthBar:GetStatusBarTexture())
    overlay.piecesLayer = CreateFrame("Frame", nil, overlay.frame)
    overlay.piecesLayer:SetAllPoints()
    for _, piece in ipairs(PIECES) do
        local gameTexture = healthBar[piece.key]
        if gameTexture then
            local set, clip = createCutSet(overlay, overlay.piecesLayer, piece.look, gameTexture, gameTexture)
            overlay.pieces[#overlay.pieces + 1] =
                { set = set, clip = clip, look = piece.look, gameTexture = gameTexture }
        end
    end
    overlay.glowLayer = CreateFrame("Frame", nil, overlay.frame)
    overlay.glowLayer:SetAllPoints()
    for _, key in ipairs(GLOWS) do
        local gameTexture = healthBar[key]
        if gameTexture then
            local texture = overlay.glowLayer:CreateTexture(nil, "OVERLAY")
            texture:SetAllPoints(gameTexture)
            texture:SetTexture(gameTexture:GetTexture())
            texture:SetBlendMode("ADD")
            overlay.glows[#overlay.glows + 1] = { texture = texture, gameTexture = gameTexture }
        end
    end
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
    placeLayers(overlay)
    layoutOverlay(overlay)
    syncPieces(overlay)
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

-- The game places its heal and absorb pieces: ours follow.
hooksecurefunc("CompactUnitFrame_UpdateHealPrediction", function(frame)
    local overlay = overlays[frame]
    if overlay and addon.Settings().nameplates then syncPieces(overlay) end
end)

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("NAME_PLATE_UNIT_ADDED")
eventFrame:SetScript("OnEvent", function(_, _, unit)
    if not addon.Settings().nameplates then return end
    dressNamePlate(C_NamePlate.GetNamePlateForUnit(unit), unit)
end)
