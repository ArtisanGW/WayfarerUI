-- The hearts: one row (top left until moved in Edit Mode), empty hearts under full ones. The full
-- row is cut at the right edge of an unseen health StatusBar's fill, so each
-- heart is a share of max health and fills in part (half hearts and less).
-- Under them, 5 rupees for power, each 20% of it, cut the same way.
-- Health and power values can be secret on this client: they go straight to
-- the StatusBars, never compared or computed.
local _, addon = ...

local HEART_SIZE = 32
local MEDIA = "Interface\\AddOns\\HeartRow\\Code\\Media\\"
local RUPEE_COUNT = 5
local RUPEE_WIDTH, RUPEE_HEIGHT = 16, 28
local RUPEE_PITCH = RUPEE_WIDTH + 2

local heartsFrame, healthBar, fullRow, powerBar
local emptyHearts, fullHearts, fullRupees = {}, {}, {}

local function isSecret(value)
    return issecretvalue ~= nil and issecretvalue(value)
end

local function updateHealth()
    healthBar:SetMinMaxValues(0, UnitHealthMax("player"))
    healthBar:SetValue(UnitHealth("player"))
end

-- Mana (or a secret power type) keeps the blue of the art; other power types
-- turn the rupees grey and tint them with the game's color for that power.
local function updatePowerColor()
    local _, powerToken = UnitPowerType("player")
    local color = not isSecret(powerToken) and powerToken ~= "MANA" and PowerBarColor and PowerBarColor[powerToken]
    for _, rupee in ipairs(fullRupees) do
        rupee:SetDesaturated(color and true or false)
        if color then
            rupee:SetVertexColor(color.r, color.g, color.b)
        else
            rupee:SetVertexColor(1, 1, 1)
        end
    end
end

local function updatePower()
    powerBar:SetMinMaxValues(0, UnitPowerMax("player"))
    powerBar:SetValue(UnitPower("player"))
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

local function rupeeTexture(parent, file, layer, index)
    local texture = parent:CreateTexture(nil, layer)
    texture:SetTexture(MEDIA .. file .. ".png")
    texture:SetSize(RUPEE_WIDTH, RUPEE_HEIGHT)
    texture:SetPoint("TOPLEFT", (index - 1) * RUPEE_PITCH + 1, 0)
    return texture
end

-- An unseen StatusBar and a row cut at the right edge of its fill: the row
-- shows as much as the bar's value.
local function createCutRow(parent, height)
    local bar = CreateFrame("StatusBar", nil, parent)
    bar:SetHeight(height)
    bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    bar:SetStatusBarColor(1, 1, 1, 0)

    local clip = CreateFrame("Frame", nil, bar)
    clip:SetClipsChildren(true)
    clip:SetPoint("TOPLEFT", bar, "TOPLEFT")
    clip:SetPoint("BOTTOMRIGHT", bar:GetStatusBarTexture(), "BOTTOMRIGHT")

    local row = CreateFrame("Frame", nil, clip)
    row:SetPoint("TOPLEFT", bar, "TOPLEFT")
    row:SetHeight(height)
    return bar, row
end

-- Draws as many hearts as the setting asks; extra ones from a larger count
-- are hidden, not thrown away.
function addon.LayoutHearts()
    if not heartsFrame then return end
    local settings = addon.Settings()
    local count = settings.hearts
    local width = count * HEART_SIZE
    heartsFrame:SetSize(width, HEART_SIZE + 2 + RUPEE_HEIGHT)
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
    heartsFrame = CreateFrame("Frame", "HeartRowHearts", UIParent)

    healthBar, fullRow = createCutRow(heartsFrame, HEART_SIZE)
    healthBar:SetPoint("TOPLEFT")

    local fullRupeeRow
    powerBar, fullRupeeRow = createCutRow(heartsFrame, RUPEE_HEIGHT)
    powerBar:SetPoint("TOPLEFT", healthBar, "BOTTOMLEFT", 4, -2)
    powerBar:SetWidth(RUPEE_COUNT * RUPEE_PITCH)
    fullRupeeRow:SetWidth(RUPEE_COUNT * RUPEE_PITCH)
    for index = 1, RUPEE_COUNT do
        rupeeTexture(powerBar, "rupee-empty", "BACKGROUND", index)
        fullRupees[index] = rupeeTexture(fullRupeeRow, "rupee-full", "ARTWORK", index)
    end

    heartsFrame:SetScript("OnEvent", function(_, event)
        if event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
            updateHealth()
        elseif event == "UNIT_DISPLAYPOWER" then
            updatePowerColor()
            updatePower()
        else
            updatePower()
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
    updateHealth()
    updatePowerColor()
    updatePower()
    heartsFrame:Show()
end
