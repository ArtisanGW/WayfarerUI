-- The interact prompt: next to what you can interact with (the game's soft
-- interact target, in range), a dark pill with the button to press and what it
-- does, like "(X) Talk", its right end fading away. Beside the target's body,
-- under its nameplate, the game's own icon on the nameplate hidden (alpha 0,
-- put back once it is not ours to hide); at a fixed spot under the screen
-- center when there is no nameplate to follow (most objects) or it is forbidden. Only while the controller action
-- bars are up: the button is the game's own glyph for its interact slot (the
-- left face button, fixed, not a binding); the word comes from the game's
-- cursor for that target.
local _, addon = ...

local MEDIA = "Interface\\AddOns\\HeartsAndRupees\\Code\\Media\\"
local HEIGHT, ICON_SIZE, PADDING, ICON_TO_TEXT_GAP = 32, 24, 4, 6
-- The pill art (128x32): its round left end (16 texels, 16 px) keeps its shape, the
-- middle stretches, then fades to nothing over FADE_WIDTH.
local END_WIDTH, END_SHARE = 16, 16 / 128
local FADE_WIDTH = 48
-- From the nameplate's center (over the head) to beside the body's middle.
local BODY_OFFSET_X, BODY_OFFSET_Y = 40, -80
local TEXT_SIZE = 14
local UPDATE_EVERY = 0.1
local FALLBACK_POSITION = { "CENTER", UIParent, "CENTER", 0, -150 }

-- The game's cursor names, and the word for each. SetUnitCursorTexture gives
-- the texture a name like "Cursor Crosshair_Speak_64": the part before the size.
local CURSOR_WORDS = {
    Speak = "Talk", Innkeeper = "Talk", Quest = "Talk", QuestRepeatable = "Talk", Missions = "Talk",
    QuestTurnIn = "Turn in", QuestInteract = "Use", Interact = "Use", Buy = "Trade", Repair = "Repair",
    Trainer = "Train", Taxi = "Fly", Mail = "Mail", LootAll = "Loot", Pickup = "Pick up", Mine = "Mine",
    Herb = "Gather", Skin = "Skin", PickLock = "Pick lock", Directions = "Ask", Inspect = "Inspect",
    Transmogrify = "Transmog", Driver = "Ride", Gunner = "Ride",
}
local FALLBACK_WORD = "Interact"

local prompt, buttonIcon, word, cursorProbe
-- The game's icon we hid, and its alpha before.
local hiddenGameIcon, hiddenGameIconAlpha
local sinceUpdate = 0

-- With the controller the game gives a living NPC the Pickup cursor (vendors too):
-- NPCs read Talk, lootable ones Loot; objects (and the dead) read their cursor.
local function targetWord()
    if UnitHasLootInteraction("softinteract") then return "Loot" end
    if UnitExists("softinteract") and not UnitIsDead("softinteract") then return "Talk" end
    cursorProbe:SetTexture(nil)
    if not SetUnitCursorTexture(cursorProbe, "softinteract", nil, nil, false) then return FALLBACK_WORD end
    local cursorName = tostring(cursorProbe:GetTexture()):match("_(%a+)_%d+$")
    return CURSOR_WORDS[cursorName] or FALLBACK_WORD
end

local function controllerBarsUp()
    return GamepadMainActionBarFrame ~= nil and GamepadMainActionBarFrame:IsVisible()
end

local function targetInReach()
    local exists = UnitExists("softinteract") or (UnitIsGameObject and UnitIsGameObject("softinteract"))
    return exists and UnitIsInInteractRange("softinteract")
end

local function showGameIcon()
    if hiddenGameIcon then hiddenGameIcon:SetAlpha(hiddenGameIconAlpha) end
    hiddenGameIcon = nil
end

local function hideGameIcon(icon)
    if icon == hiddenGameIcon then return end
    showGameIcon()
    if not icon then return end
    hiddenGameIcon, hiddenGameIconAlpha = icon, icon:GetAlpha()
    icon:SetAlpha(0)
end

