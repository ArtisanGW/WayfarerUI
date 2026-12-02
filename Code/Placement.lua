-- Moving the hearts and the purse in Edit Mode: while Edit Mode is open each
-- gets a blue box to drag, like the game's own frames. Positions are saved per
-- Edit Mode layout, so each layout keeps its own.
-- Like the game's frames: a click selects a box (yellow); the arrow keys move
-- it 1 px, 10 with Shift. When the game's Snap option is on (always, on a
-- client without it), a dropped frame snaps to the screen, to the game's Edit
-- Mode frames, to our other frame and to the shown grid. Dropped edge to edge
-- against our other frame, it sticks to it: they move together until it is
-- dragged away.
local _, addon = ...

-- The game's magnetism range when it has one.
local DEFAULT_SNAP_RANGE = 8
local snapRange = DEFAULT_SNAP_RANGE
local NUDGE, SHIFT_NUDGE = 1, 10
local ARROWS = { LEFT = { -1, 0 }, RIGHT = { 1, 0 }, UP = { 0, 1 }, DOWN = { 0, -1 } }

local movables, movablesByKey = {}, {}
local selected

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

-- A saved position: { point, relativePoint, x, y } on UIParent, or with a fifth
-- field, the key of the frame of ours it sticks to (relative to that frame).
-- Stuck to a frame not made yet (the hearts while the game's player frame
-- shows): the default spot until it is.
local function place(movable)
    local position = savedPositions()[movable.key] or movable.defaultPosition
    local leader = position[5] and movablesByKey[position[5]]
    if position[5] and not leader then position = movable.defaultPosition end
    movable.frame:ClearAllPoints()
    movable.frame:SetPoint(position[1], leader and leader.frame or UIParent, position[2], position[3], position[4])
end

local function placeAll()
    for _, movable in ipairs(movables) do place(movable) end
end

local function savePosition(movable, leaderKey)
    local point, _, relativePoint, x, y = movable.frame:GetPoint(1)
    savedPositions()[movable.key] = { point, relativePoint, x, y, leaderKey }
end

-- How much larger than UIParent's units the frame's own units are.
local function unitScale(frame)
    return frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
end

-- A frame's rectangle in UIParent units; nil before it has a place on screen.
local function rectangleOf(frame)
    local left, bottom, width, height = frame:GetRect()
    if not left then return nil end
    local scale = unitScale(frame)
    return {
        left = left * scale, bottom = bottom * scale,
        right = (left + width) * scale, top = (bottom + height) * scale,
    }
end

-- The closest of the candidate moves within snapRange: { delta, target, touching }.
local function closest(best, delta, target, touching)
    if math.abs(delta) <= snapRange and (not best or math.abs(delta) < math.abs(best.delta)) then
        return { delta = delta, target = target, touching = touching }
    end
    return best
end

local function nearOnAxis(lowA, highA, lowB, highB)
    return lowA <= highB + snapRange and lowB <= highA + snapRange
end

