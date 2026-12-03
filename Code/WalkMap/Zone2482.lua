-- Made by DevTools terrain_map/export_heartsandrupees.py 2482; don't edit.
local _, addon = ...
addon.walkMapZones = addon.walkMapZones or {}
addon.walkMapZones[2482] = {
    -- The zone map's world rectangle (UiMapAssignment): map position 0-1 to world yards.
    region = { minX = 3989.5830078125, maxX = 6304.166015625, minY = -4395.833984375, maxY = -922.916015625 },
    -- The picture: one pixel per cell (a cell is cellSize yards); its top left cell on the world grid.
    cellSize = 0.8333333333333334,
    worldTop = 17066.666666666668,
    firstRow = 12435,
    firstColumn = 21105,
    width = 5130,
    height = 3735,
    tileSize = 1024,
    tileRows = 4,
    tileColumns = 6,
    tilePath = "Interface\\AddOns\\HeartsAndRupees\\Code\\Media\\WalkMap\\Zone2482_",
}
