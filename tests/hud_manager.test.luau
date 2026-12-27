-- Tests of HUD Manager without the game (see tools/README.md).
-- The VISE tester does not say where the game is in memory: what counts here are the reads through functions and the
-- usual values.
local T = require("vise_test")

local LUCIA, JASON = 0xD058819F, 0x072B3FF4
local STAT = "STATS::STAT_ID_GET_INT"
local USING, SITTING = "PED::GET_VEHICLE_PED_IS_USING", "PED::IS_PED_SITTING_IN_ANY_VEHICLE"

local read_before = false
local function play(who: number, muscle: number, fat: number, level: number, night: boolean?)
    T.fake("PLAYER::PLAYER_PED_ID", "h", 1)
    T.fake("CLOCK::_IS_NIGHT_TIME", "b", night == true)
    T.fake("PLAYER::_GET_PLAYER_CHARACTER_HASH", "u32", who)
    -- The mod asks for muscle (29) first and then weight (14). On the very first read it also asks for the levels of
    -- health, stamina and focus, only for the log.
    local pairs_read = {}
    if not read_before then
        read_before = true
        pairs_read = { muscle, fat, 65, 60, 50 }
    end
    for _ = 1, 12 do
        table.insert(pairs_read, muscle)
        table.insert(pairs_read, fat)
    end
    T.fake_seq("ATTRIBUTE::GET_ATTRIBUTE_RANK", "i32", pairs_read)
    T.fake(STAT, "b", true)
    T.fake_out_buf(STAT, 2, "i32", level) -- 2nd argument: where the game writes the level
    T.fake("CLOCK::GET_CLOCK_HOURS", "i32", 14)
    T.fake("CLOCK::GET_CLOCK_MINUTES", "i32", 32)
    T.fake("CLOCK::GET_CLOCK_DAY_OF_WEEK", "i32", 3)
    T.fake("CLOCK::GET_CLOCK_DAY_OF_MONTH", "i32", 23)
    T.fake("CLOCK::GET_CLOCK_MONTH", "i32", 11)
    T.fake("MISC::SHOULD_USE_METRIC_MEASUREMENTS", "b", true)
    T.fake("MISC::_SHOULD_USE_METRIC_TEMPERATURE", "b", true)
    T.fake("MISC::_SHOULD_USE_24_HOUR_CLOCK", "b", true)
    T.fake("MISC::GET_PREV_WEATHER_TYPE_HASH_NAME", "u32", vise.joaat("AM_HeavyRain"))
    T.fake("MISC::_GET_WEATHER_TYPE_TEMPERATURE", "f32", 27.6)
end

T.test("loads without errors", function()
    T.logged("hud_manager: loaded")
end)

T.test("stays quiet while there is no character", function()
    T.wait(1200)
    T.equal(T.log_count("who="), 0)
end)

T.test("reads Lucia with muscle 2, fat 3 and the real training level", function()
    play(LUCIA, 60, 80, 2, true)
    T.wait(800)
    T.logged("level of the game bars: health=65 stamina=60 focus=50")
    T.logged("who=lucia muscle=60 fat=80 cardio=3 focus=3")
end)

T.test("reads weather, temperature, time and date", function()
    T.logged("icon=heavy_rain")
    T.logged("time=14:32 weekday=3 day=23 month=11 metric=true h24=true")
end)

-- It is 14:32 in both tests: the game's function decides (sun below the horizon), not the time.
T.test("night is the game's one, not the clock's", function()
    T.logged("night=true")
    T.equal(T.log_count("night=false"), 0)
end)

T.test("notices when the body changes and when the character is now Jason", function()
    T.reset()
    play(JASON, 100, 40, 3)
    T.wait(800)
    T.logged("who=jason muscle=100 fat=40 cardio=4 focus=4")
    T.logged("night=false")
end)

T.test("without the saved level, cardio and focus stay empty", function()
    T.reset()
    play(JASON, 80, 40, 0)
    T.fake(STAT, "b", false)
    T.wait(800)
    T.logged("muscle=80 fat=40 cardio=nil focus=nil")
end)

