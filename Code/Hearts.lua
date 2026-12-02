-- The hearts: one row (top left until moved in Edit Mode), empty hearts under full ones. The full
-- row is cut at the right edge of an unseen health StatusBar's fill, so each
-- heart is a share of max health and fills in part (half hearts and less).
-- Health and power values can be secret on this client: they go straight to
-- the StatusBars, never compared or computed.
local _, addon = ...

local HEART_SIZE = 32
local MEDIA = "Interface\\AddOns\\HeartRow\\Code\\Media\\"
local POWER_HEIGHT = 10
-- Guild Wars energy blue for mana (1E5E98); other power types keep the game's colors.
local MANA_COLOR = { r = 0.12, g = 0.37, b = 0.60 }

local heartsFrame, healthBar, fullRow, powerBar
local emptyHearts, fullHearts = {}, {}

local function isSecret(value)
    return issecretvalue ~= nil and issecretvalue(value)
end

local function updateHealth()
    healthBar:SetMinMaxValues(0, UnitHealthMax("player"))
    healthBar:SetValue(UnitHealth("player"))
end

local function updatePowerColor()
    local _, powerToken = UnitPowerType("player")
    local color = MANA_COLOR
    if not isSecret(powerToken) and powerToken ~= "MANA" and PowerBarColor and PowerBarColor[powerToken] then
        color = PowerBarColor[powerToken]
    end
    powerBar:SetStatusBarColor(color.r, color.g, color.b)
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

-- Draws as many hearts as the setting asks; extra ones from a larger count
-- are hidden, not thrown away.
function addon.LayoutHearts()
    if not heartsFrame then return end
    local settings = addon.Settings()
    local count = settings.hearts
    local width = count * HEART_SIZE
    heartsFrame:SetSize(width, HEART_SIZE + 2 + POWER_HEIGHT)
    heartsFrame:SetScale(settings.scale)
    healthBar:SetWidth(width)
    fullRow:SetWidth(width)
    powerBar:SetWidth(width - 8)
    for index = 1, math.max(count, #emptyHearts) do
        local shown = index <= count
        heartTexture(emptyHearts, index, heartsFrame, "heart-empty", "BACKGROUND"):SetShown(shown)
        heartTexture(fullHearts, index, fullRow, "heart-full", "ARTWORK"):SetShown(shown)
    end
end

local function createHearts()
    heartsFrame = CreateFrame("Frame", "HeartRowHearts", UIParent)

    -- Only its fill's right edge is used: the fill itself is see-through.
    healthBar = CreateFrame("StatusBar", nil, heartsFrame)
    healthBar:SetPoint("TOPLEFT")
    healthBar:SetHeight(HEART_SIZE)
    healthBar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    healthBar:SetStatusBarColor(1, 1, 1, 0)

    local clip = CreateFrame("Frame", nil, healthBar)
    clip:SetClipsChildren(true)
    clip:SetPoint("TOPLEFT", healthBar, "TOPLEFT")
    clip:SetPoint("BOTTOMRIGHT", healthBar:GetStatusBarTexture(), "BOTTOMRIGHT")

    fullRow = CreateFrame("Frame", nil, clip)
    fullRow:SetPoint("TOPLEFT", healthBar, "TOPLEFT")
    fullRow:SetHeight(HEART_SIZE)

    powerBar = CreateFrame("StatusBar", nil, heartsFrame)
    powerBar:SetPoint("TOPLEFT", healthBar, "BOTTOMLEFT", 4, -2)
    powerBar:SetHeight(POWER_HEIGHT)
    -- Flat fill: the game's grey bar texture darkened the blue.
    powerBar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    local backdrop = powerBar:CreateTexture(nil, "BACKGROUND")
    backdrop:SetAllPoints()
    backdrop:SetColorTexture(0, 0, 0, 0.6)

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
