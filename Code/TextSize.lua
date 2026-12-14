-- Scales whole windows to the "Text size" pick, so nothing overlaps: 12 (the
-- game's normal size) is as built. Register(window); Use(saved) on load.
-- A window with secure buttons can't scale in a fight: it does when it ends.

local _, addonTable = ...

local TextSize = { BASE = 12, LOWEST = 8, HIGHEST = 20 }
addonTable.TextSize = TextSize

local windows = {}
local saved
local waitingForFightEnd

-- The size the player picked (BASE until the slider moves).
function TextSize.Picked()
    return saved and tonumber(saved.textSize) or TextSize.BASE
end

-- How many times larger than built the windows are drawn.
function TextSize.Scale()
    return TextSize.Picked() / TextSize.BASE
end

-- Scales every window; in a fight, once it ends.
function TextSize.Apply()
    if InCombatLockdown() then
        if not waitingForFightEnd then
            waitingForFightEnd = CreateFrame("Frame")
            waitingForFightEnd:SetScript("OnEvent", function(self)
                self:UnregisterEvent("PLAYER_REGEN_ENABLED")
                local ok, problem = pcall(TextSize.Apply)
                if not ok then geterrorhandler()(problem) end
            end)
        end
        waitingForFightEnd:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    for _, window in ipairs(windows) do window:SetScale(TextSize.Scale()) end
end

-- A window of the addon: drawn at the picked size from now on.
function TextSize.Register(window)
    windows[#windows + 1] = window
    if not InCombatLockdown() then window:SetScale(TextSize.Scale()) else TextSize.Apply() end
end

-- The saved table holding textSize: read from now on, every window redrawn.
function TextSize.Use(savedTable)
    saved = savedTable
    TextSize.Apply()
end

-- The "Text size" slider on the settings page, saved as savedTable.textSize.
function TextSize.AddSlider(category, variable, savedTable)
    local setting = Settings.RegisterAddOnSetting(category, variable, "textSize", savedTable,
        Settings.VarType.Number, "Text size", TextSize.BASE)
    setting:SetValueChangedCallback(TextSize.Apply)
    local options = Settings.CreateSliderOptions(TextSize.LOWEST, TextSize.HIGHEST, 1)
    options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right)
    Settings.CreateSlider(category, setting, options,
        "The size of the windows of this addon and their texts. 12 is the game text size.")
end
