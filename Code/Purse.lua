-- The counter (bottom left until moved in Edit Mode): your money in whole gold (under 10 gold, in
-- whole silver; under 10 silver, in copper), and free bag slots. Its size follows the text size
-- setting.
local _, addon = ...

local MEDIA = "Interface\\AddOns\\HeartRow\\Code\\Media\\"
local ICON_SIZE = 24
-- Largest first: the purse shows the first coin you have at least 10 of (copper otherwise).
local COINS = {
    { file = "coin-gold", copper = COPPER_PER_GOLD },
    { file = "coin-silver", copper = COPPER_PER_SILVER },
    { file = "coin-copper", copper = 1 },
}
local SHOWN_FROM = 10

local purseFrame, coinIcon, moneyText, bagText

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
    return icon, text
end

local function largestCoin(money)
    for _, coin in ipairs(COINS) do
        if money >= SHOWN_FROM * coin.copper then return coin end
    end
    return COINS[#COINS]
end

local function updateCounts()
    local money = GetMoney()
    local coin = largestCoin(money)
    coinIcon:SetTexture(MEDIA .. coin.file .. ".png")
    moneyText:SetText(BreakUpLargeNumbers(math.floor(money / coin.copper)))
    bagText:SetText(C_Container.CalculateTotalNumberOfFreeBagSlots())
end

function addon.ShowPurse()
    if purseFrame then
        updateCounts()
        return
    end
    purseFrame = CreateFrame("Frame", "HeartRowPurse", UIParent)
    purseFrame:SetSize(160, ICON_SIZE)
    coinIcon, moneyText = iconAndText("coin-gold")
    local _
    _, bagText = iconAndText("bag", moneyText)
    purseFrame:RegisterEvent("PLAYER_MONEY")
    purseFrame:RegisterEvent("BAG_UPDATE_DELAYED")
    purseFrame:SetScript("OnEvent", updateCounts)
    addon.TextSize.Register(purseFrame)
    addon.MakeMovable(purseFrame, "purse", "Gold and bags", { "BOTTOMLEFT", "BOTTOMLEFT", 16, 16 })
    updateCounts()
end
