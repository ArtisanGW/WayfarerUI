-- Made by DevTools terrain_map/export_heartsandrupees.py 1430; don't edit.
local _, addon = ...
addon.walkMapZones = addon.walkMapZones or {}
addon.walkMapZones[1430] = {
    -- The zone map's world rectangle (UiMapAssignment): map position 0-1 to world yards.
    region = { minX = -11533.333007812, maxX = -9866.666015625, minY = -3333.3332519531, maxY = -833.33331298828 },
    -- The picture: one pixel per cell (a cell is cellSize yards); its top left cell on the world grid.
    cellSize = 0.8333333333333334,
    worldTop = 17066.666666666668,
    firstRow = 31835,
    firstColumn = 20995,
    width = 3960,
    height = 2960,
    tileSize = 1024,
    tileRows = 3,
    tileColumns = 4,
    tilePath = "Interface\\AddOns\\HeartsAndRupees\\Code\\Media\\WalkMap\\Zone1430_",
}