-- Beside the target's body (its nameplate's game icon hidden), or the fixed spot.
local function placePrompt()
    local namePlate = C_NamePlate.GetNamePlateForUnit("softinteract")
    prompt:ClearAllPoints()
    if namePlate and not namePlate:IsForbidden() then
        local unitFrame = namePlate.UnitFrame
        hideGameIcon(unitFrame and unitFrame.SoftTargetFrame)
        prompt:SetPoint("LEFT", namePlate, "CENTER", BODY_OFFSET_X, BODY_OFFSET_Y)
    else
        showGameIcon()
        prompt:SetPoint(unpack(FALLBACK_POSITION))
    end
end

local function layOut()
    local textWidth = math.ceil(word:GetStringWidth())
    prompt:SetSize(PADDING + ICON_SIZE + ICON_TO_TEXT_GAP + textWidth + FADE_WIDTH, HEIGHT)
end

local function refresh()
    if not addon.Settings().interactPrompt or not controllerBarsUp() or not targetInReach() then
        showGameIcon()
        prompt:Hide()
        return
    end
    word:SetText(targetWord())
    layOut()
    placePrompt()
    prompt:Show()
end

local function createPillParts()
    local parts = {}
    for index = 1, 3 do
        local texture = prompt:CreateTexture(nil, "BACKGROUND")
        texture:SetTexture(MEDIA .. "prompt-pill.png")
        parts[index] = texture
    end
    parts[1]:SetPoint("TOPLEFT")
    parts[1]:SetPoint("BOTTOMLEFT")
    parts[1]:SetWidth(END_WIDTH)
    parts[1]:SetTexCoord(0, END_SHARE, 0, 1)
    parts[3]:SetPoint("TOPRIGHT")
    parts[3]:SetPoint("BOTTOMRIGHT")
    parts[3]:SetWidth(FADE_WIDTH)
    parts[3]:SetTexCoord(END_SHARE, 1 - END_SHARE, 0, 1)
    parts[3]:SetGradient("HORIZONTAL", CreateColor(1, 1, 1, 1), CreateColor(1, 1, 1, 0))
    parts[2]:SetPoint("TOPLEFT", parts[1], "TOPRIGHT")
    parts[2]:SetPoint("BOTTOMRIGHT", parts[3], "BOTTOMLEFT")
    parts[2]:SetTexCoord(END_SHARE, 1 - END_SHARE, 0, 1)
end

function addon.CreateInteractPrompt()
    if prompt then return end
    prompt = CreateFrame("Frame", "HeartsAndRupeesInteractPrompt", UIParent)
    prompt:SetFrameStrata("HIGH")
    prompt:Hide()
    createPillParts()
    buttonIcon = CreateFrame("Frame", nil, prompt, "InputIconTextureFrameTemplate")
    buttonIcon:SetSize(ICON_SIZE, ICON_SIZE)
    buttonIcon:SetPoint("LEFT", PADDING, 0)
    word = prompt:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    word:SetFont(word:GetFont(), TEXT_SIZE, "")
    word:SetPoint("LEFT", buttonIcon, "RIGHT", ICON_TO_TEXT_GAP, 0)
    cursorProbe = prompt:CreateTexture(nil, "BACKGROUND")
    cursorProbe:Hide()
    buttonIcon:SetInputKey(GAMEPAD_FACE_LEFT)
    addon.TextSize.Register(prompt)

    -- Its own frame for events and the range check (the prompt itself hides).
    local watcher = CreateFrame("Frame", nil, UIParent)
    watcher:RegisterEvent("PLAYER_SOFT_INTERACT_CHANGED")
    watcher:RegisterEvent("NAME_PLATE_UNIT_ADDED")
    watcher:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
    watcher:SetScript("OnEvent", refresh)
    -- Walking in or out of reach fires no event.
    watcher:SetScript("OnUpdate", function(_, elapsed)
        sinceUpdate = sinceUpdate + elapsed
        if sinceUpdate < UPDATE_EVERY then return end
        sinceUpdate = 0
        refresh()
    end)
end

-- The setting changed: show or hide it now.
function addon.RefreshInteractPrompt()
    if prompt then refresh() end
end
