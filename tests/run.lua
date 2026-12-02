-- Heart Row, with stand-ins for the game.
-- From the repo root: tests/run_both.sh (or luajit tests/run.lua)
local harness = dofile("tests/stub.lua")
local failures = 0
local function check(condition, message)
    if condition then print("ok   " .. message) else failures = failures + 1; print("FAIL " .. message) end
end

harness.money, harness.freeSlots = 12345678, 17
-- Saved by an earlier build that couldn't read the layout name.
HeartRowDB = { positions = { default = { purse = { "LEFT", "LEFT", 360, -82 } } } }
harness.load()

-- Defaults.
check(HeartRowDB.gamePlayerFrame == false and HeartRowDB.hearts == 10 and HeartRowDB.scale == 1
    and HeartRowDB.textSize == 12, "defaults: hearts on, 10 hearts, scale 100%, text 12")

-- The game's player frame goes under a hidden frame; the hearts show.
local hearts = harness.hearts()
check(PlayerFrame.parent ~= UIParent and PlayerFrame.parent.shown == false, "the player frame is under a hidden frame")
check(hearts and hearts.shown, "the hearts show")
check(harness.shownTextures(hearts, "heart-empty") == 10, "10 empty hearts")
check(harness.shownTextures(harness.fullRow(), "heart-full") == 10, "10 full hearts")
-- The game finds a PNG only by its full name: with no extension it looks for .blp/.tga.
local allNamed = true
for _, frame in ipairs({ hearts, harness.fullRow(), HeartRowPurse }) do
    for _, texture in ipairs(frame.textures) do
        local file = rawget(texture, "texture")
        if file and file:find("HeartRow", 1, true) and not file:find("%.png$") then allNamed = false end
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

-- Power: 5 rupees, each 20% of it, cut at the power fill's right edge.
local rupeeRow = harness.fullRupeeRow()
check(harness.shownTextures(powerBar, "rupee-empty") == 5, "5 empty rupees")
check(rupeeRow and harness.shownTextures(rupeeRow, "rupee-full") == 5, "5 full rupees")
check(powerBar.width == 5 * 18 and rupeeRow.width == 5 * 18, "the power bar spans the 5 rupees")
local rupeeClipPoint = harness.rupeeClip().points[2]
check(rupeeClipPoint and rupeeClipPoint[2] == powerBar.statusBarTexture and rupeeClipPoint[3] == "BOTTOMRIGHT",
    "full rupees are cut at the power fill's right edge")
check(powerBar.color[4] == 0, "the power fill itself is see-through")

-- Mana keeps the blue art; other power types tint grey rupees in the game's color; a secret type counts as mana.
local function rupeeColor()
    local rupee = rupeeRow.textures[1]
    return rupee.desaturated, rupee.vertexColor
end
local desaturated, color = rupeeColor()
check(not desaturated and color[1] == 1 and color[2] == 1 and color[3] == 1, "mana rupees are blue")
harness.setPowerType(Enum.PowerType.Energy, "ENERGY")
desaturated, color = rupeeColor()
check(desaturated and color[1] == 1 and color[2] == 1 and color[3] == 0, "energy turns the rupees yellow")
harness.setPowerType(harness.secret(3), harness.secret("ENERGY"))
desaturated, color = rupeeColor()
check(not desaturated and color[3] == 1, "a secret power type shows blue rupees")

-- Heart count and scale.
harness.setOption("hearts", 5)
check(harness.shownTextures(hearts, "heart-empty") == 5 and harness.shownTextures(harness.fullRow(), "heart-full") == 5,
    "5 hearts after the setting drops to 5")
check(healthBar.width == 5 * 32, "the health bar spans the 5 hearts")
harness.setOption("hearts", 12)
check(harness.shownTextures(hearts, "heart-empty") == 12, "12 hearts after the setting goes up to 12")
harness.setOption("scale", 1.5)
check(hearts.scale == 1.5, "scale reaches the hearts")

-- Purse: whole gold and free slots, updated on the game's events.
local purse = HeartRowPurse
check(purse.fontStrings[1].text == "1,234" and purse.fontStrings[2].text == 17, "the purse shows whole gold and free slots")
harness.money, harness.freeSlots = 25000, 3
harness.fire("PLAYER_MONEY")
check(purse.fontStrings[1].text == "2", "money changes reach the purse")
harness.fire("BAG_UPDATE_DELAYED")
check(purse.fontStrings[2].text == 3, "bag changes reach the purse")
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
local saved = HeartRowDB.positions["Artisan Wide"].hearts
check(saved[1] == "TOPLEFT" and saved[3] == 400 and saved[4] == -300, "the dragged position is saved for the layout")
harness.setLayout("Artisan Gamepad")
check(hearts.points[1][4] == 16 and hearts.points[1][5] == -16, "another layout puts the hearts at the default spot")
harness.setLayout("Artisan Wide")
check(hearts.points[1][4] == 400 and hearts.points[1][5] == -300, "back to the first layout puts them where they were dragged")
check(HeartRowDB.positions.default == nil and HeartRowDB.positions["Artisan Wide"].purse[3] == 360,
    "positions saved under default move to the layout in use")
check(HeartRowPurse.points[1][1] == "LEFT" and HeartRowPurse.points[1][4] == 360, "the moved purse keeps its spot")
harness.setLayout("Artisan Gamepad")
check(HeartRowPurse.points[1][1] == "BOTTOMLEFT" and HeartRowPurse.points[1][4] == 16,
    "a layout with no saved spot puts the purse at the bottom left")

if failures > 0 then
    print(failures .. " test(s) failed")
    os.exit(1)
end
print("all tests passed")
