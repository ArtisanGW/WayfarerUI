-- Hearts & Rupees: a row of hearts for health with rupees for power under it, in place
-- of the game's player frame, and a gold and free bag slots counter.
-- Files, in load order:
--   Code/HeartsAndRupees.lua   saved settings, events, hiding the game's player frame
--   Code/TextSize.lua   the text size slider (DevTools/luaSnippets/TextSize.lua)
--   Code/Placement.lua  moving the hearts and the purse in Edit Mode
--   Code/Hearts.lua     the hearts
--   Code/Rupees.lua     the rupees (or the rupee bar) for power
--   Code/Purse.lua      the gold and free bag slots counter
--   Code/InteractPrompt.lua  the button and word next to what you can interact with
--   Code/WalkMap/Zone<uiMapID>.lua  each walk map zone: where its picture lies in the world
--   Code/WalkMap.lua    the walk map on the minimap and the zone map (Shift+M)
--   Code/ZoneMapSize.lua  resizing the zone map (the slider and a drag handle)
--   Code/Settings.lua   the settings page (Options > AddOns), /hrup
local addonName, addon = ...

local DEFAULTS = {
    gamePlayerFrame = false, hearts = 10, rupeeBar = false, rupees = 5, uprightRupees = false,
    scale = 1, textSize = 12, coinIconsFirst = false, bagIconLast = false, goldShade = 1,
    interactPrompt = false, cordColor = 1, ruffledBag = false, walkMap = false, walkMapOnMinimap = true,
    zoneMapZoomOut = 3, zoneMapSize = 1,
}
addon.DEFAULTS = DEFAULTS
addon.MOST_RUPEES = 5
-- The gold of the energy rupees and the gold coin (the Gold shade slider): file name endings.
addon.GOLD_SHADES = {
    { name = "Warm gold", suffix = "" },
    { name = "Amber", suffix = "-amber" },
    { name = "Pale gold", suffix = "-pale" },
}

-- The bag cord colors (the Cord color slider), from Guild Wars' bars: they tint the white bag-cord.png.
addon.CORD_COLORS = {
    { name = "Purple", color = { 0.56, 0.36, 0.72 } }, -- 8e5bb8
    { name = "Red", color = { 0.82, 0.10, 0.10 } }, -- d11919
    { name = "Blue", color = { 0.23, 0.47, 0.71 } }, -- 3a78b4
    { name = "Gold", color = { 0.77, 0.55, 0.09 } }, -- c48d18
    { name = "Green", color = { 0.37, 0.54, 0.31 } }, -- 5e8a4f
}

function addon.GoldShadeSuffix()
    local shade = addon.GOLD_SHADES[addon.Settings().goldShade] or addon.GOLD_SHADES[1]
    return shade.suffix
end

function addon.Settings()
    HeartsAndRupeesDB = HeartsAndRupeesDB or {}
    local settings = HeartsAndRupeesDB
    for key, value in pairs(DEFAULTS) do
        if settings[key] == nil then settings[key] = value end
    end
    -- Earlier builds went up to 10 rupees.
    settings.rupees = math.min(settings.rupees, addon.MOST_RUPEES)
    return settings
end

-- The game's player frame is hidden by parenting it under a hidden frame, not
-- by Hide(): the game keeps managing it as usual. Its parent is kept to put it
-- back. It is a secure frame: in a fight the change waits for the fight's end.
local hiddenParent = CreateFrame("Frame")
hiddenParent:Hide()
local originalParent
local waitingForFightEnd = CreateFrame("Frame")

local function placePlayerFrame()
    if PlayerFrame:IsForbidden() then return end
    if InCombatLockdown() then
        waitingForFightEnd:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    if not addon.Settings().gamePlayerFrame then
        if originalParent == nil then originalParent = PlayerFrame:GetParent() end
        PlayerFrame:SetParent(hiddenParent)
    elseif originalParent ~= nil then
        PlayerFrame:SetParent(originalParent)
        originalParent = nil
    end
end

waitingForFightEnd:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_REGEN_ENABLED")
    local ok, problem = pcall(placePlayerFrame)
    if not ok then geterrorhandler()(problem) end
end)

function addon.Refresh()
    local settings = addon.Settings()
    placePlayerFrame()
    addon.ShowHearts(not settings.gamePlayerFrame)
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:SetScript("OnEvent", function(_, event, loadedName)
    if event == "ADDON_LOADED" then
        if loadedName ~= addonName then return end
        addon.TextSize.Use(addon.Settings())
        addon.RegisterSettings()
        return
    end
    addon.Refresh()
    addon.ShowPurse()
    addon.CreateInteractPrompt()
    addon.RefreshWalkMap()
end)
