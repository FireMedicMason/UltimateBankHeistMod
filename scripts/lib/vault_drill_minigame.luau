-- The drill: two gauges, one per control, timed like the game's own. A trigger's gauge follows how far it is
-- squeezed; a key or button raises it while held. The bit only advances while both sit in their levels, and
-- each level stays put for a while before gliding to a new one. Holding past a level builds heat. Full heat
-- starts a warning, and if you have not let off by the end of it the drill overheats. Pins along the way are
-- lifted as the drill passes them: overheating drops progress to the last one, and while either gauge is
-- under its level progress slowly slides back towards it.
local Minigame = {}

local FOLLOW = 5 -- how fast a gauge chases a trigger (full range per second)
local KEY_RATE = 0.5 -- how fast a key or button raises it, and release lowers it
local GLIDE = 0.5 -- how fast a level moves to its new place
local EASE_SECONDS = 1 -- letting off this long during the warning saves the drill
local PIN_SHAKE = 1 -- seconds the gauges shake after a pin
local SLIDE = 0.5 -- how fast progress slides back when eased off, as a share of the drilling speed
Minigame.PINS = { 0.25, 0.5, 0.75 } -- as fractions of the progress bar

local function pick(cfg): number
	return cfg.zone / 2 + math.random() * math.max(0, 1 - cfg.zone)
end

local function new_side(cfg)
	local at = pick(cfg)
	return { pressure = 0, target = at, goal = at, hold = cfg.zone_hold * (0.7 + 0.6 * math.random()), over = false }
end

function Minigame.new(cfg, time_factor: number)
	return { left = new_side(cfg), right = new_side(cfg), heat = 0, warn = nil, progress = 0, pins = 0, shake = 0,
		seconds = math.max(0.1, cfg.drill_seconds * time_factor) }
end

-- Progress at the last pin lifted.
local function saved(g): number
	return Minigame.PINS[g.pins] or 0
end

local function approach(from: number, to: number, by: number): number
	return from + math.clamp(to - from, -by, by)
end

-- Moves one gauge. Returns whether it is in its level, and whether it is over it.
local function push(side, dt: number, input: number, analog: boolean?, cfg): (boolean, boolean)
	if analog then
		side.pressure = approach(side.pressure, input, FOLLOW * dt)
	else
		side.pressure = math.clamp(side.pressure + (if input > 0 then KEY_RATE else -KEY_RATE) * dt, 0, 1)
	end
	side.hold -= dt
	if side.hold <= 0 then
		side.goal, side.hold = pick(cfg), cfg.zone_hold * (0.7 + 0.6 * math.random())
	end
	side.target = approach(side.target, side.goal, GLIDE * dt)
	local half = cfg.zone / 2
	side.over = side.pressure > side.target + half
	return math.abs(side.pressure - side.target) <= half, side.over
end

-- left and right are 0..1, analog marks a trigger. Returns "done", "warn" (on the tick the warning starts),
-- "overheat" or "run".
function Minigame.step(g, dt: number, left: number, right: number, cfg, left_analog: boolean?, right_analog: boolean?): string
	g.shake = math.max(0, g.shake - dt)
	local left_in, left_over = push(g.left, dt, left, left_analog, cfg)
	local right_in, right_over = push(g.right, dt, right, right_analog, cfg)
	-- only holding past a level heats: a gauge still falling after release does not
	local pushing = (left_over and left > 0) or (right_over and right > 0)
	if pushing then
		g.heat = math.min(1, g.heat + cfg.heat_up * dt)
	else
		g.heat = math.max(0, g.heat - cfg.cool * dt)
	end
	if g.warn then
		g.warn -= dt
		g.ease = if pushing then 0 else g.ease + dt
		if g.ease >= EASE_SECONDS then
			g.warn, g.heat = nil, 0.7
		elseif g.warn <= 0 then
			g.warn, g.heat, g.progress = nil, 0, saved(g)
			g.left.pressure, g.right.pressure = 0, 0
			g.low, g.weak = 0, false
			return "overheat"
		end
	elseif g.heat >= 1 then
		g.warn, g.ease = cfg.jam_seconds, 0
		return "warn"
	end
	-- either gauge left under its level for long enough asks for more pressure (never during the overheat warning)
	local half = cfg.zone / 2
	local under = g.left.pressure < g.left.target - half or g.right.pressure < g.right.target - half
	g.low = if under and not g.warn then (g.low or 0) + dt else 0
	g.weak = g.low >= (cfg.low_seconds or 3)
	if under then g.progress = math.max(saved(g), g.progress - SLIDE * dt / g.seconds) end
	if left_in and right_in then
		g.progress = math.min(1, g.progress + dt / g.seconds)
		if g.progress >= 1 then return "done" end
		local pin = Minigame.PINS[g.pins + 1]
		if pin and g.progress >= pin then
			g.pins, g.shake = g.pins + 1, PIN_SHAKE
		end
	end
	return "run"
end

return Minigame
