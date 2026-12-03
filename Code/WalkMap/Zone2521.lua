-- Made by DevTools terrain_map/export_heartsandrupees.py 2521; don't edit.
local _, addon = ...
addon.walkMapZones = addon.walkMapZones or {}
addon.walkMapZones[2521] = {
    -- The zone map's world rectangle (UiMapAssignment): map position 0-1 to world yards.
    region = { minX = 1247.9169921875, maxX = 4956.25, minY = -1331.25, maxY = 4231.25 },
    -- The picture: one pixel per cell (a cell is cellSize yards); its top left cell on the world grid.
    cellSize = 0.8333333333333334,
    worldTop = 17066.666666666668,
    firstRow = 14050,
    firstColumn = 14920,
    width = 7635,
    height = 5410,
    tileSize = 1024,
    tileRows = 6,
    tileColumns = 8,
    tilePath = "Interface\\AddOns\\HeartsAndRupees\\Code\\Media\\WalkMap\\Zone2521_",
}
