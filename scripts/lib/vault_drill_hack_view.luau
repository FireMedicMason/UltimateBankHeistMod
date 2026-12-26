-- Draws the alarm bypass minigame on a 1920x1080 canvas scaled to fit any screen. The game shows only about 400
-- script sprites a frame (letters count), so decorations are sparse and the text comes last.
local Draw = require("ui_kit_draw")
local Hack = require("vault_drill_hack")
local Text = require("vault_drill_text")

local View = {}

local CELL = 24
local BOARD_X, BOARD_Y = 288, 180
local BOARD_W, BOARD_H = Hack.COLS * CELL, Hack.ROWS * CELL

local BACK, BOARD = { 5, 17, 12, 1 }, { 7, 26, 18, 1 }
local TRACE, FRAME = { 17, 48, 34, 1 }, { 28, 117, 84, 1 }
local BLOCK, DECOR = { 15, 74, 54, 1 }, { 28, 117, 84, 1 }
local MINT = { 77, 255, 158, 1 }
local GLOW = { 77, 255, 158, 0.22 }
local RED, RED_GLOW = { 255, 62, 62, 1 }, { 255, 62, 62, 0.25 }
local METAL, PIN = { 165, 172, 178, 1 }, { 225, 230, 235, 1 }

-- short decorative traces around the board: x, y, width, height on the canvas
local TRACES = {
	{ 40, 210, 190, 3 }, { 227, 210, 3, 120 }, { 70, 420, 150, 3 }, { 70, 420, 3, 210 }, { 120, 760, 130, 3 },
	{ 1680, 250, 200, 3 }, { 1680, 250, 3, 140 }, { 1720, 560, 160, 3 }, { 1877, 560, 3, 180 }, { 1660, 830, 190, 3 },
	{ 90, 980, 320, 3 }, { 1500, 990, 330, 3 }, { 150, 90, 240, 3 }, { 1530, 80, 260, 3 },
}

local scale, ox, oy = 1, 0, 0

local function rect(x: number, y: number, w: number, h: number, c)
	Draw.rect(ox + x * scale, oy + y * scale, w * scale, h * scale, c)
end

local function text(key: string, x: number, y: number, size: number, align: string?, vars)
	Text.draw(Text.parse(key, vars), ox + x * scale, oy + y * scale, { size = size * scale, align = align or "center",
		bold = true, button_width = function() return 0 end, button_draw = function() end })
end
-- Decorations, chosen by the block's place in the list so each looks the same every frame.
local function block(b, i: number)
	local x, y, w, h = BOARD_X + b[1] * CELL, BOARD_Y + b[2] * CELL, b[3] * CELL, b[4] * CELL
	rect(x, y, w, h, BLOCK)
	local kind = i % 3
	if kind == 0 then -- a chip with pins
		rect(x + w * 0.3, y + h * 0.3, w * 0.4, h * 0.4, DECOR)
		for p = 1, 2 do
			rect(x + w * 0.18, y + h * (0.22 + p * 0.18), w * 0.12, 4, DECOR)
			rect(x + w * 0.7, y + h * (0.22 + p * 0.18), w * 0.12, 4, DECOR)
		end
	elseif kind == 1 then -- a resistor and its leads
		rect(x + w / 2 - 2, y + 14, 4, h - 28, DECOR)
		rect(x + w / 2 - 12, y + h * 0.35, 24, h * 0.3, DECOR)
		rect(x + w / 2 - 7, y + 10, 14, 14, DECOR)
		rect(x + w / 2 - 7, y + h - 24, 14, 14, DECOR)
	else -- a bent trace between two vias
		rect(x + 16, y + 16, 14, 14, DECOR)
		rect(x + 22, y + 22, w - 44, 4, DECOR)
		rect(x + w - 26, y + 22, 4, h - 44, DECOR)
		rect(x + w - 31, y + h - 30, 14, 14, DECOR)
	end
end

-- A connector outside the board. side is -1 below the board (start), 1 right of it (exit).
local function port(cx: number, cy: number, side: number, lit)
	if side < 0 then
		rect(cx - 36, cy, 72, 40, METAL)
		for i = -1, 1 do rect(cx + i * 20 - 4, cy + 28, 8, 12, PIN) end
		rect(cx - 30, cy + 6, 10, 10, lit)
		rect(cx + 20, cy + 6, 10, 10, lit)
	else
		rect(cx, cy - 36, 40, 72, METAL)
		for i = -1, 1 do rect(cx + 28, cy + i * 20 - 4, 12, 8, PIN) end
		rect(cx + 6, cy - 30, 10, 10, lit)
		rect(cx + 6, cy + 20, 10, 10, lit)
	end
