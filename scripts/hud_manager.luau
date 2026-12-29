--!nocheck
-- HUD Manager: more information on the GTA VI 1.0.2.1 HUD, in the look of the game itself.
--
--   Next to health, stamina and focus:
--     * on the line below, the physique: the silhouette changes with the body, and the bar grows with muscle
--     * under the stamina and focus bars, four marks with the cardio and focus levels
--     * below the physique, hunger and tiredness: two bars that run down until the character eats or sleeps
--   Inside the minimap, on the line of the game clock: date, weather and temperature
--   To the right of the minimap, at the bottom: the relationship of the duo and, above it, the criminal profile of each
--   character with the time left until you can switch
--   On the fuel line, above the minimap: the distance left in the tank, engine revs with the gear, and speed
--
-- Sizes, colors and positions are the game's own. Each part shows and hides together with the part of the game next to
-- it, and follows the game settings: safe zone, minimap size, text size, units, clock and language.
--
-- Needs VISE with scripts/lib/ui_kit*.luau. In the game: F3 opens the options, with the place and size of each part; in
-- Settings, the end of the Display tab has a HUD Manager section with on and off switches.
--
-- This file avoids on purpose what only exists in Luau (types, +=, continue), so that it also runs on a plain Lua 5.3
-- for quick checks outside the game.

local UI = require("ui_kit")
local Draw, Input = UI.draw, UI.input
local LETTERS = require("hud_manager/letters") -- made by tools/letters.py
local PICTURES = "hud_manager/"
local VERSION = "1.1.1"

-- Measures of the game HUD ------------------------------------------------------------------
-- In pixels of 1920x1080 with the safe zone at its maximum. The kit converts them to other resolutions.

local BAR = {
    icon_x = 45, x = 62, step = 30, -- the middle of the icon, the start of the bar and the distance between lines
    after_health = 66, without_health = 45, -- the height of the next line: even hidden, health leaves a gap
    armor = 5, -- how far the armor, a thin bar above health, pushes all of them down
    w = 216, h = 16, border = 1.5, -- the bar of someone at level 100; the border is inside the 16
    needs_w = 108, -- hunger and tiredness: half of it
    mark_w = 15, mark_h = 6, -- each training mark; the height already counts the border
}
local MAP = { normal = { 32, 884, 302, 168 }, big = { 32, 820, 417, 232 } } -- x, y, width and height
local CLOCK = {
    margin = 8, -- to the edge of the minimap
    letter = 16, scale = { [3] = 1.375, [4] = 1.625 }, -- the normal size; how much the larger text settings grow it
    smallest = 12, -- how far the date and the weather can shrink to fit
    padding = 12, gap = 4, -- beside the text; between the date, the weather and the clock
    weather_before = 9, weather_icon = 24, -- before the weather icon; the icon plus the gap to the temperature
    -- The start of this line belongs to the game: the hunger bowl or, with a waypoint set, the distance to it, which is
    -- text.
    hunger = 38, waypoint = 15, waypoint_letters = 3.76,
}
-- The game's rings do not follow the large minimap: the fuel one stays 170 after its corner, and the revs come right
-- after. Each extra ring the game shows (nitro, tracker) pushes all of them by 19. The dark strip behind them goes up
-- to 302, and the speed fits there in two lines: the number and, below it, the unit. The range mirrors it on the other
-- side of the rings.
local RING = {
    x = 208, step = 38, extra = 19, above = 28, strip = 302,
    after = 26, before = 21.5, -- from the center of the ring to the speed (the gear sits in between) and to the range
    letter = 23.2, unit = 11 / 16, -- the largest letter that fits in the strip; the unit in relation to the number
    -- The route and the street name come between the minimap and the car panel, which pushes all of this up. It changes
    -- with the text size of the game: normal, 3 and 4.
    push = { route = { 68.36, [3] = 73.64, [4] = 94.76 }, street = { 48, [4] = 58 } },
}

local TIME = {
    called = 10.97, -- the down button shows everything for this long; pressed again, it hides
    changed = 5, -- how long the bars stay on screen after a value changes
    panel = 5, -- estimated: how long the car panel stays on screen after getting in
    fade = 0.1,
    aimed = 1, -- how long the physique still waits after the player stops aiming, so it does not blink between shots
}

local COLOR = {
    dark = { 32, 32, 44 }, -- the border of the bars, the discs and the rings
    disc = { 64, 64, 64 },
    pill = { 32, 32, 44, 0.3 },
    text = { 249, 249, 249 },
    outline = { 17, 17, 17 },
    white = { 255, 255, 255 },
    stamina = { 117, 234, 213 }, stamina_empty = { 56, 110, 121 },
    focus = { 165, 136, 255 }, focus_empty = { 100, 92, 126 },
    green = { 73, 172, 89 }, yellow = { 254, 177, 1 }, red = { 241, 79, 81 },
    -- Made for the mod: the game has no color for the physique, nor for hunger and tiredness.
    body = { 244, 190, 118 },
    hunger = { 178, 222, 112 }, hunger_empty = { 88, 108, 66 },
    sleep = { 122, 180, 255 }, sleep_empty = { 62, 86, 124 },
    tag = { 0, 0, 0, 0.75 },
}

-- Icon sheet (tools/draw_icons.py) ----------------------------------------------------------
-- One point of the sheet is half a pixel of 1920x1080, the unit the game uses for its own HUD.

local SHEET = {
    file = PICTURES .. "icons.png", side = 1024,
    body = 52, -- the side of each body and of the two discs
    pieces_y = 104, dark = 72, light = 124, revs = 176, fuel = 224, battery = 272, -- the background of the ring is at 0
    icon = 48, weather_y = 176,
    ring = 72, ring_y = 224, rings_per_row = 14, ring_steps = 60, -- 60 drawings, from almost empty to full
    weather = {
        sun = 0, sun_cloud = 1, moon = 2, moon_cloud = 3, cloud = 4, fog = 5,
        light_rain = 6, heavy_rain = 7, storm = 8, hurricane = 9,
    },
    -- The duo pictures are 52 wide and come in color. The number is the column of the first one in each group.
    duo_y = 688, bond = 0, profile = 4, profile_final = 8, cooldown = 11, portrait = 12,
    hunger = 14, sleep = 15, -- in the same row, but white: the mod gives them the color
}
local AT_NIGHT = { sun = "moon", sun_cloud = "moon_cloud" }

-- The HUD letters, already with the outline: `em` points of size, in frames of w by h, with the start of the letter at
-- `x` and the line it sits on at `base`.
local LETTER = {
    em = 32, w = 40, h = 48, x = 6, base = 36, y = 592, per_row = 25,
    extra_y = 740, digit = LETTERS.hud.digit,
    one = "[\1-\127\194-\244][\128-\191]*", -- "°" and "á" take two bytes
}
-- The number is how much each letter advances, in relation to its size.
local ALPHABET = { [" "] = { advance = 0.28 } }
for y, list in pairs({ [LETTER.y] = LETTERS.hud.first, [LETTER.extra_y] = LETTERS.hud.extra }) do
    local n = 0
    for letter, advance in string.gmatch(list, "([^ ]+) ([^ ]+)") do
        ALPHABET[letter] = { x = n % LETTER.per_row * LETTER.w, y = y + math.floor(n / LETTER.per_row) * LETTER.h,
            advance = tonumber(advance) }
        n = n + 1
    end
end

-- Which icon each weather of the game gets. All the names start with "AM_".
local GAME_WEATHER = {}
for icon, names in pairs({
    sun = [[Clear Clear_Au Clear_cool Clear_Cool_Au Clear_Cool_Su Clear_coolN_W Clear_Sp Clear_Su Clear_W
        HighPressure HighPressure_Au HighPressure_cool HighPressure_CoolN_Sp HighPressure_coolN_W HighPressure_Sp
        HighPressure_Su HighPressure_W MISSION_Confront02 MISSION_Confront03 MISSION_KeysCookout
        MISSION_LaunchParty MISSION_TakenDeal Misty Misty_Au Misty_Sp Misty_W PatchyMist PatchyMist_Au
        PatchyMist_Sp PatchyMist_W Sunny Sunny_Au Sunny_Sp Sunny_Su Sunny_W]],
    sun_cloud = [[Clouds Clouds_Au Clouds_Sp Clouds_Su Convection Convection_Au Convection_Sp Convection_Su
        Convection_W Haze Haze_Au Haze_Cool Haze_Cool_Su Haze_Su MISSION_Confront MISSION_Escort MISSION_EscortMB
        MISSION_Penthouse MISSION_StealSafe Mixed Mixed_Au Mixed_Cool_Su Mixed_Heavy Mixed_Heavy_Au Mixed_Heavy_Su
        Mixed_Sp Mixed_Su Mixed_W Scattered_Clouds Scattered_Clouds_Au Scattered_Clouds_Cool_Au
        Scattered_Clouds_Sp Scattered_Clouds_Su Scattered_Clouds_W Scattered_Cool_Clouds_Su VeryHaze
        VeryHaze_Su]],
    cloud = [[MISSION_AirportFinale MISSION_Wheelchair Overcast Overcast_Au Overcast_Bright Overcast_Bright_Au
        Overcast_Bright_Cool_Su Overcast_Bright_Sp Overcast_Bright_Su Overcast_Bright_W Overcast_Su]],
    fog = [[Fog Fog_Au Fog_Sp Fog_W MISSION_Kidnap Seafog Seafog_Au Seafog_Sp Seafog_W VeryFoggy VeryFoggy_Au
        VeryFoggy_Sp VeryFoggy_W]],
    light_rain = [[Drizzle Drizzle_Au Drizzle_Sp Drizzle_Su Drizzle_W HeavyShowerA HeavyShowerA_Au
        HeavyShowerA_Su HeavyShowerB HeavyShowerB_Au HeavyShowerB_Su Rain Rain_Au Rain_Sp Rain_Su Shower Shower_Au
        Shower_Clear_Au Shower_Clear_Sp Shower_Clear_Su Shower_Mixed_Au Shower_Mixed_Sp Shower_Mixed_Su
        Shower_MixedH_Au Shower_MixedH_Sp Shower_MixedH_Su Shower_Sp Shower_Su Shower_Thick_Au Shower_Thick_Sp
        Shower_Thick_Su Shower_Thin_Au Shower_Thin_Sp Shower_Thin_Su Shower_W]],
    heavy_rain = [[HeavyRain HeavyRain_Au HeavyRain_Sp HeavyRain_Su]],
    storm = [[Thunder Thunder_Au Thunder_Lightning Thunder_Lightning_Au Thunder_Lightning_Su Thunder_Storm
        Thunder_Storm_Au Thunder_Storm_Su Thunder_Su Thunder_Thick_Au Thunder_Thick_Su Tropical_Storm
        Tropical_Storm_Au Tropical_Storm_Su]],
    hurricane = [[Hurricane Hurricane_Au]],
}) do
    for name in string.gmatch(names, "%S+") do
        GAME_WEATHER[vise.joaat("AM_" .. name)] = icon
    end
end

-- What each language brings (lib/hud_manager/lang). English is the one of this file, so it has no `texts`.
local ENGLISH = {
    weekdays = "Sun Mon Tue Wed Thu Fri Sat", months = "Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec",
    date = "{weekday} {month} {day}", short_date = "{month} {day}",
}

-- Options ------------------------------------------------------------------------------------
-- The first mode of each line is the default one.

local SHOW = {
    { key = "body", label = "Body", desc = "Silhouette and strength bar, below focus.",
        modes = { { "game", "With the bars" }, { "always", "Always" }, { "never", "Never" } } },
    { key = "training", label = "Cardio and focus", desc = "Four marks under stamina and focus.",
        modes = { { "game", "With the bars" }, { "always", "Always" }, { "never", "Never" } } },
    { key = "needs", label = "Hunger and tiredness", desc = "Two bars that run down until you eat or sleep.",
        modes = { { "game", "With the bars" }, { "always", "Always" }, { "never", "Never" } } },
    { key = "date", label = "Date", desc = "Day of the week and date, on the clock line.",
        modes = { { "game", "With the clock" }, { "always", "Always" }, { "car", "Driving" }, { "never", "Never" } } },
    { key = "weather", label = "Weather", desc = "Weather and temperature, between the date and the clock.",
        modes = { { "game", "With the clock" }, { "always", "Always" }, { "car", "Driving" }, { "never", "Never" } } },
    { key = "clock", label = "Clock", desc = "When the game clock hides, this one completes the line.",
        modes = { { "together", "With the date and weather" }, { "never", "Only the game's" } } },
    { key = "speed", label = "Speed", desc = "Next to the fuel, above the minimap.",
        modes = { { "car", "Driving" }, { "game", "With the car panel" }, { "never", "Never" } } },
    { key = "revs", label = "Engine revs", desc = "A ring like the fuel one, with the gear.",
        modes = { { "car", "Driving" }, { "no_gear", "Driving, without the gear" }, { "game", "With the car panel" },
            { "never", "Never" } } },
    -- The ring and, next to it, the distance left. "With the car panel" and "Never" leave the ring to the game.
    { key = "range", label = "Fuel", desc = "How far the tank still takes you.",
        modes = { { "car", "Driving" }, { "no_distance", "Driving, without the distance" },
            { "game", "With the car panel" }, { "never", "Never" } } },
    { key = "bond", label = "Relationship", desc = "Of the duo, next to the minimap.",
        modes = { { "game", "With the clock" }, { "always", "Always" }, { "never", "Never" } } },
    { key = "profile", label = "Criminal profile", desc = "One for each character.",
        modes = { { "game", "With the clock" }, { "always", "Always" }, { "never", "Never" } } },
    { key = "cooldown", label = "Cooldown", desc = "Time left until you can switch.",
        modes = { { "game", "With the clock" }, { "always", "Always" }, { "never", "Never" } } },
}
local FOLLOW = {
    { key = "units", label = "Units", desc = "Speed and temperature.",
        modes = { { "game", "Same as the game" }, { "metric", "km/h and °C" }, { "imperial", "mph and °F" } } },
    { key = "clock_format", label = "Clock format", desc = "For the clock the mod shows.",
        modes = { { "game", "Same as the game" }, { "h24", "24-hour" }, { "h12", "12-hour" } } },
    { key = "map_size", label = "Minimap size", desc = "Tells the mod where the minimap ends.",
        modes = { { "game", "Same as the game" }, { "normal", "Normal" }, { "big", "Large" } } },
}

local PARTS = { "body", "training", "needs", "date", "weather", "car", "bond", "profile" }
local PART_NAME = {
    body = "Body", training = "Cardio and focus", needs = "Hunger and tiredness", date = "Date",
    weather = "Weather", car = "Car", bond = "Relationship", profile = "Profile and cooldown",
}
local LIMITS = { x = { -1900, 1900, 5 }, y = { -1060, 1060, 5 }, size = { 50, 250, 5 } } -- smallest, largest, step
local ORIGINAL = { x = 0, y = 0, size = 100 }

local function clamp(v, smallest, largest)
    return math.max(smallest, math.min(largest, v))
end

local function round(v)
    return math.floor(v + 0.5)
end

local function log(line)
    vise.log("hud_manager: " .. line)
end

local function stored(key, kind)
    if vise.storage == nil then
        return nil
    end
    local ok, value = pcall(vise.storage.get, key)
    if ok and type(value) == kind then
        return value
    end
    return nil
end

local function store(key, value)
    if vise.storage ~= nil then
        pcall(vise.storage.set, key, value)
    end
end

local mode = {}
local function mode_index(o, wanted)
    for i, m in ipairs(o.modes) do
        if m[1] == wanted then
            return i
        end
    end
    return nil
end
for _, list in ipairs({ SHOW, FOLLOW }) do
    for _, o in ipairs(list) do
        mode[o.key] = o.modes[mode_index(o, stored(o.key, "string")) or 1][1]
    end
end

local place, overall_size = {}, stored("size_all", "number") or 100
for _, p in ipairs(PARTS) do
    place[p] = {}
    for field, original in pairs(ORIGINAL) do
        place[p][field] = stored(field .. "_" .. p, "number") or original
    end
end

-- Reading the game: what it answers through functions ---------------------------------------

