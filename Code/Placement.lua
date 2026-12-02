-- Moving the hearts and the purse in Edit Mode: while Edit Mode is open each
-- gets a blue box to drag, like the game's own frames. Positions are saved per
-- Edit Mode layout, so each layout keeps its own.
local _, addon = ...

local movables = {}

-- The layout list of C_EditMode.GetLayouts leaves out the game's preset
-- layouts while its activeLayout index counts them: the game's own manager
-- gives the active layout directly.
local function activeLayoutName()
    local layout = EditModeManagerFrame and EditModeManagerFrame.GetActiveLayoutInfo
        and EditModeManagerFrame:GetActiveLayoutInfo()
    return layout and layout.layoutName or "default"
end

local function savedPositions()
    local settings = addon.Settings()
    settings.positions = settings.positions or {}
    local layoutName = activeLayoutName()
    -- Positions saved before the layout name could be read belong to the
    -- layout in use: they move to it once.
    if layoutName ~= "default" and settings.positions[layoutName] == nil and settings.positions.default then
        settings.positions[layoutName] = settings.positions.default
        settings.positions.default = nil
    end
    settings.positions[layoutName] = settings.positions[layoutName] or {}
    return settings.positions[layoutName]
end

local function place(movable)
    local position = savedPositions()[movable.key] or movable.defaultPosition
    movable.frame:ClearAllPoints()
    movable.frame:SetPoint(position[1], UIParent, position[2], position[3], position[4])
end

local function savePosition(movable)
    local point, _, relativePoint, x, y = movable.frame:GetPoint(1)
    savedPositions()[movable.key] = { point, relativePoint, x, y }
end

-- frame: one of our frames; key: its name in the saved positions; label: the
-- name shown on its box; defaultPosition: { point, relativePoint, x, y } on UIParent.
function addon.MakeMovable(frame, key, label, defaultPosition)
    local movable = { frame = frame, key = key, defaultPosition = defaultPosition }
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)

    local box = CreateFrame("Frame", nil, frame)
    box:SetAllPoints()
    box:SetFrameLevel(frame:GetFrameLevel() + 10)
    box:EnableMouse(true)
    box:RegisterForDrag("LeftButton")
    box:Hide()
    local fill = box:CreateTexture(nil, "BACKGROUND")
    fill:SetAllPoints()
    fill:SetColorTexture(0.2, 0.6, 1, 0.35)
    local name = box:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    name:SetPoint("CENTER")
    name:SetText(label)
    box:SetScript("OnDragStart", function() frame:StartMoving() end)
    box:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        -- The game's layout cache would place it too: our saved position decides.
        frame:SetUserPlaced(false)
        savePosition(movable)
    end)
    movable.box = box

    movables[#movables + 1] = movable
    place(movable)
    if EditModeManagerFrame and EditModeManagerFrame:IsShown() then box:Show() end
end

local function placeAll()
    for _, movable in ipairs(movables) do place(movable) end
end

local function showBoxes(shown)
    for _, movable in ipairs(movables) do movable.box:SetShown(shown) end
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("EDIT_MODE_LAYOUTS_UPDATED")
eventFrame:SetScript("OnEvent", placeAll)
if EventRegistry then
    EventRegistry:RegisterCallback("EditMode.Enter", function() showBoxes(true) end, addon)
    EventRegistry:RegisterCallback("EditMode.Exit", function() showBoxes(false) end, addon)
end
