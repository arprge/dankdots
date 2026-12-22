-- AerynOS × Space: subtle parallax starfield animation for Ly (LuaJIT)
-- Uses pure ASCII glyphs so it renders cleanly on any Linux VT font.

local FPS_COUNT = 20
local FRAME_US = (1 / FPS_COUNT) * 1000000

-- Deep-space AerynOS palette (0xSSRRGGBB)
local COL_DIM_SLATE  = 0x004C566A
local COL_SLATE      = 0x006C7A96
local COL_ICE        = 0x009BB4D6
local COL_TEAL       = 0x005EC2B7
local COL_INDIGO     = 0x008B8BE8
local COL_BRIGHT     = 0x01E2E8F0
local COL_SHOOT_HEAD = 0x01E5F9F6
local COL_SHOOT_TAIL = 0x005EC2B7
local COL_SHOOT_FADE = 0x004C566A

local STAR_GLYPHS = {
    string.byte("."),
    string.byte("."),
    string.byte("."),
    string.byte(","),
    string.byte("+"),
    string.byte("*"),
}

local PALETTE = {
    COL_DIM_SLATE,
    COL_DIM_SLATE,
    COL_SLATE,
    COL_SLATE,
    COL_ICE,
    COL_TEAL,
    COL_INDIGO,
}

local stars = {}
local last_w, last_h = 0, 0
local timer = ly.clock()
local tick = 0

-- Occasional diagonal shooting star
local meteor = nil
local meteor_cooldown = 120 -- frames until first meteor

local function init_stars(w, h)
    stars = {}
    last_w, last_h = w, h
    if w <= 0 or h <= 0 then return end

    local count = math.max(36, math.min(180, math.floor((w * h) / 48)))
    for i = 1, count do
        -- 3 parallax layers: far (slow, dim), mid, near (slightly brighter)
        local layer = (i % 5 == 0) and 3 or ((i % 2 == 0) and 2 or 1)
        local glyph = STAR_GLYPHS[1]
        if layer == 2 then
            glyph = (i % 4 == 0) and string.byte("+") or string.byte(".")
        elseif layer == 3 then
            glyph = (i % 10 == 0) and string.byte("*") or string.byte("+")
        end

        local color = PALETTE[math.random(1, #PALETTE)]
        if layer == 1 then
            color = (math.random(1, 3) == 1) and COL_SLATE or COL_DIM_SLATE
        end

        stars[#stars + 1] = {
            x = math.random(0, w - 1),
            y = math.random(0, h - 1),
            layer = layer,
            speed = (layer == 1) and 0.04 or ((layer == 2) and 0.09 or 0.16),
            glyph = glyph,
            base_color = color,
            phase = math.random(0, 628) / 100,
        }
    end
end

local function spawn_meteor(w, h)
    local start_x = math.random(math.floor(w * 0.2), w - 2)
    local start_y = math.random(0, math.max(0, math.floor(h * 0.35)))
    meteor = {
        x = start_x,
        y = start_y,
        vx = -1.6,
        vy = 0.65,
        life = math.random(14, 24),
    }
end

local function step(w, h)
    tick = tick + 1

    for i = 1, #stars do
        local s = stars[i]
        s.x = s.x - s.speed
        if s.x < 0 then
            s.x = w - 1
            s.y = math.random(0, h - 1)
        end
    end

    if meteor ~= nil then
        meteor.x = meteor.x + meteor.vx
        meteor.y = meteor.y + meteor.vy
        meteor.life = meteor.life - 1
        if meteor.life <= 0 or meteor.x < 0 or meteor.y >= h then
            meteor = nil
            meteor_cooldown = math.random(140, 320)
        end
    else
        meteor_cooldown = meteor_cooldown - 1
        if meteor_cooldown <= 0 and w > 20 and h > 10 then
            spawn_meteor(w, h)
        end
    end
end

local function safe_put(byte, fg, x, y, w, h)
    local ix = math.floor(x)
    local iy = math.floor(y)
    if ix >= 0 and ix < w and iy >= 0 and iy < h then
        ly.putCell(byte, fg, 0x00000000, ix, iy)
    end
end

function draw()
    local w, h = ly.width, ly.height
    if w ~= last_w or h ~= last_h then
        init_stars(w, h)
    end

    local now = ly.clock()
    if now >= timer + FRAME_US then
        step(w, h)
        timer = now
    end

    for i = 1, #stars do
        local s = stars[i]
        local tw = math.sin(tick * 0.08 + s.phase)
        local fg = s.base_color
        if s.layer == 3 and tw > 0.86 then
            fg = COL_BRIGHT
        elseif s.layer == 2 and tw > 0.90 then
            fg = COL_ICE
        end
        safe_put(s.glyph, fg, s.x, s.y, w, h)
    end

    if meteor ~= nil then
        safe_put(string.byte("*"), COL_SHOOT_HEAD, meteor.x, meteor.y, w, h)
        safe_put(string.byte("."), COL_SHOOT_TAIL, meteor.x - meteor.vx * 0.8, meteor.y - meteor.vy * 0.8, w, h)
        safe_put(string.byte("."), COL_SHOOT_TAIL, meteor.x - meteor.vx * 1.6, meteor.y - meteor.vy * 1.6, w, h)
        safe_put(string.byte("-"), COL_SHOOT_FADE, meteor.x - meteor.vx * 2.4, meteor.y - meteor.vy * 2.4, w, h)
    end
end
