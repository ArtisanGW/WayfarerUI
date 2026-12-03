-- The walk map (Walk map checkbox, off by default): a Zelda-style map of the
-- walkable ground over the game minimap, a picture made offline from the
-- terrain (DevTools terrain_map, Code/WalkMap/Zone<uiMapID>.lua + Code/Media/WalkMap),
-- centered on the player at the minimap's zoom, with a round mask and an own
-- player arrow on top. North stays up (a rotating minimap is not followed). It
-- covers the game minimap's own blips (gathering nodes, group members, quest spots).
-- Off our zones it draws nothing and the game minimap shows.
-- The game zone map (Shift+M, Blizzard_BattlefieldMap) gets the whole picture
-- too: a layer of its own on the map canvas, below the player and group dots.
-- On our zones it opens on the player, zoomed out a set number of times from
-- the minimap (yards per screen pixel; the Zone map zoom out slider, 2-7x),
-- and pans after the player as they move (a drag looks around until then).
local _, addon = ...

local ROUND_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local ARROW_TEXTURE = "Interface\\Minimap\\MinimapArrow"
local ARROW_SIZE = 24
local BACKGROUND = { red = 0.16, green = 0.20, blue = 0.19 }
-- The zone map stops at 4 wheel steps (about 1.4x); ours goes on, each step
-- 1.5x, up to 10x the whole-zone view: close to the minimap's yards per pixel.
local ZONE_MAP_ZOOM_STEP = 1.5
local ZONE_MAP_MAX_ZOOM = 10
-- Yards across the outdoor minimap at each zoom level (0 = farthest).
local MINIMAP_YARDS = { [0] = 466.67, 400, 333.33, 266.67, 200, 133.33 }
addon.ZONE_MAP_ZOOM_OUT_MIN = 2
addon.ZONE_MAP_ZOOM_OUT_MAX = 7

local overlay, view, canvas, arrow
local tiles = {}
local shownZoneID
local zoneMapProvider

local function Zones()
    return addon.walkMapZones or {}
end

-- The player's spot on the zone picture, in cells from its top left corner.
local function PlayerCell(zone, mapID)
    local position = C_Map.GetPlayerMapPosition(mapID, "player")
    if not position then return nil end
    local region = zone.region
    local worldX = region.maxX - position.y * (region.maxX - region.minX)
    local worldY = region.maxY - position.x * (region.maxY - region.minY)
    local column = (zone.worldTop - worldY) / zone.cellSize - zone.firstColumn
    local row = (zone.worldTop - worldX) / zone.cellSize - zone.firstRow
    return column, row
end

local function MinimapYards()
    -- The game's own minimap view radius, when the client has it (forever does),
    -- matches every zoom level exactly; MINIMAP_YARDS is only the fallback.
    local radius = C_Minimap and C_Minimap.GetViewRadius and C_Minimap.GetViewRadius()
    if radius and radius > 0 then return radius * 2 end
    return MINIMAP_YARDS[Minimap:GetZoom()] or MINIMAP_YARDS[0]
end

local function MinimapYardsPerScreenPixel()
    return MinimapYards() / (Minimap:GetWidth() * Minimap:GetEffectiveScale())
end

local function CurrentZone()
    local mapID = C_Map.GetBestMapForUnit("player")
    while mapID do
        if Zones()[mapID] then return Zones()[mapID], mapID end
        local info = C_Map.GetMapInfo(mapID)
        mapID = info and info.parentMapID ~= 0 and info.parentMapID or nil
    end
end

-- Where the picture's top left corner lies on the zone map (0-1), and the size of one cell there.
local function PictureOnMap(zone)
    local region = zone.region
    local mapWidthYards, mapHeightYards = region.maxY - region.minY, region.maxX - region.minX
    local left = (region.maxY - (zone.worldTop - zone.firstColumn * zone.cellSize)) / mapWidthYards
    local top = (region.maxX - (zone.worldTop - zone.firstRow * zone.cellSize)) / mapHeightYards
    return left, top, zone.cellSize / mapWidthYards, zone.cellSize / mapHeightYards
end

-- Minimap ------------------------------------------------------------------

local function ShowZoneTiles(zone, zoneID)
    if shownZoneID == zoneID then return end
    shownZoneID = zoneID
    for _, tile in ipairs(tiles) do tile:Hide() end
    local index = 0
    for tileRow = 0, zone.tileRows - 1 do
        for tileColumn = 0, zone.tileColumns - 1 do
            index = index + 1
            local tile = tiles[index]
            if not tile then
                tile = canvas:CreateTexture(nil, "ARTWORK")
                tile:AddMaskTexture(overlay.mask)
                tiles[index] = tile
            end
            tile:SetTexture(zone.tilePath .. tileRow .. "_" .. tileColumn)
            tile.tileRow, tile.tileColumn = tileRow, tileColumn
            tile:Show()
        end
    end
end

