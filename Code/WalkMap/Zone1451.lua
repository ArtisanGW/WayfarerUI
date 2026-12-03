-- Made by DevTools terrain_map/export_heartsandrupees.py 1451; don't edit.
local _, addon = ...
addon.walkMapZones = addon.walkMapZones or {}
addon.walkMapZones[1451] = {
    -- The zone map's world rectangle (UiMapAssignment): map position 0-1 to world yards.
    region = { minX = -8281.25, maxX = -5958.333984375, minY = -945.833984375, maxY = 2537.5 },
    -- The picture: one pixel per cell (a cell is cellSize yards); its top left cell on the world grid.
    cellSize = 0.8333333333333334,
    worldTop = 17066.666666666668,
    firstRow = 27150,
    firstColumn = 16955,
    width = 5140,
    height = 3745,
    tileSize = 1024,
    tileRows = 4,
    tileColumns = 6,
    tilePath = "Interface\\AddOns\\HeartsAndRupees\\Code\\Media\\WalkMap\\Zone1451_",
}
