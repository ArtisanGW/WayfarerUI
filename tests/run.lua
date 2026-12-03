-- Hearts & Rupees, with stand-ins for the game.
-- From the repo root: tests/run_both.sh (or luajit tests/run.lua)
local harness = dofile("tests/stub.lua")
local failures = 0
local function check(condition, message)
    if condition then print("ok   " .. message) else failures = failures + 1; print("FAIL " .. message) end
end

harness.money, harness.freeSlots = 12345678, 17
-- Saved by an earlier build that couldn't read the layout name.
HeartsAndRupeesDB = { positions = { default = { purse = { "LEFT", "LEFT", 360, -82 } } } }
harness.load()

-- Defaults.
check(HeartsAndRupeesDB.gamePlayerFrame == false and HeartsAndRupeesDB.hearts == 10 and HeartsAndRupeesDB.scale == 1
    and HeartsAndRupeesDB.textSize == 12 and HeartsAndRupeesDB.rupeeBar == false and HeartsAndRupeesDB.rupees == 5
    and HeartsAndRupeesDB.uprightRupees == false and HeartsAndRupeesDB.coinIconsFirst == false and HeartsAndRupeesDB.bagIconLast == false and HeartsAndRupeesDB.goldShade == 1
    and HeartsAndRupeesDB.cordColor == 1 and HeartsAndRupeesDB.ruffledBag == false,
    "defaults: hearts on, 10 hearts, 5 rupees on their side, scale 100%, text 12")

