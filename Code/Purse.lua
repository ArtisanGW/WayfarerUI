-- The counter (bottom left until moved in Edit Mode): whole gold, and free bag slots. Its size
-- follows the text size setting.
local _, addon = ...

local MEDIA = "Interface\\AddOns\\HeartRow\\Code\\Media\\"
local ICON_SIZE = 24
local COPPER_PER_GOLD = 10000

local purseFrame, goldText, bagText

local function iconAndText(file, anchor)
    local icon = purseFrame:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(MEDIA .. file .. ".png")
    icon:SetSize(ICON_SIZE, ICON_SIZE)
    if anchor then
        icon:SetPoint("LEFT", anchor, "RIGHT", 12, 0)
    else
        icon:SetPoint("LEFT")
    end
    local text = purseFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    text:SetPoint("LEFT", icon, "RIGHT", 4, 0)
    return text
end

local function updateCounts()
    goldText:SetText(BreakUpLargeNumbers(math.floor(GetMoney() / COPPER_PER_GOLD)))
    bagText:SetText(C_Container.CalculateTotalNumberOfFreeBagSlots())
end

function addon.ShowPurse()
    if purseFrame then
        updateCounts()
        return
    end
    purseFrame = CreateFrame("Frame", "HeartRowPurse", UIParent)
    purseFrame:SetSize(160, ICON_SIZE)
    goldText = iconAndText("coin")
    bagText = iconAndText("bag", goldText)
    purseFrame:RegisterEvent("PLAYER_MONEY")
    purseFrame:RegisterEvent("BAG_UPDATE_DELAYED")
    purseFrame:SetScript("OnEvent", updateCounts)
    addon.TextSize.Register(purseFrame)
    addon.MakeMovable(purseFrame, "purse", "Gold and bags", { "BOTTOMLEFT", "BOTTOMLEFT", 16, 16 })
    updateCounts()
end
