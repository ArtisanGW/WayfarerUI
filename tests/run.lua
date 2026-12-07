-- Wayfarer UI, with stand-ins for the game.
-- From the repo root: tests/run_both.sh (or luajit tests/run.lua)
local harness = dofile("tests/stub.lua")
local failures = 0
local function check(condition, message)
    if condition then print("ok   " .. message) else failures = failures + 1; print("FAIL " .. message) end
end

harness.money, harness.freeSlots = 12345678, 17
-- Saved by an earlier build that couldn't read the layout name.
WayfarerUIDB = { positions = { default = { purse = { "LEFT", "LEFT", 360, -82 } } } }
harness.load()

-- Defaults.
check(WayfarerUIDB.gamePlayerFrame == false and WayfarerUIDB.hearts == 10 and WayfarerUIDB.scale == 1
    and WayfarerUIDB.textSize == 12 and WayfarerUIDB.rupeeBar == false and WayfarerUIDB.rupees == 5
    and WayfarerUIDB.uprightRupees == false and WayfarerUIDB.coinIconsFirst == false and WayfarerUIDB.bagIconLast == false and WayfarerUIDB.goldShade == 1
    and WayfarerUIDB.cordColor == 1 and WayfarerUIDB.ruffledBag == false,
    "defaults: hearts on, 10 hearts, 5 rupees on their side, scale 100%, text 12")

-- The game's player frame goes under a hidden frame; the hearts show.
local hearts = harness.hearts()
check(PlayerFrame.parent ~= UIParent and PlayerFrame.parent.shown == false, "the player frame is under a hidden frame")
check(hearts and hearts.shown, "the hearts show")
check(hearts.strata == "HIGH", "the hearts draw in front of MEDIUM windows")
check(WayfarerUIPurse.strata == "LOW", "the purse draws behind MEDIUM windows")
check(harness.shownTextures(hearts, "heart-empty") == 10, "10 empty hearts")
check(harness.shownTextures(harness.fullRow(), "heart-full") == 10, "10 full hearts")
-- The game finds a PNG only by its full name: with no extension it looks for .blp/.tga.
local allNamed = true
for _, frame in ipairs({ hearts, harness.fullRow(), WayfarerUIPurse }) do
    for _, texture in ipairs(frame.textures) do
        local file = rawget(texture, "texture")
        if file and file:find("WayfarerUI", 1, true) and not file:find("%.png$") then allNamed = false end
    end
end
check(allNamed, "every art file is named with its .png extension")

-- Health and power: the secret values go to the bars as they are.
local healthBar, powerBar = harness.healthBar(), harness.powerBar()
check(rawequal(healthBar.value, harness.health) and rawequal(healthBar.maximum, harness.maxHealth),
    "the health bar gets the secret health values")
check(rawequal(powerBar.value, harness.power) and rawequal(powerBar.maximum, harness.maxPower),
    "the power bar gets the secret power values")
local clipPoint = harness.clip().points[2]
check(clipPoint and clipPoint[2] == healthBar.statusBarTexture and clipPoint[3] == "BOTTOMRIGHT",
    "full hearts are cut at the health fill's right edge")
harness.health = harness.secret(400)
harness.fire("UNIT_HEALTH", "player")
check(rawequal(healthBar.value, harness.health), "a health change reaches the bar")
harness.power = harness.secret(100)
harness.fire("UNIT_POWER_FREQUENT", "player", "MANA")
check(rawequal(powerBar.value, harness.power), "a power change reaches the bar")

-- Changes glide in over 2 s (regen ticks every 2 s): an unseen bar keeps the value from before,
-- a bar in the span between the two fills marks the glide's edge, and the full row is cut there too.
local healthBefore, healthGlide = healthBar.before, healthBar.glide
local oldHealth = harness.health
harness.health = harness.secret(500)
harness.fire("UNIT_HEALTH", "player")
check(rawequal(healthBefore.value, oldHealth) and rawequal(healthBar.value, harness.health),
    "a health change: the bar before keeps the old value, the bar takes the new one")
check(healthGlide.value == 0 and healthGlide.scripts.OnUpdate ~= nil, "the glide starts at the old value")
local glideClipPoint = harness.fullRow().parent.points[2]
check(glideClipPoint and glideClipPoint[2] == healthGlide.statusBarTexture and glideClipPoint[3] == "BOTTOMRIGHT",
    "full hearts are cut at the glide's edge too")
healthGlide.scripts.OnUpdate(healthGlide, 1)
check(healthGlide.value == 0.5, "after 1 s the glide is halfway")
healthGlide.scripts.OnUpdate(healthGlide, 1.5)
check(healthGlide.value == 1 and healthGlide.scripts.OnUpdate == nil, "after 2 s the glide ends at the new value")
harness.fire("UNIT_MAXHEALTH", "player")
check(rawequal(healthBefore.value, harness.health) and healthGlide.value == 1 and healthGlide.scripts.OnUpdate == nil,
    "a new maximum shows at once")
