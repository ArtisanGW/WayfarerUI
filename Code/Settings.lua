-- The settings page (Options > AddOns > Interface > Hearts & Rupees): a checkbox and sliders,
-- so the controller can move through the page. /hrup and the addon
-- compartment open it.
local _, addon = ...

local function addSlider(category, key, label, tooltip, minimum, maximum, step, formatter, onChange)
    local variableName = "HeartsAndRupees_" .. key
    local setting = Settings.RegisterAddOnSetting(category, variableName, key, addon.Settings(),
        Settings.VarType.Number, label, addon.DEFAULTS[key])
    local options = Settings.CreateSliderOptions(minimum, maximum, step)
    options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, formatter)
    Settings.CreateSlider(category, setting, options, tooltip)
    Settings.SetOnValueChangedCallback(variableName, onChange or function() addon.LayoutHearts() end)
end

local function addCheckbox(category, key, label, tooltip, onChange)
    local variableName = "HeartsAndRupees_" .. key
    local setting = Settings.RegisterAddOnSetting(category, variableName, key, addon.Settings(),
        Settings.VarType.Boolean, label, addon.DEFAULTS[key])
    Settings.CreateCheckbox(category, setting, tooltip)
    Settings.SetOnValueChangedCallback(variableName, onChange or function() addon.LayoutHearts() end)
end

function addon.RegisterSettings()
    if not (Settings and Settings.RegisterVerticalLayoutCategory and Settings.RegisterAddOnSetting) then return end
    local category = addon.SettingsGroup.Register("Interface", "Hearts & Rupees")
    addon.category = category

    local setting = Settings.RegisterAddOnSetting(category, "HeartsAndRupees_gamePlayerFrame", "gamePlayerFrame",
        addon.Settings(), Settings.VarType.Boolean, "Game player frame", addon.DEFAULTS.gamePlayerFrame)
    Settings.CreateCheckbox(category, setting,
        "Shows the game's player frame instead of the hearts. In a fight, it changes when the fight ends.")
    Settings.SetOnValueChangedCallback("HeartsAndRupees_gamePlayerFrame", function() addon.Refresh() end)

    addSlider(category, "hearts", "Hearts", "How many hearts your full health makes.", 3, 20, 1)

    addCheckbox(category, "rupeeBar", "Rupee bar", "One long rupee for your power instead of a row of rupees.")
    addSlider(category, "rupees", "Rupees", "How many rupees your full power makes (row of rupees).", 2,
        addon.MOST_RUPEES, 1)
    addCheckbox(category, "uprightRupees", "Upright rupees", "Stands the rupees up. Off: they lie on their side.")
    addSlider(category, "goldShade", "Gold shade", "The gold of the energy rupees and the gold coin.", 1,
        #addon.GOLD_SHADES, 1, function(value) return addon.GOLD_SHADES[value].name end,
        function()
            addon.UpdatePowerColor()
            addon.ShowPurse()
        end)

    addSlider(category, "scale", "Scale", "The size of the hearts.", 0.5, 2, 0.1,
        function(value) return string.format("%d%%", value * 100 + 0.5) end)
    addon.TextSize.AddSlider(category, "HeartsAndRupees_textSize", addon.Settings())

    addCheckbox(category, "interactPrompt", "Interact prompt",
        "Next to what you can interact with: the button to press and what it does, like A Talk.",
        addon.RefreshInteractPrompt)
    addCheckbox(category, "coinIconsFirst", "Coin icons first", "Puts each coin before its number. Off: after it.",
        addon.ShowPurse)
    addCheckbox(category, "bagIconLast", "Bag icon last", "Puts the bag after the free slots number. Off: before it.",
        addon.ShowPurse)
    addSlider(category, "cordColor", "Cord color", "The color of the bag cord.", 1, #addon.CORD_COLORS, 1,
        function(value) return addon.CORD_COLORS[value].name end, addon.ShowPurse)
    addCheckbox(category, "ruffledBag", "Ruffled bag", "Gives the bag a ruffled top. Off: a rounded top.",
        addon.ShowPurse)

    addCheckbox(category, "walkMap", "Walk map",
        "Over the minimap and the zone map (Shift+M): the ground you can walk on, The Barrens for now.",
        addon.RefreshWalkMap)
    addCheckbox(category, "walkMapOnMinimap", "On the minimap",
        "Draws the walk map over the minimap. Off: the game minimap shows (Walk map on).",
        addon.RefreshWalkMap)
    addSlider(category, "zoneMapZoomOut", "Zone map zoom out",
        "How many times farther out than the minimap the zone map opens, centered on you (Walk map on).",
        addon.ZONE_MAP_ZOOM_OUT_MIN, addon.ZONE_MAP_ZOOM_OUT_MAX, 1,
        function(value) return value .. "x" end, addon.RefreshWalkMap)
    addSlider(category, "zoneMapSize", "Zone map size",
        "How big the zone map (Shift+M) is. You can also drag the handle in its bottom right corner.",
        addon.ZONE_MAP_SIZE_MIN, addon.ZONE_MAP_SIZE_MAX, 0.1,
        function(value) return string.format("%d%%", value * 100 + 0.5) end, addon.ApplyZoneMapSize)

end

local function openSettings()
    if addon.category then Settings.OpenToCategory(addon.category:GetID()) end
end

function HeartsAndRupees_OnAddonCompartmentClick()
    openSettings()
end

SLASH_HEARTSANDRUPEES1 = "/hrup"
SLASH_HEARTSANDRUPEES2 = "/heartsandrupees"
SlashCmdList.HEARTSANDRUPEES = openSettings
