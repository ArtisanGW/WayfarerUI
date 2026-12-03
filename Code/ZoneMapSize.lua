-- The zone map size (the Zone map size slider, and a drag handle on the map's
-- bottom right corner): scales the game zone map (Shift+M, Blizzard_BattlefieldMap)
-- as a whole with SetScale, cosmetic and reversible. The frame's own placement
-- and the walk map layer scale with it. Both the slider and the handle write
-- settings.zoneMapSize, a scale in the Zone map size slider's range.
local _, addon = ...

local GRABBER = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-"
local HANDLE_SIZE = 16
addon.ZONE_MAP_SIZE_MIN = 0.5
addon.ZONE_MAP_SIZE_MAX = 2

local function ClampedSize(scale)
    return Clamp(scale, addon.ZONE_MAP_SIZE_MIN, addon.ZONE_MAP_SIZE_MAX)
end

-- Not protected, so safe in a fight; still skipped if the frame is forbidden.
function addon.ApplyZoneMapSize()
    if not BattlefieldMapFrame or BattlefieldMapFrame:IsForbidden() then return end
    BattlefieldMapFrame:SetScale(ClampedSize(addon.Settings().zoneMapSize))
end

-- The handle keeps the map's left edge still and grows or shrinks the map so its
-- right edge follows the cursor: the new width over the start width is the new
-- scale over the start scale. GetCursorPosition and GetLeft * GetEffectiveScale
-- are both in screen pixels, so they compare directly.
local function BuildHandle()
    local handle = CreateFrame("Button", nil, BattlefieldMapFrame)
    handle:SetSize(HANDLE_SIZE, HANDLE_SIZE)
    handle:SetPoint("BOTTOMRIGHT")
    handle:SetFrameLevel(BattlefieldMapFrame:GetFrameLevel() + 10)
    handle:SetNormalTexture(GRABBER .. "Up")
    handle:SetPushedTexture(GRABBER .. "Down")
    handle:SetHighlightTexture(GRABBER .. "Highlight")

    local startValue, startLeftPixels, startWidthPixels
    handle:SetScript("OnUpdate", function()
        if not startWidthPixels then return end
        local cursorX = GetCursorPosition()
        addon.Settings().zoneMapSize = ClampedSize(startValue * (cursorX - startLeftPixels) / startWidthPixels)
        addon.ApplyZoneMapSize()
    end)
    handle:SetScript("OnMouseDown", function()
        local effectiveScale = BattlefieldMapFrame:GetEffectiveScale()
        startValue = addon.Settings().zoneMapSize
        startLeftPixels = BattlefieldMapFrame:GetLeft() * effectiveScale
        startWidthPixels = BattlefieldMapFrame:GetWidth() * effectiveScale
    end)
    handle:SetScript("OnMouseUp", function() startWidthPixels = nil end)
end

-- The zone map loads when first opened (or at login when kept open from before).
EventUtil.ContinueOnAddOnLoaded("Blizzard_BattlefieldMap", function()
    BuildHandle()
    addon.ApplyZoneMapSize()
end)
