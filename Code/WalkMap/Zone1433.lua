-- Made by DevTools terrain_map/export_heartsandrupees.py 1433; don't edit.
local _, addon = ...
addon.walkMapZones = addon.walkMapZones or {}
addon.walkMapZones[1433] = {
    -- The zone map's world rectangle (UiMapAssignment): map position 0-1 to world yards.
    region = { minX = -10022.916015625, maxX = -8575.0, minY = -3852.083984375, maxY = -1681.25 },
    -- The picture: one pixel per cell (a cell is cellSize yards); its top left cell on the world grid.
    cellSize = 0.8333333333333334,
    worldTop = 17066.666666666668,
    firstRow = 30290,
    firstColumn = 22015,
    width = 3565,
    height = 2695,
    tileSize = 1024,
    tileRows = 3,
    tileColumns = 4,
    tilePath = "Interface\\AddOns\\HeartsAndRupees\\Code\\Media\\WalkMap\\Zone1433_",
}
