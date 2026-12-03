-- Made by DevTools terrain_map/export_heartsandrupees.py 1448; don't edit.
local _, addon = ...
addon.walkMapZones = addon.walkMapZones or {}
addon.walkMapZones[1448] = {
    -- The zone map's world rectangle (UiMapAssignment): map position 0-1 to world yards.
    region = { minX = 3299.9997558594, maxX = 7133.3330078125, minY = -4108.3330078125, maxY = 1641.6666259766 },
    -- The picture: one pixel per cell (a cell is cellSize yards); its top left cell on the world grid.
    cellSize = 0.8333333333333334,
    worldTop = 17066.666666666668,
    firstRow = 11440,
    firstColumn = 18030,
    width = 7860,
    height = 5560,
    tileSize = 1024,
    tileRows = 6,
    tileColumns = 8,
    tilePath = "Interface\\AddOns\\HeartsAndRupees\\Code\\Media\\WalkMap\\Zone1448_",
}