-- The game's player frame goes under a hidden frame; the hearts show.
local hearts = harness.hearts()
check(PlayerFrame.parent ~= UIParent and PlayerFrame.parent.shown == false, "the player frame is under a hidden frame")
check(hearts and hearts.shown, "the hearts show")
check(hearts.strata == "HIGH", "the hearts draw in front of MEDIUM windows")
check(HeartsAndRupeesPurse.strata == "LOW", "the purse draws behind MEDIUM windows")
check(harness.shownTextures(hearts, "heart-empty") == 10, "10 empty hearts")
check(harness.shownTextures(harness.fullRow(), "heart-full") == 10, "10 full hearts")
-- The game finds a PNG only by its full name: with no extension it looks for .blp/.tga.
local allNamed = true
for _, frame in ipairs({ hearts, harness.fullRow(), HeartsAndRupeesPurse }) do
    for _, texture in ipairs(frame.textures) do
        local file = rawget(texture, "texture")
        if file and file:find("HeartsAndRupees", 1, true) and not file:find("%.png$") then allNamed = false end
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
local goldCoin = HeartsAndRupeesPurse.textures[1]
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
check(HeartsAndRupeesDB.rupees == 5 and harness.shownTextures(rupeeRow, "rupee-full") == 5,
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
local purse = HeartsAndRupeesPurse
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
local saved = HeartsAndRupeesDB.positions["Artisan Wide"].hearts
check(saved[1] == "TOPLEFT" and saved[3] == 400 and saved[4] == -300, "the dragged position is saved for the layout")
harness.setLayout("Artisan Gamepad")
check(hearts.points[1][4] == 16 and hearts.points[1][5] == -16, "another layout puts the hearts at the default spot")
harness.setLayout("Artisan Wide")
check(hearts.points[1][4] == 400 and hearts.points[1][5] == -300, "back to the first layout puts them where they were dragged")
check(HeartsAndRupeesDB.positions.default == nil and HeartsAndRupeesDB.positions["Artisan Wide"].purse[3] == 360,
    "positions saved under default move to the layout in use")
check(HeartsAndRupeesPurse.points[1][1] == "LEFT" and HeartsAndRupeesPurse.points[1][4] == 360, "the moved purse keeps its spot")
harness.setLayout("Artisan Gamepad")
check(HeartsAndRupeesPurse.points[1][1] == "BOTTOMLEFT" and HeartsAndRupeesPurse.points[1][4] == 16,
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
    if candidate.parent == HeartsAndRupeesPurse and candidate.scripts.OnDragStart then purseBox = candidate end
end
heartsBox.scripts.OnMouseDown(heartsBox)
check(heartsBox.keyboard and not purseBox.keyboard, "a click selects a box: it takes the arrow keys")
local startX = hearts.points[1][4]
heartsBox.scripts.OnKeyDown(heartsBox, "RIGHT")
check(hearts.points[#hearts.points][4] == startX + 1 and heartsBox.propagate == false, "right arrow: 1 px")
harness.shift = true
heartsBox.scripts.OnKeyDown(heartsBox, "UP")
harness.shift = false
local position = HeartsAndRupeesDB.positions["Artisan Gamepad"].hearts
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
HeartsAndRupeesPurse.rect = { 403, 655, 160, 40 }
harness.drag(HeartsAndRupeesPurse, "TOPLEFT", "TOPLEFT", 0, 0)
local pursePosition = HeartsAndRupeesDB.positions["Artisan Gamepad"].purse
check(pursePosition[5] == "hearts" and HeartsAndRupeesPurse.points[1][2] == hearts
    and HeartsAndRupeesPurse.points[1][4] == 0 and HeartsAndRupeesPurse.points[1][5] == -50,
    "dropped under the hearts: the purse sticks to them, lined up")
harness.setLayout("Artisan Wide")
harness.setLayout("Artisan Gamepad")
check(HeartsAndRupeesPurse.points[1][2] == hearts, "the purse stays stuck to the hearts after a layout change")
HeartsAndRupeesPurse.rect = { 900, 300, 160, 40 }
harness.drag(HeartsAndRupeesPurse, "TOPLEFT", "TOPLEFT", 0, 0)
check(HeartsAndRupeesDB.positions["Artisan Gamepad"].purse[5] == nil and HeartsAndRupeesPurse.points[1][2] == UIParent,
    "dragged away: the purse comes loose")
harness.snap = false
HeartsAndRupeesPurse.rect = { 403, 655, 160, 40 }
harness.drag(HeartsAndRupeesPurse, "TOPLEFT", "TOPLEFT", 0, 0)
check(HeartsAndRupeesDB.positions["Artisan Gamepad"].purse[5] == nil, "the game's Snap off: no snapping, no sticking")
harness.snap = true
harness.editMode(false)
check(not heartsBox.keyboard and not purseBox.keyboard, "leaving Edit Mode unselects")

-- The interact prompt: off by default; on, next to what the controller can interact with.
local prompt = HeartsAndRupeesInteractPrompt
local promptWord = prompt.fontStrings[1]
local promptButton
for _, frame in ipairs(harness.frames) do
    if frame.parent == prompt and rawget(frame, "inputKey") then promptButton = frame end
end
local namePlate = harness.namePlate()
harness.interact = { inRange = true, cursor = "Pickup", namePlate = namePlate }
harness.fire("PLAYER_SOFT_INTERACT_CHANGED")
check(HeartsAndRupeesDB.interactPrompt == false and not prompt.shown, "interact prompt: off by default")
HeartsAndRupeesDB.interactPrompt = true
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
HeartsAndRupeesDB.interactPrompt = false
harness.addon.RefreshInteractPrompt()
check(not prompt.shown and veinPlate.UnitFrame.SoftTargetFrame.alpha == 1, "interact prompt: turned off, the game's icon is back")
HeartsAndRupeesDB.interactPrompt = true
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

-- Walk map: off by default, nothing over the minimap.
local function minimapChildren()
    local children = {}
    for _, frame in ipairs(harness.frames) do
        if frame.parent == Minimap then children[#children + 1] = frame end
    end
    return children
end
check(HeartsAndRupeesDB.walkMap == false and HeartsAndRupeesDB.zoneMapZoomOut == 3, "walk map: off by default, zone map 3x")
check(#minimapChildren() == 0, "walk map: off, nothing over the minimap")

-- On, in The Barrens: the picture over the minimap, the 9x13 tiles from our folder.
harness.mapID, harness.mapPosition = 1413, { 0.5, 0.5 }
HeartsAndRupeesDB.walkMap = true
harness.addon.RefreshWalkMap()
local walkOverlay = minimapChildren()[1]
local walkView
for _, frame in ipairs(harness.frames) do
    if frame.parent == walkOverlay and frame.textures[1] then walkView = frame end
end
local walkTiles = 0
for _, frame in ipairs(harness.frames) do
    for _, texture in ipairs(frame.textures) do
        local file = rawget(texture, "texture")
        if file and file:find("HeartsAndRupees\\Code\\Media\\WalkMap\\Zone1413_", 1, true) and texture.shown then
            walkTiles = walkTiles + 1
        end
    end
end
check(walkOverlay and walkOverlay.shown and walkView and walkView.shown, "walk map: on The Barrens, shown over the minimap")
check(walkTiles == 117, "walk map: 117 tiles (9x13) from Code/Media/WalkMap")
harness.mapID = 9999  -- a map we have no walk picture for
walkOverlay.scripts.OnUpdate()
check(not walkView.shown, "walk map: off our zones, nothing drawn")
harness.mapID = 1413
walkOverlay.scripts.OnUpdate()
check(walkView.shown, "walk map: back on The Barrens, drawn again")

-- Zone map: opens on the player, 3x farther out than the minimap (yards per screen pixel).
local zoneMap = harness.loadZoneMap(1002)
local zoneScroll = zoneMap.ScrollContainer
local barrens = harness.addon.walkMapZones[1413]
local function zoneMapZoomOut()
    local zoneYardsPerPixel = (barrens.region.maxY - barrens.region.minY) / (zoneScroll.Child.width * zoneScroll.scale)
    return zoneYardsPerPixel / (466.67 / Minimap.width)
end
check(#zoneScroll.zoomLevels > 2 and math.abs(zoneScroll:GetScaleForMaxZoom() - 3) < 1e-9,
    "zone map: extra wheel steps on our zone, up to 10x the whole zone")
check(math.abs(zoneMapZoomOut() - 3) < 1e-6, "zone map: opens 3x farther out than the minimap")
check(zoneScroll.panTarget[1] == 0.5 and zoneScroll.panTarget[2] == 0.5, "zone map: opens on the player")

-- It pans after the player as they move; standing still leaves a drag alone.
local zoneLayer
for _, frame in ipairs(harness.frames) do
    if frame.parent == zoneMap.canvas and frame.scripts.OnUpdate then zoneLayer = frame end
end
harness.mapPosition = { 0.52, 0.47 }
zoneLayer.scripts.OnUpdate()
check(zoneScroll.panTarget[1] == 0.52 and zoneScroll.panTarget[2] == 0.47, "zone map: pans after the player")
zoneScroll.panTarget = { 0.3, 0.3 }
zoneLayer.scripts.OnUpdate()
check(zoneScroll.panTarget[1] == 0.3, "zone map: standing still, a drag stays")

-- The slider: 5x.
HeartsAndRupeesDB.zoneMapZoomOut = 5
harness.addon.RefreshWalkMap()
check(math.abs(zoneMapZoomOut() - 5) < 1e-6, "zone map: the slider sets 5x")

-- On the minimap: on by default; off hides the minimap overlay but leaves the zone map.
check(HeartsAndRupeesDB.walkMapOnMinimap == true, "walk map: on the minimap by default")
HeartsAndRupeesDB.walkMapOnMinimap = false
harness.addon.RefreshWalkMap()
check(not walkOverlay.shown and zoneLayer.shown,
    "walk map: on the minimap off, the game minimap shows, the zone map stays")
HeartsAndRupeesDB.walkMapOnMinimap = true
harness.addon.RefreshWalkMap()
check(walkOverlay.shown, "walk map: on the minimap back on, drawn again")

-- Off again: nothing over the minimap or on the zone map, the game's own wheel steps.
HeartsAndRupeesDB.walkMap = false
harness.addon.RefreshWalkMap()
check(not walkOverlay.shown and not zoneLayer.shown and #zoneScroll.zoomLevels == 2,
    "walk map: off again, hidden on both maps, the game's own zoom")

-- Zone map size: the slider scales the whole zone map; the drag handle does too.
HeartsAndRupeesDB.zoneMapSize = 1.5
harness.addon.ApplyZoneMapSize()
check(math.abs(zoneMap.scale - 1.5) < 1e-9, "zone map size: the slider scales the map")

local sizeHandle
for _, frame in ipairs(harness.frames) do
    if frame.parent == zoneMap and frame.scripts.OnMouseDown and frame.scripts.OnUpdate then sizeHandle = frame end
end
-- The map's left edge at 100 px, 400 px wide: grabbing its right edge keeps the size.
zoneMap.left, zoneMap.width, zoneMap.effectiveScale = 100, 400, 1
HeartsAndRupeesDB.zoneMapSize = 1
harness.cursorX = 500
sizeHandle.scripts.OnMouseDown()
sizeHandle.scripts.OnUpdate()
check(math.abs(HeartsAndRupeesDB.zoneMapSize - 1) < 1e-9, "zone map size: grabbing the handle keeps the size")
-- Dragging the right edge out to 700 px makes the map 1.5x the 400 px width.
harness.cursorX = 700
sizeHandle.scripts.OnUpdate()
check(math.abs(HeartsAndRupeesDB.zoneMapSize - 1.5) < 1e-9 and math.abs(zoneMap.scale - 1.5) < 1e-9,
    "zone map size: dragging the handle out grows the map")
-- Past the range it clamps (200% at most).
harness.cursorX = 1300
sizeHandle.scripts.OnUpdate()
check(math.abs(HeartsAndRupeesDB.zoneMapSize - 2) < 1e-9, "zone map size: clamped to 200%")
-- Letting go stops it: later cursor moves do nothing.
sizeHandle.scripts.OnMouseUp()
harness.cursorX = 300
sizeHandle.scripts.OnUpdate()
check(math.abs(HeartsAndRupeesDB.zoneMapSize - 2) < 1e-9, "zone map size: letting go stops resizing")

if failures > 0 then
    print(failures .. " test(s) failed")
    os.exit(1)
end
print("all tests passed")