-- Language: the words of the game come through a function that fills a buffer.
local LABEL = "VISE::_GET_TEXT_LABEL"

T.test("without the words of the game, the mod speaks English", function()
    T.wait(16000)
    T.logged("language: en")
end)

T.test("follows the language of the game, and changes with it", function()
    local word = "Игра"
    T.fake(LABEL, "i32", #word)
    T.fake_out_buf(LABEL, 2, "str", word)
    T.wait(11000)
    T.logged("language: ru")
    T.reset()
    play(JASON, 80, 40, 0)
    T.fake(LABEL, "i32", 4)
    T.fake_out_buf(LABEL, 2, "str", "none")
    T.wait(11000)
    T.equal(T.log_count("language: en"), 2)
    T.equal(T.log_count("translation"), 0)
end)

T.test("every language has the same texts, and they fit where the game shows them", function()
    local reference = require("hud_manager/lang/pt_BR").texts
    for code, file in pairs({
        fr = require("hud_manager/lang/fr"),
        de = require("hud_manager/lang/de"),
        it = require("hud_manager/lang/it"),
        es = require("hud_manager/lang/es"),
        es_MX = require("hud_manager/lang/es_MX"),
        pt_BR = require("hud_manager/lang/pt_BR"),
        pl = require("hud_manager/lang/pl"),
        ru = require("hud_manager/lang/ru"),
        ko = require("hud_manager/lang/ko"),
        ja = require("hud_manager/lang/ja"),
        zh_Hant = require("hud_manager/lang/zh_Hant"),
        zh_Hans = require("hud_manager/lang/zh_Hans"),
    }) do
        for english in pairs(reference) do
            T.truthy(file.texts[english], code .. " lacks: " .. english)
        end
        for english, text in pairs(file.texts) do
            T.truthy(reference[english], code .. " has one more: " .. english)
            T.truthy(#text <= 255, code .. " is longer than 255 bytes: " .. english)
        end
        T.equal(#string.split(file.weekdays, " "), 7, code .. ": days of the week")
        T.equal(#string.split(file.months, " "), 12, code .. ": months")
    end
end)

-- The duo: the relationship goes from 0 to 3; the profile is 2, 4, 5 or 7, and the stages 1 to 3 have no way back.
local function pair(hidden: boolean, bond: number, both: boolean, stage: number, level: number)
    T.fake("PLAYER::_IS_PROTAGONIST_RELATIONSHIP_LEVEL_SUPPRESSED", "b", hidden)
    T.fake("PLAYER::_GET_RELATIONSHIP_STATE", "i32", bond)
    T.fake("MISC::_CONDITION_IS_ACTIVE", "b", both)
    T.fake("PLAYER::_GET_STORY_CHARACTER_TEMPERAMENT_CONDITION", "i32", stage)
    T.fake("PLAYER::_GET_STORY_CHARACTER_TEMPERAMENT_LEVEL", "i32", level)
end

T.test("reads the relationship and both criminal profiles", function()
    T.reset()
    play(JASON, 80, 40, 0)
    pair(false, 2, true, 0, 5)
    T.wait(800)
    T.logged("duo: bond=2 hidden=false both=true lucia=0/5 jason=0/5")
end)

T.test("without the game's conditions, only the profile of the character being played", function()
    T.reset()
    play(LUCIA, 80, 40, 0)
    pair(true, 2, false, 0, 7)
    T.wait(800)
    T.logged("duo: bond=nil hidden=true both=false lucia=0/7 jason=nil/nil")
    T.assert_not_called("PLAYER::_GET_RELATIONSHIP_STATE")
end)

T.test("past the point of no return, the level is not asked for", function()
    T.reset()
    play(JASON, 80, 40, 0)
    pair(false, 0, true, 3, 7)
    T.wait(800)
    T.logged("duo: bond=0 hidden=false both=true lucia=3/nil jason=3/nil")
    T.assert_not_called("PLAYER::_GET_STORY_CHARACTER_TEMPERAMENT_LEVEL")
end)

T.test("on foot it does not read the car, even when the game still names the last one", function()
    T.reset()
    play(JASON, 80, 40, 0)
    T.wait(400)
    T.assert_not_called("ENTITY::GET_ENTITY_SPEED")
    T.fake(USING, "h", 7)
    T.fake(SITTING, "b", false)
    T.wait(400)
    T.assert_not_called("ENTITY::GET_ENTITY_SPEED")
    T.equal(T.log_count("engine: "), 0)
end)

T.test("in the car it reads speed, revs and fuel", function()
    T.fake(SITTING, "b", true)
    T.fake("ENTITY::GET_ENTITY_SPEED", "f32", 24.2)
    T.fake("VEHICLE::GET_VEHICLE_ENVEFF_SCALE", "f32", 3500)
    T.wait(400)
    T.assert_called("ENTITY::GET_ENTITY_SPEED")
    T.assert_called("VEHICLE::GET_VEHICLE_ENVEFF_SCALE")
    T.assert_called("VEHICLE::_GET_VEHICLE_PETROL_CAPACITY_AND_LEVEL")
end)

-- The tank: the mod measures how much of it each km takes. At 100 m/s that is some 50 m every half second, which is how
-- often it looks at the fuel.
local TANK, SPEED = "VEHICLE::_GET_VEHICLE_PETROL_CAPACITY_AND_LEVEL", "ENTITY::GET_ENTITY_SPEED"
local CAR_A, CAR_B = "0x00000000000000AA", "0x00000000000000BB"
local liters = 0

local function enter(model: string, revs: number?)
    T.reset()
    play(JASON, 80, 40, 0)
    T.fake(USING, "h", 7)
    T.fake(SITTING, "b", true)
    T.fake("ENTITY::GET_ENTITY_MODEL", "u64", tonumber(model))
    T.fake("VEHICLE::GET_VEHICLE_ENVEFF_SCALE", "f32", revs or 3500)
    T.fake_out_buf(TANK, 3, "f32", 60) -- the car takes two places: 3 and 4 are the two buffers
    T.fake_out_buf(TANK, 4, "f32", liters)
    T.wait(600)
end

local function drive(seconds: number, meters_per_second: number, liters_per_second: number)
    T.fake(SPEED, "f32", meters_per_second)
    for _ = 1, seconds * 2 do
        liters = liters - liters_per_second / 2
        T.fake_out_buf(TANK, 4, "f32", liters)
        T.wait(500)
    end
    T.fake(SPEED, "f32", 0)
end

local function leave()
    T.fake(SITTING, "b", false)
    T.wait(200)
end

-- The saved average of a model, in km and in tanks, and how many km it says are left.
local function average(model: string): (number, number, number)
    local saved = T.storage_read("hud_manager").consumption
    T.truthy(saved ~= nil and saved[model] ~= nil, "no consumption of " .. model)
    local km, tanks = saved[model][1], saved[model][2]
    return km, tanks, liters / 60 * km / tanks
end

local function showed(what: string, model: string, km: number)
    T.logged(string.format("tank: %s %s, %.1f of 60 l, shows %d km", what, model, liters, math.floor(km + 0.5)))
end

T.test("the range starts with a guess and learns how much the car uses", function()
    leave()
    liters = 30
    enter(CAR_A)
    showed("entered", CAR_A, 60) -- 120 km with a full tank
    drive(20, 100, 0.12)
    leave()
    local km, tanks, left = average(CAR_A)
    T.near(km, 1 + 2.1, 0.15) -- the guess is worth 1 km; the rest is what it drove
    T.near(tanks, 1 / 120 + 2.4 / 60, 0.001)
    T.near(left, 30, 2) -- with 27.6 liters
end)

T.test("back in the same car it already knows, and a new car starts from the average of the others", function()
    local _, _, left = average(CAR_A)
    for _, model in ipairs({ CAR_A, CAR_B }) do
        enter(model)
        showed("entered", model, left)
        leave()
    end
    T.equal(T.storage_read("hud_manager").consumption[CAR_B], nil) -- without driving there is nothing to save
end)

T.test("refueling changes the number at once, and neither that, nor a leak, nor standing still teaches it", function()
    enter(CAR_A)
    liters = 60
    drive(0.5, 0, 0)
    leave()
    local km, tanks, left = average(CAR_A)
    showed("left", CAR_A, left)
    for _, case in ipairs({ { 3500, 100, 3 }, { 900, 0, 0.12 }, { 0, 100, 0.12 } }) do -- leaking, stopped and off
        liters = 60
        enter(CAR_A, case[1])
        drive(3, case[2], case[3])
        leave()
        if case[3] == 3 then
            showed("left", CAR_A, liters / 60 * km / tanks) -- with a leak, the number falls along
        end
    end
    local km_after, tanks_after = average(CAR_A)
    T.near(km_after, km, 0.002)
    T.near(tanks_after, tanks, 0.00002)
end)

T.test("without using anything for more than 1 km, consumption is off and does not count", function()
    local km = average(CAR_A)
    enter(CAR_A)
    drive(16, 100, 0)
    leave()
    T.near(average(CAR_A), km, 0.002)
end)

T.test("without a tank, as on a bicycle, there is no range", function()
    T.reset()
    play(JASON, 80, 40, 0)
    local times = T.log_count("tank: entered")
    T.fake(USING, "h", 7)
    T.fake(SITTING, "b", true)
    T.fake(SPEED, "f32", 6)
    T.wait(1200)
    T.equal(T.log_count("tank: entered"), times)
    T.assert_not_called("ENTITY::GET_ENTITY_MODEL")
end)

T.test("without the memory there is no gear, and the revs are the function's divided by 7000", function()
    T.logged("engine: shows nil, revs=0.50 of 7000 rpm, stopped at game address") -- 3500 of 7000
    T.equal(T.log_count("engine: "), 1)
end)

T.test("the down button shows everything, it hides by itself, and the second time hides it", function()
    local function tap()
        T.fake("PAD::IS_CONTROL_PRESSED", "b", true)
        T.wait(150)
        T.fake("PAD::IS_CONTROL_PRESSED", "b", false)
        T.wait(300)
    end
    tap()
    T.equal(T.log_count("down button: shows"), 1)
    tap()
    T.equal(T.log_count("down button: hides"), 1)
    tap()
    T.wait(11200) -- past the 10.97 s: the next one shows again instead of hiding
    tap()
    T.equal(T.log_count("down button: shows"), 3)
    T.equal(T.log_count("down button: hides"), 1)
end)

T.test("holding the button is the quick navigation, and shows nothing", function()
    T.fake("PAD::IS_CONTROL_PRESSED", "b", true)
    T.wait(600)
    T.fake("PAD::IS_CONTROL_PRESSED", "b", false)
    T.wait(300)
    T.equal(T.log_count("down button: "), 4)
end)

-- The keyboard may reach the game as if it were a controller (Tab as LB and Q as RB), and holding LB is the weapon
-- wheel: together they used to open the options in the middle of the game. With the options open the kit locks the
-- game's controls, and that is what can be seen from here.
local LOCK = "PAD::DISABLE_CONTROL_ACTION"

T.test("no button of the game or of the controller opens the options", function()
    T.reset()
    play(JASON, 80, 40, 0)
    T.fake("PAD::IS_CONTROL_PRESSED", "b", true) -- the actions of the game, all together
    T.wait(600)
    T.fake("PAD::IS_CONTROL_PRESSED", "b", false)
    T.wait(150)
    T.pad_hold("LB")
    T.pad_hold("RB")
    T.wait(600)
    T.pad_release("LB")
    T.pad_release("RB")
    T.wait(150)
    T.assert_not_called(LOCK)
end)

T.test("F3 opens and closes the options", function()
    T.press("F3")
    T.wait(300)
    T.assert_called(LOCK)
    T.press("F3")
    T.wait(600)
    T.reset()
    play(JASON, 80, 40, 0)
    T.wait(300)
    T.assert_not_called(LOCK)
end)

T.test("without the game's memory, it says so and goes on without errors", function()
    T.logged("game memory: no address")
    T.equal(T.log_count("read failed"), 0)
    T.equal(T.log_count("ui_kit: hud failed"), 0)
end)
