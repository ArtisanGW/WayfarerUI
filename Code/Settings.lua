-- The settings page (Options > AddOns > Heart Row): a checkbox and sliders,
-- so the controller can move through the page. /hrow and the addon
-- compartment open it.
local _, addon = ...

local function addSlider(category, key, label, tooltip, minimum, maximum, step, formatter)
    local variableName = "HeartRow_" .. key
    local setting = Settings.RegisterAddOnSetting(category, variableName, key, addon.Settings(),
        Settings.VarType.Number, label, addon.DEFAULTS[key])
    local options = Settings.CreateSliderOptions(minimum, maximum, step)
    options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, formatter)
    Settings.CreateSlider(category, setting, options, tooltip)
    Settings.SetOnValueChangedCallback(variableName, function() addon.LayoutHearts() end)
end

function addon.RegisterSettings()
    if not (Settings and Settings.RegisterVerticalLayoutCategory and Settings.RegisterAddOnSetting) then return end
    local category = Settings.RegisterVerticalLayoutCategory("Heart Row")
    addon.category = category

    local setting = Settings.RegisterAddOnSetting(category, "HeartRow_gamePlayerFrame", "gamePlayerFrame",
        addon.Settings(), Settings.VarType.Boolean, "Game player frame", addon.DEFAULTS.gamePlayerFrame)
    Settings.CreateCheckbox(category, setting,
        "Shows the game's player frame instead of the hearts. In a fight, it changes when the fight ends.")
    Settings.SetOnValueChangedCallback("HeartRow_gamePlayerFrame", function() addon.Refresh() end)

    addSlider(category, "hearts", "Hearts", "How many hearts your full health makes.", 3, 20, 1)
    addSlider(category, "scale", "Scale", "The size of the hearts.", 0.5, 2, 0.1,
        function(value) return string.format("%d%%", value * 100 + 0.5) end)
    addon.TextSize.AddSlider(category, "HeartRow_textSize", addon.Settings())

    Settings.RegisterAddOnCategory(category)
end

local function openSettings()
    if addon.category then Settings.OpenToCategory(addon.category:GetID()) end
end

function HeartRow_OnAddonCompartmentClick()
    openSettings()
end

SLASH_HEARTROW1 = "/hrow"
SLASH_HEARTROW2 = "/heartrow"
SlashCmdList.HEARTROW = openSettings
