-- Made by DevTools terrain_map/export_heartsandrupees.py 1437; don't edit.
local _, addon = ...
addon.walkMapZones = addon.walkMapZones or {}
addon.walkMapZones[1437] = {
    -- The zone map's world rectangle (UiMapAssignment): map position 0-1 to world yards.
    region = { minX = -4904.1665039062, maxX = -2147.9165039062, minY = -4525.0, maxY = -389.58331298828 },
    -- The picture: one pixel per cell (a cell is cellSize yards); its top left cell on the world grid.
    cellSize = 0.8333333333333334,
    worldTop = 17066.666666666668,
    firstRow = 22575,
    firstColumn = 20465,
    width = 5925,
    height = 4265,
    tileSize = 1024,
    tileRows = 5,
    tileColumns = 6,
    tilePath = "Interface\\AddOns\\HeartsAndRupees\\Code\\Media\\WalkMap\\Zone1437_",
}
