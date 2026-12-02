-- The counter (bottom left until moved in Edit Mode): your money (from 1 gold, gold and silver;
-- under 1 gold, whole silver; under 10 silver, copper), and free bag slots. Its size follows the
-- text size setting.
local _, addon = ...

local MEDIA = "Interface\\AddOns\\HeartRow\\Code\\Media\\"
local ICON_SIZE = 24
local COPPER_SHOWN_UNDER = 10 * COPPER_PER_SILVER

local purseFrame, moneySlots, bagIcon, bagText

local function iconAndText(file, anchor, gap)
    local icon = purseFrame:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(MEDIA .. file .. ".png")
    icon:SetSize(ICON_SIZE, ICON_SIZE)
    if anchor then
        icon:SetPoint("LEFT", anchor, "RIGHT", gap, 0)
    else
        icon:SetPoint("LEFT")
    end
    local text = purseFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    text:SetPoint("LEFT", icon, "RIGHT", 4, 0)
    return icon, text
end

-- The coins to show, largest first: { file, count }.
local function moneyCoins(money)
    if money >= COPPER_PER_GOLD then
        return {
            { file = "coin-gold", count = math.floor(money / COPPER_PER_GOLD) },
            { file = "coin-silver", count = math.floor(money % COPPER_PER_GOLD / COPPER_PER_SILVER) },
        }
    elseif money >= COPPER_SHOWN_UNDER then
        return { { file = "coin-silver", count = math.floor(money / COPPER_PER_SILVER) } }
    end
    return { { file = "coin-copper", count = money } }
end

local function updateCounts()
    local coins = moneyCoins(GetMoney())
    for index, slot in ipairs(moneySlots) do
        local coin = coins[index]
        slot.icon:SetShown(coin ~= nil)
        slot.text:SetShown(coin ~= nil)
        if coin then
            slot.icon:SetTexture(MEDIA .. coin.file .. ".png")
            slot.text:SetText(BreakUpLargeNumbers(coin.count))
        end
    end
    bagIcon:ClearAllPoints()
    bagIcon:SetPoint("LEFT", moneySlots[#coins].text, "RIGHT", 12, 0)
    bagText:SetText(C_Container.CalculateTotalNumberOfFreeBagSlots())
end

function addon.ShowPurse()
    if purseFrame then
        updateCounts()
        return
    end
    purseFrame = CreateFrame("Frame", "HeartRowPurse", UIParent)
    purseFrame:SetSize(160, ICON_SIZE)
    local firstIcon, firstText = iconAndText("coin-gold")
    local secondIcon, secondText = iconAndText("coin-silver", firstText, 6)
    moneySlots = { { icon = firstIcon, text = firstText }, { icon = secondIcon, text = secondText } }
    bagIcon, bagText = iconAndText("bag", secondText, 12)
    purseFrame:RegisterEvent("PLAYER_MONEY")
    purseFrame:RegisterEvent("BAG_UPDATE_DELAYED")
    purseFrame:SetScript("OnEvent", updateCounts)
    addon.TextSize.Register(purseFrame)
    addon.MakeMovable(purseFrame, "purse", "Gold and bags", { "BOTTOMLEFT", "BOTTOMLEFT", 16, 16 })
    updateCounts()
end
