-- The power under the hearts: a row of rupees (2 to 5, each an equal share
-- of max power, on their side or standing up) or one long rupee bar. Mana is
-- blue, energy gold (its own art), the others tinted in the game's power color. Empty
-- art under full art; the full art is cut at the right edge of an unseen
-- power StatusBar's fill, like the hearts. Power values can be secret on this
-- client: they go straight to the StatusBar, never compared or computed.
-- A druid in a form without mana keeps its mana rupees at their place; the
-- form's power gets a second row, its end lined up with the hearts' end
-- (right after the mana row when the hearts are too short for both).
local _, addon = ...

local MEDIA = "Interface\\AddOns\\WayfarerUI\\Code\\Media\\"
-- A rupee is 16x28 standing up, 28x16 on its side (the default).
local RUPEE_SHORT_SIDE, RUPEE_LONG_SIDE = 16, 28
local RUPEE_GAP = 2
-- The bar art (128x32) is drawn in three parts: its pointed ends (24 texels,
-- 12 px wide) keep their shape, the middle stretches.
local BAR_HEIGHT = 16
local BAR_END_WIDTH = 12
local BAR_END_SHARE = 24 / 128
-- The rows start 4 px in from the hearts and end 4 px before their end (the hearts' art margin).
local HEARTS_MARGIN = 4
local ROW_GAP = 12
-- Classes whose forms swap mana for another power, the mana still there.
local MANA_KEPT_IN_FORMS = { DRUID = true }
-- Powers with their own art (file name ending, energy's then the gold shade's); the others tint the blue art.
local POWER_ART = { ENERGY = "-energy" }

local heartsHealthBar
-- powerRow: the power shown now; manaRow: mana while a form shows another power.
local powerRow, manaRow
local manaBeside = false

local function isSecret(value)
    return issecretvalue ~= nil and issecretvalue(value)
end

-- A row's (or look's) art: its own files for a power in POWER_ART; else the blue art,
-- turned grey and tinted with the power's color (nil: blue as drawn). Full and
-- empty art alike, so both move from the blue the same way.
local function paint(texture, look)
    texture:SetTexture(MEDIA .. texture.artName .. look.art .. ".png")
    texture:SetDesaturated(look.color ~= nil)
    if look.color then
        texture:SetVertexColor(look.color.r, look.color.g, look.color.b)
    else
        texture:SetVertexColor(1, 1, 1)
    end
end

local function paintRow(row)
    for _, list in ipairs({ row.emptyRupees, row.fullRupees, row.emptyBarParts, row.fullBarParts }) do
        for _, texture in ipairs(list) do paint(texture, row) end
    end
end

-- A secret power type counts as mana.
function addon.UpdatePowerColor()
    local _, powerToken = UnitPowerType("player")
    local _, class = UnitClass("player")
    local notMana = not isSecret(powerToken) and powerToken ~= "MANA"
    powerRow.art, powerRow.color = "", nil
    powerRow.token = not isSecret(powerToken) and powerToken or nil
    if notMana and POWER_ART[powerToken] then
        powerRow.art = POWER_ART[powerToken] .. addon.GoldShadeSuffix()
    elseif notMana and PowerBarColor and PowerBarColor[powerToken] then
        powerRow.color = PowerBarColor[powerToken]
    end
    paintRow(powerRow)
    local wasBeside = manaBeside
    manaBeside = notMana and MANA_KEPT_IN_FORMS[class] == true
    if manaBeside ~= wasBeside then addon.LayoutHearts() end
end

-- Whether a change to the power named changedToken is one a row shows (a row
-- or token not known, nil or secret, counts as shown).
local function rowShows(rowToken, changedToken)
    if rowToken == nil or changedToken == nil or isSecret(changedToken) then return true end
    return rowToken == changedToken
end

-- smooth: a change glides in (SetCutValue). changedToken: the power that
-- changed; only its row is set, so a mana tick doesn't end an energy glide.
function addon.UpdatePower(smooth, changedToken)
    if rowShows(powerRow.token, changedToken) then
        addon.SetCutValue(powerRow.powerBar, UnitPowerMax("player"), UnitPower("player"), smooth)
    end
    if manaBeside and rowShows("MANA", changedToken) then
        addon.SetCutValue(manaRow.powerBar, UnitPowerMax("player", Enum.PowerType.Mana),
            UnitPower("player", Enum.PowerType.Mana), smooth)
    end
end

local function rupeeTexture(row, list, index, parent, file, layer)
    local texture = list[index]
    if not texture then
        texture = parent:CreateTexture(nil, layer)
        texture.artName = file
        list[index] = texture
        paint(texture, row)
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

