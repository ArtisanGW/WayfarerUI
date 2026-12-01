-- Text size: the addon windows drawn at the size the player picks in its settings ("Text size"
-- slider). The whole window scales (texts, rows, icons together), so nothing in it overlaps: at 12,
-- the game normal text size, a window is as built; at 16 it is 16/12 as large. The lowest pick (8)
-- draws texts of 12 at 8: the smallest the player can ask for.
--
-- Needs: the addon table (TextSize puts itself at addonTable.TextSize) and a saved table with a
-- textSize field, given to TextSize.Use once the saved variables are loaded.
--
-- Use:
--   addonTable.TextSize.Register(window)                          -- once the window is built
--   addonTable.TextSize.Use(SavedTable)                           -- on ADDON_LOADED
--   addonTable.TextSize.AddSlider(category, "MyAddon_textSize", SavedTable)  -- settings page
--
-- In a fight a window with secure buttons can't change scale: it changes when the fight ends.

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

-- The saved table holding textSize: read from now on, and every window drawn with it.
function TextSize.Use(savedTable)
    saved = savedTable
    TextSize.Apply()
end

-- The "Text size" slider on the settings page category, saved as savedTable.textSize.
function TextSize.AddSlider(category, variable, savedTable)
    local setting = Settings.RegisterAddOnSetting(category, variable, "textSize", savedTable,
        Settings.VarType.Number, "Text size", TextSize.BASE)
    setting:SetValueChangedCallback(TextSize.Apply)
    local options = Settings.CreateSliderOptions(TextSize.LOWEST, TextSize.HIGHEST, 1)
    options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right)
    Settings.CreateSlider(category, setting, options,
        "The size of the windows of this addon and their texts. 12 is the game text size.")
end
