-- The counter (bottom left until moved in Edit Mode): your money in its two largest coins (gold
-- and silver; under 1 gold, silver and copper; under 1 silver, copper), and free bag slots. Each
-- number reads before its coin and after the bag icon; two settings swap those sides. Numbers are
-- 14 with an outline, to read over any ground. Its size follows the text size setting. The bag
-- cord is its own white texture over the bag, tinted to the Cord color setting. The bag has a
-- rounded top, or a ruffled one (Ruffled bag setting).
local _, addon = ...

local MEDIA = "Interface\\AddOns\\HeartsAndRupees\\Code\\Media\\"
local ICON_SIZE = 24
local ICON_TO_TEXT_GAP, COIN_GAP, BAG_GAP = 4, 6, 12
local NUMBER_SIZE = 14

local purseFrame, moneySlots, bagSlot

local function iconAndText(file)
    local icon = purseFrame:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(MEDIA .. file .. ".png")
    icon:SetSize(ICON_SIZE, ICON_SIZE)
    local text = purseFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    text:SetFont(text:GetFont(), NUMBER_SIZE, "OUTLINE")
    return { icon = icon, text = text }
end

-- The coins to show, largest first: { file, count }.
local function moneyCoins(money)
    if money >= COPPER_PER_GOLD then
        return {
            { file = "coin-gold", count = math.floor(money / COPPER_PER_GOLD) },
            { file = "coin-silver", count = math.floor(money % COPPER_PER_GOLD / COPPER_PER_SILVER) },
        }
    elseif money >= COPPER_PER_SILVER then
        return {
            { file = "coin-silver", count = math.floor(money / COPPER_PER_SILVER) },
            { file = "coin-copper", count = money % COPPER_PER_SILVER },
        }
    end
    return { { file = "coin-copper", count = money } }
end

-- Lays the shown slots left to right: { slot, gap (before it), iconFirst }.
local function placeInRow(row)
    local previous
    for _, entry in ipairs(row) do
        local first, second = entry.slot.text, entry.slot.icon
        if entry.iconFirst then first, second = second, first end
        first:ClearAllPoints()
        if previous then
            first:SetPoint("LEFT", previous, "RIGHT", entry.gap, 0)
        else
            first:SetPoint("LEFT")
        end
        second:ClearAllPoints()
        second:SetPoint("LEFT", first, "RIGHT", ICON_TO_TEXT_GAP, 0)
        previous = second
    end
end

local function updateCounts()
    local settings = addon.Settings()
    local coins = moneyCoins(GetMoney())
    local row = {}
    for index, slot in ipairs(moneySlots) do
        local coin = coins[index]
        slot.icon:SetShown(coin ~= nil)
        slot.text:SetShown(coin ~= nil)
        if coin then
            local shade = coin.file == "coin-gold" and addon.GoldShadeSuffix() or ""
            slot.icon:SetTexture(MEDIA .. coin.file .. shade .. ".png")
            slot.text:SetText(BreakUpLargeNumbers(coin.count))
            table.insert(row, { slot = slot, gap = COIN_GAP, iconFirst = settings.coinIconsFirst })
        end
    end
    local cord = addon.CORD_COLORS[settings.cordColor] or addon.CORD_COLORS[1]
    bagSlot.cord:SetVertexColor(unpack(cord.color))
    bagSlot.icon:SetTexture(MEDIA .. (settings.ruffledBag and "bag-ruffle" or "bag") .. ".png")
    bagSlot.text:SetText(C_Container.CalculateTotalNumberOfFreeBagSlots())
    table.insert(row, { slot = bagSlot, gap = BAG_GAP, iconFirst = not settings.bagIconLast })
    placeInRow(row)
end

function addon.ShowPurse()
    if purseFrame then
        updateCounts()
        return
    end
    purseFrame = CreateFrame("Frame", "HeartsAndRupeesPurse", UIParent)
    -- below MEDIUM windows: a window opened over the purse covers it
    purseFrame:SetFrameStrata("LOW")
    purseFrame:SetSize(160, ICON_SIZE)
    moneySlots = { iconAndText("coin-gold"), iconAndText("coin-silver") }
    bagSlot = iconAndText("bag")
    bagSlot.cord = purseFrame:CreateTexture(nil, "OVERLAY")
    bagSlot.cord:SetTexture(MEDIA .. "bag-cord.png")
    bagSlot.cord:SetAllPoints(bagSlot.icon)
    purseFrame:RegisterEvent("PLAYER_MONEY")
    purseFrame:RegisterEvent("BAG_UPDATE_DELAYED")
    purseFrame:SetScript("OnEvent", updateCounts)
    addon.TextSize.Register(purseFrame)
    addon.MakeMovable(purseFrame, "purse", "Gold and bags", { "BOTTOMLEFT", "BOTTOMLEFT", 16, 16 })
    updateCounts()
end