local function Follow()
    local zone, mapID = CurrentZone()
    local column, row
    if zone then column, row = PlayerCell(zone, mapID) end
    if not column then
        view:Hide()
        return
    end
    ShowZoneTiles(zone, mapID)
    view:Show()
    local pixelsPerCell = overlay:GetWidth() / (MinimapYards() / zone.cellSize)
    canvas:ClearAllPoints()
    canvas:SetPoint("TOPLEFT", overlay, "CENTER", -column * pixelsPerCell, row * pixelsPerCell)
    canvas:SetSize(zone.width * pixelsPerCell, zone.height * pixelsPerCell)
    local tileSize = zone.tileSize * pixelsPerCell
    for _, tile in ipairs(tiles) do
        if tile:IsShown() then
            tile:ClearAllPoints()
            tile:SetPoint("TOPLEFT", canvas, "TOPLEFT", tile.tileColumn * tileSize, -tile.tileRow * tileSize)
            tile:SetSize(tileSize, tileSize)
        end
    end
    local facing = GetPlayerFacing()
    if facing then arrow:SetRotation(facing) end
end

local function Build()
    overlay = CreateFrame("Frame", nil, Minimap)
    overlay:SetAllPoints(Minimap)
    overlay:SetFrameLevel(Minimap:GetFrameLevel() + 5)
    overlay:SetClipsChildren(true)
    overlay.mask = overlay:CreateMaskTexture()
    overlay.mask:SetTexture(ROUND_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    overlay.mask:SetAllPoints(overlay)
    -- Everything drawn: hidden off our zones so the game minimap shows. The
    -- overlay itself stays shown, its OnUpdate notices when we are back.
    view = CreateFrame("Frame", nil, overlay)
    view:SetAllPoints(overlay)
    local background = view:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints(view)
    background:SetColorTexture(BACKGROUND.red, BACKGROUND.green, BACKGROUND.blue)
    background:AddMaskTexture(overlay.mask)
    canvas = CreateFrame("Frame", nil, view)
    -- Its own frame above the canvas: a child frame draws over its parent's textures.
    local arrowFrame = CreateFrame("Frame", nil, view)
    arrowFrame:SetAllPoints(overlay)
    arrowFrame:SetFrameLevel(canvas:GetFrameLevel() + 1)
    arrow = arrowFrame:CreateTexture(nil, "OVERLAY")
    arrow:SetTexture(ARROW_TEXTURE)
    arrow:SetSize(ARROW_SIZE, ARROW_SIZE)
    arrow:SetPoint("CENTER", overlay, "CENTER")
    overlay:SetScript("OnUpdate", Follow)
end

local function ShowOnMinimap()
    if not (addon.Settings().walkMap and addon.Settings().walkMapOnMinimap) then
        if overlay then overlay:Hide() end
        return
    end
    if not overlay then Build() end
    overlay:Show()
    Follow()
end

-- Zone map (Shift+M) -------------------------------------------------------

-- A data provider: the map's own way to add a layer. It draws in the fog of
-- war level, which this map doesn't use: above the map art and the explored
-- areas, below every dot.
zoneMapProvider = CreateFromMixins(MapCanvasDataProviderMixin)

function zoneMapProvider:OnAdded(map)
    MapCanvasDataProviderMixin.OnAdded(self, map)
    local mapCanvas = map:GetCanvas()
    self.layer = CreateFrame("Frame", nil, mapCanvas)
    self.layer:SetAllPoints(mapCanvas)
    self.layer:SetFrameLevel(map:GetPinFrameLevelsManager():GetValidFrameLevel("PIN_FRAME_LEVEL_FOG_OF_WAR"))
    self.layer:SetClipsChildren(true)
    -- Hidden until RefreshAllData finds one of our zones: no following before the map is set.
    self.layer:Hide()
    self.layer:SetScript("OnUpdate", function() self:FollowPlayer() end)
    local background = self.layer:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints(self.layer)
    background:SetColorTexture(BACKGROUND.red, BACKGROUND.green, BACKGROUND.blue)
    self.tiles = {}
end

function zoneMapProvider:RefreshAllData()
    local map = self:GetMap()
    local zone = Zones()[map:GetMapID()]
    for _, tile in ipairs(self.tiles) do tile:Hide() end
    if not (addon.Settings().walkMap and zone) then
        self.layer:Hide()
        return
    end
    local mapWidth, mapHeight = map:GetCanvas():GetSize()
    local left, top, cellWidth, cellHeight = PictureOnMap(zone)
    local tileWidth, tileHeight = zone.tileSize * cellWidth * mapWidth, zone.tileSize * cellHeight * mapHeight
    local index = 0
    for tileRow = 0, zone.tileRows - 1 do
        for tileColumn = 0, zone.tileColumns - 1 do
            index = index + 1
            local tile = self.tiles[index] or self.layer:CreateTexture(nil, "ARTWORK")
            self.tiles[index] = tile
            tile:SetTexture(zone.tilePath .. tileRow .. "_" .. tileColumn)
            tile:ClearAllPoints()
            tile:SetPoint("TOPLEFT", self.layer, "TOPLEFT",
                left * mapWidth + tileColumn * tileWidth, -(top * mapHeight + tileRow * tileHeight))
            tile:SetSize(tileWidth, tileHeight)
            tile:Show()
        end
    end
    self:OnGlobalAlphaChanged()
    self.layer:Show()
end

-- Yards per screen pixel on the zone map at a canvas scale.
local function ZoneMapYardsPerScreenPixel(scroll, zone, scale)
    local zoneWidthYards = zone.region.maxY - zone.region.minY
    return zoneWidthYards / (scroll.Child:GetWidth() * scale * scroll:GetEffectiveScale())
end

-- Centers the zone map on the player, zoomed out zoneMapZoomOut times from the minimap.
function zoneMapProvider:ApplyDefaultZoom()
    local settings = addon.Settings()
    local map = self:GetMap()
    local mapID = map:GetMapID()
    local zone = Zones()[mapID]
    if not (settings.walkMap and zone and map:IsVisible()) then return end
    local position = C_Map.GetPlayerMapPosition(mapID, "player")
    if not position then return end
    local scroll = map.ScrollContainer
    local wantedYardsPerPixel = MinimapYardsPerScreenPixel() * settings.zoneMapZoomOut
    local scale = ZoneMapYardsPerScreenPixel(scroll, zone, 1) / wantedYardsPerPixel
    scale = Clamp(scale, scroll:GetScaleForMinZoom(), scroll:GetScaleForMaxZoom())
    scroll:InstantPanAndZoom(scale, position.x, position.y, true)
    self.followedX, self.followedY = position.x, position.y
end

-- Each frame the layer shows: when the player moved, the map's own smooth pan
-- goes to them. Standing still leaves the map where a drag put it.
function zoneMapProvider:FollowPlayer()
    local map = self:GetMap()
    local position = C_Map.GetPlayerMapPosition(map:GetMapID(), "player")
    if not position or (position.x == self.followedX and position.y == self.followedY) then return end
    self.followedX, self.followedY = position.x, position.y
    local scroll = map.ScrollContainer
    scroll:SetPanTarget(Clamp(position.x, scroll.scrollXExtentsMin, scroll.scrollXExtentsMax),
        Clamp(position.y, scroll.scrollYExtentsMin, scroll.scrollYExtentsMax))
end

function zoneMapProvider:OnMapChanged() self:RefreshAllData() end
function zoneMapProvider:OnShow() self:ApplyDefaultZoom() end
function zoneMapProvider:OnCanvasSizeChanged() self:RefreshAllData() end

-- The map's own see-through setting (its Opacity slider).
function zoneMapProvider:OnGlobalAlphaChanged()
    self.layer:SetAlpha(self:GetMap():GetGlobalAlpha())
end

-- Post-hook on the map's own zoom levels: more wheel steps on our zones.
local function AddZoomLevels(scroll)
    if not (addon.Settings().walkMap and Zones()[scroll.mapID]) then return end
    local levels = scroll.zoomLevels
    local layerIndex, maxScale = levels[#levels].layerIndex, levels[1].scale * ZONE_MAP_MAX_ZOOM
    while levels[#levels].scale < maxScale do
        levels[#levels + 1] = { scale = math.min(levels[#levels].scale * ZONE_MAP_ZOOM_STEP, maxScale), layerIndex = layerIndex }
    end
end

-- The zone map loads when first opened (or at login when its setting keeps it open).
EventUtil.ContinueOnAddOnLoaded("Blizzard_BattlefieldMap", function()
    BattlefieldMapFrame:AddDataProvider(zoneMapProvider)
    local scroll = BattlefieldMapFrame.ScrollContainer
    hooksecurefunc(scroll, "CreateZoomLevels", AddZoomLevels)
    -- A new map or frame size puts it back to the whole zone: ours instead.
    hooksecurefunc(scroll, "ResetZoom", function() zoneMapProvider:ApplyDefaultZoom() end)
    if scroll.zoomLevels then AddZoomLevels(scroll) end
    -- Loaded and shown already: draw and zoom now.
    if BattlefieldMapFrame:GetMapID() then
        zoneMapProvider:RefreshAllData()
        zoneMapProvider:ApplyDefaultZoom()
    end
end)

-- The Walk map checkbox and the Zone map zoom out slider, and at login (the
-- zone map may be open from before the player's position was known).
function addon.RefreshWalkMap()
    ShowOnMinimap()
    if zoneMapProvider:GetMap() then
        local scroll = zoneMapProvider:GetMap().ScrollContainer
        -- Its zoom levels are made per map: made again so the extra steps come or go.
        if scroll.mapID then scroll:OnCanvasSizeChanged() end
        zoneMapProvider:RefreshAllData()
        zoneMapProvider:ApplyDefaultZoom()
    end
end
