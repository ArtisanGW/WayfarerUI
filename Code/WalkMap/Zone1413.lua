-- Made by DevTools terrain_map/export_walkmap.py 1413 (for DevWalkMap); only the
-- addon table and the tile path changed for Hearts & Rupees.
local _, addon = ...
addon.walkMapZones = addon.walkMapZones or {}
addon.walkMapZones[1413] = {
    -- The zone map's world rectangle (UiMapAssignment): map position 0-1 to world yards.
    region = { minX = -5143.75, maxX = 1612.4998779297, minY = -7510.4165039062, maxY = 2622.9165039062 },
    -- The picture: one pixel per terrain cell; its top left cell on the world grid.
    cellSize = 4.166666666666667,
    worldTop = 17066.666666666668,
    firstRow = 3613,
    firstColumn = 3370,
    width = 2624,
    height = 1813,
    tileSize = 1024,
    tileRows = 2,
    tileColumns = 3,
    tilePath = "Interface\\AddOns\\HeartsAndRupees\\Code\\Media\\WalkMap\\Zone1413_",
}