-- Where a dropped rectangle snaps. targets: { rectangle, key (ours only) };
-- gridLines: { xs, ys } (nil: no grid). Returns the x and y moves and the key
-- of our frame it ends up edge to edge with, if any.
function addon.SnapMove(rectangle, targets, gridLines)
    local centerX, centerY = (rectangle.left + rectangle.right) / 2, (rectangle.bottom + rectangle.top) / 2
    local bestX, bestY
    for _, target in ipairs(targets) do
        local other = target.rectangle
        local otherCenterX, otherCenterY = (other.left + other.right) / 2, (other.bottom + other.top) / 2
        if nearOnAxis(rectangle.bottom, rectangle.top, other.bottom, other.top) then
            bestX = closest(bestX, other.right - rectangle.left, target, true)
            bestX = closest(bestX, other.left - rectangle.right, target, true)
            bestX = closest(bestX, other.left - rectangle.left, target, false)
            bestX = closest(bestX, other.right - rectangle.right, target, false)
            bestX = closest(bestX, otherCenterX - centerX, target, false)
        end
        if nearOnAxis(rectangle.left, rectangle.right, other.left, other.right) then
            bestY = closest(bestY, other.top - rectangle.bottom, target, true)
            bestY = closest(bestY, other.bottom - rectangle.top, target, true)
            bestY = closest(bestY, other.top - rectangle.top, target, false)
            bestY = closest(bestY, other.bottom - rectangle.bottom, target, false)
            bestY = closest(bestY, otherCenterY - centerY, target, false)
        end
    end
    if gridLines then
        for _, x in ipairs(gridLines.xs) do
            bestX = closest(bestX, x - rectangle.left, nil, false)
            bestX = closest(bestX, x - rectangle.right, nil, false)
            bestX = closest(bestX, x - centerX, nil, false)
        end
        for _, y in ipairs(gridLines.ys) do
            bestY = closest(bestY, y - rectangle.bottom, nil, false)
            bestY = closest(bestY, y - rectangle.top, nil, false)
            bestY = closest(bestY, y - centerY, nil, false)
        end
    end
    local moveX, moveY = bestX and bestX.delta or 0, bestY and bestY.delta or 0
    -- Edge to edge on one side, overlapping along it once moved: stuck.
    local stuckTo
    for _, best in ipairs({ bestX, bestY }) do
        local target = best and best.touching and best.target
        if target and target.key then
            local other = target.rectangle
            local alongX = rectangle.left + moveX < other.right and other.left < rectangle.right + moveX
            local alongY = rectangle.bottom + moveY < other.top and other.bottom < rectangle.top + moveY
            if (best == bestX and alongY) or (best == bestY and alongX) then stuckTo = target.key end
        end
    end
    return moveX, moveY, stuckTo
end

local function snapEnabled()
    if EditModeManagerFrame and EditModeManagerFrame.IsSnapEnabled then
        return EditModeManagerFrame:IsSnapEnabled()
    end
    return true
end

-- The game's grid lines, when it shows its grid: from the screen center, every gridSpacing.
local function gridLines()
    local grid = EditModeManagerFrame and EditModeManagerFrame.Grid
    local spacing = grid and grid:IsShown() and grid.gridSpacing
    if not spacing or spacing <= 0 then return nil end
    local width, height = UIParent:GetSize()
    local lines = { xs = {}, ys = {} }
    for offset = 0, width / 2, spacing do
        table.insert(lines.xs, width / 2 + offset)
        table.insert(lines.xs, width / 2 - offset)
    end
    for offset = 0, height / 2, spacing do
        table.insert(lines.ys, height / 2 + offset)
        table.insert(lines.ys, height / 2 - offset)
    end
    return lines
end

-- Does following leaderKey's chain of stuck frames lead back to movable?
local function leadsTo(leaderKey, movable)
    local seen = {}
    while leaderKey and not seen[leaderKey] do
        if leaderKey == movable.key then return true end
        seen[leaderKey] = true
        local position = savedPositions()[leaderKey]
        leaderKey = position and position[5]
    end
    return false
end

local function snapTargets(movable)
    local targets = {}
    local screen = rectangleOf(UIParent)
    if screen then table.insert(targets, { rectangle = screen }) end
    for _, other in ipairs(movables) do
        local rectangle = other ~= movable and other.frame:IsShown() and rectangleOf(other.frame)
        if rectangle then table.insert(targets, { rectangle = rectangle, key = other.key }) end
    end
    local systems = EditModeManagerFrame and EditModeManagerFrame.registeredSystemFrames
    for _, systemFrame in ipairs(systems or {}) do
        local rectangle = systemFrame:IsShown() and rectangleOf(systemFrame)
        if rectangle then table.insert(targets, { rectangle = rectangle }) end
    end
    return targets
end

