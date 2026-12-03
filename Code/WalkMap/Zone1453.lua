-- Made by DevTools terrain_map/export_heartsandrupees.py 1453; don't edit.
local _, addon = ...
addon.walkMapZones = addon.walkMapZones or {}
addon.walkMapZones[1453] = {
    -- The zone map's world rectangle (UiMapAssignment): map position 0-1 to world yards.
    region = { minX = -9154.169921875, maxX = -7995.830078125, minY = -14.58399963379, maxY = 1722.9200439453 },
    -- The picture: one pixel per cell (a cell is cellSize yards); its top left cell on the world grid.
    cellSize = 0.8333333333333334,
    worldTop = 17066.666666666668,
    firstRow = 30010,
    firstColumn = 18350,
    width = 2205,
    height = 1510,
    tileSize = 1024,
    tileRows = 2,
    tileColumns = 3,
    tilePath = "Interface\\AddOns\\HeartsAndRupees\\Code\\Media\\WalkMap\\Zone1453_",
}
