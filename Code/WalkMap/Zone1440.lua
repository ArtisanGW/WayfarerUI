-- Made by DevTools terrain_map/export_heartsandrupees.py 1440; don't edit.
local _, addon = ...
addon.walkMapZones = addon.walkMapZones or {}
addon.walkMapZones[1440] = {
    -- The zone map's world rectangle (UiMapAssignment): map position 0-1 to world yards.
    region = { minX = 829.16662597656, maxX = 4672.9165039062, minY = -4066.6665039062, maxY = 1699.9998779297 },
    -- The picture: one pixel per terrain cell; its top left cell on the world grid.
    cellSize = 4.166666666666667,
    worldTop = 17066.666666666668,
    firstRow = 2878,
    firstColumn = 3592,
    width = 1576,
    height = 1114,
    tileSize = 1024,
    tileRows = 2,
    tileColumns = 2,
    tilePath = "Interface\\AddOns\\HeartsAndRupees\\Code\\Media\\WalkMap\\Zone1440_",
}