local game = {
    ready = false, hidden = false,
    who = "jason", muscle = 1, fat = 1, -- levels from 1 to 4 (Lucia's muscle goes up to 5)
    bar = 1, -- the size of the physique bar: 1 is level 100
    cardio = nil, focus = nil, -- levels from 1 to 4
    weather = nil, degrees = nil, celsius = true, metric = true, h24 = true,
    hour = 0, minute = 0, weekday = 0, day = 1, month = 0, night = false, waypoint = false,
    car = false, speed = 0, rpm = nil, revs = nil, gear = nil, fuel = nil, nitro = false,
    rings_shown = nil, -- how many rings the game shows in the car panel; nil while there is no way to know
    warns = false, lit = false, -- if one of them warns about something, and if it is the fuel one
    bonus = false, -- if health has the temporary bonus
    aiming = false, aimed_at = -math.huge, aims = 0, -- if the player aims, or just did; when; how many times so far
    electric = false, -- the ring of an electric car has a battery in place of the pump
    range = nil, -- the distance left; on foot, the one of the last car
}
local now, next_slow = 0, 0
local body_until, panel_until = 0, 0

local failures = {}
local function call(name, signature, ...)
    local ok, value = pcall(vise.native.call, name, signature, ...)
    if ok then
        return value
    end
    if failures[name] == nil then
        failures[name] = true
        log("the function " .. name .. " failed: " .. tostring(value))
    end
    return nil
end

-- Language: the one the game is set to. The mod reads three words of the game and compares their joaat with the ones
-- each language has. Everything is written in English here; `texts` of the language file has the translations.
local language = {
    file = ENGLISH, code = nil, words = {}, untold = {}, glyphs = nil,
    checks = 0, next_check = 0,
    CODES = { "en", "fr", "de", "it", "es", "es_MX", "pt_BR", "pl", "ru", "ko", "ja", "zh_Hant", "zh_Hans" },
    load = {
        en = function() return ENGLISH end,
        fr = function() return require("hud_manager/lang/fr") end,
        de = function() return require("hud_manager/lang/de") end,
        it = function() return require("hud_manager/lang/it") end,
        es = function() return require("hud_manager/lang/es") end,
        es_MX = function() return require("hud_manager/lang/es_MX") end,
        pt_BR = function() return require("hud_manager/lang/pt_BR") end,
        pl = function() return require("hud_manager/lang/pl") end,
        ru = function() return require("hud_manager/lang/ru") end,
        ko = function() return require("hud_manager/lang/ko") end,
        ja = function() return require("hud_manager/lang/ja") end,
        zh_Hant = function() return require("hud_manager/lang/zh_Hant") end,
        zh_Hans = function() return require("hud_manager/lang/zh_Hans") end,
    },
    LABELS = {
        [0xA08ABCF1] = "B427DD3B FCD5A0EC 60705174 D0FE5079 BEBBC7EF 0487252E 6F3ED8CF 73C56BBA 47E48FF6 2F61F5FA "
            .. "51E44213 256F47B7 66F2BCBE",
        [0x1AA006EF] = "92583356 BC068A5F A9AFC659 655A1164 7ACD87F2 0037231B A9590D87 844CA7A4 00697CB5 5740EA1A "
            .. "D4B6563E A001E777 4B64531E",
        [0x5181EBCA] = "E72679D5 B0D809B0 667B3774 3BBED4DB 3BA4A617 52379F89 A75362DC FD997901 B517CD3C DFD0C8E0 "
            .. "A70E9302 B3A6C5F9 F96F38F1",
    },
}

function language.text(english)
    local texts = language.file.texts
    if texts == nil then
        return english
    end
    if texts[english] == nil and language.untold[english] == nil then
        language.untold[english] = true
        log("no " .. language.code .. " translation: " .. english)
    end
    return texts[english] or english
end

function language.unit(name)
    return language.file.units ~= nil and language.file.units[name] or name
end

-- The name of a day of the week or of a month, both counted from zero.
function language.name(list, n)
    if language.words[list] == nil then
        local words = {}
        for word in string.gmatch(language.file[list], "[^ ]+") do
            table.insert(words, word)
        end
        language.words[list] = words
    end
    return language.words[list][n + 1]
end

-- The language of the game, or nil while the words cannot be read.
function language.read()
    local out, votes = buffer.create(512), {}
    for label, list in pairs(language.LABELS) do
        local size = call("VISE::_GET_TEXT_LABEL", "u32,buf,i32->i32", label, out, 512)
        if size == nil or size <= 0 or size > 511 then
            return nil
        end
        local hash, n = vise.joaat(buffer.readstring(out, 0, size)), 0
        for word in string.gmatch(list, "%x+") do
            n = n + 1
            if tonumber(word, 16) == hash then
                votes[n] = (votes[n] or 0) + 1
            end
        end
    end
    local best = 1
    for n in ipairs(language.CODES) do
        if (votes[n] or 0) > (votes[best] or 0) then
            best = n
        end
    end
    return language.CODES[best]
end

-- Which band a value falls into: 1 below the first cut, 2 below the second...
local function band(value, cuts)
    for i, cut in ipairs(cuts) do
        if value < cut then
            return i
        end
    end
    return #cuts + 1
end

-- The real training level, the same one the Fitness app shows. The game stores it counting from zero.
local STAT = 0x29BF0DEE
local SKILL = { cardio = 0x151FA137, focus = 0xE391E9E5 }
local SCOPE = { jason = 0x25350E5C, lucia = 0xB3634B85 }

local function skill_level(skill, who)
    local id, out = buffer.create(16), buffer.create(8)
    buffer.writeu32(id, 0, STAT)
    buffer.writeu32(id, 4, SKILL[skill])
    buffer.writeu32(id, 8, SCOPE[who])
    buffer.writeu32(id, 12, 0xFFFFFFFF)
    if call("STATS::STAT_ID_GET_INT", "buf,buf->b", id, out) ~= true then
        return nil
    end
    local level = buffer.readi32(out, 0) + 1
    if level < 1 or level > 5 then
        return nil
    end
    return level
end

local LUCIA = 0xD058819F -- joaat("player_lucia")
local ATTRIBUTE = { muscle = 29, weight = 14, health = 30, stamina = 31, focus = 33 } -- the game's own numbers

-- The attribute level goes from 0 to 100. It sets the size of the game's bars.
local function attribute(ped, which)
    local level = call("ATTRIBUTE::GET_ATTRIBUTE_RANK", "h,i32->i32", ped, which)
    return level ~= nil and level > 0 and level or nil
end

-- The duo: the relationship, the criminal profile of each one and the cooldown to switch. These are the same questions
-- the game asks to build its character switch panel.
local duo = {
    who = { "lucia", "jason" }, -- the lines, from bottom to top
    -- To the minimap (the map icons go some 12 past its edge), from one line to the next, and the side of each picture.
    margin = 16, step = 30, side = 26,
    name = { jason = 0x257E5BAC, lucia = 0x2FE5AF54 }, -- joaat("jason") and joaat("lucia")
    -- With one of these conditions the game shows both profiles; with none, only the one of the character being played.
    together = { 0xB09393B7, 0xE972EB87, 0x89F544F8 },
    level = { [2] = 0, [4] = 1, [5] = 2, [7] = 3 }, -- psychopathic, brutal, hostile and professional
    value = {}, shown_until = {}, -- the last value of each item, and until when it shows because it changed
    bond = nil, profile = {}, -- columns of the sheet
    notices = 0,
}

-- An item changed during the game: it shows for a few seconds, like the game's bars.
function duo.changed(item, value)
    local before = duo.value[item]
    if before ~= nil and value ~= nil and before ~= value then
        duo.shown_until[item] = now + TIME.changed
    end
    duo.value[item] = value or before
end

function duo.read()
    local raw = nil
    -- At the start of the story the game still hides the relationship.
    local hidden = call("PLAYER::_IS_PROTAGONIST_RELATIONSHIP_LEVEL_SUPPRESSED", "->b")
    if hidden == false then
        raw = call("PLAYER::_GET_RELATIONSHIP_STATE", "->i32")
    end
    duo.bond = raw ~= nil and raw >= 0 and raw <= 3 and SHEET.bond + raw or nil
    duo.changed("bond", duo.bond)

    local both, notes = false, {}
    for _, condition in ipairs(duo.together) do
        both = both or call("MISC::_CONDITION_IS_ACTIVE", "u32->b", condition) == true
    end
    for i, who in ipairs(duo.who) do
        local face, stage, level = nil, nil, nil
        if both or who == game.who then
            -- From 1 to 3 the profile is past the point of no return: the face cracks, cracks more and turns to stone.
            -- At 0 the level decides.
            stage = call("PLAYER::_GET_STORY_CHARACTER_TEMPERAMENT_CONDITION", "u32->i32", duo.name[who])
            if stage == 0 then
                level = call("PLAYER::_GET_STORY_CHARACTER_TEMPERAMENT_LEVEL", "u32->i32", duo.name[who])
                face = level ~= nil and SHEET.profile + (duo.level[level] or 0) or nil
            elseif stage ~= nil and stage >= 1 and stage <= 3 then
                face = SHEET.profile_final + stage - 1
            end
        end
        duo.profile[who] = face
        notes[i] = string.format("%s=%s/%s", who, tostring(stage), tostring(level))
        duo.changed("profile " .. who, face)
    end

    local note = string.format("duo: bond=%s hidden=%s both=%s %s", tostring(raw), tostring(hidden),
        tostring(both), table.concat(notes, " "))
    if note ~= duo.note and duo.notices < 20 then
        duo.note, duo.notices = note, duo.notices + 1
        log(note)
    end
end

-- What changes slowly: twice a second.
local function read_slow(ped)
    local before = game.who .. game.muscle .. game.fat

    if call("PLAYER::_GET_PLAYER_CHARACTER_HASH", "i32->u32", 0) == LUCIA then
        game.who = "lucia"
    else
        game.who = "jason"
    end
    -- Muscle and weight are 40, 60, 80 or 100. Lucia has 90 at level 4 and 100 with the special body.
    local muscle, fat = attribute(ped, ATTRIBUTE.muscle), attribute(ped, ATTRIBUTE.weight)
    if muscle ~= nil then
        game.muscle = band(muscle, game.who == "lucia" and { 50, 70, 85, 95 } or { 50, 70, 90 })
    end
    if fat ~= nil then
        game.fat = band(fat, { 50, 70, 90 })
    end
    game.bar = math.min(1, (muscle or 100) / 100)
    game.cardio = skill_level("cardio", game.who)
    game.focus = skill_level("focus", game.who)
    duo.read()

    game.hour = call("CLOCK::GET_CLOCK_HOURS", "->i32") or game.hour
    game.minute = call("CLOCK::GET_CLOCK_MINUTES", "->i32") or game.minute
    game.weekday = call("CLOCK::GET_CLOCK_DAY_OF_WEEK", "->i32") or game.weekday
    game.day = call("CLOCK::GET_CLOCK_DAY_OF_MONTH", "->i32") or game.day
    game.month = call("CLOCK::GET_CLOCK_MONTH", "->i32") or game.month
    local night = call("CLOCK::_IS_NIGHT_TIME", "->b")
    if night == nil then
        night = game.hour < 6 or game.hour >= 18
    end
    game.night = night
    game.waypoint = call("MAP::IS_WAYPOINT_ACTIVE", "->b") == true
    game.metric = call("MISC::SHOULD_USE_METRIC_MEASUREMENTS", "->b") ~= false
    game.celsius = call("MISC::_SHOULD_USE_METRIC_TEMPERATURE", "->b") ~= false
    game.h24 = call("MISC::_SHOULD_USE_24_HOUR_CLOCK", "->b") ~= false
    local weather_type = call("MISC::GET_PREV_WEATHER_TYPE_HASH_NAME", "->u32")
    if weather_type ~= nil then
        game.weather = GAME_WEATHER[weather_type]
        -- false: always in °C
        game.degrees = call("MISC::_GET_WEATHER_TYPE_TEMPERATURE", "u32,b->f32", weather_type, false)
    end

    if game.ready and game.who .. game.muscle .. game.fat == before then
        return
    end
    if game.ready then
        body_until = now + TIME.changed -- the body changed: show the new icon
    else
        -- To check on screen: each bar of the game is 216 times this level, divided by 100.
        log(string.format("level of the game bars: health=%s stamina=%s focus=%s",
            tostring(attribute(ped, ATTRIBUTE.health)), tostring(attribute(ped, ATTRIBUTE.stamina)),
            tostring(attribute(ped, ATTRIBUTE.focus))))
    end
    log(string.format("who=%s muscle=%s fat=%s cardio=%s focus=%s", game.who, tostring(muscle),
        tostring(fat), tostring(game.cardio), tostring(game.focus)))
    log(string.format("weather=%s icon=%s degrees=%s time=%02d:%02d weekday=%d day=%d month=%d "
        .. "metric=%s h24=%s night=%s", weather_type and string.format("0x%08X", weather_type) or "nil",
        tostring(game.weather), tostring(game.degrees), game.hour, game.minute, game.weekday, game.day, game.month,
        tostring(game.metric), tostring(game.h24), tostring(game.night)))
end

-- The distance left. The game only knows how many liters fit and how many are left: its consumption comes from the work
-- of the engine and changes with the car and with the driver. So the mod measures how much of the tank each km takes.
-- The average remembers the last km of each model, and a new model starts from the average of the others.
local tank = {
    -- km per tank before any car was measured, how many km this guess is worth in the average, and how many it
    -- remembers
    full = 120, guess = 1, window = 20,
    leak = 0.01, -- using more than this of the tank per second is a leak
    delay = 4, threshold = 0.03, -- on the move, the number changes every 4 s at most, and only by more than 3%
    averages = nil, -- by model, plus "all": { how many km, how much of the tank they took }
    model = nil, car = nil, capacity = 0, level = 0, -- the car (nil on foot or without a tank); `level` is from 0 to 1
    driven = 0, unsaved = 0, -- km since the last sum, and km measured since the average was saved
    read_at = 0, changes_at = 0, logged = 0,
    rings_between = nil, -- how many rings there are between the revs and the number on screen
    theirs = 0, -- how much the game's fuel ring is lit, from 0 to 1
}

function tank.log(what)
    tank.logged = tank.logged + 1
    if tank.logged <= 60 then
        local m = tank.averages[tank.model]
        log(string.format("tank: %s %s, %.1f of %.0f l, shows %.0f km (%.0f per tank, over %.1f km)", what,
            tank.model, tank.level * tank.capacity, tank.capacity, game.range, m[1] / m[2], m[1]))
    end
end

function tank.save()
    local copy = {}
    for model, m in pairs(tank.averages) do
        if m[1] > tank.guess then
            copy[model] = { round(m[1] * 1000) / 1000, round(m[2] * 1000000) / 1000000 }
        end
    end
    store("consumption", copy)
    tank.unsaved = 0
end

function tank.leave()
    if tank.model ~= nil then
        tank.log("left")
        tank.save()
    end
    tank.model, tank.car = nil, nil
end

function tank.enter(car)
    tank.leave()
    local averages = tank.averages
    if averages == nil then
        averages = {}
        for model, m in pairs(stored("consumption", "table") or {}) do
            if type(m) == "table" and type(m[1]) == "number" and type(m[2]) == "number" and m[1] > 0 and m[2] > 0 then
                averages[model] = m
            end
        end
        averages.all = averages.all or { tank.guess, tank.guess / tank.full }
        tank.averages = averages
    end
    local model = tostring(call("ENTITY::GET_ENTITY_MODEL", "h->u64", car))
    averages[model] = averages[model] or { tank.guess, tank.guess * averages.all[2] / averages.all[1] }
    tank.model, tank.car, tank.driven = model, car, 0
end

-- At every fuel reading. `running` is whether the engine is on.
function tank.measure(car, capacity, level, running)
    local entered = car ~= tank.car
    if entered then
        tank.enter(car)
    end
    local used, driven = entered and 0 or tank.level - level, tank.driven
    local leaked = used > tank.leak * (now - tank.read_at)
    tank.capacity, tank.level, tank.read_at = capacity, level, now
    if used < 0 or not running or leaked or used == 0 and driven > 1 then
        -- refueled, being towed, leaking, or the game turned consumption off: none of this counts
        tank.driven = 0
    elseif used > 0 and driven > 0.0005 then
        for _, m in ipairs({ tank.averages[tank.model], tank.averages.all }) do
            local stays = math.min(1, tank.window / (m[1] + driven))
            m[1], m[2] = (m[1] + driven) * stays, (m[2] + used) * stays
        end
        tank.driven, tank.unsaved = 0, tank.unsaved + driven
    end
    if tank.unsaved > 2 and game.speed < 1 then -- writing to disk can delay a frame: only with the car stopped
        tank.save()
    end
    local m, before = tank.averages[tank.model], game.range
    local reaches = clamp(level * m[1] / m[2], 0, 999)
    if entered or used < 0 or leaked or level == 0
        or now >= tank.changes_at and math.abs(reaches - before) >= math.max(1, tank.threshold * before) then
        game.range, tank.changes_at = reaches, now + tank.delay
    end
    if entered then
        tank.log("entered")
    end
end

local COMMON_REVS = 7000
local top_revs, next_fuel = COMMON_REVS, 0
local game_time, frozen = nil, 0

-- Aiming, on foot or in a car. The camera also counts when the aim is locked on someone.
local function read_aim()
    local camera = call("CAMERA::IS_AIM_CAM_ACTIVE", "->b") == true
    local free = call("PLAYER::IS_PLAYER_FREE_AIMING", "i32->b", 0) == true
    if camera or free then
        if not game.aiming and game.aims < 6 then
            log(string.format("aiming at %.2f s: camera=%s free=%s", now, tostring(camera), tostring(free)))
        end
        game.aims = game.aims + (game.aiming and 0 or 1)
        game.aimed_at = now
    end
    game.aiming = now - game.aimed_at < TIME.aimed
end

local function read_fast(ped, dt)
    -- The internal clock, for when the game is paused or on the full map.
    local current, elapsed = call("MISC::GET_GAME_TIMER", "->i32"), dt
    if current ~= nil and current > 0 and game_time ~= nil then
        elapsed = clamp(current - game_time, 0, 1000) / 1000 -- the speed uses this clock, which runs slower in focus
    end
    if current ~= nil and current > 0 and current == game_time then
        frozen = frozen + dt
    else
        frozen = 0
    end
    game_time = current

    game.hidden = frozen > 0.25
        or call("ANIMSCENE::_IS_CUTSCENE_PLAYING", "->b") == true
        or call("CAMERA::IS_SCREEN_FADED_OUT", "->b") == true
        or call("PLAYER::IS_PLAYER_DEAD", "i32->b", 0) == true

    read_aim()

    local car = call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
    -- On foot, the function above may still return the last car.
    local inside = car ~= nil and vise.native.handle_valid(car)
        and call("PED::IS_PED_SITTING_IN_ANY_VEHICLE", "h->b", ped) ~= false
    if inside and not game.car then
        panel_until = now + TIME.panel
    end
    game.car = inside and car or false
    if not inside then
        top_revs, next_fuel = COMMON_REVS, 0
        tank.leave()
        return
    end
    game.speed = call("ENTITY::GET_ENTITY_SPEED", "h->f32", car) or 0
    tank.driven = tank.driven + game.speed * elapsed / 1000
    -- Despite the name, in 1.0.2.1 this function returns the real engine revs (-1 without an engine).
    local revs = call("VEHICLE::GET_VEHICLE_ENVEFF_SCALE", "h->f32", car)
    game.rpm, game.revs = nil, nil
    if revs ~= nil and revs >= 0 then
        top_revs = math.max(top_revs, revs)
        game.rpm = revs -- read_engine() divides it by the limit of this engine
    end
    if now >= next_fuel then
        next_fuel = now + 0.5
        local capacity, level = buffer.create(8), buffer.create(8)
        call("VEHICLE::_GET_VEHICLE_PETROL_CAPACITY_AND_LEVEL", "h,buf,buf->", car, capacity, level)
        local total = buffer.readf32(capacity, 0)
        game.fuel = total > 0 and clamp(buffer.readf32(level, 0) / total, 0, 1) or nil
        game.nitro = call("VEHICLE::_HAS_NITROUS", "h->b", car) == true
        if game.fuel ~= nil then
            tank.measure(car, total, game.fuel, game.rpm == nil or game.rpm >= 1)
        else
            tank.leave()
        end
    end
end

-- Reading the game: what is only in its memory ----------------------------------------------
-- Addresses of 1.0.2.1. Read only, and everything is checked: if something does not match (another version of the game,
-- for example), the mod uses the usual values and the options in F3.
--
-- vise.memory.read costs about 6 ms per read of the game's memory, be it 1 or 4096 bytes. On every frame that would
-- ruin the frame rate, so there are two ways:
--   run_searches(): finds where each thing lives, with one slow read at a time and a pause between them;
--   peek(): once found, looks at the value through a function of the game, which costs almost nothing.

local ADDRESS = {
    proof = 0x0677FB61, -- the text "OceanWaveSim": checks the game version and peek()
    settings = 0x0AAD3CE0, settings_type = 0x06194CC0,
    screens = 0x0999ABD8, slots = 0x078AEED0, keys = 0x0AB77B90,
    panel = 0x074DFAC0, panel_pointer = 0x09E24E00, panel_type = 0x061C25E0,
    rows = 0x075277B8, row_type = 0x061CAE80, -- the rows of the game's Settings
    character = 0x0AB56E38, character_components = 0x0ABBEECC, vehicle_components = 0x0ABBDFE4,
    threads = 0x09DF7858, script_store = 0x09DD7BC8, heaps = 0x0ABC3C20, -- the game's scripts
    finish = 0x0B000000, -- below this is the executable itself, where reading is cheap
}
-- Screens that cover the game: the mod hides behind them. The numbers are the joaat of the names.
local COVERING = {
    [0x01C46AD2] = "pause_menu", [0x72417E17] = "settings_menu", [0x4CE02008] = "shop_menu",
    [0x81B00DFB] = "atm", [0x4BE46800] = "laptop", [0x8BFDEBA1] = "lobby_menu",
    [0xD18A333E] = "help_menu", [0xA053BDA2] = "credits", [0x85F484DE] = "cellphone_camera",
}

local base = nil -- where the executable is in memory
local setting = { game = false, x = 1, y = 1, text = 1, letter = 1, radar = 0, big = false, bars = true }

-- MISC::GET_HASH_KEY takes a text of the game and returns its hash. In that text, bit 2 of byte 0x14 means "the letters
-- are at the address stored in 0x28": with any address there, the hash tells which bytes are at it, up to the first
-- zero. Hash 0 is a zero byte, and an invalid address only makes the call fail (nil).
local peek_works = nil -- nil: not checked yet
local game_text = buffer.create(0x30)

local function peek(address)
    buffer.writeu8(game_text, 0x14, 4)
    buffer.writeu32(game_text, 0x28, address % 4294967296)
    buffer.writeu32(game_text, 0x2C, math.floor(address / 4294967296))
    return call("MISC::GET_HASH_KEY", "buf->u32", game_text)
end

-- The way back: from the hash to the bytes. The game's function does not tell upper from lower case, so 0x41 to 0x5A
-- come out as 0x61 to 0x7A; the small numbers and the bits the mod uses are not affected.
local BYTES_OF_HASH = { [0] = "" }
for b = 1, 255 do
    BYTES_OF_HASH[vise.joaat(string.char(b))] = string.char(b)
end

local function bytes_at(address, neighbours)
    local h = peek(address)
    local found = h and BYTES_OF_HASH[h]
    if h == nil or found ~= nil or neighbours == 0 then
        return found
    end
    local rest = bytes_at(address + 1, neighbours - 1)
    for b = 1, rest and 255 or 0 do
        if vise.joaat(string.char(b) .. rest) == h then
            BYTES_OF_HASH[h] = string.char(b) .. rest
            return BYTES_OF_HASH[h]
        end
    end
    return nil
end

local function byte_at(address)
    local bytes = bytes_at(address, 7)
    return bytes and (string.byte(bytes, 1) or 0)
end

-- What peek() answers while the pointer stored at `address` is `value`. There can be more than one pair, because each
-- zero byte ends the text.
local function pointer_marks(address, value)
    local bytes, marks, i = "", {}, 1
    for n = 0, 5 do
        bytes = bytes .. string.char(math.floor(value / 256 ^ n) % 256)
    end
    while i <= 6 do
        local zero = string.find(bytes, "\0", i, true) or 7
        local chunk = string.gsub(string.sub(bytes, i, zero - 1), "\\", "/") -- the game turns \ into /
        if string.sub(chunk, 1, 1) == '"' then -- and, between quotes, only what is inside them counts
            chunk = string.match(chunk, '^"([^"]*)')
        end
        table.insert(marks, { address + i - 1, chunk == "" and 0 or vise.joaat(chunk) })
        i = zero + 1
    end
    return marks
end

local function still_valid(marks)
    for _, m in ipairs(marks) do
        if peek(m[1]) ~= m[2] then
            return false
        end
    end
    return true
end

-- A search is a plain function that reads what it needs. When the slow read of the frame was already spent, mem() stops
-- the function halfway; on the next frame it starts over, and what was already read comes from `remembered`.
local STOP = "this read waits for the next frame"
local BETWEEN_READS = 0.15
local free_reads, slow_reads, remembered, forever = 0, 0, {}, {}

local function mem(address, size, fixed)
    if address == nil or address < 0x10000 or vise.memory == nil then
        return nil
    end
    local where = fixed and forever or remembered
    if where[address] == nil then
        if address < base or address >= base + ADDRESS.finish then
            if free_reads == 0 then
                error(STOP, 0)
            end
            free_reads, slow_reads = free_reads - 1, slow_reads + 1
        end
        local ok, data = pcall(vise.memory.read, address, size)
        where[address] = ok and data or false
    end
    return where[address] or nil
end

local function u64(data, where)
    return buffer.readu32(data, where) + buffer.readu32(data, where + 4) * 4294967296
end

local function pointer(address)
    local data = mem(address, 8)
    return data and u64(data, 0)
end

-- Like mem(), for small things the game keeps close together: reads the whole page, which costs the same, and the
-- neighbour comes along. Returns the data and where in it the thing starts.
local function near(address, size)
    local page = address - address % 4096
    if address + size > page + 4096 then
        return mem(address, size), 0
    end
    return mem(page, 4096), address - page
end

-- Like mem(), for what the game changes at any time: if it changed since it was read, reads it again. Without this, a
-- search over many frames could follow a place that already belongs to another object. The marks are kept in
-- `remembered`, at the negative address.
local function changing_mem(address, size)
    if remembered[address] ~= nil and peek_works and not still_valid(remembered[-address]) then
        remembered[address] = nil
    end
    if remembered[address] == nil then
        remembered[-address] = { { address, peek(address) }, { address + 1, peek(address + 1) } }
    end
    return mem(address, size)
end

local searches = {} -- each one returns true when it finds; if not, false and where it stopped, for vise.log
local function request(name, from_scratch)
    local b = searches[name]
    b.requested, b.when = true, now
    if from_scratch then
        b.remembered, b.pause = {}, 1
    end
end

function searches.settings()
    local owner = pointer(base + ADDRESS.settings)
    local object = owner and pointer(owner + 8)
    local d = object and mem(object, 0xB90)
    setting.game = false
    if not d or u64(d, 0) ~= base + ADDRESS.settings_type then
        return false, "object of the settings"
    end
    local a = 0x848 + 0x2C8
    local x, y = buffer.readf32(d, a + 0x04), buffer.readf32(d, a + 0x08)
    local letter, radar, big = buffer.readu32(d, a + 0x1C), buffer.readu32(d, a + 0x68), buffer.readu32(d, a + 0x74)
    if not (x >= 0.5 and x <= 1 and y >= 0.5 and y <= 1) or radar > 8 or big > 1 then
        return false, "values of the settings"
    end
    setting.x, setting.y, setting.radar, setting.big = x, y, radar, big == 1
    setting.text, setting.letter = letter, CLOCK.scale[letter] or 1
    setting.bars = buffer.readu8(d, a + 0x50) ~= 0
    setting.game = true
    return true
end

-- The game has a slot for each part of the HUD, with its state already decided: 1, 4 and 5 on screen; 2 removed at once
-- (focus, quick menu, death, cutscene); 8 and 10 hidden slowly; 0 not decided yet.
-- The last four are optional, and the mod works without them: the armor, the quick navigation, on screen while the down
-- button is held, the next turn of the route and the street name.
local FIRST_SLOT, LAST_SLOT = 25, 116
local SLOTS = {
    { "minimap", 34 }, { "clock", 116 }, { "bars", 59 }, { "health", 62 }, { "stamina", 63 }, { "oxygen", 87 },
    { "focus", 60 }, { "panel", 68 }, { "rings", 31 },
    { "armor", 64, optional = true },
    { "navigation", 79, optional = true },
    { "route", 92, optional = true },
    { "street", 25, optional = true },
}
local STATES = { [0] = true, [1] = true, [2] = true, [4] = true, [5] = true, [8] = true, [10] = true }
local slots = {} -- where: the address of the state of each one; marks: what changes when the game rebuilds the slots
local state = {} -- the state of each slot now; empty while the mod does not know

function searches.slots()
    local manager = pointer(base + ADDRESS.slots)
    if manager == 0 then
        searches.slots.pause = 1 -- the game took the HUD down (loading, for example): looks again every second
        return false
    end
    local list = manager and mem(manager + 0x20 + 8 * FIRST_SLOT, 8 * (LAST_SLOT - FIRST_SLOT + 1))
    if not list then
        return false, "list of slots"
    end
    local where = {}
    for _, v in ipairs(SLOTS) do
        local slot = u64(list, 8 * (v[2] - FIRST_SLOT))
        local d = mem(slot, 0x10)
        local e, number = d and buffer.readu32(d, 0), d and buffer.readu32(d, 0x0C)
        if number == v[2] and STATES[e] then
            where[v[1]] = slot
        elseif not v.optional then
            return false, string.format("slot %d (%s): number=%s state=%s", v[2], v[1], tostring(number), tostring(e))
        end
    end
    local marks = pointer_marks(base + ADDRESS.slots, manager)
    table.insert(marks, { manager + 0x408, peek(manager + 0x408) }) -- how many times the rules were reloaded
    slots = { where = where, marks = marks }
    return true
end

local screens, covered = { marks = {} }, false
function searches.screens()
    local owner = pointer(base + ADDRESS.screens)
    local d = owner and mem(owner + 0x20, 0x10)
    local count = d and math.min(256, buffer.readu16(d, 8)) or 0
    local list = count > 0 and u64(d, 0)
    local pieces = list and mem(list, count * 16)
    screens = { marks = {} }
    if not pieces then
        return false, "list of screens"
    end
    for i = 0, count - 1 do
        local piece = u64(pieces, i * 16 + 8)
        table.insert(screens, { name = buffer.readu32(pieces, i * 16), piece = piece,
            marks = pointer_marks(list + i * 16 + 8, piece) })
    end
    screens.marks = pointer_marks(owner + 0x20, list)
    return true
end

-- Characters and vehicles are made of components, kept in separate lists: each object has a row of slots, and each type
-- of component says where its list starts and how much one takes. Returns where the components `first` to `last` of the
-- object are and the address of the first slot; nothing, if the object is of another type.
local function object_components(list, kind, object, first, last)
    local d, l = mem(object + 0x9C, 4), mem(base + list, 0x24)
    if d == nil or l == nil then
        return nil
    end
    local id, per_object, count = buffer.readu32(d, 0), buffer.readu32(l, 0), last - first + 1
    if math.floor(id / 0x20000) % 32 ~= kind or last >= per_object then
        return nil
    end
    local row = u64(l, 0x0C) + 2 * (id % 0x20000 * per_object + first)
    local slots, blocks = changing_mem(row, 2 * count), mem(u64(l, 0x1C) + 16 * first, 16 * count, true)
    if slots == nil or blocks == nil then
        return nil
    end
    local matches = {}
    for i = 0, count - 1 do
        local slot = buffer.readu16(slots, 2 * i)
        if slot ~= 0xFFFF then
            matches[first + i] = u64(blocks, 16 * i) + slot * u64(blocks, 16 * i + 8)
        end
    end
    return matches, row
end

-- The gearbox and the engine of the current car: fills `m` and returns at which point it stopped, if it did.
local function find_engine(m)
    local ped = pointer(base + ADDRESS.character)
    local components = ped and ped ~= 0 and object_components(ADDRESS.character_components, 3, ped, 0x47, 0x47)
    local d = components and components[0x47] and mem(components[0x47] + 0x10, 0x8E0)
    if not d then
        return "character"
    end
    local bits, car = buffer.readu32(d, 0), 0
    if math.floor(bits / 0x20) % 2 == 1 then
        car = u64(d, 0x888)
    elseif math.floor(bits / 0x800) % 2 == 1 then
        car = u64(d, 0x8D8)
    end
    local car_components, row = nil, nil
    if car ~= 0 then
        car_components, row = object_components(ADDRESS.vehicle_components, 2, car, 0x10, 0x12)
    end
    if car_components == nil then
        return "vehicle"
    end
    local engines = car_components[0x12] and mem(car_components[0x12] + 0xEC, 12)
    local data = engines and buffer.readu32(engines, 0) > 0 and mem(u64(engines, 4) + 0x34, 0x40)
    local limit = data and buffer.readf32(data, 0x3C) or 0
    if limit >= 100 and limit <= 3000 then
        m.limit = limit * 9.549296 -- from rad/s to rpm
    end
    local gearbox = car_components[0x10] and car_components[0x10] + 0xD4
    local c = gearbox and mem(gearbox, 0x28)
    if not c then
        return nil -- bicycle, boat: no gears
    end
    local count, reverse, first_gear = buffer.readi32(c, 0x10), buffer.readi32(c, 0x20), buffer.readi32(c, 0x24)
    m.summary = string.format("gearbox of %d, reverse=%d first=%d", count, reverse, first_gear)
    if count < 0 or count > 16 or reverse < -1 or reverse > 2 or first_gear < 0 or first_gear > 2 then
        return "gearbox" -- garbage: the component changed slots right at this moment
    end
    if count - first_gear > 1 then -- with a single gear there is nothing to show
        m.gearbox, m.row, m.count, m.reverse, m.first_gear = gearbox, row, count, reverse, first_gear
        m.requested = buffer.readi32(c, 0x08) -- the requested one: the engaged one only changes when the shift ends
        m.marks = remembered[-row]
    end
    return nil
end

local engine = { car = nil }
function searches.engine()
    local m = { car = engine.car }
    m.stopped = find_engine(m)
    engine = m
    return m.stopped == nil
end

-- The keys the player saved in the game: the mod's menu answers to them, and they are the ones it shows.

local keys = {
    -- Each action of the menu: the game action that does the same, the key of the kit and its number on Windows.
    actions = {
        { "accept", 0x43DBF61F, "RETURN", 0x0D }, { "back", 0x308588E6, "BACK", 0x08 },
        { "alt", 0xFBD7B3E6, "SPACE", 0x20 }, { "extra", 0xD596CFB0, "F", 0x46 },
        { "tab_left", 0xCBD5B26E, "Q", 0x51 }, { "tab_right", 0x110AD1D2, "E", 0x45 },
        { "up", 0x911CB09E, "UP", 0x26 }, { "down", 0x4403F97F, "DOWN", 0x28 },
        { "left", 0xAD7FCC5B, "LEFT", 0x25 }, { "right", 0x65F9EC5B, "RIGHT", 0x27 },
    },
    -- The drawing of each controller button in the kit and the actions it does.
    buttons = {
        btn_a = { "accept" }, btn_b = { "back" }, btn_x = { "alt" }, btn_y = { "extra" }, btn_lb = { "tab_left" },
        btn_rb = { "tab_right" }, btn_dpad = { "up", "down", "left", "right" },
    },
    shown = {}, -- which key to show for each action
    marks = {}, -- what changes in memory when the player changes one of them
    -- The sheet of keys (tools/draw_keys.py): squares of 64, one every 68, 15 per row. The right size on screen is 32.
    file = PICTURES .. "keys.png", width = 1024, height = 1024, side = 64, step = 68, per_row = 15, sheet = {},
    -- The buttons of a PlayStation controller, in a row of their own: the kit only draws the Xbox ones.
    playstation = {}, playstation_row = 7,
}
do
    local n = 0
    for first, last in string.gmatch("41-5A 30-39 70-7B 1B 09 14 A0-A5 20 0D 08 2D 2E 24 23 21 22 13 26 28 25 27 BC BE "
        .. "BF BA DE BD BB DB DD DC C0 60-69 6B 6D 6A 6F 6E 01 02 04-06", "(%x+)%-?(%x*)") do
        for keycode = tonumber(first, 16), tonumber(last ~= "" and last or first, 16) do
            keys.sheet[keycode] = { n % keys.per_row * keys.step, math.floor(n / keys.per_row) * keys.step }
            n = n + 1
        end
    end
    for i, button in ipairs({ "btn_a", "btn_b", "btn_x", "btn_y", "btn_lb", "btn_rb" }) do
        keys.playstation[button] = { (i - 1) * keys.step, keys.playstation_row * keys.step }
    end
end

-- The key of the kit still works along with the player's one, unless the player uses it for another action.
function keys.apply(saved)
    local taken = {}
    for _, a in ipairs(keys.actions) do
        taken[saved[a[1]] or 0] = a[1]
    end
    for _, a in ipairs(keys.actions) do
        local action, chosen = a[1], saved[a[1]]
        keys.shown[action] = keys.sheet[chosen] ~= nil and chosen or a[4]
        local bound = { chosen }
        if taken[a[4]] == nil or taken[a[4]] == action then
            table.insert(bound, a[3])
        end
        if Input.bind ~= nil then
            Input.bind(action, bound)
        end
    end
end
keys.apply({})

-- In the game's table the actions come in groups of 16, with one mark byte for each place; 0x80 is an empty place, and
-- a group with none is full: the action may be in the next one.
function keys.find_action(action, groups, count)
    local group, mark = math.floor(action / 128) % count, action % 128
    for _ = 1, count do
        local d, o = near(groups + group * 0x90, 0x90)
        local empty = d == nil
        for i = 0, d and 15 or -1 do
            local m = buffer.readu8(d, o + i)
            if m == mark and buffer.readu32(d, o + 0x10 + 8 * i) == action then
                return buffer.readu16(d, o + 0x14 + 8 * i)
            end
            empty = empty or m == 0x80
        end
        if empty then
            return nil
        end
        group = (group + 1) % count
    end
    return nil
end

-- The key of an action and the marks of the path to it. The action has a list of uses, and each use points to the codes
-- that work for it: up to 0xFE is a key or a mouse button, with its number on Windows; the controller ones come after.
-- Outside the game's menus the use may be off: it only loses to one that is on.
function keys.of_action(actions, number)
    local spare, spare_marks = nil, {}
    local a, oa = near(actions + number * 0x160, 0x10)
    local count, list = a and buffer.readu32(a, oa + 4) or 0, a and u64(a, oa + 8)
    for i = 0, math.min(count, 16) - 1 do
        local l, ol = near(list + 8 * i, 8)
        local use = l and u64(l, ol)
        local u, ou = nil, 0
        if use ~= nil then
            u, ou = near(use, 0x48)
        end
        local c, oc = nil, 0
        if u ~= nil then
            c, oc = near(u64(u, ou + 0x10), 0x10)
        end
        local codes = c and u64(c, oc + 8)
        for j = 0, c and math.min(buffer.readu32(c, oc + 4), 8) - 1 or -1 do
            local d, od = near(codes + 12 * j, 4)
            local keycode = d and buffer.readu32(d, od) or 0
            if keycode >= 1 and keycode <= 0xFE then
                local marks = pointer_marks(use + 0x10, u64(u, ou + 0x10))
                table.insert(marks, { codes + 12 * j, peek(codes + 12 * j) })
                if keycode >= 0x7C and keycode <= 0x87 then
                    -- F13 to F24, which no keyboard has: a key remapping program presses them in place of another
                    keycode = nil
                end
                if buffer.readu8(u, ou + 0x41) ~= 0 then
                    return keycode, marks
                elseif spare == nil then
                    spare, spare_marks = keycode, marks
                end
            end
        end
    end
    return spare, spare_marks
end

function searches.keys()
    local d = mem(base + ADDRESS.keys, 0x50)
    local count = d and buffer.readu32(d, 0x30) or 0
    if count < 1 or count > 1024 or u64(d, 0x38) < 0x10000 or u64(d, 0x48) < 0x10000 then
        return false, "table of the keys"
    end
    local saved, all_marks, summary = {}, {}, {}
    for _, a in ipairs(keys.actions) do
        local number = keys.find_action(a[2], u64(d, 0x38), count)
        local keycode, marks = nil, {}
        if number ~= nil then
            keycode, marks = keys.of_action(u64(d, 0x48), number)
        end
        saved[a[1]] = keycode
        for _, m in ipairs(marks) do
            table.insert(all_marks, m)
        end
        table.insert(summary, a[1] .. "=" .. (keycode and string.format("%02X", keycode) or "nil"))
    end
    keys.marks = all_marks
    keys.apply(saved)
    log(string.format("game keys at %.2f s: %s", now, table.concat(summary, " ")))
    return true
end

-- When the menu opens: if the player changed a key since the last time, reads all of them again.
function keys.check()
    if peek_works and #keys.marks > 0 and not still_valid(keys.marks) then
        keys.marks = {}
        request("keys", true)
    end
end

-- Description of the rows in the game's Settings > Display -----------------------------------
-- VISE creates the rows without a description (field +0x20 stays at zero). Here the mod finds the rows in the game's
-- list and writes the number of one of our texts to that field. The game reads it every time the selected row changes.
--
-- The one that writes is MISC::_STRING_TO_TEXT_LABEL with size 4: three letters and a zero, exactly 4 bytes. That is
-- why the number of the text is always three letters ("hm1", "hm2"...) read as u32.
local help = { texts = {}, when = 0, notices = 0, text = buffer.create(0x30) }

function help.report(text)
    if text ~= help.last_notice and help.notices < 12 then
        help.last_notice, help.notices = text, help.notices + 1
        log(string.format("descriptions at %.2f s: %s", now, text))
    end
end

-- The texts in the same order as the row_add calls, one for each row (up to 15). Call it right after them.
function help.write(texts)
    help.texts, help.has, help.marks, help.search = {}, {}, nil, nil
    help.has[vise.joaat("RAL")], help.has[vise.joaat("SAL")] = 0, 0
    for i, text in ipairs(texts) do
        local letters = "hm" .. string.char(0x30 + i)
        local number = string.byte("h") + string.byte("m") * 256 + (0x30 + i) * 65536
        local ok, done, reason = pcall(vise.gameui.text_set, number, text)
        if not (ok and done) then
            help.report(string.format("text %d refused (%s)", i, tostring(ok and reason or done)))
            number = nil
        end
        help.texts[i] = { number = number, hash = vise.joaat(letters) }
        -- The labels VISE gives go from 0x4C415251 to 0x4C415350: in memory, any byte and "RAL" or "SAL". The
        -- description comes right after: empty, or one of ours.
        help.has[vise.joaat("RAL" .. letters)], help.has[vise.joaat("SAL" .. letters)] = i, i
    end
    if help.list == nil then
        request("rows")
    end
end

-- The game's list of rows is created once, when it starts, and never moves.
function searches.rows()
    local holder = pointer(base + ADDRESS.rows)
    local d = holder ~= nil and holder ~= 0 and mem(holder, 0x38)
    if not d then
        return false, "list of the rows"
    end
    local where, size, room, links = u64(d, 0), buffer.readu32(d, 8), buffer.readu32(d, 0xC), u64(d, 0x28)
    if size ~= 0x90 or room < 8 or room > 4096 or where < 0x10000 or links < 0x10000 then
        return false, string.format("list of the rows: size=%d room=%d", size, room)
    end
    help.list = { holder = holder, where = where, room = room, links = links }
    help.kind = pointer_marks(0, base + ADDRESS.row_type)
    return true
end

-- A slice of the sweep: 256 rows per frame, to keep it light. Returns true at the end.
function help.sweep(search)
    local l = help.list
    local finish = math.min(l.room, search.i + 256)
    for i = search.i, finish - 1 do
        local where = l.where + i * 0x90
        local label = peek(where + 0x1D)
        local has = label ~= nil and help.has[label] or nil
        for _, m in ipairs(has ~= nil and help.kind or {}) do
            if peek(where + m[1]) ~= m[2] then
                has = nil -- not an on and off row
            end
        end
        if has ~= nil then
            table.insert(search.matches, { i = i, where = where, label = label, has = has })
        end
    end
    search.i = finish
    return finish == l.room
end

-- Of the matches, the ones in use, with the position of each one; or nil and the reason.
function help.pick(matches)
    local l, count = help.list, #help.texts
    if #matches == 0 then
        return matches
    end
    -- A returned row keeps its old data: only the one with the 17 low bits of the link set is in use.
    local first, last = matches[1].i, matches[#matches].i
    if last - first >= 1024 then
        return nil, "rows too far from each other"
    end
    slow_reads = slow_reads + 1
    local ok, links = pcall(vise.memory.read, l.links + first * 4, (last - first + 1) * 4)
    if not ok or links == nil then
        return nil, "could not read which rows are in use"
    end
    local in_use, tally = {}, {}
    for _, a in ipairs(matches) do
        if buffer.readu32(links, (a.i - first) * 4) % 131072 == 131071 then
            -- The priority gives the order of the row_add calls: the first row has the highest, the last one has 1.
            local empty = peek(a.where + 0x19) == 0 and peek(a.where + 0x1A) == 0 and peek(a.where + 0x1B) == 0
            a.which = count + 1 - (empty and byte_at(a.where + 0x18) or 0)
            tally[a.which] = (tally[a.which] or 0) + 1
            table.insert(in_use, a)
        end
    end
    for i = 1, count do
        if #in_use > 0 and (tally[i] == nil or tally[i] * count ~= #in_use) then
            return nil, string.format("%d rows in use, and there should be %d", #in_use, count)
        end
    end
    return in_use
end

-- Writes the number of the text to a row, if it is still as it was found. Returns true when it is there.
function help.put(a)
    local t = help.texts[a.which]
    if t.number == nil or a.has == a.which then
        return a.has == a.which
    end
    if peek(a.where + 0x1D) ~= a.label then
        return false
    end
    for i = 0x20, a.has == 0 and 0x23 or 0 do
        if peek(a.where + i) ~= 0 then
            return false -- it already has a description that is not ours
        end
    end
    -- A text of the game with the letters inside it (byte 0x14 at zero): the function copies up to size - 1 letters and
    -- adds a zero.
    buffer.writeu32(help.text, 0x28, t.number)
    call("MISC::_STRING_TO_TEXT_LABEL", "buf,u64,i32->", help.text, a.where + 0x20, 4)
    return peek(a.where + 0x20) == t.hash
end

-- Call it on every frame: almost always it is four peeks every 0.1 s. The game rebuilds the rows on each tab change.
function help.update()
    local l = help.list
    if l == nil or #help.texts == 0 or help.search == nil and now < help.when then
        return
    end
    if help.search == nil then
        help.when = now + 0.1
        local again = help.check_at ~= nil and now >= help.check_at
        if help.marks ~= nil and still_valid(help.marks) and not again then
            return
        end
        -- The marks come before the sweep: if the game touches the list in the middle of it, start over.
        help.marks, help.check_at, help.search = {}, nil, { i = 0, matches = {} }
        -- how many in use, the next free one and how many were returned
        for _, where in ipairs({ 0x10, 0x20, 0x24, 0x25 }) do
            table.insert(help.marks, { l.holder + where, peek(l.holder + where) })
        end
    end
    if not help.sweep(help.search) then
        return
    end
    local matches = help.search.matches
    help.search = nil
    if not still_valid(help.marks) then
        help.marks = nil
        return
    end
    local rows, reason = help.pick(matches)
    if rows == nil then
        help.report(reason)
        return
    end
    local correct, new_ones = 0, 0
    for _, a in ipairs(rows) do
        if help.put(a) then
            correct = correct + 1
            new_ones = new_ones + (a.has ~= a.which and 1 or 0)
        end
    end
    if #rows > 0 then
        help.report(string.format("%d of %d rows", correct, #rows))
    end
    if new_ones > 0 then
        help.check_at = now + 0.5 -- VISE clears the field when it creates the row: check once if it stayed
    end
end

-- Reading the game: hunger and tiredness -----------------------------------------------------

-- The game only says when it is over: a character is hungry 28 hours of the game after the last meal, and tired 48
-- after the last sleep. Both times are in one of the modules of the story mode, which cooldown.follow() finds. From
-- there: module > what it saves > one for each character > list of { time, what happened }.
local needs = {
    GAMEMODES = 0x17CA1D94, -- the script with these types: the number in its table and the hash
    MODULE = { 0x149, 0x1935D73F }, SAVED = { 0x14AA, 0x82209E95 },
    OF = { lucia = { 0x30E, 0x27E6B4AA, place = 0 }, jason = { 0xF51, 0xE4560E45, place = 1 } },
    KINDS = { [9] = "hunger", [8] = "sleep" }, LASTS = { hunger = 100800, sleep = 172800 }, -- in seconds of the game
    module = nil, -- where the module is; found with the path to the cooldown rules
    times = {}, marks = nil, from = nil, who = nil, -- what the search read, and whose it was
    -- The result: how much is left, from 0 to 1. nil: unknown.
    hunger = nil, sleep = nil,
    shown_until = 0, shown = nil, when = 0, notices = 0,
}

-- Reading the game: time left until you can switch characters --------------------------------

-- This only exists in the game's scripts. Each character has a list of rules, and each rule says why the switch is
-- blocked and until when. The path to it: thread of the story mode > task of each frame > modules of the mode > owner
-- of the rules of each character > rules.
-- The game moves these objects when it cleans the memory of the scripts. That is why each step leaves its mark, and
-- update() checks all of them before trusting what it read.
local cooldown = {
    STORY = 0x5B5EEFFE, SCRIPTBASE = 0xE435BF6C, GM_STORY = 0x0E8E47D1, -- the game's scripts
    -- Types of object: the number in the script's table and the hash.
    TARGET = { 0x236, 0x78CAC308 }, TASK = { 0x431, 0xD0159836 }, MODE = { 0x47, 0x06F7AA66 },
    MODULES = { 0x187, 0x937D990F }, OWNER = { 0x11E8, 0x34A48990 }, LIST = { 0x5419, 0x45B1F728 },
    -- The rules for which the game shows the clock. The others (combat, distance, mission) have no set time to end.
    RULES = {
        { 0x14EF, 0x4B725CF6, name = "travel", size = 0x120 },
        { 0x9C3, 0x683D2ADA, name = "busy", size = 0x44 },
        { 0x457, 0xBCB17EAB, name = "deadline", size = 0x40 },
        { 0xCD1, 0xF659FC2C, name = "police", size = 0x68 }, -- at least 20 s, and as long as the police is after you
    },
    WHO = { [0x072B3FF4] = "jason", [0x257E5BAC] = "jason", [0xD058819F] = "lucia", [0x2FE5AF54] = "lucia" },
    FAR = 14 * 86400, -- an end further away than this, in the game clock, is not to be trusted
    pace = 30, -- seconds of the game in one real second
    root = nil, records = {}, owners = nil, marks = {}, rules = nil, -- what the search found
    came = "nothing", -- the type of the last object that was not the expected one, for vise.log
    -- The result. nil: unknown; false: free; or { reason, remaining, finish, finish_ms }, without `remaining` if there
    -- is no set time.
    jason = nil, lucia = nil,
    when = 0, note = nil, notices = 0,
}

-- A 32 bit number the way the game writes hashes.
function cooldown.hex(n)
    return string.format("0x%04X%04X", math.floor(n / 65536), n % 65536)
end

function cooldown.mark(marks, address, value)
    for _, m in ipairs(pointer_marks(address, value)) do
        table.insert(marks, m)
    end
end

-- Like pointer_marks(), for numbers: the text peek() sees goes up to the first zero, which can be after the number.
-- What comes next is already in `d`; without a zero until the end of `d`, the last chunk gets no mark.
function cooldown.mark_numbers(marks, d, where, size, address)
    local i, finish = where, buffer.len(d)
    while i < where + size do
        local letters, n = {}, i
        while n < finish and buffer.readu8(d, n) ~= 0 do
            table.insert(letters, string.char(buffer.readu8(d, n)))
            n = n + 1
        end
        if n >= finish then
            return
        end
        local chunk = string.gsub(table.concat(letters), "\\", "/")
        if string.sub(chunk, 1, 1) == '"' then
            chunk = string.match(chunk, '^"([^"]*)')
        end
        table.insert(marks, { address + i, chunk == "" and 0 or vise.joaat(chunk) })
        i = n + 1
    end
end

function cooldown.good_address(address)
    return address ~= nil and address >= 0x10000 and address < 2 ^ 47 and address % 8 == 0
end

-- Is the record at `address` the one of this type? Returns its marks, or nil. The hash is at 0x18 and the number right
-- after, so most of the time there is no need to read. If the number is another one, the hash decides.
function cooldown.record(address, kind)
    if not cooldown.good_address(address) then
        return nil
    end
    local marks = pointer_marks(address + 0x18, kind[2] % 2 ^ 32 + kind[1] * 2 ^ 32)
    if not still_valid(marks) then
        local r = mem(address, 0x20)
        cooldown.came = r and cooldown.hex(buffer.readu32(r, 0x18)) or "nothing"
        if not r or buffer.readu32(r, 0x18) ~= kind[2] then
            return nil
        end
        marks = {}
        cooldown.mark_numbers(marks, r, 0x18, 4, address)
    end
    return marks
end

-- Reads an object of the scripts and checks its type: the first 8 bytes point to the record of the type, which is in
-- the script's table. A type that came from another script is not in it.
function cooldown.object(marks, address, size, type_base, kind)
    local d = cooldown.good_address(address) and mem(address, size)
    if not d then
        return nil
    end
    local record = u64(d, 0)
    if record ~= cooldown.records[kind] and (type_base == nil or record ~= type_base + 0x88 * kind[1]) then
        if cooldown.record(record, kind) == nil then
            return nil
        end
        cooldown.records[kind] = record -- checked: not read again until the path is redone
    end
    cooldown.mark(marks, address, record)
    return d
end

-- The pointer stored at `where` in the object already read.
function cooldown.link(marks, d, where, address)
    local p = u64(d, where)
    if not cooldown.good_address(p) then
        return nil
    end
    cooldown.mark(marks, address + where, p)
    return p
end

-- The items of a list of the scripts, already read into `d`: the address of each one and where it is stored.
function cooldown.items(marks, d, address, limit)
    local count, items = buffer.readu32(d, 0x10), {}
    if count > limit then
        return nil
    end
    -- how many there are, and the version, which changes on every edit
    cooldown.mark_numbers(marks, d, 0x10, 8, address)
    if count == 0 then
        return items
    end
    local vector = cooldown.link(marks, d, 0x08, address)
    local v = vector and mem(vector, 0x28 + 8 * math.min(count, 507))
    if not v or buffer.readu32(v, 0x08) < count or buffer.readu32(v, 0x10) ~= 8 then
        return nil
    end
    cooldown.mark(marks, vector, u64(v, 0))
    for i = 0, count - 1 do
        local piece, where = v, 0x28 + 8 * i
        if i >= 507 then -- it did not fit in the first read
            local chunk = math.floor((i - 507) / 512)
            piece = mem(vector + 4096 * (chunk + 1), 8 * math.min(512, count - 507 - 512 * chunk))
            where = 8 * ((i - 507) % 512)
        end
        if not piece then
            return nil
        end
        table.insert(items, { p = u64(piece, where), held_at = vector + 0x28 + 8 * i })
    end
    return items
end

-- Where the program of a script is, by the hash of its name. The game keeps all of them in a store: the rest of the
-- division of the hash says which bucket to look in, and each entry { hash, slot, next } leads to the next one of the
-- same bucket.
function cooldown.program(hash)
    local g, none = mem(base + ADDRESS.script_store, 0xA0), 2 ^ 32 - 1
    local buckets = g and buffer.readu32(g, 0x98) or 0
    if buckets == 0 then
        return nil
    end
    local d, where = near(u64(g, 0x90) + 4 * (hash % buckets), 4)
    local i = d and buffer.readu32(d, where) or none
    for _ = 1, 64 do
        if i ~= none then
            d, where = near(u64(g, 0x80) + 12 * i, 12)
        end
        if i == none or not d then
            return nil
        elseif buffer.readu32(d, where) == hash then
            local slot = buffer.readu32(d, where + 4) % 2 ^ 22 -- the high bits are something else
            return slot ~= 2 ^ 22 - 1 and pointer(u64(g, 0x38) + buffer.readu32(g, 0x40) * slot) or nil
        end
        i = buffer.readu32(d, where + 8)
    end
    return nil
end

-- Where the type table of a script starts; or nil and what was there instead. `kind` is one of those the mod uses from
-- it: its record shows that the table is the expected one, and the marks on it tell when it leaves.
function cooldown.types(marks, hash, kind)
    cooldown.came = "nothing"
    local program = cooldown.program(hash)
    local d = cooldown.good_address(program) and mem(program, 0x40)
    local count = d and buffer.readu32(d, 0x2C) or 0
    local type_base = count > kind[1] and buffer.readu32(d, 0x10) == hash and u64(d, 0x30) or nil
    local own_marks = cooldown.good_address(type_base) and cooldown.record(type_base + 0x88 * kind[1], kind)
    if not own_marks then
        return nil, string.format("script %s (got %s with %.0f types, record %s)", cooldown.hex(hash),
            d and cooldown.hex(buffer.readu32(d, 0x10)) or "nothing", count, cooldown.came)
    end
    for _, m in ipairs(own_marks) do
        table.insert(marks, m)
    end
    return type_base
end

-- What almost never changes: the type tables of the two scripts and the thread of the story mode. Kept in
-- cooldown.root, so the next searches do not read it again. If not found, returns nil and where it stopped.
function cooldown.find_root()
    local t, marks = mem(base + ADDRESS.threads, 0x10), {}
    local count = t and buffer.readu16(t, 8) or 0
    local list = count > 0 and count <= 512 and mem(u64(t, 0), 8 * count)
    if not list then
        return nil, string.format("list of threads (%d)", count)
    end
    local program = cooldown.program(cooldown.STORY)
    if not cooldown.good_address(program) then
        return nil, "program of the story (not in story mode?)"
    end
    local gm, stopped = cooldown.types(marks, cooldown.GM_STORY, cooldown.OWNER)
    local sb = nil
    if gm ~= nil then
        sb, stopped = cooldown.types(marks, cooldown.SCRIPTBASE, cooldown.TASK)
    end
    if sb == nil then
        return nil, stopped
    end
    local modes = cooldown.types(marks, needs.GAMEMODES, needs.MODULE) -- without it, only the needs are missing
    -- More than one thread can run the same program. The right ones have a task for each frame: bit 31 of its number.
    local threads, own_threads = {}, 0
    for i = 0, count - 1 do
        local thread = u64(list, 8 * i)
        local thread_marks = cooldown.good_address(thread) and pointer_marks(thread + 0x270, program)
        if thread_marks and still_valid(thread_marks) then
            own_threads = own_threads + 1
            if peek(thread + 0x2B3) ~= 0 then
                cooldown.mark(thread_marks, u64(t, 0) + 8 * i, thread)
                table.insert(threads, { p = thread, marks = thread_marks })
            end
        end
    end
    if #threads == 0 then
        return nil, string.format("thread of the story (%d of %d, without a task)", own_threads, count)
    end
    cooldown.mark(marks, base + ADDRESS.threads, u64(t, 0))
    return { threads = threads, gm = gm, sb = sb, modes = modes, marks = marks }
end

-- Does the object at `address` have these marks, made for the address 0?
function cooldown.looks_like(address, marks)
    for _, m in ipairs(cooldown.good_address(address) and marks or {}) do
        if peek(address + m[1]) ~= m[2] then
            return false
        end
    end
    return cooldown.good_address(address)
end

-- From the thread to the owners of the rules. Returns their list and the marks; or nil and where it stopped. On the
-- way it leaves in needs.module the one with the last meal and the last sleep.
function cooldown.follow(thread, root)
    local marks = {}
    local d = mem(thread + 0x2B0, 0x20)
    if not d or buffer.readu32(d, 8) ~= cooldown.STORY then
        return nil, "hash of the thread"
    end
    cooldown.mark_numbers(marks, d, 0, 4, thread + 0x2B0)
    -- The task is a number: which memory heap it belongs to, which pool of it, and the slot in that pool.
    local task = buffer.readu32(d, 0)
    local pool, slot, number = task % 16, math.floor(task / 16) % 65536, math.floor(task / 2 ^ 28) % 8
    if task < 2 ^ 31 or pool > 8 then
        return nil, "task of the thread, " .. cooldown.hex(task)
    end
    local items, step = nil, 0
    for k = 0, 2 do
        local where = base + ADDRESS.heaps + 8 * ((number + k) % 3)
        local heap = pointer(where)
        local m = cooldown.good_address(heap) and mem(heap + 0x1590, 0x248)
        if m and buffer.readu32(m, 0x240) == number then
            cooldown.mark(marks, where, heap)
            items = cooldown.link(marks, m, 0x40 * pool, heap + 0x1590)
            step = buffer.readu32(m, 0x40 * pool + 0x0C)
            break
        end
    end
    if items == nil or step < 8 or step > 64 then
        return nil, string.format("memory heap of the task %s (step %.0f)", cooldown.hex(task), step)
    end
    local v = mem(items + step * slot, 8)
    -- the last byte is something else
    local closure = v and buffer.readu32(v, 0) + buffer.readu32(v, 4) % 2 ^ 24 * 2 ^ 32
    d = v and cooldown.good_address(closure) and mem(closure, 0x30)
    if not d then
        return nil, "slot of the task " .. cooldown.hex(task)
    end
    cooldown.mark(marks, items + step * slot, closure)
    cooldown.mark(marks, closure, u64(d, 0))
    local joined = u64(d, 0x10) ~= 0 and ", task of several" or "" -- the mod only knows how to follow a single one
    local p = cooldown.link(marks, d, 0x28, closure)
    cooldown.came = "nothing"
    for _, e in ipairs({ { cooldown.TARGET, 0x10, 0x08 }, { cooldown.TASK, 0x40, 0x38 },
        { cooldown.MODE, 0x10, 0x08 } }) do
        d = p and cooldown.object(marks, p, e[2], root.sb, e[1])
        if not d then
            return nil, string.format("object 0x%X (got %s%s)", e[1][1], cooldown.came, joined)
        end
        p = cooldown.link(marks, d, e[3], p)
    end
    d = p and cooldown.object(marks, p, 0x18, root.sb, cooldown.MODULES)
    local modules = d and cooldown.items(marks, d, p, 2000)
    if not modules then
        return nil, string.format("list of modules (%s)", d and string.format("%.0f", buffer.readu32(d, 0x10))
            or "got " .. cooldown.came)
    end
    local owners, owner_marks, others_of = {}, pointer_marks(0, root.gm + 0x88 * cooldown.OWNER[1]), ""
    local needs_marks = root.modes and pointer_marks(0, root.modes + 0x88 * needs.MODULE[1])
    needs.module = nil
    for _, item in ipairs(modules) do
        if needs_marks and needs.module == nil and cooldown.looks_like(item.p, needs_marks) then
            needs.module = item.p
            cooldown.mark(marks, item.held_at, item.p)
        end
        local good = #owners < 6 and cooldown.looks_like(item.p, owner_marks)
        d = good and cooldown.object(marks, item.p, 0x30, root.gm, cooldown.OWNER)
        local who = d and cooldown.WHO[buffer.readu32(d, 0x20)]
        if who then
            cooldown.mark(marks, item.held_at, item.p)
            cooldown.mark_numbers(marks, d, 0x20, 4, item.p)
            table.insert(owners, { who = who, list = cooldown.link(marks, d, 0x18, item.p) })
        elseif d then
            others_of = others_of .. ", de " .. cooldown.hex(buffer.readu32(d, 0x20))
        end
    end
    if #owners == 0 then
        return nil, string.format("owner of the rules (%d modules%s)", #modules, others_of)
    end
    return owners, marks
end

function cooldown.find_owners()
    local stopped = nil
    if cooldown.root == nil or not still_valid(cooldown.root.marks) then
        cooldown.root, cooldown.records = nil, {}
        cooldown.root, stopped = cooldown.find_root()
    end
    for _, thread in ipairs(cooldown.root and cooldown.root.threads or {}) do
        local owners, rest = cooldown.follow(thread.p, cooldown.root)
        if owners ~= nil then
            cooldown.root.threads = { { p = thread.p, marks = {} } } -- next time, straight to this one
            for _, m in ipairs(thread.marks) do
                table.insert(cooldown.root.marks, m)
            end
            cooldown.owners, cooldown.marks = owners, rest
            return cooldown.path_valid() -- false: it changed during the search
        end
        stopped = (stopped and stopped .. " | " or "") .. rest
    end
    cooldown.root = nil
    return false, stopped
end

-- Is the path to the owners still in place?
function cooldown.path_valid()
    return cooldown.owners ~= nil and still_valid(cooldown.root.marks) and still_valid(cooldown.marks)
end

-- One of the rules that have a clock, with what decides if it blocks and when it ends; false if it is one of the
-- others.
function cooldown.read_rule(marks, p)
    for _, kind in ipairs(cooldown.RULES) do
        if still_valid(pointer_marks(p, cooldown.root.gm + 0x88 * kind[1])) then
            local d = mem(p, kind.size)
            if not d then
                return nil
            end
            cooldown.mark(marks, p, u64(d, 0))
            cooldown.mark_numbers(marks, d, 0x18, 4, p)
            cooldown.mark_numbers(marks, d, 0x30, 0x0D, p)
            local r = { name = kind.name, start = buffer.readi32(d, 0x18), condition = buffer.readu32(d, 0x30),
                duration = buffer.readf32(d, 0x34), finish = buffer.readi32(d, 0x38),
                cancelled = buffer.readu8(d, 0x3C) ~= 0, story = u64(d, 0x20) ~= 0 or u64(d, 0x28) ~= 0 }
            if kind.name == "travel" then
                r.departure, r.arrival = buffer.readi32(d, 0x10C), buffer.readi32(d, 0x110)
                r.kind = buffer.readi32(d, 0x11C)
                r.blocked, r.only_until_departure = buffer.readu8(d, 0x114) ~= 0, buffer.readu8(d, 0x115) ~= 0
                cooldown.mark_numbers(marks, d, 0x10C, 10, p)
            elseif kind.name == "busy" then
                r.kind = buffer.readi32(d, 0x40)
            elseif kind.name == "police" then
                r.over, r.since = buffer.readu8(d, 0x60) ~= 0, buffer.readi32(d, 0x64)
                cooldown.mark_numbers(marks, d, 0x60, 1, p)
            end
            return r
        end
    end
    return false
end

-- Reads the rules of an owner. Returns true; false if the list changed in the middle; or false and where it stopped.
function cooldown.read_list(owner)
    local marks, rules, others, stopped = {}, {}, 0, nil
    local seen_marks = {} -- the marks of the other rules: only to know if the list stood still during the read
    cooldown.came = "nothing"
    local d = owner.list and cooldown.object(marks, owner.list, 0x18, nil, cooldown.LIST)
    local items = d and cooldown.items(marks, d, owner.list, 64)
    if not items then
        stopped = string.format("rules of %s (%s)", owner.who, d and string.format("%.0f", buffer.readu32(d, 0x10))
            or "got " .. cooldown.came)
    end
    for _, item in ipairs(items or {}) do
        local r = cooldown.good_address(item.p) and cooldown.read_rule(marks, item.p)
        cooldown.mark(r and marks or seen_marks, item.held_at, item.p)
        if r then
            table.insert(rules, r)
        elseif r == false then
            others = others + 1
        else
            stopped = "a rule of " .. owner.who
        end
    end
    if not (still_valid(marks) and still_valid(seen_marks)) then
        return false
    end
    owner.marks, owner.rules, owner.others = stopped == nil and marks or nil, rules, others
    return stopped == nil, stopped
end

-- Is everything the search found still in place?
function cooldown.bound()
    for _, owner in ipairs(cooldown.owners or {}) do
        if owner.marks == nil or not still_valid(owner.marks) then
            return false
        end
    end
    return cooldown.path_valid()
end

-- When the search can start. Each slow read delays a frame: the mod does up to some 20 in a row and, if the game keeps
-- touching this, it stays at a little more than one per second.
function cooldown.next_turn(search)
    return math.max(now, search.spent - 15)
end

function searches.cooldown()
    if not peek_works or mode.cooldown == "never" and mode.needs == "never" then
        return true -- without peek() there is no way to know if an object moved
    end
    local good, stopped = true, nil
    if not cooldown.path_valid() then
        cooldown.owners = nil
        good, stopped = cooldown.find_owners()
    end
    local rules = {}
    for _, owner in ipairs(cooldown.owners or {}) do
        if good and (owner.marks == nil or not still_valid(owner.marks)) then -- only the list that changed
            good, stopped = cooldown.read_list(owner)
        end
        rules[owner.who] = rules[owner.who] or { others = 0 }
        rules[owner.who].others = rules[owner.who].others + (owner.others or 0)
        for _, r in ipairs(good and owner.rules or {}) do
            table.insert(rules[owner.who], r)
        end
    end
    if stopped ~= nil then
        cooldown.rules = nil
        return false, stopped
    elseif not good or not cooldown.bound() then
        searches.cooldown.pause = math.max(1, cooldown.next_turn(searches.cooldown) - now)
        return false -- it changed during the search: try again, and until then what was known still counts
    end
    cooldown.rules = rules
    return true
end

-- The same sums the game does. Returns nil if the rule does not block now; if it does, the reason, the end (in the game
-- clock or in its millisecond counter) and how many real seconds are left. Without a set time, only the reason.
function cooldown.compute(r, current, ms)
    if r.name == "police" then
        local ped = call("PLAYER::PLAYER_PED_ID", "->h")
        local elapsed = (call("MISC::GET_GAME_TIMER", "->i32") or r.since) - r.since > 20000
        if r.over or elapsed and ped ~= nil and call("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", ped) == 0 then
            return nil
        end
        return { reason = 8 }
    elseif r.cancelled then
        return nil
    end
    local remaining, finish, finish_ms, reason
    if r.story then
        remaining = nil -- it ends when something happens in the story
    elseif r.condition ~= 0 then
        if call("MISC::_CONDITION_IS_ACTIVE", "u32->b", r.condition) == false then
            return nil
        end
    elseif r.finish ~= 0 then
        if current > r.finish then
            return nil
        end
        remaining, finish = (r.finish - current) / cooldown.pace, r.finish
    elseif r.duration > 0 then
        finish_ms = r.start + r.duration * 1000
        remaining = (finish_ms - ms) / 1000
        if remaining <= 0 then
            return nil
        end
    end
    if r.name == "travel" then
        if current >= r.arrival or r.only_until_departure and current > r.departure then
            return nil
        end
        local ends = r.arrival
        if (r.blocked or r.kind == 3) and current > r.departure then
            reason = 9
        elseif r.kind == 4 and current <= r.departure then
            reason, ends = 12, r.departure
        else
            return nil
        end
        if remaining == nil or (ends - current) / cooldown.pace < remaining then
            remaining, finish, finish_ms = (ends - current) / cooldown.pace, ends, nil
        end
    elseif r.name == "busy" then
        if r.kind < 0 or r.kind > 2 then
            return nil
        end
        reason = 10
    else
        reason = 7
    end
    if remaining == nil or remaining < 0 or remaining > cooldown.FAR / cooldown.pace then
        return { reason = reason }
    end
    return { reason = reason, remaining = remaining, finish = finish, finish_ms = finish_ms }
end

-- How many real seconds are left on this frame; nil if the game set no time.
function cooldown.remaining(e)
    local current = nil
    if e.finish_ms ~= nil then
        current = call("MISC::_GET_GAME_TIMER_NON_SCALED_CLIPPED", "->i32")
        return current and (e.finish_ms - current) / 1000
    elseif e.finish ~= nil then
        current = call("CLOCK::_GET_SECONDS_SINCE_BASE_YEAR", "->i32")
    end
    return current and (e.finish - current) / cooldown.pace
end

function cooldown.update()
    if now < cooldown.when then
        return
    end
    cooldown.when = now + 0.25
    cooldown.jason, cooldown.lucia = nil, nil
    if mode.cooldown == "never" and mode.needs == "never" then
        return
    end
    if not searches.cooldown.requested and (cooldown.rules == nil or not cooldown.bound()) then
        request("cooldown", true) -- until it is read again, what was known still counts
        searches.cooldown.when = cooldown.next_turn(searches.cooldown)
    end
    local current = call("CLOCK::_GET_SECONDS_SINCE_BASE_YEAR", "->i32")
    local ms = call("MISC::_GET_GAME_TIMER_NON_SCALED_CLIPPED", "->i32")
    if cooldown.rules == nil or current == nil or ms == nil then
        return
    end
    local minute = call("CLOCK::GET_MILLISECONDS_PER_GAME_MINUTE", "->i32")
    cooldown.pace = minute ~= nil and minute > 0 and 60000 / minute or 30
    local notes = {}
    for i, who in ipairs(duo.who) do
        local worst = false
        for _, r in ipairs(cooldown.rules[who] or {}) do
            local c = cooldown.compute(r, current, ms)
            -- It is only free when all of them end: the last one to end counts, and one without a set time beats all.
            if c ~= nil and (not worst or c.remaining == nil
                or worst.remaining ~= nil and c.remaining > worst.remaining) then
                worst = c
            end
        end
        if cooldown.rules[who] ~= nil then
            cooldown[who] = worst
        end
        notes[i] = who .. "=" .. (cooldown[who] == nil and "?" or not worst and "free"
            or string.format("reason %d, end %s", worst.reason,
                tostring(worst.finish or worst.finish_ms or "no set time")))
        if cooldown[who] ~= nil and cooldown.rules[who].others > 0 then
            notes[i] = notes[i] .. string.format(" (and %d of the others)", cooldown.rules[who].others)
        end
    end
    local other = cooldown[game.who == "lucia" and "jason" or "lucia"]
    duo.changed("cooldown", other and other.reason or other == false and 0 or nil)
    -- One line for each change, to check in vise.log.
    local note = table.concat(notes, " ")
    if note ~= cooldown.note and cooldown.notices < 40 then
        cooldown.note, cooldown.notices = note, cooldown.notices + 1
        log(string.format("cooldown at %.2f s, game clock %d (%.0f per second): %s", now, current, cooldown.pace,
            note))
    end
end

-- The last meal and the last sleep of the character being played.
function searches.needs()
    if not peek_works or mode.needs == "never" then
        return true
    end
    if searches.cooldown.requested or not cooldown.path_valid() then
        searches.needs.pause = 1 -- the way to the module comes first
        return false
    end
    local marks, who, module, root = {}, game.who, needs.module, cooldown.root
    if module == nil then
        return false, "module of the game modes" .. (root.modes and "" or ", types")
    end
    cooldown.came = "nothing"
    local d = cooldown.object(marks, module, 0x50, root.modes, needs.MODULE)
    local p = d and cooldown.link(marks, d, 0x38, module)
    d = p and cooldown.object(marks, p, 0x20, root.modes, needs.SAVED)
    p = d and cooldown.link(marks, d, 0x18, p)
    d = p and mem(p, 0x38) -- one place for each character
    if d and buffer.readu32(d, 0x08) == 2 and buffer.readu32(d, 0x10) == 8 then
        cooldown.mark(marks, p, u64(d, 0))
        p = cooldown.link(marks, d, 0x28 + 8 * needs.OF[who].place, p)
        d = p and cooldown.object(marks, p, 0x78, root.modes, needs.OF[who])
        p = d and cooldown.link(marks, d, 0x70, p)
        d = p and mem(p, 0x18)
    else
        p, d = nil, nil
    end
    local times = {}
    if d then
        cooldown.mark(marks, p, u64(d, 0))
        -- each item: the time and, after it, what it was
        for _, item in ipairs(cooldown.items(marks, d, p, 64) or {}) do
            local what = needs.KINDS[math.floor(item.p / 2 ^ 32)]
            if what ~= nil then
                times[what] = item.p % 2 ^ 32
                cooldown.mark(marks, item.held_at, item.p)
            end
        end
    end
    if times.hunger == nil or times.sleep == nil then
        return false, string.format("last meal and sleep of %s (got %s)", who, cooldown.came)
    elseif not still_valid(marks) or not cooldown.path_valid() then
        searches.needs.pause = math.max(1, cooldown.next_turn(searches.needs) - now)
        return false -- it changed during the search
    end
    needs.times[who], needs.marks, needs.from, needs.who = times, marks, module, who
    return true
end

-- Twice a second. While the search goes on, the times already read still count.
function needs.update()
    if now < needs.when or mode.needs == "never" then
        return
    end
    needs.when = now + 0.5
    if not searches.needs.requested and not searches.cooldown.requested
        and (needs.who ~= game.who or needs.from ~= needs.module or not still_valid(needs.marks)) then
        request("needs", true)
        searches.needs.when = cooldown.next_turn(searches.needs)
    end
    local times, current = needs.times[game.who], call("CLOCK::_GET_SECONDS_SINCE_BASE_YEAR", "->i32")
    if times == nil or current == nil then
        needs.hunger, needs.sleep, needs.shown = nil, nil, nil
        return
    end
    for what, lasts in pairs(needs.LASTS) do
        local left, before = clamp(1 - (current - times[what]) / lasts, 0, 1), needs[what]
        -- Like the bars of the game, they show up when something happens: one ran out, or the character ate or slept.
        if needs.shown == game.who and (left == 0 and before > 0 or left > before + 0.01) then
            needs.shown_until = now + TIME.changed
        end
        if needs.notices < 60 and (needs.shown ~= game.who or math.ceil(left * 10) ~= math.ceil(before * 10)) then
            needs.notices = needs.notices + 1 -- one line for each tenth of a bar, to check in vise.log
            log(string.format("needs at %.2f s: %s %s=%.1f%%, %.1f hours of the game ago", now, game.who, what,
                left * 100, (current - times[what]) / 3600))
        end
        needs[what] = left
    end
    needs.shown = game.who
end

local SEARCH_ORDER = { "slots", "settings", "engine", "screens", "keys", "rows", "cooldown", "needs" }
for _, name in ipairs(SEARCH_ORDER) do
    searches[name] = { run = searches[name], requested = name ~= "engine" and name ~= "rows", when = 0, pause = 1,
        remembered = {}, spent = 0, notices = 0 }
end

local next_read = 0
local function run_searches()
    if now < next_read then
        return
    end
    for _, name in ipairs(SEARCH_ORDER) do
        local b = searches[name]
        if b.requested and now >= b.when then
            local before = slow_reads
            free_reads, remembered = 1, b.remembered
            local ok, found, stopped = pcall(b.run)
            if ok or found ~= STOP then
                b.requested = not (ok and found)
                if b.requested and stopped ~= nil and stopped ~= b.last_notice and b.notices < 10 then
                    b.last_notice, b.notices = stopped, b.notices + 1 -- each different stop, to check in vise.log
                    log(string.format("game memory: %s not found in %.0f s, stopped at %s", name, now, stopped))
                end
                if b.requested or name ~= "engine" then
                    b.remembered = {} -- the path to the engine stays: see read_engine()
                end
                if b.requested then -- not found: try again, slower each time
                    b.when, b.pause = now + b.pause, math.min(60, b.pause * 2)
                else
                    b.pause = 1
                end
                if not ok then
                    error(found, 0)
                end
            end
            if slow_reads > before then
                -- only the searches in the game's scripts look at it: see cooldown.next_turn()
                b.spent = math.max(b.spent, now) + 0.75
                -- with the menu open nobody notices the delay of one read, and its keys show up right away
                next_read = now + (UI.busy() and 0.03 or BETWEEN_READS)
                return
            end
        end
    end
end

local paused, next_cost, summary_logged = false, 0, nil

-- Checks peek() before trusting it: a text that never changes and a pointer read both ways.
local function check_peek()
    local owner = pointer(base + ADDRESS.screens)
    peek_works = peek(base + ADDRESS.proof) == vise.joaat("OceanWaveSim")
        and owner ~= nil and owner ~= 0 and still_valid(pointer_marks(base + ADDRESS.screens, owner))
    log("game memory: peek " .. (peek_works and "works" or "does not work, only the slow reads are left"))
end

local state_logged, states_logged = "", 0

local function read_slots()
    state = {}
    if slots.where ~= nil and not still_valid(slots.marks) then
        slots = {}
        request("slots", true)
    end
    if slots.where == nil then
        return
    end
    local summary = {}
    for i, v in ipairs(SLOTS) do
        state[v[1]] = slots.where[v[1]] and byte_at(slots.where[v[1]])
        summary[i] = v[1] .. "=" .. tostring(state[v[1]])
    end
    -- One line for each change, only at the start: useful to check in vise.log.
    local current = table.concat(summary, " ")
    if current ~= state_logged and states_logged < 200 then
        state_logged, states_logged = current, states_logged + 1
        log(string.format("HUD slots at %.2f s: %s", now, current))
    end
end

local panel = { valid = false, rings = 0, logged = 0, bonus = 0, bonus_logged = 0 }

-- Food, drinks, sleep and baths improve a bar for a while. As long as it lasts, the game puts a thin border on its
-- icon.
function panel.read_bonus(panel_at)
    local health, stamina, focus = byte_at(panel_at + 0x60), byte_at(panel_at + 0x110), byte_at(panel_at + 0x178)
    game.bonus = health == 1
    local digits = (health or 0) + (stamina or 0) * 2 + (focus or 0) * 4
    if digits ~= panel.bonus and panel.bonus_logged < 24 then
        panel.bonus, panel.bonus_logged = digits, panel.bonus_logged + 1
        log(string.format("bonus at %.2f s: health=%s stamina=%s focus=%s", now, tostring(health),
            tostring(stamina), tostring(focus)))
    end
end

-- The rings the game shows in the car panel. Each one has a byte the game updates all the time: 0 is hidden; 4 and 5
-- warn about something. On foot, the ones of the last car stay there.
function panel.update()
    local panel_at, count, digits = base + ADDRESS.panel, 0, 0
    game.rings_shown, game.bonus = nil, false
    panel.valid = panel.valid or still_valid(pointer_marks(base + ADDRESS.panel_pointer, panel_at))
        and still_valid(pointer_marks(panel_at, base + ADDRESS.panel_type))
    if not panel.valid then
        return
    end
    panel.read_bonus(panel_at)
    if not game.car or (peek(panel_at + 0x1EA) or 0) == 0 then -- 0x1EA: if there is a car in the panel
        return
    end
    -- tracker, engine, fuel and nitro, in this order on screen
    for _, where in ipairs({ 0x1DC, 0x1DE, 0x1DD, 0x1E0 }) do
        local value = byte_at(panel_at + where)
        if value == nil or value > 6 then
            return
        end
        count, digits = count + (value > 0 and 1 or 0), digits * 10 + value
        if where == 0x1DD then
            game.lit = value == 4 or value == 5
        elseif where == 0x1E0 then
            game.nitro = value > 0
        end
    end
    game.warns, game.electric = byte_at(panel_at + 0x1E6) == 1, byte_at(panel_at + 0x1E7) == 1
    game.rings_shown = count
    if digits ~= panel.rings and panel.logged < 24 then
        panel.rings, panel.logged = digits, panel.logged + 1
        log(string.format("car panel at %.2f s: %d rings (tracker, engine, fuel, nitro: %04d)%s%s", now,
            count, digits, game.warns and ", warns" or "", game.electric and ", electric" or ""))
    end
end

local function screen_visible(t)
    if byte_at(t.piece + 0x3A) ~= 2 or peek(t.piece + 0x38) ~= 0 or peek(t.piece + 0x39) ~= 0 then
        return false
    end
    local bits = byte_at(t.piece + 0x34)
    return bits ~= nil and (math.floor(bits / 2) % 2 == 1 or bits % 2 == 0)
end

local function read_screens()
    if searches.screens.requested then
        return -- the list moved: until it is found again, the last answer still counts
    end
    local valid = still_valid(screens.marks)
    local covers = false
    for _, t in ipairs(screens) do
        if valid and COVERING[t.name] ~= nil then
            valid = still_valid(t.marks)
            covers = covers or valid and screen_visible(t)
        end
    end
    if not valid then
        request("screens", true)
    elseif covered and not covers then
        request("settings", true) -- a menu closed: the settings may have changed
    end
    covered = valid and covers or not valid and covered
end

local function read_memory()
    if base == nil then
        local v = call("VISE::_GAME_IMAGE_BASE", "->u64")
        base = tonumber(v) or 0
        if base == 0 then
            log("game memory: no address, using the usual values")
        end
    end
    if base == 0 then
        return
    end
    if peek_works == nil then
        check_peek()
    end
    if frozen > 0.25 then
        paused = true
    elseif paused then
        paused = false
        request("settings", true)
    end
    run_searches()
    if peek_works then
        read_slots()
        read_screens()
        panel.update()
        help.update()
        cooldown.update()
        needs.update()
    end
    local summary = string.format("game settings: read=%s area=%.3fx%.3f text=%s radar=%s large_map=%s bars=%s",
        tostring(setting.game), setting.x, setting.y, tostring(setting.letter), tostring(setting.radar),
        tostring(setting.big), tostring(setting.bars))
        .. string.format(" | slots=%s | screens=%d", slots.where and "found" or "not found", #screens)
    if summary ~= summary_logged and not (searches.settings.requested or searches.slots.requested
        or searches.screens.requested) then
        summary_logged = summary
        log(summary)
    end
end

local engine_logged, engines_logged = nil, 0

-- The gear only exists in memory. The revs come from the game's function, and the memory says how far they go in this
-- engine.
local function read_engine()
    game.gear = nil
    if not game.car or mode.revs == "never" then
        engine, searches.engine.requested = { car = nil }, false
        return
    end
    if base == nil or base == 0 then
        engine.stopped = "game address"
    else
        local b = searches.engine
        if engine.car ~= game.car then
            engine = { car = game.car }
            request("engine", true)
        elseif engine.gearbox ~= nil and not b.requested then
            if peek_works and still_valid(engine.marks) then
                engine.requested = byte_at(engine.gearbox + 0x08)
            else
                -- The component changed slots (the game does that on the move), or peek() does not work: read only the
                -- slot and the gearbox again. The rest of the path stays the same while the car is the same.
                b.remembered[engine.row], b.remembered[engine.gearbox] = nil, nil
                request("engine")
                b.when = now + (peek_works and 0 or 0.2)
            end
        end
    end
    local requested = engine.gearbox ~= nil and engine.requested
    if requested and requested >= 0 and requested < engine.count then
        if requested == engine.reverse then
            game.gear = "R"
        elseif requested >= engine.first_gear then
            game.gear = string.format("%d", requested - engine.first_gear + 1)
        end
    end
    if game.rpm ~= nil then
        game.revs = math.min(1, game.rpm / (engine.limit or top_revs))
    end
    -- One line for each gear change, only at the start: useful to check the reading in vise.log.
    local key = tostring(game.gear) .. tostring(engine.stopped) .. tostring(engine.limit)
    if key ~= engine_logged and engines_logged < 24 and (engine.stopped or not searches.engine.requested) then
        engine_logged, engines_logged = key, engines_logged + 1
        log(string.format("engine: shows %s, revs=%s of %.0f rpm, %s", tostring(game.gear),
            game.revs and string.format("%.2f", game.revs) or "nil", engine.limit or top_revs,
            engine.stopped and "stopped at " .. engine.stopped or engine.summary or "no gearbox"))
    end
end

-- The cost of the mod, to check in vise.log after playing.
local costs_logged = 0
local function log_cost()
    if now < next_cost or costs_logged >= 40 or vise.perf == nil or vise.perf.stats == nil then
        return
    end
    next_cost = now + (costs_logged == 0 and 15 or 30)
    costs_logged = costs_logged + 1
    if costs_logged == 1 then
        return
    end
    local ok, all = pcall(vise.perf.stats)
    for _, s in ipairs(ok and type(all) == "table" and all.scripts or {}) do
        if string.find(s.name, "^hud_manager[./]") then
            log(string.format("cost: average %.2f ms, peak %.2f ms, %d slow reads so far", s.avg_ms, s.max_ms,
                slow_reads))
        end
    end
end

-- When each part shows -----------------------------------------------------------------------

-- While the mod does not find the HUD slots (another version of the game, for example), it imitates the game: a bar
-- that changed shows for a few seconds, a tap on the down button shows everything, another hides it, and holding it is
-- the quick navigation.
local SHOW_HUD, HOLD = 0xCF8A4ECA, 0.3 -- the game action on the down button; how long until it counts as held
local called_until, changed_until, calls = 0, 0, 0
local pressed_at, tap_counts = nil, false
local vitals = {}

local function called()
    return now < called_until
end

-- If the part of the game is on screen. `imitated` is the answer for when there are no slots.
local function in_game(slot, imitated)
    local e = state[slot]
    if e == nil then
        return imitated
    end
    return e == 1 or e == 4 or e == 5
end

-- With the down button held, the game opens the quick navigation and hides the HUD; in a car, it keeps the panel. The
-- whole mod hides.
local function navigating()
    return in_game("navigation", pressed_at ~= nil and now - pressed_at >= HOLD)
end

local function imitate_game(ped)
    for i, value in ipairs({
        call("ENTITY::GET_ENTITY_HEALTH", "h->i32", ped) or 0,
        call("PED::_GET_PED_STAMINA", "h->f32", ped) or 0,
        call("PLAYER::_GET_PLAYER_SPECIAL_ABILITY_METER", "h,i32->f32", ped, 0) or 0,
    }) do
        if vitals[i] == nil or math.abs(value - vitals[i]) > 0.5 then
            changed_until = vitals[i] ~= nil and now + TIME.changed or changed_until
            vitals[i] = value
        end
    end
    if call("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, SHOW_HUD) == true then
        if pressed_at == nil then
            pressed_at, tap_counts = now, not (UI.busy() or game.hidden or covered)
        end
        return
    end
    if pressed_at ~= nil and tap_counts and now - pressed_at < HOLD then
        called_until = called() and 0 or now + TIME.called
        calls = calls + 1
        if calls <= 6 then
            log(string.format("down button: %s at %.2f s", called() and "shows" or "hides", now))
        end
    end
    pressed_at = nil
end

-- The slot of the game that rules each part of the mod.
local BELONGS_TO = {
    body = "bars", cardio = "bars", focus = "bars", needs = "bars",
    date = "minimap", weather = "minimap", clock = "minimap",
    speed = "panel", revs = "panel", fuel = "panel", range = "panel",
    bond = "minimap", profile = "minimap", cooldown = "minimap",
}

-- If the game took the part off the screen at once.
local function taken_away(slot)
    return state[slot] == 2
end

local function game_clock_shown()
    return in_game("minimap", setting.radar ~= 2) and in_game("clock", called()) -- 2: minimap off
end

local function game_bar_shown(slot)
    return in_game(slot, called() or setting.bars and now < changed_until)
end

local editing = false

-- Until when an item of the duo stays on screen because it changed. The profile and the cooldown show together.
function duo.visible_until(key)
    local shown_until = duo.shown_until
    if key == "bond" then
        return shown_until.bond or 0
    elseif key == "profile" or key == "cooldown" then
        return math.max(shown_until["profile jason"] or 0, shown_until["profile lucia"] or 0, shown_until.cooldown or 0)
    end
    return 0
end

-- How long until you can switch to `who`. Not blocked, nil; blocked without a set time to end, true.
function duo.remaining(who)
    if who == game.who then
        return nil
    end
    local e = cooldown[who]
    local s = e and cooldown.remaining(e)
    if e and s == nil then
        return true
    end
    s = e and math.ceil(s) or 0
    if s >= 3600 then
        return string.format("%d:%02d:%02d", math.floor(s / 3600), math.floor(s / 60) % 60, s % 60)
    end
    return (s > 0 or editing) and string.format("%d:%02d", math.floor(math.max(s, 0) / 60), math.max(s, 0) % 60) or nil
end

-- If the car line was moved away from the game's rings.
function tank.far()
    return math.abs(place.car.x) > RING.step or math.abs(place.car.y) > RING.step
end

-- If the game's own rings are on screen, next to the car line, and if the fuel one is lit. Without the panel they only
-- stay while one of them warns about something (advanced tracker, bad engine, low fuel or nitro in use), and only that
-- one is lit.
local function game_rings()
    if tank.far() then
        return false, false
    elseif in_game("rings", called() or now < panel_until) then
        return true, true
    end
    local warns, lit = game.warns, game.lit
    if game.rings_shown == nil then -- without the game's memory, only the fuel is known
        lit = game.car and (game.fuel or 1) < 0.25
        warns = lit
    end
    warns = warns and in_game("panel", true)
    return warns, warns and lit
end

local function wants(key)
    -- cardio and focus go together, and so do the fuel ring and the range
    local m = mode[key] or key == "fuel" and mode.range or mode.training
    if m == "never" or m == "no_distance" and key == "range" then
        return false
    elseif editing then
        return true
    elseif key == "needs" and needs.shown == nil then
        return false
    elseif BELONGS_TO[key] == "minimap" and not in_game("minimap", setting.radar ~= 2) then
        return false
    elseif m == "always" then
        return true
    elseif (key == "fuel" or key == "range") and tank.car == nil then
        return false
    elseif m == "car" or m == "no_gear" or m == "no_distance" then
        return game.car
    elseif m == "together" then
        return (wants("date") or wants("weather")) and not game_clock_shown()
    elseif BELONGS_TO[key] == "minimap" then
        return game_clock_shown() or now < duo.visible_until(key)
    elseif BELONGS_TO[key] == "panel" then -- with the panel, the fuel ring is the one in it
        return key ~= "fuel" and game.car and (in_game("rings", called()) or now < panel_until)
    elseif key == "body" or key == "needs" then
        -- Aiming brings the focus bar alone, so that one does not call these. In a fight health comes too, and they
        -- still wait for the player to stop aiming.
        return not game.aiming and (now < (key == "body" and body_until or needs.shown_until)
            or game_bar_shown("health") or game_bar_shown("stamina") or in_game("oxygen", false))
    end
    return game_bar_shown(key == "cardio" and "stamina" or "focus")
end

local alpha = {}
for key in pairs(BELONGS_TO) do
    alpha[key] = 0
end

local function update_alphas(dt)
    local off = not game.ready or game.hidden or covered or (UI.busy() and not editing)
    for key, a in pairs(alpha) do
        if off or taken_away(BELONGS_TO[key]) and not editing then
            alpha[key] = 0
        else
            -- the game clock does not fade, so its line does not either
            local step = BELONGS_TO[key] == "minimap" and 1 or dt / TIME.fade
            local show = wants(key) and (editing or not navigating())
            alpha[key] = clamp(a + (show and step or -step), 0, 1)
        end
    end
end

-- The game's bars are stacked, and a hidden one takes no room (one that is fading out does). The physique comes after
-- the last one; what stays on screen without the bars uses the place of when all three show. The armor pushes all of
-- them down.
local WITH_ALL = { stamina = 66, focus = 96, body = 126 }
local height = { stamina = 66, focus = 96, body = 126, needs = 156 }
local seen_at = {}

local function takes_room(slot, imitated)
    if in_game(slot, imitated) then
        seen_at[slot] = now
    end
    return seen_at[slot] ~= nil and now - seen_at[slot] < TIME.fade and not taken_away(slot)
end

local function stack()
    local armor = takes_room("armor", false) and BAR.armor or 0
    local y = armor + (takes_room("health", true) and BAR.after_health or BAR.without_health)
    for _, bar in ipairs({ "stamina", "oxygen", "focus" }) do
        if takes_room(bar, bar ~= "oxygen") then
            height[bar] = y
            y = y + BAR.step
        elseif WITH_ALL[bar] ~= nil and (editing or mode.training == "always") then
            height[bar] = armor + WITH_ALL[bar]
        end
    end
    height.body = (editing or mode.body == "always") and armor + WITH_ALL.body or y
    height.needs = (editing or mode.needs == "always") and armor + WITH_ALL.body or height.body
    -- when only these two bars show up, the physique takes no room either
    if mode.body ~= "never" and (editing or mode.needs == "always" or alpha.body > 0) then
        height.needs = height.needs + BAR.step
    end
end

-- How much the car panel went up to make room for the route and the street name. The mod's part goes up with it, unless
-- the player moved it out of the column above the minimap.
local function lift()
    local sum, l = 0, place.car
    for slot, amount in pairs(RING.push) do
        if takes_room(slot, false) then
            sum = sum + (amount[setting.text] or amount[1])
        end
    end
    return l.x > -226 and l.x < 112 and l.y <= RING.above and sum or 0
end

-- Drawing ------------------------------------------------------------------------------------
-- Each part draws around its own anchor (0, 0). `frame` says where that point is on screen and at which size; `boxes`
-- keeps what each part occupied, for the move mode.

local frame = { x = 0, y = 0, e = 1, box = nil }
local boxes = {}
local picture = nil -- the icon sheet, already loaded

local function on_screen(x, y, w, h)
    local e, c = frame.e, frame.box
    x, y, w, h = frame.x + x * e, frame.y + y * e, w * e, h * e
    c[1], c[2] = math.min(c[1], x), math.min(c[2], y)
    c[3], c[4] = math.max(c[3], x + w), math.max(c[4], y + h)
    return x, y, w, h
end

local function pixels_per_unit()
    return (Draw.state ~= nil and Draw.state.screen_h or 1080) / 1080
end

-- A whole pixel of the screen, or the fraction asked for: 2 is half a pixel.
local function snap(v, pieces)
    local p = pixels_per_unit() * (pieces or 1)
    return round(v * p) / p
end

-- Square corner and soft edge, as in the game's bars: the row of pixels covered by half gets half of the color.
local function rectangle(x, y, w, h, color)
    x, y, w, h = on_screen(x, y, w, h)
    local p = pixels_per_unit()
    local x1, y1, x2, y2 = x * p, y * p, (x + w) * p, (y + h) * p
    local dx1, dy1 = math.ceil(x1 - 0.05), math.ceil(y1 - 0.05)
    local dx2, dy2 = math.floor(x2 + 0.05), math.floor(y2 + 0.05)
    local function piece(a, b, width, height, covers)
        if covers > 0.05 and width > 0 and height > 0 then
            Draw.rect(a / p, b / p, width / p, height / p, { color[1], color[2], color[3], covers })
        end
    end
    piece(dx1, dy1, dx2 - dx1, dy2 - dy1, 1)
    piece(dx1, dy1 - 1, dx2 - dx1, 1, dy1 - y1)
    piece(dx1, dy2, dx2 - dx1, 1, y2 - dy2)
    piece(dx1 - 1, dy1, 1, dy2 - dy1, dx1 - x1)
    piece(dx2, dy1, 1, dy2 - dy1, x2 - dx2)
end

-- A piece of the sheet, with the corner at (x, y) on screen and `k` units per point. The crop goes half a point in on
-- each side, so it does not pull the neighbour drawing, and the rectangle shrinks along, so nothing stretches.
local function crop(px, py, w, h, x, y, k, color)
    Draw.image(picture, x + k / 2, y + k / 2, (w - 1) * k, (h - 1) * k, color, {
        (px + 0.5) / SHEET.side, (py + 0.5) / SHEET.side,
        (px + w - 0.5) / SHEET.side, (py + h - 0.5) / SHEET.side,
    })
end

-- A square drawing of the sheet with the center at (x, y), at the size of the game or `scale` times larger.
local function icon(px, py, side, x, y, color, scale)
    local k = (scale or 1) / 2
    x, y = on_screen(x - side * k / 2, y - side * k / 2, side * k, side * k)
    crop(px, py, side, side, x, y, k * frame.e, color)
end

-- How wide the text is, in relation to the letter size.
local function text_width(t)
    local sum = 0
    for c in string.gmatch(t, LETTER.one) do
        sum = sum + (ALPHABET[c] and ALPHABET[c].advance or 0)
    end
    return sum
end

-- `base` is the line the letters sit on. With `digit`, every number takes that much, whatever its drawing.
local function write(t, x, base, size, color, digit)
    local tx, ty = on_screen(x, base - 0.72 * size, text_width(t) * size, 0.72 * size)
    size = size * frame.e
    ty = snap(ty + 0.72 * size)
    local k = size / LETTER.em
    for c in string.gmatch(t, LETTER.one) do
        local l = ALPHABET[c]
        if l ~= nil then
            local move = digit ~= nil and string.find(c, "%d") and digit or l.advance
            if l.x ~= nil then
                local middle = (move - l.advance) / 2 * size
                crop(l.x, l.y, LETTER.w, LETTER.h, snap(tx + middle - LETTER.x * k, 2), ty - LETTER.base * k,
                    k, color)
            end
            tx = tx + move * size
        end
    end
end

-- A full bar like the game's ones, with the dark border inside.
local function bar(x, top, w, h, color)
    rectangle(x, top, w, h, COLOR.dark)
    rectangle(x + BAR.border, top + BAR.border, w - BAR.border * 2, h - BAR.border * 2, color)
end

-- A bar that can be partly empty, like the ones of the game: the full part ends in a dark line, and then comes the
-- track, up to the end.
local function meter(x, top, w, h, left, color, empty)
    local border = BAR.border
    local full = left <= 0 and border or left >= 1 and w or math.max(border * 3, w * left) -- where the full part ends
    rectangle(x, top, w, h, COLOR.dark)
    if full > border then
        rectangle(x + border, top + border, full - border * 2, h - border * 2, color)
    end
    if full < w - border then
        rectangle(x + full, top + border, w - border - full, h - border * 2, empty)
    end
end

-- Four joined marks: the ones of the level in the color of the bar, the missing ones in the color the bar has when
-- empty.
local function draw_marks(top, level, color, empty)
    local w, h, border = BAR.mark_w, BAR.mark_h, BAR.border
    rectangle(0, top, (w + border) * 4 + border, h, COLOR.dark)
    for i = 0, 3 do
        rectangle(border + (w + border) * i, top + border, w, h - border * 2, i < level and color or empty)
    end
end

-- A ring like the engine and fuel ones, with the center at x.
local function ring(x, fill, color, drawing)
    icon(0, SHEET.pieces_y, SHEET.ring, x, 0, COLOR.dark)
    local n = round(clamp(fill, 0, 1) * SHEET.ring_steps)
    if n > 0 then
        local column, row = (n - 1) % SHEET.rings_per_row, math.floor((n - 1) / SHEET.rings_per_row)
        icon(column * SHEET.ring, SHEET.ring_y + row * SHEET.ring, SHEET.ring, x, 0, color)
    end
    icon(drawing, SHEET.pieces_y, SHEET.icon, x, 0, color)
end

-- Menu keys ----------------------------------------------------------------------------------
-- The kit draws controller buttons. On the keyboard, the key the player saved in the game goes in their place.

-- Which device is in use. The game receives the keyboard as if it were a controller, and that fools the kit: here a
-- controller button only counts without any key together, or right before.
function keys.read_device()
    local button, keycode = keys.controller, false
    for _, b in ipairs({ "A", "B", "X", "Y", "LB", "RB", "DPAD_UP", "DPAD_DOWN", "DPAD_LEFT", "DPAD_RIGHT" }) do
        button = button or vise.input.pad_is_down(b)
    end
    for _, axis in ipairs({ "LX", "LY" }) do
        button = button or math.abs(vise.input.pad_axis(axis)) > 0.6
    end
    -- A controller that VISE does not see, but the game does: the kit hears it by the game's actions. The directions
    -- stay out, since the mouse wheel may arrive as one.
    for _, action in ipairs({ "accept", "back", "alt", "extra", "tab_left", "tab_right" }) do
        button = button or Input.held(action)
    end
    for t = 1, 0xFE do
        -- Windows numbers the controller buttons as keys too (C3 to DA). And Steam presses Esc for B: with the
        -- controller already in use, Esc alone does not change that.
        if (t < 0xC3 or t > 0xDA) and not (t == 0x1B and keys.controller) then
            keycode = keycode or vise.input.is_down(t)
        end
    end
    if keycode then
        keys.pressed_at = now
    end
    keys.controller = button and now - (keys.pressed_at or -1) > 0.3
    Input.set_device(keys.controller and "pad" or "keyboard")
    return keys.controller
end

function keys.on_controller()
    if keys.seen_at ~= now then
        keys.seen_at = now
        if Input.device() ~= "pad" then
            keys.controller = false
        else
            keys.read_device()
        end
    end
    return keys.controller
end

-- Where the button is in the sheet, on a PlayStation controller.
function keys.playstation_button(button)
    local family = vise.input.pad_type ~= nil and vise.input.pad_type() or "none"
    return (family == "dualsense" or family == "dualshock") and keys.playstation[button] or nil
end

-- A square of the sheet.
function keys.piece(sheet, where, x, y, side, color)
    Draw.image(sheet, x, y, side, side, color or COLOR.white, {
        where[1] / keys.width, where[2] / keys.height,
        (where[1] + keys.side) / keys.width, (where[2] + keys.side) / keys.height,
    })
end

-- The width and the height of a button, with height `h`: the arrows are four keys in a row.
function keys.measure(button, h)
    if keys.buttons[button] == nil or keys.on_controller() or Draw.picture(keys.file) == nil then
        return keys.kit_measure(button, h)
    end
    return h * #keys.buttons[button], h
end

function keys.draw(button, x, y, w, h, color, piece)
    local actions, sheet, on_controller = keys.buttons[button], nil, keys.on_controller()
    local playstation = on_controller and keys.playstation_button(button)
    if actions ~= nil and (playstation or not on_controller) then
        sheet = Draw.picture(keys.file)
    end
    if sheet == nil then
        return keys.kit_draw(button, x, y, w, h, color, piece)
    elseif playstation then
        keys.piece(sheet, playstation, x, y + (h - w) / 2, w, color)
        return true
    end
    -- The place of the tab buttons is long, and the key is square: it goes in the middle, at the right size.
    local side = math.abs(w - h * #actions) < 0.5 and h or keys.side / 2
    x, y = snap(x + (w - side * #actions) / 2), snap(y + (h - side) / 2)
    for i, action in ipairs(actions) do
        keys.piece(sheet, keys.sheet[keys.shown[action]], x + side * (i - 1), y, side, color)
    end
    return true
end

keys.kit_measure, keys.kit_draw = Draw.button_size, Draw.icon
if Draw.icon ~= nil then
    Draw.button_size, Draw.icon = keys.measure, keys.draw
end

if UI.parts ~= nil then
    local kit_tabs = UI.parts.tabs

    -- The kit leaves the right button where the row of tabs of the game ends. Here they are few: it goes right after
    -- the last one, as far as the other is from the first. The tabs lean to the left.
    function UI.parts.tabs(names, ...)
        local g = UI.look.page
        local letter, finish = Draw.cap_size(g.tab_cap, "condensed"), g.tabs_left - g.tab_gap
        for _, name in ipairs(names) do
            local width = Draw.measure(string.upper(name), letter, "condensed", g.tab_tracking)
            finish = finish + g.tab_gap + width + g.tab_pad
        end
        local side = keys.side / 2
        g.lb_x = g.tabs_left - 16 - side + (side - g.pill_w) / 2
        g.rb_x = finish - g.tab_skew + 16 + (side - g.pill_w) / 2
        return kit_tabs(names, ...)
    end
end

-- Letters of the menu --------------------------------------------------------------------------
-- The font the kit takes from the game only writes some of the Latin letters. The others come from a picture of the
-- mod, one for each script (tools/letters.py), and go in the middle of the ones the kit draws.

local menu = { file = nil, faces = nil, cap = LETTERS.cap, kit_measure = Draw.measure, kit_text = Draw.text, cut = {} }

function menu.use(name)
    local source = LETTERS.menu[name]
    menu.file, menu.faces, menu.cut = nil, nil, {}
    if source == nil then
        return
    end
    menu.file, menu.width, menu.height, menu.faces = PICTURES .. source.file, source.width, source.height, {}
    for _, face in ipairs({ "plain", "bold", "condensed", "heavy" }) do
        local glyphs, one = {}, "([^ ]+)"
        for c, x, y, w, h, dx, dy, advance in string.gmatch(source[face] or source.bold,
            one .. string.rep(" " .. one, 7)) do
            glyphs[c] = { x = tonumber(x), y = tonumber(y), w = tonumber(w), h = tonumber(h), dx = tonumber(dx),
                dy = tonumber(dy), advance = tonumber(advance) }
        end
        menu.faces[face] = glyphs
    end
end

-- The letters of the picture for a face, if the text needs any of them.
function menu.glyphs(text, face)
    if menu.faces == nil or not string.find(text, "[\194-\244]") or Draw.backend() == "overlay" then
        return nil
    end
    return menu.faces[face == true and "bold" or face or "plain"] or menu.faces.plain
end

-- Goes through the text, piece by piece: a letter of the picture, or as many as possible for the kit. Returns the
-- width.
function menu.each(text, size, face, tracking, glyphs, draw)
    local k, pen, run = Draw.cap_height(size, face) / menu.cap, 0, ""
    local function flush()
        if run ~= "" then
            if draw ~= nil then
                draw(run, pen, nil, k)
            end
            pen, run = pen + menu.kit_measure(run, size, face, tracking) + tracking, ""
        end
    end
    for c in string.gmatch(text, LETTER.one) do
        local glyph = glyphs[c]
        if glyph == nil then
            run = run .. c
        else
            flush()
            if draw ~= nil then
                draw(c, pen, glyph, k)
            end
            pen = pen + glyph.advance * k + tracking
        end
    end
    flush()
    return math.max(0, pen - tracking)
end

function menu.measure(text, size, face, tracking)
    local glyphs = menu.glyphs(text, face)
    if glyphs == nil then
        return menu.kit_measure(text, size, face, tracking)
    end
    return menu.each(text, size or 24, face, tracking or 0, glyphs, nil)
end

-- The start of the text that fits in `room`, with the dots at the end.
function menu.shorten(text, size, face, tracking, room)
    local key = table.concat({ text, face, math.floor(size * 100), math.floor(room) }, "|")
    if menu.cut[key] == nil then
        local kept = ""
        for c in string.gmatch(text, LETTER.one) do
            if menu.measure(kept .. c .. "…", size, face, tracking) > room then
                break
            end
            kept = kept .. c
        end
        menu.cut[key] = string.gsub(kept, " +$", "") .. "…"
    end
    return menu.cut[key]
end

function menu.text(text, x, y, o)
    local face = o ~= nil and (o.face or o.bold) or nil
    local glyphs = (o == nil or o.wrap == nil and not o.measure) and menu.glyphs(text, face) or nil
    local picture = glyphs ~= nil and Draw.picture(menu.file) or nil
    if picture == nil then
        return menu.kit_text(text, x, y, o)
    end
    o = o or {}
    local size, tracking = o.size or 24, o.tracking or 0
    local width = menu.each(text, size, face, tracking, glyphs, nil)
    if o.max_width ~= nil and width > o.max_width then
        text = menu.shorten(text, size, face, tracking, o.max_width)
        width = menu.measure(text, size, face, tracking)
        glyphs = menu.glyphs(text, face)
    end
    if o.align == "center" then
        x = x - width / 2
    elseif o.align == "right" then
        x = x - width
    end
    if not o.capline then
        y = y + 0.25 * size -- from the top of the line to the top of the capitals
    end
    menu.each(text, size, face, tracking, glyphs, function(piece, at, glyph, k)
        if glyph == nil then
            menu.kit_text(piece, x + at, y, { size = size, face = face, color = o.color, capline = true,
                tracking = tracking })
        else
            Draw.image(picture, x + at + glyph.dx * k, y + glyph.dy * k, glyph.w * k, glyph.h * k,
                o.color or COLOR.white, {
                    glyph.x / menu.width, glyph.y / menu.height,
                    (glyph.x + glyph.w) / menu.width, (glyph.y + glyph.h) / menu.height,
                })
        end
    end)
    return width, Draw.line_height(size, face)
end

Draw.measure, Draw.text = menu.measure, menu.text

-- The kit writes each hint word five times: four in black, for the edge, and one in white. In the languages with long
-- words that may not fit in the pieces the game draws per frame. Then the edge becomes a shadow, written once, or goes
-- away.
if UI.parts ~= nil and UI.parts.hints ~= nil then
    local kit_hints, kit_text = UI.parts.hints, Draw.text
    local MOST, BUTTON = 360, 3 -- pieces per frame, and pieces of a button
    local edges, nth = 4, 0 -- how many times the edge is written, and which one of the four this is

    local function edge_text(text, x, y, o)
        if o.color == UI.look.colors.outline then
            nth = nth % 4 + 1
            if nth <= 4 - edges then
                return 0
            end
        end
        return kit_text(text, x, y, o)
    end

    function UI.parts.hints(list, ...)
        local letters = 0
        for _, hint in ipairs(list) do
            hint[2] = language.text(hint[2])
            letters = letters + select(2, string.gsub(hint[2], "[^ \128-\191]", ""))
        end
        local room = MOST - Draw.count() - BUTTON * #list
        edges, nth = 5 * letters <= room and 4 or 2 * letters <= room and 1 or 0, 0
        Draw.text = edge_text
        local left = kit_hints(list, ...)
        Draw.text = kit_text
        return left
    end
end

-- The kit breaks the descriptions at the spaces, which Japanese and Chinese do not have: there it can break after any
-- letter, as long as the next line does not start with a mark that closes something.
if UI.parts ~= nil and UI.parts.body ~= nil then
    local kit_body = UI.parts.body
    local CLOSING = "、。，．：；！？）」』ー…"

    function UI.parts.body(text, x, top, width, tracking)
        if language.file.no_spaces then
            local look = UI.look.page
            local size, spacing = Draw.cap_size(look.body_cap, "plain"), tracking or look.text_tracking
            local key = text .. "|" .. math.floor(width)
            if menu.cut[key] == nil then
                local lines, line = {}, ""
                for c in string.gmatch(text, LETTER.one) do
                    if menu.measure(line .. c, size, "plain", spacing) > width
                        and not string.find(CLOSING, c, 1, true) then
                        table.insert(lines, line)
                        line = ""
                    end
                    line = line .. c
                end
                table.insert(lines, line)
                menu.cut[key] = table.concat(lines, "\n")
            end
            text = menu.cut[key]
        end
        return kit_body(text, x, top, width, tracking)
    end
end

-- Parts --------------------------------------------------------------------------------------

local function metric(game_setting)
    if mode.units == "game" then
        return game_setting
    end
    return mode.units == "metric"
end

local function clock_text()
    local h24 = game.h24
    if mode.clock_format ~= "game" then
        h24 = mode.clock_format == "h24"
    end
    if h24 then
        return string.format("%02d:%02d", game.hour, game.minute)
    end
    return string.format("%d:%02d %s", (game.hour + 11) % 12 + 1, game.minute, game.hour < 12 and "am" or "pm")
end

local function degrees_text()
    local degrees = game.degrees or 0
    if not metric(game.celsius) then
        degrees = degrees * 1.8 + 32
    end
    return string.format("%d°", round(degrees))
end

local function date_text(with_weekday, weekday, month, day)
    local file = language.file
    return (string.gsub(with_weekday and file.date or file.short_date, "{(%w+)}", {
        weekday = weekday or language.name("weekdays", game.weekday) or "",
        month = month or language.name("months", game.month) or "", day = tostring(day or game.day),
    }))
end

-- The widest date of the language.
local function widest_date(with_weekday)
    local key = with_weekday and "widest" or "widest_short"
    if language.words[key] == nil then
        local widest = {}
        for i, list in ipairs({ "weekdays", "months" }) do
            for n = 0, i == 1 and 6 or 11 do
                local name = language.name(list, n) or ""
                if widest[i] == nil or text_width(name) > text_width(widest[i]) then
                    widest[i] = name
                end
            end
        end
        language.words[key] = date_text(with_weekday, widest[1], widest[2], 30)
    end
    return language.words[key]
end

-- Top corner, width and height of the game's minimap, already with the safe zone.
local function minimap()
    local big = setting.big
    if mode.map_size ~= "game" then
        big = mode.map_size == "big"
    end
    local m = big and MAP.big or MAP.normal
    return m[1] + (1 - setting.x) / 2 * Draw.width(), m[2] - (1 - setting.y) / 2 * Draw.height(), m[3], m[4]
end

local draw = {}

-- The background of the bar icons: a dark disc of radius 13 and, inside, a gray one of 11.5. With `color`, the thin
-- border the game puts on them during a bonus: 13 dark, 11.5 in the color of the bar, 10 dark and 8.5 gray.
local function disc(x, y, color)
    icon(SHEET.dark, SHEET.pieces_y, SHEET.body, x, y, COLOR.dark)
    if color ~= nil then
        icon(SHEET.light, SHEET.pieces_y, SHEET.body, x, y, color)
        icon(SHEET.dark, SHEET.pieces_y, SHEET.body, x, y, COLOR.dark, 10 / 13)
    end
    icon(SHEET.light, SHEET.pieces_y, SHEET.body, x, y, COLOR.disc, color ~= nil and 8.5 / 11.5 or 1)
end

function draw.body()
    Draw.set_alpha(alpha.body)
    -- The game has no bonus for the physique: its thin border follows the one of the heart, because strength training
    -- is what raises both health and muscle.
    disc(0, 0, game.bonus and COLOR.body or nil)
    local column = math.min(16, (game.muscle - 1) * 4 + game.fat - 1)
    icon(column * SHEET.body, game.who == "lucia" and SHEET.body or 0, SHEET.body, 0, 0, COLOR.body)
    bar(BAR.x - BAR.icon_x, -BAR.h / 2, BAR.w * game.bar, BAR.h, COLOR.body)
end

-- The marks sit right under their bar. The size the player picks changes the marks, and not the distance between the
-- bars, which belongs to the game.
function draw.training()
    if game.cardio ~= nil and alpha.cardio > 0 then
        Draw.set_alpha(alpha.cardio)
        draw_marks((height.stamina - BAR.without_health) / frame.e, game.cardio, COLOR.stamina, COLOR.stamina_empty)
    end
    if game.focus ~= nil and alpha.focus > 0 then
        Draw.set_alpha(alpha.focus)
        draw_marks((height.focus - BAR.without_health) / frame.e, game.focus, COLOR.focus, COLOR.focus_empty)
    end
end

function draw.needs()
    Draw.set_alpha(alpha.needs)
    for i, what in ipairs({ "hunger", "sleep" }) do
        local y = BAR.step * (i - 1)
        disc(0, y)
        icon(SHEET[what] * SHEET.body, SHEET.duo_y, SHEET.body, 0, y, COLOR[what])
        meter(BAR.x - BAR.icon_x, y - BAR.h / 2, BAR.needs_w, BAR.h, needs[what] or 1, COLOR[what],
            COLOR[what .. "_empty"])
    end
end

-- Date, weather and clock: each one with the text, the letter size, the width and the right end, set by measure_line.
-- `fits` says if there is room for it.
local line = { date = {}, weather = {}, clock = { fits = true } }

-- One item of the clock line, with the right end at x = 0 and the text `before` away from the left end. At night the
-- game leaves the pill out: only the outlined text stays. Returns the height of its middle.
local function draw_on_line(p, before)
    local tall = 1.5 * p.size - 2
    local top = 0.75 * (line.clock.size - p.size) -- a smaller letter stays in the middle of the line
    local x, y, w, h = on_screen(-p.width, top, p.width, tall)
    if not game.night then
        local px, py = snap(x), snap(y)
        w, h = snap(x + w) - px, snap(y + h) - py
        Draw.round_rect(px, py, w, h, snap(h / 2 - 0.25), COLOR.pill)
    end
    write(p.text, before - p.width, top + p.size + 1, p.size, COLOR.text)
    return top + tall / 2
end

function draw.clock()
    Draw.set_alpha(alpha.clock)
    draw_on_line(line.clock, CLOCK.padding)
end

function draw.date()
    Draw.set_alpha(alpha.date)
    draw_on_line(line.date, CLOCK.padding)
end

function draw.weather()
    Draw.set_alpha(alpha.weather)
    local p = line.weather
    local scale = p.size / CLOCK.letter
    local middle = draw_on_line(p, CLOCK.weather_before + CLOCK.weather_icon * scale)
    local column = SHEET.weather[game.night and AT_NIGHT[game.weather] or game.weather]
    if column ~= nil then
        local x = CLOCK.weather_before + 10 * scale - p.width -- the drawing is 20 wide
        icon(column * SHEET.icon, SHEET.weather_y, SHEET.icon, x, middle, COLOR.white, scale)
    end
end

-- How many rings the game shows besides the engine and the fuel.
local function extra_rings()
    return (game.rings_shown or (game.nitro and 3 or 2)) - 2
end

-- How many rings there are between the revs and the range: the game's ones, counting those it leaves dim while one
-- warns; without them, only the mod's. When the game's ones come or go, the number moves along. When you leave the car
-- it fades where it is.
function tank.follow(dt)
    if not game.car and not editing then
        return
    end
    local step, theirs, lit = dt / TIME.fade, game_rings()
    local target = theirs and (game.rings_shown or (game.nitro and 3 or 2)) or tank.ring()
    local current = tank.rings_between
    tank.rings_between = current ~= nil and alpha.range > 0 and current + clamp(target - current, -step, step) or target
    tank.theirs = clamp(tank.theirs + (lit and step or -step), 0, 1)
end

-- The mod's fuel ring sits where the game's one goes: the nitro comes after it, and keeps its place even hidden.
function tank.ring()
    return game.nitro and not tank.far() and 2 or 1
end

function draw.car()
    -- With the engine off, the game leaves the rings white and empty.
    local off = game.rpm ~= nil and game.rpm < 1
    -- With the game's one lit, that one counts. The mod's only leaves when the other is fully in, so the change does
    -- not blink.
    if alpha.fuel > 0 and tank.theirs < 1 then
        Draw.set_alpha(alpha.fuel)
        local level = off and 0 or game.fuel or 1 -- without any car, in the move mode, a full tank and the 120 km
        local color = off and COLOR.white or level < 0.1 and COLOR.red or level < 0.25 and COLOR.yellow or COLOR.green
        ring(-RING.step * tank.ring(), level, color, game.electric and SHEET.battery or SHEET.fuel)
    end
    local revs, x = game.revs or 0, RING.after - RING.step
    if mode.revs ~= "never" and (game.revs ~= nil or editing) then
        x = RING.after
        if alpha.revs > 0 then
            Draw.set_alpha(alpha.revs)
            -- the three colors of the game's rings, to know when to shift gears
            local color = off and COLOR.white or revs >= 0.88 and COLOR.red or revs >= 0.65 and COLOR.yellow
                or COLOR.green
            ring(0, revs, color, SHEET.revs)
            local gear = game.gear or (editing and not game.car and "1")
            if gear and mode.revs ~= "no_gear" then
                write(gear, 12, -8, CLOCK.letter, color)
            end
        end
    end
    local km = metric(game.metric)
    -- It grows with the game's text up to where the strip of the rings goes. The sum uses three digits, so it does not
    -- change with the speed.
    local room = RING.strip - CLOCK.margin - RING.x - RING.extra * extra_rings() - x
    local size = clamp(room / (3 * LETTER.digit), CLOCK.smallest, math.min(CLOCK.letter * setting.letter, RING.letter))
    -- The unit never gets wider than three digits, nor too small to read.
    local small = math.min(0.82 * size, math.max(10, RING.unit * size))
    local unit = language.unit(km and "km/h" or "mph")
    small = math.min(small, 3 * LETTER.digit * size / text_width(unit))
    local unit_line = 0.225 * size + 0.72 * small
    if alpha.speed > 0 then
        Draw.set_alpha(alpha.speed)
        write(string.format("%d", round(game.speed * (km and 3.6 or 2.236936))), x, 0, size, COLOR.text,
            LETTER.digit)
        write(unit, x, unit_line, small, COLOR.text)
    end
    if alpha.range > 0 then
        Draw.set_alpha(alpha.range)
        local remaining = string.format("%d", round((game.range or tank.full) * (km and 1 or 0.621371)))
        local finish = -RING.step * tank.rings_between - RING.before
        unit = language.unit(km and "km" or "mi")
        write(remaining, finish - #remaining * LETTER.digit * size, 0, size, COLOR.text, LETTER.digit)
        write(unit, finish - text_width(unit) * small, unit_line, small, COLOR.text)
    end
end

-- A picture in its own colors, with the center at (x, y).
function duo.figure(column, x, y)
    icon(column * SHEET.body, SHEET.duo_y, SHEET.body, x, y, COLOR.white)
end

-- The two parts grow up and to the right from the bottom corner of the minimap.
function draw.bond()
    local column = duo.bond or editing and SHEET.bond + 2
    if column then
        Draw.set_alpha(alpha.bond)
        duo.figure(column, duo.side / 2, -duo.side / 2)
    end
end

-- One line for each character: the portrait, the profile and, for the one in cooldown, the time left. When there is no
-- way to know when it ends, a clock.
function draw.profile()
    local middle = -duo.side / 2
    for i, who in ipairs(duo.who) do
        local face = alpha.profile > 0 and (duo.profile[who] or editing and SHEET.profile + 3) or nil
        local remaining = alpha.cooldown > 0 and duo.remaining(who) or nil
        if face or remaining then
            local x = duo.side / 2
            Draw.set_alpha(face and alpha.profile or alpha.cooldown)
            disc(x, middle)
            duo.figure(SHEET.portrait + (who == "lucia" and 1 or 0), x, middle)
            x = x + duo.step
            if face then
                duo.figure(face, x, middle)
                x = x + duo.step
            end
            if remaining then
                Draw.set_alpha(alpha.cooldown)
                local size = CLOCK.letter * setting.letter
                if remaining == true then
                    duo.figure(SHEET.cooldown, x, middle)
                else
                    write(remaining, x - duo.side / 2, middle + 0.36 * size, size, COLOR.text, LETTER.digit)
                end
            end
            middle = middle - duo.step
        end
    end
end

-- Where each part goes: the corner of the game's HUD it belongs to.

local function part_scale(part)
    return overall_size / 100 * (place[part] or ORIGINAL).size / 100
end

-- The top line of the minimap: date, weather and clock, from left to right, at the height of the game clock.
-- As in the game, the text size setting only makes the letters larger: the padding does not change.
local function measure_line()
    local x, _, w = minimap()
    local clock, degrees, full_size = clock_text(), degrees_text(), CLOCK.letter * setting.letter

    -- How much is left for the date and the weather. The sum uses the widest clock and date there are, so nothing
    -- changes size from one minute or one day to the next.
    local corner = game.waypoint and CLOCK.waypoint + CLOCK.waypoint_letters * full_size or CLOCK.hunger
    local widest_clock = "00:00" .. (string.match(clock, " %a+$") or "")
    local room = w - corner - CLOCK.margin - text_width(widest_clock) * full_size - CLOCK.padding * 2
    local function size_that_fits(date)
        local paddings, letters = 0, 0.01
        if date ~= nil and mode.date ~= "never" then
            paddings, letters = paddings + CLOCK.gap + CLOCK.padding * 2, letters + text_width(date)
        end
        if mode.weather ~= "never" then
            paddings = paddings + CLOCK.gap + CLOCK.weather_before + CLOCK.padding
            letters = letters + CLOCK.weather_icon / CLOCK.letter + text_width(degrees)
        end
        return math.min(full_size, (room - paddings) / letters)
    end
    local h, c, d = line.clock, line.weather, line.date
    local size, with_weekday = size_that_fits(widest_date(true)), true
    if size < full_size * 0.9 then -- without the day of the week, the letter is as large as the game's one
        size, with_weekday = size_that_fits(widest_date(false)), false
    end
    -- Not even then? The date goes, and then the weather, unless the player moved the part away from the line.
    local function off_the_line(part)
        return editing or place[part].x ~= 0 or place[part].y ~= 0
    end
    d.fits = size >= CLOCK.smallest or off_the_line("date")
    if size < CLOCK.smallest then
        size = size_that_fits(nil)
    end
    c.fits = size >= CLOCK.smallest or off_the_line("weather")
    size = math.max(size, CLOCK.smallest)

    h.text, h.size, h.width = clock, full_size, text_width(clock) * full_size + CLOCK.padding * 2
    c.text, c.size = degrees, size
    c.width = CLOCK.weather_before + round((CLOCK.weather_icon / CLOCK.letter + text_width(degrees)) * size)
        + CLOCK.padding
    d.text, d.size = date_text(with_weekday), size
    d.width = round(text_width(d.text) * size) + CLOCK.padding * 2
    h.x = x + w - CLOCK.margin
    c.x = h.x - h.width * (mode.clock == "together" and math.max(1, part_scale("clock")) or 1) - CLOCK.gap
    -- Without the weather on screen, the date goes next to the clock.
    d.x = c.x - (c.width * part_scale("weather") + CLOCK.gap) * alpha.weather
end

local function anchor(part)
    local mx, my = (1 - setting.x) / 2 * Draw.width(), (1 - setting.y) / 2 * Draw.height()
    if part == "body" then
        return BAR.icon_x + mx, height.body + my
    elseif part == "needs" then
        return BAR.icon_x + mx, height.needs + my
    elseif part == "training" then
        return BAR.x + mx, BAR.without_health + BAR.h / 2 + my
    end
    local x, y, w, h = minimap()
    if part == "car" then
        return x + RING.x + RING.extra * extra_rings(), y - RING.above - lift()
    elseif part == "bond" or part == "profile" then
        -- a relationship that is not on screen takes no room
        local occupies = part == "profile" and alpha.bond > 0 and (duo.bond ~= nil or editing)
        return x + w + duo.margin, y + h - (occupies and duo.side * part_scale("bond") + 4 or 0)
    end
    return line[part].x, y + CLOCK.margin
end

local ORDER = { "training", "body", "needs", "clock", "date", "weather", "car", "bond", "profile" }
local ITEMS = {
    training = { "cardio", "focus" }, car = { "speed", "revs", "fuel", "range" },
    profile = { "profile", "cooldown" },
}
local warned = false

local function in_view(part)
    if line[part] ~= nil and not line[part].fits then
        return false
    end
    for _, key in ipairs(ITEMS[part] or { part }) do
        if alpha[key] > 0 then
            return true
        end
    end
    return false
end

local function draw_all(dt)
    update_alphas(dt)
    tank.follow(dt)
    stack()
    picture = Draw.picture(SHEET.file)
    if picture == nil or Draw.backend() == "overlay" then
        if not warned then
            warned = true
            log("nothing on screen: " .. (picture and "the game did not take the pictures"
                or "missing picture " .. SHEET.file))
        end
        return
    end
    measure_line()
    for _, part in ipairs(ORDER) do
        boxes[part] = nil
        if in_view(part) then
            local x, y = anchor(part)
            local l = place[part] or ORIGINAL
            frame.x, frame.y, frame.e = snap(x + l.x), snap(y + l.y), part_scale(part)
            frame.box = { math.huge, math.huge, -math.huge, -math.huge }
            draw[part]()
            if frame.box[1] < math.huge then
                boxes[part] = frame.box
            end
        end
    end
    Draw.set_alpha(1)
end

UI.hud(draw_all)

-- Changing options: F3, the move mode and the game's Settings all go through here -------------

local page = nil
local native = { generation = nil, section = nil, rebuild = true }

local function show_in_menu(id, value)
    if page ~= nil then
        for _, tab in ipairs(page.tabs) do
            tab.list:set_value(id, value)
        end
    end
end

local function set_mode(o, new)
    mode[o.key] = new
    store(o.key, new)
    show_in_menu(o.key, mode_index(o, new))
end

local function set_place(part, field, value)
    local limit = LIMITS[field]
    place[part][field] = clamp(round(value), limit[1], limit[2])
    store(field .. "_" .. part, place[part][field])
    show_in_menu(field .. "_" .. part, place[part][field])
end

local function reset_part(part)
    for field, original in pairs(ORIGINAL) do
        set_place(part, field, original)
    end
end

-- Move on screen -----------------------------------------------------------------------------

-- The kit's help bar uses five pieces per letter and, with the whole HUD on screen, would go past the 360 the game
-- draws per frame. This one uses one.
local HINTS = {
    { "Move", "btn_dpad" }, { "Smaller", "btn_lb" }, { "Larger", "btn_rb" }, { "Next", "btn_x" },
    { "Original", "btn_y" }, { "Done", "btn_a" },
}

local function draw_hints()
    local tall = keys.on_controller() and 26 or keys.side / 2
    local size = Draw.cap_size(13, "bold")
    local widths, total = {}, 24
    for i, a in ipairs(HINTS) do
        widths[i] = { Draw.measure(language.text(a[1]), size, "bold"), (keys.measure(a[2], tall)) }
        total = total + widths[i][1] + 8 + widths[i][2] + (i > 1 and 24 or 0)
    end
    local left, y = round(Draw.width() - 38 - total), 1014
    Draw.round_rect(left, y, round(total), 40, 8, COLOR.tag)
    local x = left + 12
    for i, a in ipairs(HINTS) do
        Draw.text(language.text(a[1]), x, y + 14, { size = size, face = "bold", color = COLOR.text, capline = true })
        x = x + widths[i][1] + 8
        local w, h = keys.measure(a[2], tall)
        keys.draw(a[2], x, y + 20 - h / 2, w, h)
        x = x + w + 24
    end
    return left
end

local editor = { blur = false, selected = 1, holding = 0, hints = 0 }

function editor:_opened()
    editing = true
    self.holding = 0
    keys.check()
end

-- While the arrow is pressed the part only moves on screen; when it stops, the place is saved.
function editor:stop()
    if self.holding > 0 then
        local part = PARTS[self.selected]
        set_place(part, "x", place[part].x)
        set_place(part, "y", place[part].y)
    end
    self.holding = 0
end

function editor:_closed()
    self:stop()
    editing = false
end

function editor:next_part()
    self:stop()
    for _ = 1, #PARTS do
        self.selected = self.selected % #PARTS + 1
        if boxes[PARTS[self.selected]] ~= nil then
            return
        end
    end
end

function editor:update(dt)
    if Input.pressed("accept") or Input.pressed("back") then
        return false
    end
    if Input.pressed("alt") or boxes[PARTS[self.selected]] == nil then
        self:next_part()
    end
    local part = PARTS[self.selected]
    local l = place[part]
    if Input.pressed("extra") then
        reset_part(part)
    end
    if Input.pressed("tab_left") then
        set_place(part, "size", l.size - 5)
    elseif Input.pressed("tab_right") then
        set_place(part, "size", l.size + 5)
    end
    local dx = (Input.held("right") and 1 or 0) - (Input.held("left") and 1 or 0)
    local dy = (Input.held("down") and 1 or 0) - (Input.held("up") and 1 or 0)
    if dx == 0 and dy == 0 then
        self:stop()
        return true
    end
    -- a tap moves by 1; held, it starts slowly and speeds up
    local step = 1
    if self.holding > 0 then
        step = self.holding < 0.3 and 0 or (60 + 540 * math.min(1, (self.holding - 0.3) / 1.2)) * dt
    end
    self.holding = self.holding + dt
    l.x = clamp(l.x + dx * step, LIMITS.x[1], LIMITS.x[2])
    l.y = clamp(l.y + dy * step, LIMITS.y[1], LIMITS.y[2])
    return true
end

-- Where the name of the selected part goes: above it, to its right, below, or past every part of its row. The first one
-- that covers no other part.
function editor:label_place(c, width)
    local middle, past = (c[2] + c[4]) / 2 - 13, c[3]
    for _, b in pairs(boxes) do
        if middle < b[4] + 6 and middle + 26 > b[2] - 6 then
            past = math.max(past, b[3])
        end
    end
    local spots = { { c[1] - 7, c[2] - 38 }, { c[3] + 12, middle }, { c[1] - 7, c[4] + 12 }, { past + 12, middle } }
    for _, spot in ipairs(spots) do
        local x, y = clamp(spot[1], 8, Draw.width() - width - 8), spot[2]
        -- the bottom belongs to the buttons, from where they start
        local free = y >= 8 and y + 26 <= (x + width + 6 < self.hints and 1072 or 1006)
        for _, b in pairs(boxes) do
            free = free and not (x < b[3] + 6 and x + width > b[1] - 6 and y < b[4] + 6 and y + 26 > b[2] - 6)
        end
        if free then
            return snap(x), snap(y)
        end
    end
    return snap(clamp(c[1] - 7, 8, Draw.width() - width - 8)), snap(c[2] > 60 and c[2] - 38 or c[4] + 12)
end

function editor:draw()
    for i, part in ipairs(PARTS) do
        local c = boxes[part]
        if c ~= nil then
            local current = i == self.selected
            local color = current and COLOR.stamina or { 249, 249, 249, 0.35 }
            local thickness = current and 2 or 1
            Draw.frame(c[1] - 6, c[2] - 6, c[3] - c[1] + 12, c[4] - c[2] + 12, thickness, color)
            if current then
                local l = place[part]
                local t = string.format("%s   x %d   y %d   %d%%", language.text(PART_NAME[part]), round(l.x),
                    round(l.y), l.size)
                local size = Draw.cap_size(12, "bold")
                local width = round(Draw.measure(t, size, "bold")) + 20
                local x, y = self:label_place(c, width)
                Draw.round_rect(x, y, width, 26, 6, COLOR.tag)
                Draw.text(t, x + 10, y + 7, { size = size, face = "bold", color = COLOR.stamina, capline = true })
            end
        end
    end
    self.hints = draw_hints()
end

-- F3 options ---------------------------------------------------------------------------------
-- Few rows per tab: each letter is a piece, and the game draws 360 per frame at most.

local option = {}
for _, o in ipairs(SHOW) do
    option[o.key] = o
end

local function choice_row(o, label)
    local names = {}
    for i, m in ipairs(o.modes) do
        names[i] = m[2]
    end
    return UI.choice(label or o.label, names, mode_index(o, mode[o.key]), function(_, i)
        set_mode(o, o.modes[i][1])
        native.rebuild = true
    end, { id = o.key, desc = o.desc })
end

local FIELDS = {
    { "x", "Horizontal", "To the left or to the right." },
    { "y", "Vertical", "Up or down." },
    { "size", "Size", "100 is the size of the game." },
}
local function add_place_and_size(rows, part)
    for _, c in ipairs(FIELDS) do
        local field, limit = c[1], LIMITS[c[1]]
        table.insert(rows, UI.slider(c[2], { id = field .. "_" .. part, min = limit[1], max = limit[2],
            step = limit[3], value = place[part][field], format = "%d", desc = c[3] }, function(v)
            place[part][field] = v
            store(field .. "_" .. part, v)
        end))
    end
end

local general = {
    UI.action("Move on screen", function()
        page:close()
        UI.focus(editor)
    end, { desc = "Changes the position and size of each part on screen." }),
    UI.slider("Overall size", { id = "size_all", min = 50, max = 250, step = 5, value = overall_size,
        format = "%d", desc = "Everything the mod shows. 100 is the size of the game." }, function(v)
        overall_size = v
        store("size_all", v)
    end),
}
for _, o in ipairs(FOLLOW) do
    table.insert(general, choice_row(o))
end
table.insert(general, UI.action("Restore defaults", function()
    for _, part in ipairs(PARTS) do
        reset_part(part)
    end
    overall_size = 100
    store("size_all", 100)
    show_in_menu("size_all", 100)
end, { desc = "Puts every part back in its position and size." }))

local function part_rows(wanted_keys)
    local rows = {}
    for _, key in ipairs(wanted_keys) do
        table.insert(rows, UI.header(option[key].label))
        table.insert(rows, choice_row(option[key], "Show"))
        if place[key] ~= nil then
            add_place_and_size(rows, key)
        end
    end
    return rows
end

local car = { choice_row(option.speed), choice_row(option.revs), choice_row(option.range),
    UI.header("Position and size") }
add_place_and_size(car, "car")

function duo.rows()
    local rows = part_rows({ "bond" })
    table.insert(rows, UI.header("Profile and cooldown"))
    table.insert(rows, choice_row(option.profile, "Profile"))
    table.insert(rows, choice_row(option.cooldown))
    add_place_and_size(rows, "profile")
    return rows
end

page = UI.page({
    title = "HUD Manager",
    tabs = {
        { name = "General", rows = general },
        { name = "Bars", rows = part_rows({ "body", "training", "needs" }) },
        { name = "Minimap", rows = part_rows({ "date", "weather", "clock" }) },
        { name = "Car", rows = car },
        { name = "Duo", rows = duo.rows() },
    },
    on_open = keys.check,
})
-- No controller shortcut: the kit's F7 may already be taken, and its LB + RB opened the options in the middle of the
-- game. The keyboard may reach the game as a controller (Tab as LB and Q as RB), and on the controller holding LB is
-- the weapon wheel. On the controller, the way in is the game's Settings, below.
UI.open_with(page, { key = "F3" })

-- The page is made once, in English: a change of language only changes its words.
function language.translate_page()
    local function words(t, field)
        local english = language.english[t] or {}
        language.english[t] = english
        if t[field] ~= nil then
            english[field] = english[field] or t[field]
            t[field] = language.text(english[field])
        end
    end
    language.english = language.english or {}
    for _, tab in ipairs(page.tabs) do
        words(tab, "name")
        for _, row in ipairs(tab.list ~= nil and tab.list.rows or {}) do
            words(row, "label")
            words(row, "desc")
            for i = 1, #(row.options or {}) do
                words(row.options, i)
            end
        end
    end
end

function language.use(code)
    local ok, file = pcall(language.load[code])
    if not ok or type(file) ~= "table" then
        log("the translation " .. code .. " did not load: " .. tostring(file))
        file = ENGLISH
    end
    language.code, language.file, language.words = code, file, {}
    log("language: " .. code)
    menu.use(file.letters)
    language.translate_page()
    native.rebuild = true
end

-- Every 3 seconds until the words of the game load, and once in a while after that. After 5 tries, English.
function language.check()
    if now < language.next_check then
        return
    end
    local code = language.read()
    language.checks = language.checks + 1
    language.next_check = now + (code ~= nil and 10 or 3)
    if code == nil and language.code == nil and language.checks >= 5 then
        code = "en"
    end
    if code ~= nil and code ~= language.code then
        language.use(code)
    end
end

-- The game's Settings > Display: a section with on and off switches ---------------------------
-- The game only lends switches to mods; place and size stay in the page of F3. The last switch opens that page, so
-- nobody needs a keyboard.

-- The rows of the section, in screen order: the name, the description the game shows when it is selected (up to 255
-- bytes) and the parts it turns on. VISE takes 8 rows at most, so two of them turn on more than one part; in F3 each
-- part has its own option.
local NATIVE_ROWS = {
    { "Physique below focus",
        "Shows the body silhouette and the strength bar under the health, stamina and focus bars.", "body" },
    { "Cardio and focus levels",
        "Shows four marks under the stamina and focus bars, with the training level of the Fitness app.", "training" },
    { "Date and weather on the minimap",
        "Shows the date, the weather and the temperature inside the minimap, on the clock line.", "date", "weather" },
    { "Speed in the car", "Shows the speed next to the engine and fuel icons.", "speed" },
    { "Engine revs and gear",
        "Shows the engine revs in a ring like the fuel one, with the gear in its corner.", "revs" },
    { "Fuel and range in the car",
        "Keeps the fuel ring on screen while you drive, with the distance the tank still covers next to it.",
        "range" },
    { "Relationship, profile and cooldown",
        "Shows, to the right of the minimap, the relationship of the duo, the criminal profile of each one "
        .. "and the time left until you can switch.", "bond", "profile", "cooldown" },
    { "All options on exit",
        "When you leave this menu, every option of HUD Manager opens, with the position and size of each part. "
        .. "On the keyboard, F3 does the same." },
}
local open_page = false

local function build_native_section()
    local g = vise.gameui
    if type(g) ~= "table" or type(g.settings) ~= "table" or g.available == nil or not g.available() then
        return
    end
    local generation = g.generation ~= nil and g.generation() or 0
    if generation == native.generation and not native.rebuild then
        return
    end
    if native.section and generation == native.generation then
        g.settings.section_remove(native.section)
    end
    native.generation, native.rebuild = generation, false
    local section, reason = g.settings.section_add("HUD Manager")
    native.section = section
    if not section then
        log("game Settings: no section (" .. tostring(reason) .. ")")
        return
    end
    local descriptions = {}
    for _, n in ipairs(NATIVE_ROWS) do
        local enabled = false
        for i = 3, #n do
            enabled = enabled or mode[n[i]] ~= "never"
        end
        local added, why = g.settings.row_add(section, language.text(n[1]), "bool", enabled, function(on)
            if #n == 2 then
                open_page = on
            end
            for i = 3, #n do
                set_mode(option[n[i]], on and option[n[i]].modes[1][1] or "never")
            end
        end)
        if added then
            table.insert(descriptions, language.text(n[2]))
        else
            log(string.format("game Settings: no row \"%s\" (%s)", n[1], tostring(why)))
        end
    end
    if type(g.text_set) == "function" then
        help.write(descriptions)
    end
end

-- Cycle --------------------------------------------------------------------------------------

local function read_game(dt)
    if not vise.native.available() then
        return
    end
    local ped = call("PLAYER::PLAYER_PED_ID", "->h")
    if ped == nil or not vise.native.handle_valid(ped) then
        game.ready = false
        return
    end
    read_fast(ped, dt)
    read_memory()
    read_engine()
    if state.navigation == nil then -- without the HUD slots, or only without the one of the held button
        imitate_game(ped)
    end
    if now >= next_slow then
        next_slow = now + 0.5
        read_slow(ped)
        game.ready = true
        language.check()
        build_native_section()
        log_cost()
    end
    if open_page then
        keys.read_device() -- the page starts with the buttons of the device that asked for it
        if game.ready and not game.hidden and not covered and not UI.busy() then
            open_page, native.rebuild = false, true
            UI.focus(page)
        end
    end
end

local errors_seen = {}
vise.on_tick(function(dt)
    now = now + dt
    local ok, err = pcall(read_game, dt)
    if not ok and errors_seen[tostring(err)] == nil then
        errors_seen[tostring(err)] = true
        log("read failed: " .. tostring(err))
    end
    UI.tick(dt)
end)

-- Only exists in a preview outside the game: lets it drag the parts around.
local has_preview, preview = pcall(rawget, vise, "preview")
if has_preview and preview ~= nil then
    preview({ components = PARTS, names = PART_NAME, place = place, boxes = boxes, change = set_place,
        original = reset_part })
end

log("loaded, version " .. VERSION)