local powerGlide = powerBar.glide
local oldPower = harness.power
harness.power = harness.secret(150)
harness.fire("UNIT_POWER_FREQUENT", "player", "MANA")
check(rawequal(powerBar.before.value, oldPower) and powerGlide.value == 0, "a mana change glides")
powerGlide.scripts.OnUpdate(powerGlide, 0.5)
harness.fire("UNIT_POWER_FREQUENT", "player", "ENERGY")
check(powerGlide.value == 0.25 and rawequal(powerBar.before.value, oldPower),
    "a change to a power not shown leaves the glide going")
powerGlide.scripts.OnUpdate(powerGlide, 2)
-- The glide lasts as long as the ticks' pace: changes 2.4 s apart make it 2.2 s (averaged with 2);
-- a gap out of 1 to 3 s (a hit in a fight, a long wait) leaves it.
harness.now = 100
harness.health = harness.secret(520)
harness.fire("UNIT_HEALTH", "player")
harness.now = 102.4
harness.health = harness.secret(540)
harness.fire("UNIT_HEALTH", "player")
healthGlide.scripts.OnUpdate(healthGlide, 1.1)
check(math.abs(healthGlide.value - 0.5) < 1e-9, "a tick 2.4 s after the last one: the glide lasts 2.2 s")
healthGlide.scripts.OnUpdate(healthGlide, 1.15)
check(healthGlide.value == 1 and healthGlide.scripts.OnUpdate == nil, "and ends after 2.2 s")
harness.now = 102.6
harness.fire("UNIT_HEALTH", "player")
harness.now = 110
harness.fire("UNIT_HEALTH", "player")
healthGlide.scripts.OnUpdate(healthGlide, 1.1)
check(math.abs(healthGlide.value - 0.5) < 1e-9, "gaps of 0.2 s and 7.4 s leave the glide's pace")
healthGlide.scripts.OnUpdate(healthGlide, 2)

-- Power: 5 rupees on their side, each 20% of it, cut at the power fill's right edge.
local rupeeRow = harness.fullRupeeRow()
check(harness.shownTextures(powerBar, "rupee-empty") == 5, "5 empty rupees")
check(rupeeRow and harness.shownTextures(rupeeRow, "rupee-full") == 5, "5 full rupees")
check(harness.shownTextures(rupeeRow, "rupee-bar-full") == 0, "no rupee bar by default")
check(powerBar.width == 5 * 30 and rupeeRow.width == 5 * 30 and powerBar.height == 16,
    "the power bar spans the 5 rupees on their side")
local fullRupee = harness.texturesNamed(rupeeRow, "rupee-full")[1]
local emptyRupee = harness.texturesNamed(powerBar, "rupee-empty")[1]
check(fullRupee.width == 28 and fullRupee.height == 16 and #fullRupee.texCoord == 8 and #emptyRupee.texCoord == 8,
    "the rupees lie on their side, art turned a quarter turn")
check(harness.texturesNamed(rupeeRow, "rupee-full")[2].points[1][2] == 31, "rupees on their side sit 30 apart")
local rupeeClipPoint = harness.rupeeClip().points[2]
check(rupeeClipPoint and rupeeClipPoint[2] == powerBar.statusBarTexture and rupeeClipPoint[3] == "BOTTOMRIGHT",
    "full rupees are cut at the power fill's right edge")
check(powerBar.color[4] == 0, "the power fill itself is see-through")

-- Mana keeps the blue art; energy has its own gold art; other power types tint grey rupees in the
-- game's color; a secret type counts as mana.
local function tinted(texture)
    return texture.desaturated, texture.vertexColor
