-- The alarm bypass minigame, logic only: steer a moving signal from the start port to the exit port on a grid.
local Hack = {}

Hack.COLS, Hack.ROWS = 56, 31
local COLS, ROWS = Hack.COLS, Hack.ROWS
local INTRO, CRASH, CLEAR = 1.8, 1.0, 0.5 -- seconds
local NEXT_INTRO = 0.5 -- before a later level starts moving: with CLEAR, one second from one level to the next

local DIRS = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }
local OPPOSITE = { up = "down", down = "up", left = "right", right = "left" }
Hack.DIRS = DIRS

-- blocks are { column, row, width, height } in cells. start: the cell the signal appears in and its direction.
-- exit: the row in the middle of the three-row port on the right edge.
Hack.LEVELS = {
	{
		start = { c = 3, r = 30, dir = "up" }, exit = 3,
		blocks = { { 8, 4, 10, 9 }, { 8, 18, 8, 9 }, { 22, 0, 7, 10 }, { 21, 15, 9, 8 }, { 34, 6, 8, 12 },
			{ 34, 23, 10, 8 }, { 47, 8, 6, 10 } },
	},
	{
		start = { c = 3, r = 30, dir = "up" }, exit = 27,
		blocks = { { 0, 8, 14, 3 }, { 6, 15, 3, 11 }, { 14, 18, 12, 4 }, { 18, 0, 4, 14 }, { 27, 7, 11, 4 },
			{ 30, 16, 4, 15 }, { 39, 0, 4, 4 }, { 39, 14, 10, 5 }, { 45, 4, 3, 10 }, { 49, 23, 7, 3 } },
	},
	{
		start = { c = 3, r = 30, dir = "up" }, exit = 15,
		blocks = { { 0, 20, 10, 3 }, { 6, 0, 4, 15 }, { 13, 6, 4, 25 }, { 20, 0, 4, 22 }, { 20, 26, 16, 5 },
			{ 27, 4, 4, 18 }, { 34, 0, 4, 20 }, { 41, 8, 4, 23 }, { 48, 5, 3, 20 } },
	},
	{ -- weave
		start = { c = 3, r = 30, dir = "up" }, exit = 5,
		blocks = { { 8, 10, 4, 21 }, { 18, 0, 4, 22 }, { 28, 9, 4, 22 }, { 38, 0, 4, 22 }, { 47, 10, 4, 21 } },
	},
	{
		start = { c = 3, r = 30, dir = "up" }, exit = 25,
		blocks = { { 0, 20, 8, 3 }, { 12, 5, 3, 26 }, { 19, 0, 3, 12 }, { 19, 16, 16, 3 }, { 26, 4, 14, 3 },
			{ 26, 23, 3, 8 }, { 39, 11, 3, 20 }, { 46, 0, 4, 18 }, { 46, 23, 4, 8 } },
	},
	{ -- shelves
		start = { c = 3, r = 30, dir = "up" }, exit = 8,
		blocks = { { 8, 22, 42, 3 }, { 0, 13, 20, 3 }, { 25, 13, 31, 3 }, { 8, 3, 40, 3 }, { 32, 6, 3, 3 },
			{ 16, 28, 3, 3 }, { 40, 16, 3, 3 } },
	},
	{ -- pillars
		start = { c = 3, r = 30, dir = "up" }, exit = 19,
		blocks = { { 7, 3, 6, 7 }, { 7, 14, 6, 7 }, { 7, 25, 6, 6 }, { 17, 0, 6, 6 }, { 17, 10, 6, 8 },
			{ 17, 22, 6, 6 }, { 27, 4, 6, 8 }, { 27, 16, 6, 8 }, { 37, 0, 6, 9 }, { 37, 13, 6, 7 },
			{ 37, 24, 6, 7 }, { 47, 5, 5, 9 }, { 47, 22, 5, 6 } },
	},
	{ -- stairs
		start = { c = 3, r = 30, dir = "up" }, exit = 12,
		blocks = { { 0, 12, 9, 4 }, { 10, 20, 9, 4 }, { 14, 4, 9, 5 }, { 23, 11, 9, 5 }, { 32, 18, 9, 5 },
			{ 41, 25, 9, 6 }, { 36, 0, 4, 10 }, { 47, 7, 4, 12 } },
	},
	{ -- the long way round
		start = { c = 3, r = 30, dir = "up" }, exit = 22,
		blocks = { { 7, 5, 3, 26 }, { 10, 5, 32, 3 }, { 15, 12, 19, 3 }, { 39, 8, 3, 18 }, { 15, 22, 19, 4 },
			{ 47, 0, 3, 16 }, { 46, 26, 4, 5 } },
	},
	{ -- gates
		start = { c = 3, r = 30, dir = "up" }, exit = 9,
		blocks = { { 9, 0, 3, 4 }, { 9, 10, 3, 21 }, { 20, 0, 3, 20 }, { 20, 26, 3, 5 }, { 31, 0, 3, 6 },
			{ 31, 12, 3, 19 }, { 42, 0, 3, 18 }, { 42, 24, 3, 7 } },
	},
	{ -- comb
		start = { c = 3, r = 30, dir = "up" }, exit = 27,
		blocks = { { 7, 6, 3, 25 }, { 14, 0, 3, 25 }, { 21, 6, 3, 25 }, { 28, 0, 3, 25 }, { 35, 6, 3, 25 },
			{ 42, 0, 3, 25 }, { 49, 6, 3, 25 } },
	},
	{ -- city blocks
		start = { c = 3, r = 30, dir = "up" }, exit = 17,
		blocks = { { 7, 3, 6, 6 }, { 7, 13, 6, 6 }, { 7, 23, 6, 6 }, { 17, 0, 6, 5 }, { 17, 8, 6, 6 },
			{ 17, 18, 6, 6 }, { 17, 27, 6, 4 }, { 27, 3, 6, 6 }, { 27, 13, 6, 6 }, { 27, 23, 6, 6 }, { 37, 0, 6, 5 },
			{ 37, 8, 6, 6 }, { 37, 18, 6, 6 }, { 37, 27, 6, 4 }, { 47, 3, 5, 6 }, { 47, 23, 5, 6 } },
	},
	{ -- chambers
		start = { c = 3, r = 30, dir = "up" }, exit = 4,
		blocks = { { 14, 6, 28, 3 }, { 14, 22, 28, 3 }, { 14, 9, 3, 8 }, { 39, 14, 3, 8 }, { 27, 9, 3, 8 },
			{ 6, 0, 4, 12 }, { 46, 19, 4, 12 } },
	},
	{ -- diagonals
		start = { c = 3, r = 30, dir = "up" }, exit = 28,
		blocks = { { 6, 4, 7, 5 }, { 13, 9, 7, 5 }, { 20, 14, 7, 5 }, { 27, 19, 7, 5 }, { 30, 0, 7, 5 },
			{ 37, 5, 7, 5 }, { 44, 10, 7, 5 }, { 43, 24, 4, 7 } },
	},
	{ -- switchback
		start = { c = 3, r = 30, dir = "up" }, exit = 3,
		blocks = { { 0, 8, 44, 3 }, { 12, 19, 44, 3 }, { 22, 11, 3, 4 }, { 32, 15, 3, 4 }, { 22, 26, 3, 5 },
			{ 34, 0, 3, 4 } },
	},
	{ -- scatter
		start = { c = 3, r = 30, dir = "up" }, exit = 13,
		blocks = { { 6, 8, 4, 4 }, { 8, 21, 4, 4 }, { 14, 2, 4, 4 }, { 15, 14, 4, 4 }, { 18, 25, 4, 4 },
			{ 23, 7, 4, 4 }, { 25, 19, 4, 4 }, { 31, 1, 4, 4 }, { 32, 12, 4, 4 }, { 33, 25, 4, 4 }, { 40, 7, 4, 4 },
			{ 41, 18, 4, 4 }, { 48, 2, 4, 4 }, { 49, 11, 4, 4 }, { 49, 24, 4, 4 } },
	},
	{ -- pinch
		start = { c = 3, r = 30, dir = "up" }, exit = 15,
		blocks = { { 10, 0, 4, 13 }, { 10, 18, 4, 13 }, { 22, 8, 4, 15 }, { 34, 0, 4, 13 }, { 34, 18, 4, 13 },
			{ 46, 8, 4, 15 } },
	},
	{ -- the lock
		start = { c = 3, r = 30, dir = "up" }, exit = 7,
		blocks = { { 6, 0, 3, 24 }, { 15, 7, 3, 24 }, { 18, 7, 17, 3 }, { 24, 16, 20, 3 }, { 44, 4, 3, 22 },
			{ 30, 25, 3, 6 }, { 38, 0, 3, 10 }, { 50, 12, 6, 3 } },
	},
}

