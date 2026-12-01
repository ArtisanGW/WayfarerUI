-- The counter (bottom left until moved in Edit Mode): whole gold, and free bag slots. Its size
-- follows the text size setting.
local _, addon = ...

local MEDIA = "Interface\\AddOns\\HeartRow\\Code\\Media\\"
local ICON_SIZE = 24
local COPPER_PER_GOLD = 10000

local frame, goldText, bagText

local function iconAndText(file, anchor)
    local icon = frame:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(MEDIA .. file .. ".png")
    icon:SetSize(ICON_SIZE, ICON_SIZE)
    if anchor then
        icon:SetPoint("LEFT", anchor, "RIGHT", 12, 0)
    else
        icon:SetPoint("LEFT")
    end
    local text = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    text:SetPoint("LEFT", icon, "RIGHT", 4, 0)
    return text
end

local function update()
    goldText:SetText(BreakUpLargeNumbers(math.floor(GetMoney() / COPPER_PER_GOLD)))
    bagText:SetText(C_Container.CalculateTotalNumberOfFreeBagSlots())
end

function addon.ShowPurse()
    if frame then
        update()
        return
    end
    frame = CreateFrame("Frame", "HeartRowPurse", UIParent)
    frame:SetSize(160, ICON_SIZE)
    goldText = iconAndText("coin")
    bagText = iconAndText("bag", goldText)
    frame:RegisterEvent("PLAYER_MONEY")
    frame:RegisterEvent("BAG_UPDATE_DELAYED")
    frame:SetScript("OnEvent", update)
    addon.TextSize.Register(frame)
    addon.MakeMovable(frame, "purse", "Gold and bags", { "BOTTOMLEFT", "BOTTOMLEFT", 16, 16 })
    update()
end