-- Left end, middle, right end; placed by layoutBarParts. look: a row, or anything with art and color.
local function createBarParts(look, list, parent, file, layer)
    for index = 1, 3 do
        local texture = parent:CreateTexture(nil, layer)
        texture.artName = file
        paint(texture, look)
        list[index] = texture
    end
    list[1]:SetPoint("TOPLEFT")
    list[1]:SetTexCoord(0, BAR_END_SHARE, 0, 1)
    list[2]:SetTexCoord(BAR_END_SHARE, 1 - BAR_END_SHARE, 0, 1)
    list[3]:SetTexCoord(1 - BAR_END_SHARE, 1, 0, 1)
end

-- The ends keep their shape (3/4 as wide as the bar is high), the middle stretches.
local function layoutBarParts(list, width, height)
    local endWidth = height * BAR_END_WIDTH / BAR_HEIGHT
    for _, texture in ipairs(list) do texture:SetHeight(height) end
    list[1]:SetWidth(endWidth)
    list[2]:SetWidth(width - 2 * endWidth)
    list[2]:ClearAllPoints()
    list[2]:SetPoint("TOPLEFT", endWidth, 0)
    list[3]:SetWidth(endWidth)
    list[3]:ClearAllPoints()
    list[3]:SetPoint("TOPLEFT", width - endWidth, 0)
end

-- The rupee art, also drawn on the nameplates (Nameplates.lua).
addon.POWER_ART = POWER_ART
addon.PaintRupee, addon.PlaceRupee = paint, placeRupee
addon.CreateRupeeBarParts, addon.LayoutRupeeBarParts = createBarParts, layoutBarParts

local function showAll(list, shown)
    for _, texture in ipairs(list) do texture:SetShown(shown) end
end

local function createRow(parent)
    local row = { emptyRupees = {}, fullRupees = {}, emptyBarParts = {}, fullBarParts = {}, art = "" }
    row.powerBar, row.fullRow = addon.CreateCutRow(parent, BAR_HEIGHT)
    createBarParts(row, row.emptyBarParts, row.powerBar, "rupee-bar-empty", "BACKGROUND")
    createBarParts(row, row.fullBarParts, row.fullRow, "rupee-bar-full", "ARTWORK")
    return row
end

-- Rows hang under the hearts' health bar.
function addon.CreateRupees(parent, healthBar)
    heartsHealthBar = healthBar
    powerRow = createRow(parent)
    manaRow = createRow(parent)
end

-- Lays out one row as the settings ask, barWidth for the bar; returns its width and height.
local function layoutRow(row, settings, barWidth)
    row.powerBar:Show()
    showAll(row.emptyBarParts, settings.rupeeBar)
    showAll(row.fullBarParts, settings.rupeeBar)
    if settings.rupeeBar then
        showAll(row.emptyRupees, false)
        showAll(row.fullRupees, false)
        row.powerBar:SetSize(barWidth, BAR_HEIGHT)
        row.fullRow:SetSize(barWidth, BAR_HEIGHT)
        layoutBarParts(row.emptyBarParts, barWidth, BAR_HEIGHT)
        layoutBarParts(row.fullBarParts, barWidth, BAR_HEIGHT)
        return barWidth, BAR_HEIGHT
    end

    local count, upright = settings.rupees, settings.uprightRupees
    local width, height = RUPEE_LONG_SIDE, RUPEE_SHORT_SIDE
    if upright then width, height = RUPEE_SHORT_SIDE, RUPEE_LONG_SIDE end
    local rowWidth = count * (width + RUPEE_GAP)
    row.powerBar:SetSize(rowWidth, height)
    row.fullRow:SetSize(rowWidth, height)
    for index = 1, math.max(count, #row.emptyRupees) do
        local shown = index <= count
        local empty = rupeeTexture(row, row.emptyRupees, index, row.powerBar, "rupee-empty", "BACKGROUND")
        local full = rupeeTexture(row, row.fullRupees, index, row.fullRow, "rupee-full", "ARTWORK")
        empty:SetShown(shown)
        full:SetShown(shown)
        placeRupee(empty, index, width, height, upright)
        placeRupee(full, index, width, height, upright)
    end
    return rowWidth, height
end

local function placeRow(row, x)
    row.powerBar:ClearAllPoints()
    row.powerBar:SetPoint("TOPLEFT", heartsHealthBar, "BOTTOMLEFT", HEARTS_MARGIN + x, -2)
end

-- Lays out the rows as the settings ask; returns their height.
function addon.LayoutRupees(settings, heartsWidth)
    local span = heartsWidth - 2 * HEARTS_MARGIN
    if not manaBeside then
        manaRow.powerBar:Hide()
        local _, height = layoutRow(powerRow, settings, span)
        placeRow(powerRow, 0)
        return height
    end
    local halfBar = (span - ROW_GAP) / 2
    local manaWidth, height = layoutRow(manaRow, settings, halfBar)
    local powerWidth = layoutRow(powerRow, settings, halfBar)
    placeRow(manaRow, 0)
    placeRow(powerRow, math.max(span - powerWidth, manaWidth + ROW_GAP))
    return height
end