-- After a drop: snap, then stick to our frame it touches (or to UIParent).
local function settle(movable)
    local frame = movable.frame
    local rectangle = rectangleOf(frame)
    local leaderKey
    if rectangle then
        local moveX, moveY = 0, 0
        if snapEnabled() then
            snapRange = EditModeMagnetismManager and EditModeMagnetismManager.magnetismRange or DEFAULT_SNAP_RANGE
            moveX, moveY, leaderKey = addon.SnapMove(rectangle, snapTargets(movable), gridLines())
        end
        if leaderKey and leadsTo(leaderKey, movable) then leaderKey = nil end
        local scale = unitScale(frame)
        local left, top = (rectangle.left + moveX) / scale, (rectangle.top + moveY) / scale
        frame:ClearAllPoints()
        if leaderKey then
            local leaderFrame = movablesByKey[leaderKey].frame
            local leaderRectangle = rectangleOf(leaderFrame)
            frame:SetPoint("TOPLEFT", leaderFrame, "TOPLEFT",
                left - leaderRectangle.left / scale, top - leaderRectangle.top / scale)
        else
            frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
        end
    end
    savePosition(movable, leaderKey)
end

local function nudge(movable, directionX, directionY)
    local step = IsShiftKeyDown() and SHIFT_NUDGE or NUDGE
    local point, relativeTo, relativePoint, x, y = movable.frame:GetPoint(1)
    local scale = unitScale(movable.frame)
    movable.frame:ClearAllPoints()
    movable.frame:SetPoint(point, relativeTo, relativePoint,
        x + directionX * step / scale, y + directionY * step / scale)
    local position = savedPositions()[movable.key]
    savePosition(movable, position and position[5])
end

local function paintBox(movable)
    if movable == selected then
        movable.fill:SetColorTexture(1, 0.82, 0, 0.35)
    else
        movable.fill:SetColorTexture(0.2, 0.6, 1, 0.35)
    end
end

local function select(movable)
    local previous = selected
    selected = movable
    if previous then
        previous.box:EnableKeyboard(false)
        paintBox(previous)
    end
    if movable then
        movable.box:EnableKeyboard(true)
        paintBox(movable)
    end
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
    movable.fill = box:CreateTexture(nil, "BACKGROUND")
    movable.fill:SetAllPoints()
    local name = box:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    name:SetPoint("CENTER")
    name:SetText(label)
    box:SetScript("OnMouseDown", function() select(movable) end)
    box:SetScript("OnDragStart", function()
        select(movable)
        frame:StartMoving()
    end)
    box:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        -- The game's layout cache would place it too: our saved position decides.
        frame:SetUserPlaced(false)
        settle(movable)
    end)
    -- Arrow keys move the selected box; every other key goes on to the game.
    box:SetScript("OnKeyDown", function(self, keyName)
        if InCombatLockdown() then return end
        local arrow = ARROWS[keyName]
        self:SetPropagateKeyboardInput(arrow == nil)
        if arrow then nudge(movable, arrow[1], arrow[2]) end
    end)
    movable.box = box
    paintBox(movable)

    movables[#movables + 1] = movable
    movablesByKey[key] = movable
    -- All of them: a frame stuck to this one waited for it.
    placeAll()
    if EditModeManagerFrame and EditModeManagerFrame:IsShown() then box:Show() end
end


local function showBoxes(shown)
    if not shown then select(nil) end
    for _, movable in ipairs(movables) do movable.box:SetShown(shown) end
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("EDIT_MODE_LAYOUTS_UPDATED")
eventFrame:SetScript("OnEvent", placeAll)
if EventRegistry then
    EventRegistry:RegisterCallback("EditMode.Enter", function() showBoxes(true) end, addon)
    EventRegistry:RegisterCallback("EditMode.Exit", function() showBoxes(false) end, addon)
end
-- Selecting one of the game's frames unselects ours (a post-hook: the game's function runs untouched).
if EditModeManagerFrame and EditModeManagerFrame.SelectSystem then
    hooksecurefunc(EditModeManagerFrame, "SelectSystem", function() select(nil) end)
end
