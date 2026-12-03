-- Made by DevTools terrain_map/export_heartsandrupees.py 1416; don't edit.
local _, addon = ...
addon.walkMapZones = addon.walkMapZones or {}
addon.walkMapZones[1416] = {
    -- The zone map's world rectangle (UiMapAssignment): map position 0-1 to world yards.
    region = { minX = -366.66665649414, maxX = 1500.0, minY = -2016.6666259766, maxY = 783.33331298828 },
    -- The picture: one pixel per cell (a cell is cellSize yards); its top left cell on the world grid.
    cellSize = 0.8333333333333334,
    worldTop = 17066.666666666668,
    firstRow = 18200,
    firstColumn = 19060,
    width = 4320,
    height = 3200,
    tileSize = 1024,
    tileRows = 4,
    tileColumns = 5,
    tilePath = "Interface\\AddOns\\HeartsAndRupees\\Code\\Media\\WalkMap\\Zone1416_",
}