end
local function drawnAs(texture, file)
    local color = texture.vertexColor
    local ending = "\\" .. file .. ".png"
    return texture.texture:sub(-#ending) == ending and not texture.desaturated
        and color[1] == 1 and color[2] == 1 and color[3] == 1
end
check(drawnAs(fullRupee, "rupee-full") and drawnAs(emptyRupee, "rupee-empty"), "mana rupees are blue")
harness.setPowerType(Enum.PowerType.Rage, "RAGE")
local desaturated, color = tinted(fullRupee)
check(desaturated and color[1] == 1 and color[3] == 0 and fullRupee.texture:find("rupee%-full%.png$"),
    "rage tints the blue rupees red")
desaturated, color = tinted(emptyRupee)
check(desaturated and color[3] == 0, "rage tints the empty rupees too")
harness.setPowerType(Enum.PowerType.Energy, "ENERGY")
check(drawnAs(fullRupee, "rupee-full-energy") and drawnAs(emptyRupee, "rupee-empty-energy"),
    "energy shows its own gold rupees, full and empty")
local goldCoin = WayfarerUIPurse.textures[1]
local function coinIs(file)
    local ending = "\\" .. file .. ".png"
    return goldCoin.texture:sub(-#ending) == ending
end
check(coinIs("coin-gold"), "the gold coin in the warm gold by default")
harness.setOption("goldShade", 2)
check(drawnAs(fullRupee, "rupee-full-energy-amber") and drawnAs(emptyRupee, "rupee-empty-energy-amber")
    and coinIs("coin-gold-amber"), "Gold shade 2: amber energy rupees and gold coin")
harness.setOption("goldShade", 3)
check(drawnAs(fullRupee, "rupee-full-energy-pale") and coinIs("coin-gold-pale"),
    "Gold shade 3: pale gold")
harness.setOption("goldShade", 7)
check(drawnAs(fullRupee, "rupee-full-energy") and coinIs("coin-gold"), "an unknown shade shows the warm gold")
harness.setOption("goldShade", 1)
check(not harness.manaBar().shown, "no mana row for a class without forms")
harness.setOption("rupees", 3)
check(harness.shownTextures(rupeeRow, "rupee-full") == 3 and harness.shownTextures(powerBar, "rupee-empty") == 3,
    "3 rupees after the setting goes to 3, the extra ones hidden")
harness.setOption("rupees", 5)
check(drawnAs(harness.texturesNamed(rupeeRow, "rupee-full-energy")[5], "rupee-full-energy")
    and harness.shownTextures(rupeeRow, "rupee-full") == 5, "back to 5 rupees, in the energy gold")
harness.setOption("rupees", 10)
check(WayfarerUIDB.rupees == 5 and harness.shownTextures(rupeeRow, "rupee-full") == 5,
    "10 rupees saved by an earlier build come back as 5")

-- A druid in cat form: mana keeps its place, energy lines up with the hearts' end.
harness.class = "DRUID"
harness.setPowerType(Enum.PowerType.Mana, "MANA")
harness.setPowerType(Enum.PowerType.Energy, "ENERGY")
local manaBar = harness.manaBar()
check(manaBar.shown and manaBar.points[1][4] == 4 and powerBar.points[1][4] == 4 + 10 * 32 - 8 - 5 * 30,
    "mana rupees at their place, energy rupees ending with the hearts")
check(rawequal(manaBar.value, harness.mana) and rawequal(manaBar.maximum, harness.maxMana),
    "the mana row gets the secret mana values")
harness.mana = harness.secret(50)
harness.fire("UNIT_POWER_FREQUENT", "player", "MANA")
check(rawequal(manaBar.value, harness.mana), "a mana change reaches the mana row")
local manaRupee = harness.texturesNamed(manaBar, "rupee-empty")[1]
check(manaRupee and not manaRupee.desaturated and harness.shownTextures(manaBar, "rupee-empty") == 5,
    "the mana row stays blue")
harness.setOption("hearts", 5)
check(powerBar.points[1][4] == 4 + 5 * 30 + 12, "short hearts: energy comes right after mana")
harness.setOption("hearts", 10)
harness.setOption("rupeeBar", true)
local halfBar = (10 * 32 - 8 - 12) / 2
check(manaBar.width == halfBar and powerBar.width == halfBar and powerBar.points[1][4] == 4 + halfBar + 12,
    "rupee bars: half the hearts each")
harness.setOption("rupeeBar", false)
harness.setPowerType(Enum.PowerType.Mana, "MANA")
check(not manaBar.shown and powerBar.points[1][4] == 4, "back to mana: one row at its place")
harness.class = "PRIEST"
harness.setPowerType(Enum.PowerType.Energy, "ENERGY")
harness.setPowerType(harness.secret(3), harness.secret("ENERGY"))
desaturated, color = tinted(fullRupee)
check(not desaturated and color[3] == 1, "a secret power type shows blue rupees")

-- Upright rupees.
harness.setOption("uprightRupees", true)
check(powerBar.width == 5 * 18 and rupeeRow.width == 5 * 18 and rupeeRow.height == 28, "upright rupees make a narrower, taller row")
check(fullRupee.width == 16 and fullRupee.height == 28 and #fullRupee.texCoord == 4 and #emptyRupee.texCoord == 4,
    "upright rupees show the art as drawn")
local secondRupee = harness.texturesNamed(rupeeRow, "rupee-full")[2]
check(#secondRupee.points == 1 and secondRupee.points[1][2] == 19, "upright rupees sit 18 apart")
harness.setOption("uprightRupees", false)

-- Rupee bar: one long rupee as wide as the hearts (less 8), its ends keep their shape.
harness.setOption("rupeeBar", true)
check(harness.shownTextures(rupeeRow, "rupee-full") == 0 and harness.shownTextures(powerBar, "rupee-empty") == 0,
    "the rupee bar hides the rupees")
check(harness.shownTextures(rupeeRow, "rupee-bar-full") == 3 and harness.shownTextures(powerBar, "rupee-bar-empty") == 3,
    "the rupee bar shows in three parts")
check(powerBar.width == 10 * 32 - 8 and powerBar.height == 16, "the rupee bar spans the hearts")
local barParts = harness.texturesNamed(rupeeRow, "rupee-bar-full")
check(barParts[1].width == 12 and barParts[2].width == 10 * 32 - 8 - 24 and barParts[3].width == 12
    and barParts[3].points[#barParts[3].points][2] == 10 * 32 - 8 - 12, "the bar ends stay 12 wide, the middle stretches")
check(barParts[2].desaturated == false, "the rupee bar is blue for mana")
harness.setOption("rupeeBar", false)
check(harness.shownTextures(rupeeRow, "rupee-full") == 5 and harness.shownTextures(rupeeRow, "rupee-bar-full") == 0,
    "turning the rupee bar off brings the rupees back")

-- Heart count and scale.
harness.setOption("hearts", 5)
check(harness.shownTextures(hearts, "heart-empty") == 5 and harness.shownTextures(harness.fullRow(), "heart-full") == 5,
    "5 hearts after the setting drops to 5")
check(healthBar.width == 5 * 32, "the health bar spans the 5 hearts")
harness.setOption("hearts", 12)
check(harness.shownTextures(hearts, "heart-empty") == 12, "12 hearts after the setting goes up to 12")
harness.setOption("scale", 1.5)
check(hearts.scale == 1.5, "scale reaches the hearts")

-- Purse: money in its two largest coins and free slots, updated on the game's events.
-- Textures in creation order: first coin, second coin, bag; font strings the same.
local purse = WayfarerUIPurse
local function purseShows(firstText, firstCoin, secondText, secondCoin)
    local firstIcon, secondIcon = purse.textures[1], purse.textures[2]
    local first, second = purse.fontStrings[1], purse.fontStrings[2]
    if first.text ~= firstText or not (firstIcon.shown and firstIcon.texture:find(firstCoin, 1, true)) then return false end
    if secondText then
        return second.shown and second.text == secondText and secondIcon.shown
            and secondIcon.texture:find(secondCoin, 1, true) ~= nil
    end
    return not second.shown and not secondIcon.shown
end
-- Is this region anchored right after that one?
local function after(region, previous) return region.points[1][2] == previous end
check(purseShows("1,234", "coin-gold", "56", "coin-silver") and purse.fontStrings[3].text == 17,
    "the purse shows gold, silver and free slots")
check(after(purse.textures[1], purse.fontStrings[1]) and after(purse.fontStrings[2], purse.textures[1])
    and after(purse.textures[2], purse.fontStrings[2]), "each number reads before its coin")
check(after(purse.textures[3], purse.textures[2]) and after(purse.fontStrings[3], purse.textures[3]),
    "the bag icon reads before its number")
harness.money, harness.freeSlots = 25000, 3
harness.fire("PLAYER_MONEY")
check(purseShows("2", "coin-gold", "50", "coin-silver"), "money changes reach the purse")
harness.money = 10000
harness.fire("PLAYER_MONEY")
check(purseShows("1", "coin-gold", "0", "coin-silver"), "from 1 gold, the purse shows gold and silver")
harness.money = 9999
harness.fire("PLAYER_MONEY")
check(purseShows("99", "coin-silver", "99", "coin-copper"), "under 1 gold, the purse shows silver and copper")
harness.money = 100
harness.fire("PLAYER_MONEY")
check(purseShows("1", "coin-silver", "0", "coin-copper"), "from 1 silver, the purse shows silver and copper")
harness.money = 99
harness.fire("PLAYER_MONEY")
check(purseShows("99", "coin-copper") and after(purse.textures[3], purse.textures[1]),
    "under 1 silver, the purse shows copper only, the bag right after it")
harness.money = 0
harness.fire("PLAYER_MONEY")
check(purseShows("0", "coin-copper"), "no money shows 0 copper")
harness.fire("BAG_UPDATE_DELAYED")
check(purse.fontStrings[3].text == 3, "bag changes reach the purse")
local numbersReadable = true
for _, text in ipairs(purse.fontStrings) do
    numbersReadable = numbersReadable and text.fontSize == 14 and text.fontFlags == "OUTLINE"
end
check(numbersReadable, "purse numbers are 14 with an outline")
harness.money = 25000
harness.setOption("coinIconsFirst", true)
check(after(purse.fontStrings[1], purse.textures[1]) and after(purse.textures[2], purse.fontStrings[1])
    and after(purse.fontStrings[2], purse.textures[2]), "Coin icons first: each coin before its number")
check(after(purse.textures[3], purse.fontStrings[2]), "Coin icons first: the bag follows the last number")
harness.setOption("bagIconLast", true)
check(after(purse.fontStrings[3], purse.fontStrings[2]) and after(purse.textures[3], purse.fontStrings[3]),
    "Bag icon last: the bag after its number")
harness.setOption("coinIconsFirst", false)
harness.setOption("bagIconLast", false)
local cord = purse.textures[4]
check(cord.texture:find("bag-cord.png", 1, true) and cord.vertexColor[1] == 0.56 and cord.vertexColor[3] == 0.72,
    "the bag cord is purple by default")
harness.setOption("cordColor", 2)
check(cord.vertexColor[1] == 0.82 and cord.vertexColor[2] == 0.10, "Cord color 2: red")
harness.setOption("cordColor", 9)
check(cord.vertexColor[1] == 0.56, "an unknown cord color shows purple")
harness.setOption("cordColor", 1)
local function bagIs(file)
    local ending = "\\" .. file .. ".png"
    return purse.textures[3].texture:sub(-#ending) == ending
end
check(bagIs("bag"), "the bag has a rounded top by default")
harness.setOption("ruffledBag", true)
check(bagIs("bag-ruffle"), "Ruffled bag: the ruffled bag")
harness.setOption("ruffledBag", false)
check(bagIs("bag"), "Ruffled bag off: the rounded bag again")
check(purse.scale == 1, "the purse is drawn at the picked text size")

-- Game player frame on: the frame comes back, the hearts go.
harness.setOption("gamePlayerFrame", true)
check(PlayerFrame.parent == UIParent, "the player frame is back under its own parent")
check(not hearts.shown and next(hearts.events) == nil, "hidden hearts listen to no events")

-- In a fight the secure player frame waits for the fight's end.
harness.setCombat(true)
harness.setOption("gamePlayerFrame", false)
check(PlayerFrame.parent == UIParent, "in a fight the player frame stays")
check(hearts.shown, "the hearts show right away, even in a fight")
harness.setCombat(false)
check(PlayerFrame.parent ~= UIParent, "after the fight the player frame is hidden")

-- Edit Mode: boxes show while it is open; a drag is saved for the active layout.
local box = harness.drag(hearts, "TOPLEFT", "TOPLEFT", 400, -300)
check(not box.shown, "the move box is hidden outside Edit Mode")
harness.editMode(true)
check(box.shown, "Edit Mode shows the move box")
harness.editMode(false)
check(not box.shown, "leaving Edit Mode hides the move box")
local saved = WayfarerUIDB.positions["Artisan Wide"].hearts
check(saved[1] == "TOPLEFT" and saved[3] == 400 and saved[4] == -300, "the dragged position is saved for the layout")
harness.setLayout("Artisan Gamepad")
check(hearts.points[1][4] == 16 and hearts.points[1][5] == -16, "another layout puts the hearts at the default spot")
harness.setLayout("Artisan Wide")
check(hearts.points[1][4] == 400 and hearts.points[1][5] == -300, "back to the first layout puts them where they were dragged")
check(WayfarerUIDB.positions.default == nil and WayfarerUIDB.positions["Artisan Wide"].purse[3] == 360,
    "positions saved under default move to the layout in use")
check(WayfarerUIPurse.points[1][1] == "LEFT" and WayfarerUIPurse.points[1][4] == 360, "the moved purse keeps its spot")
harness.setLayout("Artisan Gamepad")
check(WayfarerUIPurse.points[1][1] == "BOTTOMLEFT" and WayfarerUIPurse.points[1][4] == 16,
    "a layout with no saved spot puts the purse at the bottom left")

-- Snapping, as the game's Edit Mode: our frames (with a key), the game's frames, the grid; 8 px range.
local snapMove = harness.addon.SnapMove
local function rectangle(left, bottom, right, top) return { left = left, bottom = bottom, right = right, top = top } end
local dropped = rectangle(100, 100, 200, 150)
local moveX, moveY, stuckTo = snapMove(dropped, { { rectangle = rectangle(205, 100, 305, 150), key = "hearts" } })
check(moveX == 5 and moveY == 0 and stuckTo == "hearts", "dropped 5 px left of our frame: it snaps edge to edge and sticks")
moveX, moveY, stuckTo = snapMove(dropped, { { rectangle = rectangle(103, 154, 203, 200), key = "hearts" } })
check(moveX == 3 and moveY == 4 and stuckTo == "hearts", "dropped just under our frame: lined up, edge to edge, stuck")
moveX, moveY, stuckTo = snapMove(dropped, { { rectangle = rectangle(230, 100, 330, 150), key = "hearts" } })
check(moveX == 0 and moveY == 0 and stuckTo == nil, "30 px away: no snap")
moveX, moveY, stuckTo = snapMove(dropped, { { rectangle = rectangle(206, 100, 300, 150) } })
check(moveX == 6 and stuckTo == nil, "a game frame: snaps, never sticks")
moveX, moveY, stuckTo = snapMove(dropped, { { rectangle = rectangle(102, 300, 202, 350), key = "hearts" } })
check(moveX == 0 and moveY == 0, "far above: no left edge line-up")
moveX, moveY = snapMove(rectangle(96, 100, 196, 150), {}, { xs = { 0, 100 }, ys = { 97 } })
check(moveX == 4 and moveY == -3, "the grid: edges snap to its lines")

-- Selecting a box and the arrow keys: 1 px, 10 with Shift; other keys go on to the game.
harness.editMode(true)
local heartsBox, purseBox = box, nil
for _, candidate in ipairs(harness.frames) do
    if candidate.parent == WayfarerUIPurse and candidate.scripts.OnDragStart then purseBox = candidate end
end
heartsBox.scripts.OnMouseDown(heartsBox)
check(heartsBox.keyboard and not purseBox.keyboard, "a click selects a box: it takes the arrow keys")
local startX = hearts.points[1][4]
heartsBox.scripts.OnKeyDown(heartsBox, "RIGHT")
check(hearts.points[#hearts.points][4] == startX + 1 and heartsBox.propagate == false, "right arrow: 1 px")
harness.shift = true
heartsBox.scripts.OnKeyDown(heartsBox, "UP")
harness.shift = false
local position = WayfarerUIDB.positions["Artisan Gamepad"].hearts
check(position[3] == startX + 1 and position[4] == hearts.points[#hearts.points][5] and position[4] == -16 + 10,
    "Shift+up: 10 px, saved")
heartsBox.scripts.OnKeyDown(heartsBox, "M")
check(heartsBox.propagate == true, "other keys go on to the game")
purseBox.scripts.OnMouseDown(purseBox)
check(purseBox.keyboard and not heartsBox.keyboard, "selecting the other box unselects the first")
EditModeManagerFrame:SelectSystem()
check(not purseBox.keyboard, "selecting a game frame unselects ours")

-- Dropped against the hearts, the purse sticks to them; dragged away, it comes loose.
hearts.rect = { 400, 700, 320, 50 }
WayfarerUIPurse.rect = { 403, 655, 160, 40 }
harness.drag(WayfarerUIPurse, "TOPLEFT", "TOPLEFT", 0, 0)
local pursePosition = WayfarerUIDB.positions["Artisan Gamepad"].purse
check(pursePosition[5] == "hearts" and WayfarerUIPurse.points[1][2] == hearts
    and WayfarerUIPurse.points[1][4] == 0 and WayfarerUIPurse.points[1][5] == -50,
    "dropped under the hearts: the purse sticks to them, lined up")
harness.setLayout("Artisan Wide")
harness.setLayout("Artisan Gamepad")
check(WayfarerUIPurse.points[1][2] == hearts, "the purse stays stuck to the hearts after a layout change")
WayfarerUIPurse.rect = { 900, 300, 160, 40 }
harness.drag(WayfarerUIPurse, "TOPLEFT", "TOPLEFT", 0, 0)
check(WayfarerUIDB.positions["Artisan Gamepad"].purse[5] == nil and WayfarerUIPurse.points[1][2] == UIParent,
    "dragged away: the purse comes loose")
harness.snap = false
WayfarerUIPurse.rect = { 403, 655, 160, 40 }
harness.drag(WayfarerUIPurse, "TOPLEFT", "TOPLEFT", 0, 0)
check(WayfarerUIDB.positions["Artisan Gamepad"].purse[5] == nil, "the game's Snap off: no snapping, no sticking")
harness.snap = true
harness.editMode(false)
check(not heartsBox.keyboard and not purseBox.keyboard, "leaving Edit Mode unselects")

-- The interact prompt: off by default; on, next to what the controller can interact with.
local prompt = WayfarerUIInteractPrompt
local promptWord = prompt.fontStrings[1]
local promptButton
for _, frame in ipairs(harness.frames) do
    if frame.parent == prompt and rawget(frame, "inputKey") then promptButton = frame end
end
local namePlate = harness.namePlate()
harness.interact = { inRange = true, cursor = "Pickup", namePlate = namePlate }
harness.fire("PLAYER_SOFT_INTERACT_CHANGED")
check(WayfarerUIDB.interactPrompt == false and not prompt.shown, "interact prompt: off by default")
WayfarerUIDB.interactPrompt = true
harness.addon.RefreshInteractPrompt()
check(prompt.shown and promptWord.text == "Talk" and promptButton and promptButton.inputKey == "PAD3",
    "interact prompt: an NPC in reach (the game's Pickup cursor) shows the game's interact button (left face) and Talk")
check(prompt.points[1][1] == "LEFT" and prompt.points[1][2] == namePlate and prompt.points[1][3] == "CENTER"
    and prompt.points[1][5] < 0, "interact prompt: beside the NPC body, under its nameplate")
check(namePlate.UnitFrame.SoftTargetFrame.alpha == 0, "interact prompt: the game's icon on the nameplate is hidden")
local fadingEnd = false
for _, texture in ipairs(prompt.textures) do
    local gradient = rawget(texture, "gradient")
    if gradient and gradient[2].a == 1 and gradient[3].a == 0 then fadingEnd = true end
end
check(fadingEnd, "interact prompt: its end fades away")
harness.interact = { inRange = true, cursor = "Mine", object = true }
harness.fire("PLAYER_SOFT_INTERACT_CHANGED")
check(prompt.shown and promptWord.text == "Mine" and prompt.points[1][2] == UIParent,
    "interact prompt: a vein with no nameplate: Mine, at the fixed spot")
check(namePlate.UnitFrame.SoftTargetFrame.alpha == 1, "interact prompt: the NPC left, its game icon is back")
local veinPlate = harness.namePlate()
harness.interact.namePlate = veinPlate
harness.addon.RefreshInteractPrompt()
WayfarerUIDB.interactPrompt = false
harness.addon.RefreshInteractPrompt()
check(not prompt.shown and veinPlate.UnitFrame.SoftTargetFrame.alpha == 1, "interact prompt: turned off, the game's icon is back")
WayfarerUIDB.interactPrompt = true
harness.interact.namePlate = nil
harness.interact.cursor = "SomethingNew"
harness.addon.RefreshInteractPrompt()
check(promptWord.text == "Interact", "interact prompt: an unknown cursor reads Interact")
harness.interact = { inRange = true, cursor = "Skin", dead = true }
harness.addon.RefreshInteractPrompt()
check(promptWord.text == "Skin", "interact prompt: a dead beast reads its cursor, Skin")
harness.interact.loot = true
harness.addon.RefreshInteractPrompt()
check(promptWord.text == "Loot", "interact prompt: lootable reads Loot")
harness.interact.inRange = false
harness.addon.RefreshInteractPrompt()
check(not prompt.shown, "interact prompt: out of reach, hidden")
harness.interact.inRange = true
GamepadMainActionBarFrame.shown = false
harness.addon.RefreshInteractPrompt()
check(not prompt.shown, "interact prompt: hidden without the controller action bars")
GamepadMainActionBarFrame.shown = true
harness.interact = nil
harness.addon.RefreshInteractPrompt()
check(not prompt.shown, "interact prompt: nothing to interact with, hidden")

-- The walk map moved to Vagrant Maps: its old settings leave the saved settings.
WayfarerUIDB.walkMap, WayfarerUIDB.zoneMapSize = true, 1.5
harness.addon.Settings()
check(WayfarerUIDB.walkMap == nil and WayfarerUIDB.zoneMapSize == nil, "walk map: its old settings are gone")

-- Rupee nameplates: off by default, the game's nameplates untouched.
check(WayfarerUIDB.nameplates == false and WayfarerUIDB.nameplateRupees == false
    and WayfarerUIDB.battlegroundClassColors == false, "nameplates: off by default")
harness.units.nameplate1 = { reaction = 2 }
local _, enemyBar = harness.gameNamePlate("nameplate1")
harness.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
check(harness.nameplateArt(enemyBar) == nil and enemyBar.statusBarTexture.alpha == 1,
    "nameplates: off, the game's bar as it is")

-- On: the game's bar art goes see-through; our full art is cut at its fill's right edge.
harness.setOption("nameplates", true)
local artFrame, fullRow, nameplateClip = harness.nameplateArt(enemyBar)
check(artFrame and artFrame.shown and fullRow, "nameplates: on, the rupee art on the game's bar")
check(enemyBar.statusBarTexture.alpha == 0 and enemyBar.bgTexture.alpha == 0 and enemyBar.deselectedOverlay.alpha == 0,
    "nameplates: the game's bar art is see-through")
local nameplateClipPoint = nameplateClip.points[2]
check(nameplateClipPoint[2] == enemyBar.statusBarTexture and nameplateClipPoint[3] == "BOTTOMRIGHT",
    "nameplates: the full art is cut at the game's fill")
local function fullBarPart(bar) return harness.texturesNamed(select(2, harness.nameplateArt(bar)), "rupee-bar-full")[1] end
local function colored(texture, color, shade)
    local vertex = texture.vertexColor
    local function near(a, b) return math.abs(a - b) < 0.001 end
    return near(vertex[1], color.r * shade) and near(vertex[2], color.g * shade) and near(vertex[3], color.b * shade)
end
local enemyPart = fullBarPart(enemyBar)
check(enemyPart and enemyPart.shown and enemyPart.height == 10 and enemyPart.width == 7.5,
    "nameplates: one long rupee, its ends 3/4 as wide as the bar is high")
check(enemyPart.desaturated and colored(enemyPart, PowerBarColor.RAGE, 0.6),
    "nameplates: an enemy in the rage red, darker when not the target")
enemyBar.isTarget = true
enemyBar:UpdateSelectionBorder()
check(colored(enemyPart, PowerBarColor.RAGE, 1), "nameplates: the target at full brightness")

-- Neutral: the energy gold art, in the gold shade.
harness.units.nameplate2 = { reaction = 4 }
local _, neutralBar = harness.gameNamePlate("nameplate2")
harness.fire("NAME_PLATE_UNIT_ADDED", "nameplate2")
local neutralPart = harness.texturesNamed(select(2, harness.nameplateArt(neutralBar)), "rupee-bar-full-energy")[1]
check(neutralPart and not neutralPart.desaturated, "nameplates: neutral in the energy gold art")
harness.setOption("goldShade", 2)
check(neutralPart.texture:find("rupee-bar-full-energy-amber.png", 1, true), "nameplates: neutral follows the gold shade")
harness.setOption("goldShade", 1)

-- Friendly: NPCs green, players in their class color; enemy players red, but class colored in
-- battlegrounds with the option on.
harness.units.nameplate3 = { reaction = 5, friend = true }
harness.units.nameplate4 = { reaction = 5, friend = true, player = true, class = "MAGE" }
harness.units.nameplate5 = { reaction = 1, player = true, class = "WARRIOR" }
local _, friendBar = harness.gameNamePlate("nameplate3")
local _, friendPlayerBar = harness.gameNamePlate("nameplate4")
local _, enemyPlayerBar = harness.gameNamePlate("nameplate5")
for index = 3, 5 do harness.fire("NAME_PLATE_UNIT_ADDED", "nameplate" .. index) end
check(colored(fullBarPart(friendBar), FACTION_BAR_COLORS[5], 0.6), "nameplates: a friendly NPC is green")
check(colored(fullBarPart(friendPlayerBar), RAID_CLASS_COLORS.MAGE, 0.6), "nameplates: a friendly player in class color")
check(colored(fullBarPart(enemyPlayerBar), PowerBarColor.RAGE, 0.6), "nameplates: an enemy player is red")
harness.instanceType = "pvp"
harness.setOption("battlegroundClassColors", true)
check(colored(fullBarPart(enemyPlayerBar), RAID_CLASS_COLORS.WARRIOR, 0.6),
    "nameplates: battleground class colors, an enemy player in class color")
harness.instanceType = "none"
harness.addon.RefreshNameplates()
check(colored(fullBarPart(enemyPlayerBar), PowerBarColor.RAGE, 0.6), "nameplates: out of battlegrounds, red again")
harness.setOption("battlegroundClassColors", false)

-- The game's color update (a new faction, death, tapping) recolors ours; a secret reaction counts as hostile.
harness.units.nameplate3.reaction = harness.secret(5)
CompactUnitFrame_UpdateHealthColor(friendBar.parent.parent)
check(colored(fullBarPart(friendBar), PowerBarColor.RAGE, 0.6), "nameplates: a secret reaction shows red")
harness.units.nameplate3.dead = true
CompactUnitFrame_UpdateHealthColor(friendBar.parent.parent)
check(colored(fullBarPart(friendBar), { r = 0.5, g = 0.5, b = 0.5 }, 0.6), "nameplates: a dead unit is grey")

-- Nameplate row: 5 rupees on their side, each a fifth of the bar.
harness.setOption("nameplateRupees", true)
local _, enemyFullRow = harness.nameplateArt(enemyBar)
local nameplateRupee = harness.texturesNamed(enemyFullRow, "rupee-full")[5]
check(harness.shownTextures(enemyFullRow, "rupee-full") == 5 and not fullBarPart(enemyBar).shown,
    "nameplate row: 5 rupees, no long rupee")
check(nameplateRupee.width == 20 and nameplateRupee.height == 10 and nameplateRupee.points[1][2] == 89,
    "nameplate row: each rupee 20 wide, 22 apart")
enemyBar.width = 220
enemyBar.hooks.OnSizeChanged()
check(nameplateRupee.width == 42, "nameplate row: a resized nameplate lays the rupees out again")
harness.setOption("nameplateRupees", false)

-- Forbidden nameplates (friendly ones in dungeons) are left to the game.
harness.units.nameplate6 = { reaction = 5, friend = true }
local _, forbiddenBar = harness.gameNamePlate("nameplate6", true)
harness.fire("NAME_PLATE_UNIT_ADDED", "nameplate6")
check(harness.nameplateArt(forbiddenBar) == nil, "nameplates: a forbidden nameplate is left alone")

-- Heals, absorb shields and heal absorbs: the game places its pieces (see-through); each cuts a
-- tinted copy of the full art, shown while the game's piece is.
local function pieceClip(gameTexture)
    for _, frame in ipairs(harness.frames) do
        local point = rawget(frame, "clipsChildren") and frame.points[1]
        if point and point[2] == gameTexture then return frame end
    end
end
local function pieceFullPart(clip)
    for _, frame in ipairs(harness.frames) do
        if frame.parent == clip then return harness.texturesNamed(frame, "rupee-bar-full")[1], frame end
    end
end
local healClip = pieceClip(enemyBar.myHealPrediction)
local healPart, healRow = pieceFullPart(healClip)
check(healClip and healClip.points[2][2] == enemyBar.myHealPrediction and healClip.points[2][3] == "BOTTOMRIGHT",
    "heal prediction: our copy is cut to the game's piece")
check(enemyBar.myHealPrediction.alpha == 0 and enemyBar.totalAbsorbOverlay.alpha == 0,
    "heal prediction: the game's pieces are see-through")
check(not healClip.shown, "heal prediction: hidden while the game's piece is")
enemyBar.myHealPrediction.shown, enemyBar.totalAbsorb.shown, enemyBar.myHealAbsorb.shown = true, true, true
enemyBar.overAbsorbGlow.shown = true
CompactUnitFrame_UpdateHealPrediction(enemyBar.parent.parent)
check(healClip.shown and healPart.desaturated and colored(healPart, { r = 0, g = 0.659, b = 0.608 }, 1)
    and healRow.alpha == 0.75, "heal prediction: shown in the game's heal green, a little see-through")
local absorbPart = pieceFullPart(pieceClip(enemyBar.totalAbsorb))
check(pieceClip(enemyBar.totalAbsorb).shown and colored(absorbPart, { r = 0.9, g = 0.93, b = 1 }, 1),
    "absorb shield: a white rupee")
local healAbsorbPart = pieceFullPart(pieceClip(enemyBar.myHealAbsorb))
check(colored(healAbsorbPart, { r = 0.35, g = 0.12, b = 0.45 }, 1), "heal absorb: dark purple")
check(not pieceClip(enemyBar.otherHealPrediction).shown, "heal prediction: others' heals hidden with the game's")
local glowCopy
for _, frame in ipairs(harness.frames) do
    for _, texture in ipairs(frame.textures) do
        if rawget(texture, "allPoints") == enemyBar.overAbsorbGlow then glowCopy = texture end
    end
end
check(glowCopy and glowCopy.shown and glowCopy.blendMode == "ADD" and glowCopy.texture == enemyBar.overAbsorbGlow.texture,
    "over-absorb glow: copied above our art")
enemyBar.overAbsorbGlow.shown = false
CompactUnitFrame_UpdateHealPrediction(enemyBar.parent.parent)
check(not glowCopy.shown, "over-absorb glow: hidden with the game's")

-- Off: our art hides, the game's art comes back as it was.
harness.setOption("nameplates", false)
check(not harness.nameplateArt(enemyBar).shown and enemyBar.statusBarTexture.alpha == 1
    and enemyBar.bgTexture.alpha == 0.8 and enemyBar.deselectedOverlay.alpha == 1 and enemyBar.myHealPrediction.alpha == 1,
    "nameplates: off again, the game's bar art back")

if failures > 0 then
    print(failures .. " test(s) failed")
    os.exit(1)
end
print("all tests passed")