end

local function segment(x1: number, y1: number, x2: number, y2: number, thick: number, color)
	rect(math.min(x1, x2) - thick / 2, math.min(y1, y2) - thick / 2,
		math.abs(x2 - x1) + thick, math.abs(y2 - y1) + thick, color)
end

local function trail(s, time: number)
	local points = {}
	for _, t in s.turns do
		table.insert(points, { BOARD_X + (t[1] + 0.5) * CELL, BOARD_Y + (t[2] + 0.5) * CELL })
	end
	local hx, hy = Hack.head(s)
	table.insert(points, { BOARD_X + hx * CELL, BOARD_Y + hy * CELL })
	local crashed = s.state == "crash" or s.state == "failed"
	local color = if crashed then RED elseif s.state == "clear" and time % 0.25 < 0.125 then PIN else MINT
	for i = math.max(1, #points - 20), #points - 1 do -- the glow only on the newest stretch
		segment(points[i][1], points[i][2], points[i + 1][1], points[i + 1][2], 16, if crashed then RED_GLOW else GLOW)
	end
	for i = 1, #points - 1 do
		segment(points[i][1], points[i][2], points[i + 1][1], points[i + 1][2], 6, color)
	end
	-- the line from the start port into the first cell
	segment(points[1][1], BOARD_Y + BOARD_H, points[1][1], points[1][2], 6, color)
	local last = points[#points]
	local jitter = if crashed then math.random(-5, 5) else 0
	rect(last[1] - 11 + jitter, last[2] - 11, 22, 22, if crashed then RED_GLOW else GLOW)
	rect(last[1] - 6 + jitter, last[2] - 6, 12, 12, if crashed then RED else PIN)
end

function View.draw(s, time: number, legend: string)
	local sw, sh = Draw.width(), Draw.height()
	scale = math.min(sw / 1920, sh / 1080)
	ox, oy = (sw - 1920 * scale) / 2, (sh - 1080 * scale) / 2
	Draw.rect(0, 0, sw, sh, BACK)
	for _, t in TRACES do rect(t[1], t[2], t[3], t[4], TRACE) end

	rect(BOARD_X, BOARD_Y, BOARD_W, BOARD_H, BOARD)
	local exit_y = BOARD_Y + (s.level.exit + 0.5) * CELL
	rect(BOARD_X - 4, BOARD_Y - 4, BOARD_W + 8, 4, FRAME)
	rect(BOARD_X - 4, BOARD_Y - 4, 4, BOARD_H + 8, FRAME)
	rect(BOARD_X - 4, BOARD_Y + BOARD_H, BOARD_W + 8, 4, FRAME)
	rect(BOARD_X + BOARD_W, BOARD_Y - 4, 4, exit_y - 36 - BOARD_Y + 4, FRAME) -- a gap for the exit
	rect(BOARD_X + BOARD_W, exit_y + 36, 4, BOARD_Y + BOARD_H - exit_y - 32, FRAME)
	for i, b in s.level.blocks do block(b, i) end

	local pulse = 0.5 + 0.5 * math.sin(time * 5)
	rect(BOARD_X + BOARD_W - 14, exit_y - 36, 14, 72, { 77, 255, 158, 0.15 + 0.35 * pulse })
	port(BOARD_X + (s.level.start.c + 0.5) * CELL, BOARD_Y + BOARD_H + 4, -1, MINT)
	port(BOARD_X + BOARD_W + 4, exit_y, 1, if s.state == "clear" then MINT else { 255, 62, 62, 0.4 + 0.6 * pulse })
	trail(s, time)

	text("hack_title", 960, 66, 58)
	text("hack_subtitle", 960, 136, 22)
	text("hack_level", BOARD_X, 140, 26, "left", { level = s.number, levels = s.levels })
	text("hack_lives", BOARD_X + BOARD_W, 140, 26, "right", { lives = math.max(0, s.lives) })
	text(legend, 960, 982, 22)
	if s.state == "intro" then
		text(tostring(math.ceil(s.timer / 0.6)), 960, 500, 110)
	elseif s.state == "crash" then
		text("hack_lost", 960, 520, 70)
	elseif s.state == "clear" then
		text("hack_cleared", 960, 520, 70)
	end
end

return View
