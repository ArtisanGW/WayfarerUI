-- The hearts: one row (top left until moved in Edit Mode), empty hearts under full ones. The full
-- row is cut at the right edge of an unseen health StatusBar's fill, so each
-- heart is a share of max health and fills in part (half hearts and less).
-- Under them, the rupees for power (Rupees.lua), cut the same way.
-- Health values can be secret on this client: they go straight to the
-- StatusBar, never compared or computed.
local _, addon = ...

local HEART_SIZE = 32
local MEDIA = "Interface\\AddOns\\HeartRow\\Code\\Media\\"
local heartsFrame, healthBar, fullRow, powerBar
local emptyHearts, fullHearts = {}, {}

local function updateHealth()
    healthBar:SetMinMaxValues(0, UnitHealthMax("player"))
    healthBar:SetValue(UnitHealth("player"))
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

-- An unseen StatusBar and a row cut at the right edge of its fill: the row
-- shows as much as the bar's value.
function addon.CreateCutRow(parent, height)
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
    heartsFrame = CreateFrame("Frame", "HeartRowHearts", UIParent)

    healthBar, fullRow = addon.CreateCutRow(heartsFrame, HEART_SIZE)
    healthBar:SetPoint("TOPLEFT")

    powerBar = addon.CreateRupees(heartsFrame)
    powerBar:SetPoint("TOPLEFT", healthBar, "BOTTOMLEFT", 4, -2)

    heartsFrame:SetScript("OnEvent", function(_, event)
        if event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
            updateHealth()
        elseif event == "UNIT_DISPLAYPOWER" then
            addon.UpdatePowerColor()
            addon.UpdatePower()
        else
            addon.UpdatePower()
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
    addon.UpdatePowerColor()
    addon.UpdatePower()
    heartsFrame:Show()
end
