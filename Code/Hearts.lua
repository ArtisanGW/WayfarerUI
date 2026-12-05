-- The hearts: one row (top left until moved in Edit Mode), empty hearts under full ones. The full
-- row is cut at the right edge of an unseen health StatusBar's fill, so each
-- heart is a share of max health and fills in part (half hearts and less).
-- Under them, the rupees for power (Rupees.lua), cut the same way.
-- Health values can be secret on this client: they go straight to the
-- StatusBar, never compared or computed.
local _, addon = ...

local HEART_SIZE = 32
local MEDIA = "Interface\\AddOns\\WayfarerUI\\Code\\Media\\"
local heartsFrame, healthBar, fullRow
local emptyHearts, fullHearts = {}, {}

-- Health and power regenerate in ticks, about every 2 s on this client: a
-- gain fills in steadily until the next tick lands. Each glide lasts as long
-- as the ticks' pace, measured from the gaps between changes (each gap from 1
-- to 3 s, averaged with the pace so far), so the fill neither stops nor jumps
-- when a tick comes a little early or late.
local GLIDE_SECONDS = 2
local SHORTEST_TICK, LONGEST_TICK = 1, 3

local function updateHealth(smooth)
    addon.SetCutValue(healthBar, UnitHealthMax("player"), UnitHealth("player"), smooth)
end

local function heartTexture(list, index, parent, file, layer)
    local texture = list[index]
    if not texture then
        texture = parent:CreateTexture(nil, layer)
        texture:SetTexture(MEDIA .. file .. ".png")
        texture:SetSize(HEART_SIZE, HEART_SIZE)
        texture:SetPoint("TOPLEFT", (index - 1) * HEART_SIZE, 0)
        list[index] = texture
    end
    return texture
end

local function unseenBar(parent)
    local bar = CreateFrame("StatusBar", nil, parent)
    bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    bar:SetStatusBarColor(1, 1, 1, 0)
    return bar
end

-- A frame that clips its children at the bar's left and at the edge's right.
local function clipAt(parent, bar, edge)
    local clip = CreateFrame("Frame", nil, parent)
    clip:SetClipsChildren(true)
    clip:SetPoint("TOPLEFT", bar, "TOPLEFT")
    clip:SetPoint("BOTTOMRIGHT", edge, "BOTTOMRIGHT")
    return clip
end
addon.ClipAt = clipAt

-- An unseen StatusBar and a row cut at the right edge of its fill: the row
-- shows as much as the bar's value. Values are secret, so the glide is made
-- with anchors, not sums: a second unseen bar keeps the value from before the
-- change, a span reaches from its fill's edge to the new fill's edge, and a bar
-- in the span, at the share of the glide gone by, marks the glide's edge. The
-- row is cut at the nearer of the new edge and the glide's edge (two clips):
-- a gain glides; a loss leaves the span with no width (the game keeps it at
-- the old edge, measured in game), so the new edge cuts and it shows at once.
function addon.CreateCutRow(parent, height)
    local bar = unseenBar(parent)
    bar:SetHeight(height)
    local before = unseenBar(bar)
    before:SetAllPoints()
    local span = CreateFrame("Frame", nil, bar)
    span:SetPoint("TOPLEFT", before:GetStatusBarTexture(), "TOPRIGHT")
    span:SetPoint("BOTTOMRIGHT", bar:GetStatusBarTexture(), "BOTTOMRIGHT")
    local glide = unseenBar(span)
    glide:SetAllPoints()
    glide:SetMinMaxValues(0, 1)
    glide:SetValue(1)
    -- The glide's length, and when the bar last changed (never yet).
    glide.seconds, glide.lastChange = GLIDE_SECONDS, -math.huge
    bar.before, bar.glide = before, glide

    local clip = clipAt(bar, bar, bar:GetStatusBarTexture())
    local glideClip = clipAt(clip, bar, glide:GetStatusBarTexture())
    local row = CreateFrame("Frame", nil, glideClip)
    row:SetPoint("TOPLEFT", bar, "TOPLEFT")
    row:SetHeight(height)
    return bar, row
end

