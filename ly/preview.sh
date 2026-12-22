#!/usr/bin/env bash
set -euo pipefail

W="$(tput cols)"
H="$(( $(tput lines) - 2 ))"

luajit - "$W" "$H" <<'LUA'
local W = tonumber(arg[1]) or 100
local H = tonumber(arg[2]) or 30
local g = {}
for y = 0, H - 1 do
    g[y] = {}
    for x = 0, W - 1 do g[y][x] = " " end
end

local function ch_utf8(cp)
    if cp == 0x2580 then return "▀" end
    return string.char(cp)
end

local function fmt(b, fg, bg)
    local fr, fg_, fb = math.floor(fg / 65536) % 256, math.floor(fg / 256) % 256, fg % 256
    local br, bg_, bb = math.floor(bg / 65536) % 256, math.floor(bg / 256) % 256, bg % 256
    return string.format("\27[38;2;%d;%d;%d;48;2;%d;%d;%dm%s", fr, fg_, fb, br, bg_, bb, ch_utf8(b))
end

local t = 0
ly = {
    width = W, height = H,
    clock = function() t = t + 80000; return t end,
    putCell = function(b, fg, bg, x, y)
        if x >= 0 and x < W and y >= 0 and y < H then
            g[y][x] = fmt(b, fg, bg)
        end
    end,
    putRect = function(b, fg, bg, x, y, w, h)
        local s = fmt(b, fg, bg)
        for yy = y, math.min(H - 1, y + h - 1) do
            for xx = x, math.min(W - 1, x + w - 1) do
                g[yy][xx] = s
            end
        end
    end,
}

dofile(os.getenv("HOME") .. "/Projects/dankdots/ly/aeryn-tree.lua")
draw()
for y = 0, H - 1 do
    io.write(table.concat(g[y]), "\27[0m\n")
end
LUA
