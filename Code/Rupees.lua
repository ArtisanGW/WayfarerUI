-- The power under the hearts: a row of rupees (2 to 10, each an equal share
-- of max power, on their side or standing up) or one long rupee bar. Empty
-- art under full art; the full art is cut at the right edge of an unseen
-- power StatusBar's fill, like the hearts. Power values can be secret on this
-- client: they go straight to the StatusBar, never compared or computed.
local _, addon = ...

local MEDIA = "Interface\\AddOns\\HeartRow\\Code\\Media\\"
-- A rupee is 16x28 standing up, 28x16 on its side (the default).
local RUPEE_SHORT_SIDE, RUPEE_LONG_SIDE = 16, 28
local RUPEE_GAP = 2
-- The bar art (128x32) is drawn in three parts: its pointed ends (24 texels,
-- 12 px wide) keep their shape, the middle stretches.
local BAR_HEIGHT = 16
local BAR_END_WIDTH = 12
local BAR_END_SHARE = 24 / 128

local powerBar, fullRow
local emptyRupees, fullRupees, emptyBarParts, fullBarParts = {}, {}, {}, {}
-- The game's color for a power that isn't mana; nil keeps the blue of the art.
local powerColor

local function isSecret(value)
    return issecretvalue ~= nil and issecretvalue(value)
end

-- Other power types turn the full art grey and tint it with their color.
local function tint(texture)
    texture:SetDesaturated(powerColor ~= nil)
    if powerColor then
        texture:SetVertexColor(powerColor.r, powerColor.g, powerColor.b)
    else
        texture:SetVertexColor(1, 1, 1)
    end
end

-- A secret power type counts as mana.
function addon.UpdatePowerColor()
    local _, powerToken = UnitPowerType("player")
    powerColor = nil
    if not isSecret(powerToken) and powerToken ~= "MANA" and PowerBarColor and PowerBarColor[powerToken] then
        powerColor = PowerBarColor[powerToken]
    end
    for _, texture in ipairs(fullRupees) do tint(texture) end
    for _, texture in ipairs(fullBarParts) do tint(texture) end
end

function addon.UpdatePower()
    powerBar:SetMinMaxValues(0, UnitPowerMax("player"))
    powerBar:SetValue(UnitPower("player"))
end

local function rupeeTexture(list, index, parent, file, layer)
    local texture = list[index]
    if not texture then
        texture = parent:CreateTexture(nil, layer)
        texture:SetTexture(MEDIA .. file .. ".png")
        list[index] = texture
        if list == fullRupees then tint(texture) end
    end
    return texture
end

-- The art stands up; on its side it is turned a quarter turn clockwise.
local function placeRupee(texture, index, width, height, upright)
    texture:SetSize(width, height)
    texture:ClearAllPoints()
    texture:SetPoint("TOPLEFT", (index - 1) * (width + RUPEE_GAP) + 1, 0)
    if upright then
        texture:SetTexCoord(0, 1, 0, 1)
    else
        texture:SetTexCoord(0, 1, 1, 1, 0, 0, 1, 0)
    end
end

-- Left end, middle, right end.
local function createBarParts(list, parent, file, layer)
    for index = 1, 3 do
        local texture = parent:CreateTexture(nil, layer)
        texture:SetTexture(MEDIA .. file .. ".png")
        texture:SetHeight(BAR_HEIGHT)
        list[index] = texture
    end
    list[1]:SetWidth(BAR_END_WIDTH)
    list[1]:SetPoint("TOPLEFT")
    list[1]:SetTexCoord(0, BAR_END_SHARE, 0, 1)
    list[2]:SetPoint("TOPLEFT", BAR_END_WIDTH, 0)
    list[2]:SetTexCoord(BAR_END_SHARE, 1 - BAR_END_SHARE, 0, 1)
    list[3]:SetWidth(BAR_END_WIDTH)
    list[3]:SetTexCoord(1 - BAR_END_SHARE, 1, 0, 1)
end

local function layoutBarParts(list, width)
    list[2]:SetWidth(width - 2 * BAR_END_WIDTH)
    list[3]:ClearAllPoints()
    list[3]:SetPoint("TOPLEFT", width - BAR_END_WIDTH, 0)
end

local function showAll(list, shown)
    for _, texture in ipairs(list) do texture:SetShown(shown) end
end

function addon.CreateRupees(parent)
    powerBar, fullRow = addon.CreateCutRow(parent, BAR_HEIGHT)
    createBarParts(emptyBarParts, powerBar, "rupee-bar-empty", "BACKGROUND")
    createBarParts(fullBarParts, fullRow, "rupee-bar-full", "ARTWORK")
    return powerBar
end

-- Lays out the bar or the rupees as the settings ask; returns their height.
function addon.LayoutRupees(settings, heartsWidth)
    showAll(emptyBarParts, settings.rupeeBar)
    showAll(fullBarParts, settings.rupeeBar)
    if settings.rupeeBar then
        showAll(emptyRupees, false)
        showAll(fullRupees, false)
        local width = heartsWidth - 8
        powerBar:SetWidth(width)
        powerBar:SetHeight(BAR_HEIGHT)
        fullRow:SetWidth(width)
        fullRow:SetHeight(BAR_HEIGHT)
        layoutBarParts(emptyBarParts, width)
        layoutBarParts(fullBarParts, width)
        return BAR_HEIGHT
    end

    local count, upright = settings.rupees, settings.uprightRupees
    local width, height = RUPEE_LONG_SIDE, RUPEE_SHORT_SIDE
    if upright then width, height = RUPEE_SHORT_SIDE, RUPEE_LONG_SIDE end
    local rowWidth = count * (width + RUPEE_GAP)
    powerBar:SetWidth(rowWidth)
    powerBar:SetHeight(height)
    fullRow:SetWidth(rowWidth)
    fullRow:SetHeight(height)
    for index = 1, math.max(count, #emptyRupees) do
        local shown = index <= count
        local empty = rupeeTexture(emptyRupees, index, powerBar, "rupee-empty", "BACKGROUND")
        local full = rupeeTexture(fullRupees, index, fullRow, "rupee-full", "ARTWORK")
        empty:SetShown(shown)
        full:SetShown(shown)
        placeRupee(empty, index, width, height, upright)
        placeRupee(full, index, width, height, upright)
    end
    return height
end
