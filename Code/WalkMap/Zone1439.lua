-- Made by DevTools terrain_map/export_heartsandrupees.py 1439; don't edit.
local _, addon = ...
addon.walkMapZones = addon.walkMapZones or {}
addon.walkMapZones[1439] = {
    -- The zone map's world rectangle (UiMapAssignment): map position 0-1 to world yards.
    region = { minX = 3966.6665039062, maxX = 8333.3330078125, minY = -3608.3332519531, maxY = 2941.6665039062 },
    -- The picture: one pixel per cell (a cell is cellSize yards); its top left cell on the world grid.
    cellSize = 0.8333333333333334,
    worldTop = 17066.666666666668,
    firstRow = 10000,
    firstColumn = 16470,
    width = 8820,
    height = 6200,
    tileSize = 1024,
    tileRows = 7,
    tileColumns = 9,
    tilePath = "Interface\\AddOns\\HeartsAndRupees\\Code\\Media\\WalkMap\\Zone1439_",
}