local function moveGlide(glide, elapsed)
    glide.elapsed = glide.elapsed + elapsed
    local share = math.min(glide.elapsed / glide.seconds, 1)
    glide:SetValue(share)
    if share >= 1 then glide:SetScript("OnUpdate", nil) end
end

-- Sets a cut row's bar. smooth: the change glides in from the value set
-- before (a loss still shows at once); otherwise it shows at once.
function addon.SetCutValue(bar, maximum, value, smooth)
    local before, glide = bar.before, bar.glide
    before:SetMinMaxValues(0, maximum)
    if smooth then before:SetValue(bar:GetValue()) else before:SetValue(value) end
    bar:SetMinMaxValues(0, maximum)
    bar:SetValue(value)
    if smooth then
        local now = GetTime()
        local gap = now - glide.lastChange
        if gap >= SHORTEST_TICK and gap <= LONGEST_TICK then glide.seconds = (glide.seconds + gap) / 2 end
        glide.lastChange = now
    end
    glide.elapsed = smooth and 0 or glide.seconds
    glide:SetValue(smooth and 0 or 1)
    glide:SetScript("OnUpdate", smooth and moveGlide or nil)
end

-- Draws as many hearts as the setting asks (extra ones from a larger count
-- are hidden, not thrown away), and the rupees.
function addon.LayoutHearts()
    if not heartsFrame then return end
    local settings = addon.Settings()
    local count = settings.hearts
    local width = count * HEART_SIZE
    local rupeeHeight = addon.LayoutRupees(settings, width)
    heartsFrame:SetSize(width, HEART_SIZE + 2 + rupeeHeight)
    heartsFrame:SetScale(settings.scale)
    healthBar:SetWidth(width)
    fullRow:SetWidth(width)
    for index = 1, math.max(count, #emptyHearts) do
        local shown = index <= count
        heartTexture(emptyHearts, index, heartsFrame, "heart-empty", "BACKGROUND"):SetShown(shown)
        heartTexture(fullHearts, index, fullRow, "heart-full", "ARTWORK"):SetShown(shown)
    end
end

local function createHearts()
    heartsFrame = CreateFrame("Frame", "WayfarerUIHearts", UIParent)
    -- above MEDIUM windows (bags, other addons' panels): your health stays in front
    heartsFrame:SetFrameStrata("HIGH")

    healthBar, fullRow = addon.CreateCutRow(heartsFrame, HEART_SIZE)
    healthBar:SetPoint("TOPLEFT")

    addon.CreateRupees(heartsFrame, healthBar)

    -- A new maximum or power type shows at once; health and power changes glide.
    heartsFrame:SetScript("OnEvent", function(_, event, _, powerToken)
        if event == "UNIT_HEALTH" then
            updateHealth(true)
        elseif event == "UNIT_MAXHEALTH" then
            updateHealth(false)
        elseif event == "UNIT_DISPLAYPOWER" then
            addon.UpdatePowerColor()
            addon.UpdatePower(false)
        elseif event == "UNIT_MAXPOWER" then
            addon.UpdatePower(false)
        else
            addon.UpdatePower(true, powerToken)
        end
    end)
    addon.LayoutHearts()
    addon.MakeMovable(heartsFrame, "hearts", "Hearts", { "TOPLEFT", "TOPLEFT", 16, -16 })
end

function addon.ShowHearts(shown)
    if not shown then
        if heartsFrame then
            heartsFrame:UnregisterAllEvents()
            heartsFrame:Hide()
        end
        return
    end
    if not heartsFrame then createHearts() end
    heartsFrame:RegisterUnitEvent("UNIT_HEALTH", "player")
    heartsFrame:RegisterUnitEvent("UNIT_MAXHEALTH", "player")
    heartsFrame:RegisterUnitEvent("UNIT_POWER_FREQUENT", "player")
    heartsFrame:RegisterUnitEvent("UNIT_MAXPOWER", "player")
    heartsFrame:RegisterUnitEvent("UNIT_DISPLAYPOWER", "player")
    updateHealth(false)
    addon.UpdatePowerColor()
    addon.UpdatePower(false)
    heartsFrame:Show()
end
