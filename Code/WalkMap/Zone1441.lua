-- Made by DevTools terrain_map/export_heartsandrupees.py 1441; don't edit.
local _, addon = ...
addon.walkMapZones = addon.walkMapZones or {}
addon.walkMapZones[1441] = {
    -- The zone map's world rectangle (UiMapAssignment): map position 0-1 to world yards.
    region = { minX = -6899.9995117188, maxX = -3966.6665039062, minY = -4833.3330078125, maxY = -433.33331298828 },
    -- The picture: one pixel per cell (a cell is cellSize yards); its top left cell on the world grid.
    cellSize = 0.8333333333333334,
    worldTop = 17066.666666666668,
    firstRow = 24755,
    firstColumn = 20515,
    width = 6240,
    height = 4480,
    tileSize = 1024,
    tileRows = 5,
    tileColumns = 7,
    tilePath = "Interface\\AddOns\\HeartsAndRupees\\Code\\Media\\WalkMap\\Zone1441_",
}
