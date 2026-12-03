-- Stand-ins for the game, enough to run the addon outside it: frames that
-- remember what was done to them, the player frame, the player's health,
-- power, money and bags, and values that are secret like the game's.
-- Returns the harness the tests drive. Run from the repo root.
local harness = { frames = {} }

-- A secret number: any compare or math on it is an error, as in the game.
local secretMeta = {}
local function refuse() error("attempt to use a secret number value", 2) end
for _, name in ipairs({ "__lt", "__le", "__eq", "__add", "__sub", "__mul", "__div", "__unm", "__concat" }) do
    secretMeta[name] = refuse
end
function harness.secret(value) return setmetatable({ value = value }, secretMeta) end
issecretvalue = function(value) return getmetatable(value) == secretMeta end

local function newRegion()
    local region = { alpha = 1, shown = true, points = {} }
    function region:SetShown(shown) self.shown = shown end
    function region:SetTexture(file) self.texture = file end
    function region:GetTexture() return rawget(self, "texture") end
    function region:GetStringWidth() return #(rawget(self, "text") or "") * 7 end
    function region:SetInputKey(key) self.inputKey = key end
    function region:SetText(text) self.text = text end
    function region:GetFont() return self.fontPath or "Fonts\\FRIZQT__.TTF", self.fontSize or 12, self.fontFlags or "" end
    function region:SetFont(path, size, flags) self.fontPath, self.fontSize, self.fontFlags = path, size, flags end
    function region:SetPoint(...) self.points[#self.points + 1] = { ... } end
    function region:ClearAllPoints() self.points = {} end
    function region:GetPoint(index)
        local point = self.points[index]
        return point[1], point[2], point[3], point[4], point[5]
    end
    function region:SetWidth(width) self.width = width end
    function region:SetHeight(height) self.height = height end
    function region:SetSize(width, height) self.width, self.height = width, height end
    function region:SetTexCoord(...) self.texCoord = { ... } end
    function region:SetScale(scale) self.scale = scale end
    function region:SetStatusBarColor(r, g, b, a) self.color = { r, g, b, a } end
    function region:SetVertexColor(r, g, b) self.vertexColor = { r, g, b } end
    function region:SetDesaturated(desaturated) self.desaturated = desaturated end
    function region:SetAlpha(alpha) self.alpha = alpha end
    function region:GetAlpha() return self.alpha end
    function region:SetGradient(orientation, startColor, endColor) self.gradient = { orientation, startColor, endColor } end
    return setmetatable(region, { __index = function() return function() end end })
end

local function newFrame(frameType, parent)
    local frame = newRegion()
    frame.frameType, frame.parent, frame.events, frame.textures, frame.fontStrings = frameType, parent, {}, {}, {}
    frame.statusBarTexture = newRegion()
    function frame:RegisterEvent(event) self.events[event] = true end
    function frame:RegisterUnitEvent(event) self.events[event] = true end
    function frame:UnregisterEvent(event) self.events[event] = nil end
    function frame:UnregisterAllEvents() self.events = {} end
    frame.scripts, frame.keyboard = {}, false
    function frame:SetScript(scriptName, handler)
        self.scripts[scriptName] = handler
        if scriptName == "OnEvent" then self.onEvent = handler end
    end
    function frame:Show() self.shown = true end
    function frame:Hide() self.shown = false end
    function frame:GetParent() return self.parent end
    function frame:SetParent(newParent) self.parent = newParent end
    function frame:IsForbidden() return false end
    function frame:SetFrameStrata(strata) self.strata = strata end
    function frame:GetFrameLevel() return 2 end
    function frame:IsShown() return self.shown end
    function frame:IsVisible() return self.shown end
    -- rect: { left, bottom, width, height }, set by a test; nil: not on screen yet.
    function frame:GetRect()
        local rect = rawget(self, "rect")
        if rect then return rect[1], rect[2], rect[3], rect[4] end
    end
    function frame:GetEffectiveScale() return rawget(self, "effectiveScale") or 1 end
    function frame:GetSize() return self.width, self.height end
    function frame:EnableKeyboard(enabled) self.keyboard = enabled end
    function frame:SetPropagateKeyboardInput(propagate) self.propagate = propagate end
    function frame:SetClipsChildren(clips) self.clipsChildren = clips end
    function frame:GetStatusBarTexture() return self.statusBarTexture end
    function frame:CreateTexture()
        local texture = newRegion()
        self.textures[#self.textures + 1] = texture
        return texture
    end
    function frame:CreateMaskTexture() return newRegion() end
    function frame:GetWidth() return rawget(self, "width") or 0 end
    function frame:GetLeft() return rawget(self, "left") or 0 end
    function frame:CreateFontString()
        local fontString = newRegion()
        self.fontStrings[#self.fontStrings + 1] = fontString
        return fontString
    end
    function frame:SetMinMaxValues(minimum, maximum) self.minimum, self.maximum = minimum, maximum end
    function frame:SetValue(value) self.value = value end
    function frame:GetValue() return self.value end
    harness.frames[#harness.frames + 1] = frame
    return frame
end
CreateFrame = function(frameType, name, parent)
    local frame = newFrame(frameType, parent)
    if name then _G[name] = frame end
    return frame
end

function harness.fire(event, ...)
    for _, frame in ipairs(harness.frames) do
        if frame.onEvent and frame.events[event] then frame.onEvent(frame, event, ...) end
    end
end

UIParent = newFrame("Frame")
UIParent.width, UIParent.height = 1920, 1200
harness.shift = false
IsShiftKeyDown = function() return harness.shift end
hooksecurefunc = function(object, name, hook)
    local original = object[name]
    object[name] = function(...)
        local results = { original(...) }
        hook(...)
        return unpack(results)
    end
end
PlayerFrame = newFrame("Button", UIParent)

harness.now = 0
GetTime = function() return harness.now end

local inCombat = false
InCombatLockdown = function() return inCombat end
function harness.setCombat(value)
    inCombat = value
    if not value then harness.fire("PLAYER_REGEN_ENABLED") end
end
geterrorhandler = function() return error end

Enum = { PowerType = { Mana = 0, Rage = 1, Energy = 3 } }
PowerBarColor = { MANA = { r = 0, g = 0, b = 1 }, RAGE = { r = 1, g = 0, b = 0 }, ENERGY = { r = 1, g = 1, b = 0 } }
local powerType, powerToken = Enum.PowerType.Mana, "MANA"
UnitPowerType = function() return powerType, powerToken end
function harness.setPowerType(value, token)
    powerType, powerToken = value, token
    harness.fire("UNIT_DISPLAYPOWER", "player")
end

harness.health, harness.maxHealth = harness.secret(800), harness.secret(1000)
UnitHealth = function() return harness.health end
UnitHealthMax = function() return harness.maxHealth end
harness.power, harness.maxPower = harness.secret(300), harness.secret(500)
harness.mana, harness.maxMana = harness.secret(200), harness.secret(400)
UnitPower = function(_, powerTypeAsked)
    if powerTypeAsked == Enum.PowerType.Mana then return harness.mana end
    return harness.power
end
UnitPowerMax = function(_, powerTypeAsked)
    if powerTypeAsked == Enum.PowerType.Mana then return harness.maxMana end
    return harness.maxPower
end
harness.class = "PRIEST"
UnitClass = function() return harness.class, harness.class end

harness.money, harness.freeSlots = 0, 0
GetMoney = function() return harness.money end
C_Container = { CalculateTotalNumberOfFreeBagSlots = function() return harness.freeSlots end }
COPPER_PER_SILVER, COPPER_PER_GOLD = 100, 10000
BreakUpLargeNumbers = function(number)
    local text = tostring(number)
    repeat
        local count
        text, count = text:gsub("^(%d+)(%d%d%d)", "%1,%2")
    until count == 0
    return text
end

SlashCmdList = {}

-- The soft interact target: harness.interact = { inRange, cursor (the game cursor name, Speak), namePlate }; nil: none.
GAMEPAD_FACE_LEFT = "PAD3"
CreateColor = function(r, g, b, a) return { r = r, g = g, b = b, a = a } end
GamepadMainActionBarFrame = newFrame("Frame", UIParent)
-- interact.object: a game object (no unit); interact.dead, interact.loot.
UnitExists = function(unit) return unit == "softinteract" and harness.interact ~= nil and not harness.interact.object end
UnitIsGameObject = function() return harness.interact ~= nil and harness.interact.object == true end
UnitIsDead = function() return harness.interact ~= nil and harness.interact.dead == true end
UnitHasLootInteraction = function() return harness.interact ~= nil and harness.interact.loot == true end
UnitIsInInteractRange = function() return harness.interact ~= nil and harness.interact.inRange end
SetUnitCursorTexture = function(texture)
    if not (harness.interact and harness.interact.cursor) then return false end
    texture:SetTexture("Cursor Crosshair_" .. harness.interact.cursor .. "_64")
    return true
end
C_NamePlate = { GetNamePlateForUnit = function() return harness.interact and harness.interact.namePlate end }
function harness.namePlate()
    local namePlate = newFrame("Frame", UIParent)
    namePlate.UnitFrame = newFrame("Frame", namePlate)
    namePlate.UnitFrame.SoftTargetFrame = newFrame("Frame", namePlate.UnitFrame)
    return namePlate
end

-- Edit Mode: the active layout, and the Enter/Exit callbacks.
harness.layoutName = "Artisan Wide"
EditModeManagerFrame = newFrame("Frame", UIParent)
EditModeManagerFrame.shown = false
function EditModeManagerFrame:GetActiveLayoutInfo() return { layoutName = harness.layoutName } end
harness.snap = true
function EditModeManagerFrame:IsSnapEnabled() return harness.snap end
function EditModeManagerFrame:SelectSystem() end
EditModeManagerFrame.Grid = newFrame("Frame", EditModeManagerFrame)
EditModeManagerFrame.Grid.shown, EditModeManagerFrame.Grid.gridSpacing = false, 100
EditModeManagerFrame.registeredSystemFrames = {}
EditModeMagnetismManager = { magnetismRange = 8 }
local editModeCallbacks = {}
EventRegistry = { RegisterCallback = function(_, event, callback) editModeCallbacks[event] = callback end }
function harness.editMode(open) editModeCallbacks[open and "EditMode.Enter" or "EditMode.Exit"]() end
function harness.setLayout(layoutName)
    harness.layoutName = layoutName
    harness.fire("EDIT_MODE_LAYOUTS_UPDATED")
end

-- The walk map: the minimap, the player's map position, and the zone map (Shift+M).
Clamp = function(value, minimum, maximum) return math.min(math.max(value, minimum), maximum) end
CreateFromMixins = function(...)
    local object = {}
    for _, mixin in ipairs({ ... }) do for key, value in pairs(mixin) do object[key] = value end end
    return object
end
MapCanvasDataProviderMixin = {}
function MapCanvasDataProviderMixin:OnAdded(map) self.owningMap = map end
function MapCanvasDataProviderMixin:GetMap() return self.owningMap end
local addOnLoadedCallbacks = {}
EventUtil = { ContinueOnAddOnLoaded = function(name, callback)
    addOnLoadedCallbacks[name] = addOnLoadedCallbacks[name] or {}
    table.insert(addOnLoadedCallbacks[name], callback)
end }
Minimap = newFrame("Frame", UIParent)
Minimap.width, Minimap.height, Minimap.zoom = 140, 140, 0
function Minimap:GetWidth() return self.width end
function Minimap:GetZoom() return self.zoom end
-- harness.mapID: the map the player is on; harness.mapPosition: { x, y } on it (0-1).
C_Map = {
    GetBestMapForUnit = function() return harness.mapID end,
    GetMapInfo = function() return nil end,
    GetPlayerMapPosition = function(mapID)
        if mapID ~= harness.mapID or not harness.mapPosition then return nil end
        return { x = harness.mapPosition[1], y = harness.mapPosition[2] }
    end,
}
GetPlayerFacing = function() return 0 end
harness.cursorX, harness.cursorY = 0, 0
GetCursorPosition = function() return harness.cursorX, harness.cursorY end

-- Loads the zone map with a canvas childWidth wide, two zoom levels of its own.
function harness.loadZoneMap(childWidth)
    local map = newFrame("Frame", UIParent)
    map.canvas = newFrame("Frame", map)
    map.canvas.width, map.canvas.height = childWidth, childWidth * 2 / 3
    local scroll = newFrame("ScrollFrame", map)
    scroll.Child = newFrame("Frame", scroll)
    scroll.Child.width = childWidth
    function scroll.Child:GetWidth() return self.width end
    scroll.mapID = harness.mapID
    function scroll:CreateZoomLevels() self.zoomLevels = { { scale = 0.3, layerIndex = 1 }, { scale = 0.42, layerIndex = 1 } } end
    function scroll:ResetZoom() self:InstantPanAndZoom(self.zoomLevels[1].scale, 0.5, 0.5, true) end
    function scroll:OnCanvasSizeChanged()
        self:CreateZoomLevels()
        self:ResetZoom()
    end
    function scroll:GetScaleForMinZoom() return self.zoomLevels[1].scale end
    function scroll:GetScaleForMaxZoom() return self.zoomLevels[#self.zoomLevels].scale end
    function scroll:InstantPanAndZoom(scale, panX, panY)
        self.scale, self.panTarget = scale, { panX, panY }
    end
    function scroll:SetPanTarget(panX, panY) self.panTarget = { panX, panY } end
    scroll.scrollXExtentsMin, scroll.scrollXExtentsMax, scroll.scrollYExtentsMin, scroll.scrollYExtentsMax = 0, 1, 0, 1
    map.ScrollContainer = scroll
    function map:AddDataProvider(provider) provider:OnAdded(self) end
    function map:GetCanvas() return self.canvas end
    function map:GetPinFrameLevelsManager() return { GetValidFrameLevel = function() return 3 end } end
    function map:GetMapID() return scroll.mapID end
    function map:GetGlobalAlpha() return 1 end
    BattlefieldMapFrame = map
    scroll:OnCanvasSizeChanged()
    for _, callback in ipairs(addOnLoadedCallbacks.Blizzard_BattlefieldMap) do callback() end
    return map
end

-- Dragging a frame's Edit Mode box: where the game leaves it after the drag.
function harness.drag(frame, point, relativePoint, x, y)
    local box
    for _, candidate in ipairs(harness.frames) do
        if candidate.parent == frame and candidate.scripts.OnDragStart then box = candidate end
    end
    box.scripts.OnDragStart(box)
    frame:ClearAllPoints()
    frame:SetPoint(point, UIParent, relativePoint, x, y)
    box.scripts.OnDragStop(box)
    return box
end

-- Loads the addon's files in toc order with one shared addon table, then
-- fires the load events.
function harness.load()
    local addon = {}
    for line in io.lines("HeartsAndRupees.toc") do
        local path = line:match("^(Code[/\\].-%.lua)%s*$")
        if path then assert(loadfile((path:gsub("\\", "/"))))("HeartsAndRupees", addon) end
    end
    harness.addon = addon
    harness.fire("ADDON_LOADED", "HeartsAndRupees")
    harness.fire("PLAYER_ENTERING_WORLD")
    return addon
end

-- Our frames' parts, found by what they hold.
function harness.hearts() return HeartsAndRupeesHearts end
function harness.healthBar()
    for _, frame in ipairs(harness.frames) do
        if frame.parent == HeartsAndRupeesHearts and frame.frameType == "StatusBar" and rawget(frame, "color") and frame.color[4] == 0 then
            return frame
        end
    end
end
-- The power row's bar (made first), then the mana row's.
local function rupeeBars()
    local found = {}
    for _, frame in ipairs(harness.frames) do
        if frame.parent == HeartsAndRupeesHearts and frame.frameType == "StatusBar" and frame ~= harness.healthBar() then
            found[#found + 1] = frame
        end
    end
    return found
end
function harness.powerBar() return rupeeBars()[1] end
function harness.manaBar() return rupeeBars()[2] end
function harness.clip()
    for _, frame in ipairs(harness.frames) do
        if rawget(frame, "clipsChildren") then return frame end
    end
end
function harness.texturesNamed(frame, file)
    local found = {}
    for _, texture in ipairs(frame.textures) do
        if rawget(texture, "texture") and texture.texture:find(file .. ".png", 1, true) then found[#found + 1] = texture end
    end
    return found
end
function harness.shownTextures(frame, file)
    local count = 0
    for _, texture in ipairs(frame.textures) do
        if texture.shown and rawget(texture, "texture") and texture.texture:find(file, 1, true) then count = count + 1 end
    end
    return count
end
-- A cut's full row sits in the glide's clip, inside the cut's own clip.
local function rowInside(clip)
    for _, glideClip in ipairs(harness.frames) do
        if glideClip.parent == clip and rawget(glideClip, "clipsChildren") then
            for _, frame in ipairs(harness.frames) do
                if frame.parent == glideClip then return frame end
            end
        end
    end
end
function harness.fullRow() return rowInside(harness.clip()) end
function harness.rupeeClip()
    for _, frame in ipairs(harness.frames) do
        if rawget(frame, "clipsChildren") and frame.parent == harness.powerBar() then return frame end
    end
end
function harness.fullRupeeRow() return rowInside(harness.rupeeClip()) end

function harness.setOption(key, value)
    HeartsAndRupeesDB[key] = value
    harness.addon.Refresh()
    harness.addon.LayoutHearts()
    harness.addon.ShowPurse()
end

return harness