function Hack.blocked(level, c: number, r: number): boolean
	if c < 0 or r < 0 or c >= COLS or r >= ROWS then return true end
	for _, b in level.blocks do
		if c >= b[1] and c < b[1] + b[3] and r >= b[2] and r < b[2] + b[4] then return true end
	end
	return false
end

-- Whether stepping into this cell goes through the exit port.
function Hack.is_exit(level, c: number, r: number): boolean
	return c == COLS and math.abs(r - level.exit) <= 1
end

local function reset(s)
	local start = s.level.start
	s.c, s.r, s.dir, s.along = start.c, start.r, start.dir, 0
	s.queue = {}
	s.used = { [start.r * COLS + start.c] = true }
	s.turns = { { start.c, start.r } } -- where the trail began and every turn since
	s.state, s.timer = "intro", INTRO
end

local function load_level(s, n: number)
	s.number, s.level = n, Hack.LEVELS[s.order[n]]
	reset(s)
end

-- Which levels this run plays: that many of them, none twice, in random order. Levels not in the last run
-- (avoid) come first, and the run never opens on the same level as the last one.
local function pick(count: number, avoid: { number }): { number }
	local fresh, used = {}, {}
	for i = 1, #Hack.LEVELS do
		table.insert(if table.find(avoid, i) then used else fresh, i)
	end
	for _, list in { fresh, used } do
		for i = #list, 2, -1 do
			local j = math.random(i)
			list[i], list[j] = list[j], list[i]
		end
	end
	local out = table.move(used, 1, #used, #fresh + 1, fresh)
	out = table.move(out, 1, count, 1, {})
	if count > 1 and out[1] == avoid[1] then out[1], out[2] = out[2], out[1] end
	return out
end

-- opts: levels, lives, speed (cells a second on the first level), avoid (the last run's order),
-- order (the levels to play, for tests)
function Hack.new(opts)
	local s = {
		levels = math.clamp(math.floor(opts.levels), 1, #Hack.LEVELS),
		lives = math.max(1, math.floor(opts.lives)),
		base_speed = opts.speed,
	}
	s.order = opts.order or pick(s.levels, if type(opts.avoid) == "table" then opts.avoid else {})
	load_level(s, 1)
	return s
end

function Hack.speed(s): number
	return s.base_speed * (1 + 0.1 * math.min(s.number - 1, 8)) -- no faster after the ninth
end

-- Queues a turn. Straight reversals and repeats are ignored; two turns can wait at once.
function Hack.steer(s, dir: string)
	if s.state ~= "playing" or not DIRS[dir] then return end
	local last = s.queue[#s.queue] or s.dir
	if dir == last or dir == OPPOSITE[last] or #s.queue >= 2 then return end
	table.insert(s.queue, dir)
end

local function crash(s): string
	s.lives -= 1
	s.state, s.timer = "crash", CRASH
	return "crash"
end

-- Advances by dt seconds. Returns "go", "crash", "retry", "clear", "level", "success" or "failed" when it happens.
function Hack.step(s, dt: number): string?
	dt = math.min(dt, 0.1) -- a hitch must not carry the signal through a wall
	if s.state == "intro" then
		s.timer -= dt
		if s.timer > 0 then return nil end
		s.state = "playing"
		return "go"
	elseif s.state == "crash" then
		s.timer -= dt
		if s.timer > 0 then return nil end
		if s.lives <= 0 then
			s.state = "failed"
			return "failed"
		end
		reset(s)
		return "retry"
	elseif s.state == "clear" then
		s.timer -= dt
		if s.timer > 0 then return nil end
		if s.number >= s.levels then
			s.state = "success"
			return "success"
		end
		load_level(s, s.number + 1)
		s.timer = NEXT_INTRO
		return "level"
	elseif s.state ~= "playing" then
		return nil
	end

	local left = dt * Hack.speed(s) -- cells to travel; along is how far past the centre of (c, r)
	while left > 0 do
		if s.along == 0 and s.queue[1] then
			local dir = table.remove(s.queue, 1)
			table.insert(s.turns, { s.c, s.r })
			s.dir = dir
		end
		local d = DIRS[s.dir]
		local nc, nr = s.c + d[1], s.r + d[2]
		local before = s.along
		local move = math.min(left, 1 - before)
		s.along = before + move
		left -= move
		if before < 0.5 and s.along >= 0.5 then -- the head crosses into the next cell here
			if Hack.is_exit(s.level, nc, nr) then
				s.state, s.timer = "clear", CLEAR
				return "clear"
			end
			if Hack.blocked(s.level, nc, nr) or s.used[nr * COLS + nc] then return crash(s) end
		end
		if s.along >= 1 - 1e-9 then
			s.c, s.r, s.along = nc, nr, 0
			s.used[nr * COLS + nc] = true
		end
	end
	return nil
end

-- The head's position in cells (0.5, 0.5 is the middle of the top left cell).
function Hack.head(s): (number, number)
	local d = DIRS[s.dir]
	return s.c + 0.5 + d[1] * s.along, s.r + 0.5 + d[2] * s.along
end

return Hack
