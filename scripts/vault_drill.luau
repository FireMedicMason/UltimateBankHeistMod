-- The Ultimate Bank Heist Mod: drill open bank vault doors (single player). Door-system and animation native
-- hashes and signatures were learned from the MIT-licensed Bank Heist Mod 1.0.4; the code is new.
local Config = require("vault_drill_config")
local Minigame = require("vault_drill_minigame")
local MenuBridge = require("menu_bridge")
local Loot = require("vault_drill_loot")
local Draw = require("ui_kit_draw") -- text in the game's own font
local Hack = require("vault_drill_hack")
local HackView = require("vault_drill_hack_view")
local Bypass = require("vault_drill_bypass")
local Text = require("vault_drill_text")

local NULL = "0x0000000000000000"
local DRILL_DICT = vise.joaat("scripted@contact_interaction@ci_up_hcrbpr@ig1_safe_cracking")
local DRILL_CLIP = vise.joaat("drill_loop_lucia")

-- The language the installer was in (it writes this file), or English.
local has_choice, installed = pcall(require, "vault_drill_install")
if not has_choice or not table.find(Text.CODES, installed) then installed = "en" end

local settings = {}
local function defaults()
	for _, s in Config.SETTINGS do settings[s[1]] = s[2] end
	for _, o in Config.TOGGLES do settings[o[1]] = o[2] end
	settings.language = installed
end
defaults()
local saved = vise.storage.get("settings")
-- A new choice in the installer replaces the menu's; otherwise the menu's stays.
if vise.storage.get("installed_language") ~= installed then
	vise.storage.set("installed_language", installed)
	if type(saved) == "table" then
		saved.language = nil
		vise.storage.set("settings", saved)
	end
end
if type(saved) == "table" then
	for k, v in saved do
		if type(v) == type(settings[k]) then settings[k] = v end
	end
end
Text.load(settings.language)
local charges = vise.storage.get("charges") or 0
local use_charges = vise.storage.get("use_charges") ~= false
local has_drill = vise.storage.get("has_drill") == true
local off_models = vise.storage.get("off_models") or {} -- model key -> true when switched off
local store = Config.STORE -- or the pawn shop, with "Drill vaults before Chapter 3" on
local prop = {} -- the drill object lying at the shop until you collect it: { ent?, at?, sent? }
local binds = {}
local saved_binds = vise.storage.get("binds") or {}
for name, c in Config.CONTROLS do
	local b = saved_binds[name] or c
	binds[name] = { key = b.key, pad = if Config.PADS[b.pad] then b.pad else c.pad }
end
local menu_stale = false -- menu labels need rewriting
local bridge = MenuBridge.new()
local update_menu: () -> () -- defined with the menu pages below

local clock, scan_t = 0, 0
local target = nil -- what is in reach: { kind, x, y, z, key, ent? }
local drill = nil -- { t = target, g = minigame state }
local at_store = false
local pending = nil -- a drilled vault door, waiting for you to step back: { ent, t, clear }
local opened = {} -- doors we opened, to close later and on unload
local message, message_until = nil, 0 -- { key, vars }: a line from the language file
local bypassed_until = 0 -- the bypass success line
local witness_until = 0 -- a witness reported the robbery
local request = {} -- set by the menu (render thread), handled on the tick
local held, pressed = {}, {} -- controls, read once per tick
local use_pad = vise.input.pad_connected() -- which names to show for the controls
local shown_device = nil -- the last one written to vise.log
local greeted = false
local notice_until = 0 -- the no-drill message, bottom centre

local function say(key: string, vars: { [string]: any }?)
	message, message_until = { key = key, vars = vars }, clock + 4
	vise.log("[vault_drill] " .. Text.plain(key, vars))
end

local function native(name: string, sig: string, ...)
	local ok, a, b, c = pcall(vise.native.call, name, sig, ...)
	if not ok then
		vise.log("[vault_drill] " .. name .. ": " .. tostring(a))
		return nil
	end
	return a, b, c
end

local loot = Loot.new(native)
local bypass = Bypass.new(native)
vise.on_unload(function() bypass:remove_circle() end) -- or a reload would leave it on the map
bypass.marker_text = function() return Text.plain("search_marker") end
bypass.return_stars = function() return settings.return_stars end
local offer = nil -- footage destroyed: { x, y, z, left, practice? }
local hack = nil -- the bypass being played: { s = Hack state, offer, health }
local rooms = vise.storage.get("rooms") or {} -- security rooms marked by hand: { x, y, z }
bypass.search = vise.storage.get("police_set")
-- VISE cannot write game memory: vault_drill_heat.asi watches this count in the saved data and ends the police heat
bypass.end_heat = function()
	vise.storage.set("heat_clear", (vise.storage.get("heat_clear") or 0) + 1)
end

local function ped()
	local h = native("PLAYER::PLAYER_PED_ID", "->h")
	return if h and vise.native.handle_valid(h) then h else nil
end

local function coords(ent)
	return native("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ent, true)
end

local function key_of(kind: string, x: number, y: number, z: number): string
	return `{kind}:{math.floor(x + 0.5)}:{math.floor(y + 0.5)}:{math.floor(z + 0.5)}`
end

-- What to call an action's control on whatever the player last used. Pad buttons without a name in the language
-- file are drawn as icons, marked "pad:".
local function name_of(action: string): string
	local b = binds[action]
	if use_pad then return Text.buttons[b.pad] or "pad:" .. b.pad end
	return Text.buttons[b.key] or b.key
end
Text.set_buttons(name_of)

-- The game's own "using keyboard and mouse" answer stayed false in play, so the device is told from the input.
local KBM_INPUT = { 1, 2, 4, "W", "A", "S", "D", "CTRL", "TAB", table.unpack(Config.KEYS) } -- 1, 2, 4: mouse buttons
local PAD_INPUT = { "A", "B", "X", "Y", "LB", "RB", "LT", "RT", "LS", "RS", "START", "BACK",
	"DPAD_UP", "DPAD_DOWN", "DPAD_LEFT", "DPAD_RIGHT" }
local key_held = false -- a key or mouse button is down this tick
local pad_was = {} -- controller inputs already down last tick

-- Only a new press or push counts: a trigger or stick that reports input while left alone must not.
local function pad_input(): string?
	local fresh = nil
	local function see(name: string, down: boolean)
		if down and not pad_was[name] then fresh = name end
		pad_was[name] = down
	end
	for _, button in PAD_INPUT do see(button, vise.input.pad_is_down(button)) end
	for _, stick in { "LX", "LY", "RX", "RY" } do see(stick, math.abs(vise.input.pad_axis(stick) or 0) > 0.5) end
	return fresh
end

local function read_device()
	key_held = false
	for _, key in KBM_INPUT do
		if vise.input.is_down(key) then
			key_held = true
			break
		end
	end
	local from = pad_input()
	if key_held then
		use_pad = false
	elseif from then
		use_pad = true
	end
	if use_pad ~= shown_device then
		shown_device = use_pad
		vise.log(`[vault_drill] input: {if use_pad then `controller ({from or "at load"})` else "keyboard and mouse"}`)
	end
end

-- Whether a control is down, and whether only the game's actions say so.
local function control(c): (boolean, boolean)
	if vise.input.is_down(c.key) then return true, false end
	if vise.input.pad_is_down(c.pad) then return true, false end
	-- The game's actions catch controllers VISE cannot read, but keys and the mouse drive them too (aim is L2,
	-- attack is R2): skip them while one is down, or while playing on keyboard with a pad VISE can see.
	if not key_held and (use_pad or not vise.input.pad_connected()) then
		for _, hash in Config.PADS[c.pad] do
			if native("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, hash) == true then return true, true end
		end
	end
	return false, false
end

local function read_controls()
	read_device()
	for name, c in binds do
		local down, by_action = control(c)
		pressed[name] = down and not held[name]
		held[name] = down
		if by_action and pressed[name] then use_pad = true end
	end
end

-- How far a drill control is in, 0..1, and whether it is an analog trigger.
local function level(action: string): (number, boolean)
	local pad = binds[action].pad
	if use_pad and (pad == "LT" or pad == "RT") then
		local value = vise.input.pad_axis(pad) or 0
		for _, hash in Config.PADS[pad] do
			value = math.max(value, native("PAD::GET_CONTROL_NORMAL", "i32,u32->f32", 0, hash) or 0)
		end
		if value > 0.02 then return math.min(value, 1), true end
		-- held with no depth reported: treat it as a button
		return if held[action] then 1 else 0, not held[action]
	end
	return if held[action] then 1 else 0, false
end

-- Blocking an action also stops it being read, so leave the drilling and stop buttons alone.
local function block_controls()
	for _, hash in Config.BLOCK do
		local bound = false
		for _, action in { "left", "right", "stop" } do
			if table.find(Config.PADS[binds[action].pad], hash) then bound = true end
		end
		if not bound then native("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, hash, false) end
	end
end

local function closest(model, x, y, z, radius)
	local ent = native("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h", x, y, z, radius, model, NULL, false)
	return if ent and vise.native.handle_valid(ent) then ent else nil
end

-- What a ray from a point hits: the entity and where.
local function ray(p, x: number, y: number, z: number, dx: number, dy: number, length: number)
	local probe = native("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32",
		x, y, z, x + dx * length, y + dy * length, z, -1, p, 4)
	if not probe or probe == 0 then return nil end
	local hit, pos, normal, ent = buffer.create(64), buffer.create(64), buffer.create(64), buffer.create(16)
	native("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->i32", probe, hit, pos, normal, ent, false)
	local handle = buffer.tostring(ent)
	if buffer.readi32(hit, 0) == 0 or not vise.native.handle_valid(handle) then return nil end
	return handle, buffer.readf32(pos, 0), buffer.readf32(pos, 4)
end

-- The vault door straight ahead. It is measuredo the spot you are looking at, so doors whose origin
-- (the hinge) is out of reach, or that the model search misses, still work. Also returns the model seen.
local function door_ahead(p, x: number, y: number, z: number)
	local fx, fy = native("ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", p)
	if not fx then return nil end
	local ent, hx, hy = ray(p, x, y, z, fx, fy, settings.reach)
	if not ent then return nil end
	local model = native("ENTITY::GET_ENTITY_MODEL", "h->u64", ent)
	if type(model) ~= "string" then return nil end
	for _, door in Config.DOORS do
		-- the last 8 digits are the short hash that other tools show
		if not off_models[door[1]] and model:sub(-8):lower() == door[1]:sub(-8):lower() then
			return { ent = ent, x = hx, y = hy }, model
		end
	end
	return nil, model
end

local function find_target(p, x: number, y: number, z: number)
	local best, best_d = nil, settings.reach
	local function consider(kind, ex, ey, ez, ent, bank)
		local d = math.sqrt((x - ex) ^ 2 + (y - ey) ^ 2)
		if d < best_d and math.abs(z - ez) <= settings.height then
			best, best_d = { kind = kind, x = ex, y = ey, z = ez, ent = ent, bank = bank,
				key = key_of(kind, ex, ey, ez) }, d
		end
	end
	if settings.include_banks then
		for _, b in Config.BANKS do consider("vault", b.x, b.y, b.z, nil, b) end
	end
	if best then return best end -- a mapped bank wins over whatever model is nearby
	if settings.include_vaults then
		for _, model in Config.DOORS do
			local ent = if off_models[model[1]] then nil else closest(model[1], x, y, z, settings.reach + 1)
			if ent then
				local ex, ey, ez = coords(ent)
				if ex then consider("vault", ex, ey, ez, ent) end
			end
		end
	end
	if settings.include_vaults and not (best and best.kind == "vault") then
		local door = door_ahead(p, x, y, z)
		if door then
			local ex, ey, ez = coords(door.ent)
			if ex then
				best = { kind = "vault", x = door.x, y = door.y, z = z, ent = door.ent, key = key_of("vault", ex, ey, ez) }
				best_d = math.sqrt((x - door.x) ^ 2 + (y - door.y) ^ 2)
			end
		end
	end
	return best
end

---- The alarm bypass minigame.
local function sound(name: string)
	vise.audio.play(`lib/vault_drill_hack_{name}.wav`)
end

local function freeze(p, on: boolean)
	native("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", p, on)
end

local function end_hack(p, key: string, vars: { [string]: any }?)
	hack = nil
	if p then freeze(p, false) end
	say(key, vars)
end

local function start_hack(p)
	local unarmed = native("WEAPON::_GET_DEFAULT_UNARMED_WEAPON_HASH", "h->u32", p)
	if unarmed and unarmed ~= 0 then
		native("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b,i32->", p, unarmed, true, 0, false, false, 0)
	end
	freeze(p, true)
	-- every try plays other levels than the one before, even after a reload
	local s = Hack.new({ levels = settings.hack_levels, lives = settings.hack_lives, speed = settings.hack_speed,
		avoid = vise.storage.get("hack_last") })
	vise.storage.set("hack_last", s.order)
	hack = { s = s, offer = offer, health = native("ENTITY::GET_ENTITY_HEALTH", "h->i32", p) or 0, was = {} }
	vise.log("[vault_drill] alarm bypass started")
end

local STEER = {
	up = { keys = { "W", "UP" }, pad = "DPAD_UP", axis = "LY", sign = 1 },
	down = { keys = { "S", "DOWN" }, pad = "DPAD_DOWN", axis = "LY", sign = -1 },
	left = { keys = { "A", "LEFT" }, pad = "DPAD_LEFT", axis = "LX", sign = -1 },
	right = { keys = { "D", "RIGHT" }, pad = "DPAD_RIGHT", axis = "LX", sign = 1 },
}

local function steering(dir): boolean
	for _, key in dir.keys do
		if vise.input.is_down(key) then return true end
	end
	if (vise.input.pad_axis(dir.axis) or 0) * dir.sign > 0.6 then return true end
	return (control({ key = dir.keys[1], pad = dir.pad }))
end

local function tend_hack(p, dt: number)
	block_controls()
	local health = native("ENTITY::GET_ENTITY_HEALTH", "h->i32", p) or 0
	if health < hack.health then
		end_hack(p, "bypass_hit")
		return
	end
	if vise.input.is_down("ESCAPE") or vise.input.is_down("BACKSPACE") or vise.input.pad_is_down("B") then
		end_hack(p, "bypass_aborted")
		return
	end
	for name, dir in STEER do
		local down = steering(dir)
		if down and not hack.was[name] then Hack.steer(hack.s, name) end
		hack.was[name] = down
	end
	local event = Hack.step(hack.s, dt)
	if event == "go" then
		sound("go")
	elseif event == "crash" then
		sound("crash")
	elseif event == "clear" then
		sound("clear")
	elseif event == "success" then
		local o = hack.offer
		offer = nil
		bypass:done(o.x, o.y)
		if o.practice then
			end_hack(p, "bypass_practice_done")
		else
			bypass:success(p, o.x, o.y, o.z, settings.hack_reset)
			end_hack(p, "bypass_success", { seconds = Bypass.GRACE })
			message_until, bypassed_until = 0, clock + 6 -- shown bottom centre, not in the top left box
		end
	elseif event == "failed" then
		offer = nil
		bypass:done(hack.offer.x, hack.offer.y)
		end_hack(p, "bypass_failed")
	end
end

-- The door at a mapped bank: by modelelse whatever a ray from the drill spot hits.
local function bank_door(p, b)
	for _, model in Config.DOORS do
		local ent = closest(model[1], b.x, b.y, b.z, 5)
		if ent then return ent end
	end
	return (ray(p, b.x, b.y, b.z + 0.5, -math.sin(b.h), math.cos(b.h), 4))
end

local function play_anim(p)
	native("STREAMING::REQUEST_ANIM_DICT", "u32->", DRILL_DICT)
	for _ = 1, 60 do
		if native("STREAMING::HAS_ANIM_DICT_LOADED", "u32->b", DRILL_DICT) then break end
		vise.wait(0)
	end
	local b = buffer.create(0x200)
	buffer.writeu32(b, 0x08, DRILL_DICT)
	buffer.writeu32(b, 0x0C, DRILL_CLIP)
	buffer.writef32(b, 0x14, 1)
	buffer.writef32(b, 0x18, 1)
	buffer.writef32(b, 0x20, 0.25)
	buffer.writef32(b, 0x24, 0.25)
	buffer.writei32(b, 0x28, -1)
	buffer.writeu32(b, 0x38, 1) -- loop
	buffer.writef32(b, 0x50, 0.25)
	native("TASK::PLAY_ENTITY_SCRIPTED_ANIM", "h,buf->", p, b)
end

local function clear_tasks(p)
	native("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", p, false, false)
end

local function stop(reason: string)
	local p = ped()
	if p then clear_tasks(p) end
	drill = nil
	say(reason)
end

local function shop_name(): string
	return Text.plain(store.name)
end

local function start(p, t)
	-- the model tells Jason from Lucia in a bug report
	local model = native("ENTITY::GET_ENTITY_MODEL", "h->u64", p)
	vise.log(`[vault_drill] drill start at {t.key}: model {model or "?"} drill={has_drill} charges={charges}`)
	if not has_drill then
		say("need_drill", { store = shop_name() })
		return
	end
	if use_charges and charges < 1 then
		say("need_charges", { store = shop_name() })
		return
	end
	local x, y = coords(p)
	if t.bank then
		native("ENTITY::SET_ENTITY_HEADING", "h,f32->", p, t.bank.h)
	elseif x and t.ent then
		native("ENTITY::SET_ENTITY_HEADING", "h,f32->", p, math.atan2(-(t.x - x), t.y - y)) -- face it
	end
	local unarmed = native("WEAPON::_GET_DEFAULT_UNARMED_WEAPON_HASH", "h->u32", p)
	if unarmed and unarmed ~= 0 then
		native("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b,i32->", p, unarmed, true, 0, false, false, 0)
	end
	drill = { t = t, g = Minigame.new(settings, 1) }
	play_anim(p)
	drill.check_anim = clock + 0.5
end

-- Inside (or right by) a vault that is already open there is nothing more to drill.
local function in_open_vault(x: number, y: number, z: number): boolean
	for _, d in opened do
		if d.x and math.sqrt((x - d.x) ^ 2 + (y - d.y) ^ 2) < 10 and math.abs(z - d.z) <= 3 then return true end
	end
	return false
end

local function remember(ent, id, key)
	local x, y, z = coords(ent)
	table.insert(opened, { ent = ent, id = id, key = key, x = x, y = y, z = z, hold = true, seen = false, empty_for = 0 })
end

local function open_door(ent, key)
	for _, d in opened do
		if d.ent == ent then return end -- already open
	end
	local id = native("OBJECT::_GET_DOOR_FROM_ENTITY", "h->u64", ent)
	if id and id ~= NULL then
		native("OBJECT::_REQUEST_SET_DOOR_FLAGS", "u64,b,i32,i32,i32->", id, true, 1, 0, 0)
		vise.wait(0)
		local before = native("OBJECT::_GET_DOOR_OPEN_RATIO", "u64->f32", id) or 0
		native("OBJECT::_SET_DOOR_OPEN_RATIO", "u64,f32,b,i32->", id, -1, false, 2)
		for _ = 1, 90 do
			vise.wait(0)
			local now = native("OBJECT::_GET_DOOR_OPEN_RATIO", "u64->f32", id)
			if now and math.abs(now - before) > 0.02 then
				remember(ent, id, key)
				return
			end
		end
	end
	-- The door system did not move it: take the door out of the way instead.
	native("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", ent, false, false, false)
	native("ENTITY::SET_ENTITY_VISIBLE", "h,b->", ent, false)
	remember(ent, nil, key)
end

local function close_door(d)
	if d.id then
		native("OBJECT::_SET_DOOR_OPEN_RATIO", "u64,f32,b,i32->", d.id, 0, false, 2)
	else
		native("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", d.ent, true, true, true)
		native("ENTITY::SET_ENTITY_VISIBLE", "h,b->", d.ent, true)
	end
end

local function cash_left(d): boolean
	for _, model in Config.CASH do
		local ent = closest(model, d.x, d.y, d.z, settings.cash_radius)
		if ent and native("ENTITY::IS_ENTITY_VISIBLE", "h->b", ent) ~= false then return true end
	end
	return false
end

local function is_open(key): boolean
	if pending and pending.t.key == key then return true end
	for _, d in opened do
		if d.key == key then return true end
	end
	return false
end

-- Holds opened doors while their cash remains (if that option is on), and closes the rest once the
-- ones once you are far away.
local function tend_doors(x: number, y: number, z: number, elapsed: number)
	for i = #opened, 1, -1 do
		local d = opened[i]
		if not d.x then continue end
		local away = math.sqrt((x - d.x) ^ 2 + (y - d.y) ^ 2 + (z - d.z) ^ 2)
		if settings.keep_open and d.hold then
			if d.id then native("OBJECT::_SET_DOOR_OPEN_RATIO", "u64,f32,b,i32->", d.id, -1, false, 2) end
			if away > 20 then continue end -- too far off for the cash to be loaded
			if cash_left(d) then
				d.seen, d.empty_for = true, 0
			else
				d.empty_for += elapsed
				-- Cash seen and now gone: emptied. None ever seen: nothing to wait for.
				if d.empty_for >= (if d.seen then 2 else 10) then
					d.hold = false
					if d.seen then say("emptied") else vise.log("[vault_drill] no cash found here, not holding the door") end
				end
			end
		elseif away > 60 then
			loot:clear(d.key)
			close_door(d)
			table.remove(opened, i)
		end
	end
end

-- Charges are paid from BuckMe through the game's own bank transaction: all of the price or nothing. Writing the
-- balance directly (VISE::_ADD_CASH) would make the game refuse later BuckMe transactions.
local function pay(price: number): (boolean, string?)
	if price <= 0 then return true end
	local taken = native("VISE::_BANK_DEBIT", "i64->i64", price)
	if not taken or taken < 0 then return false, "buckme_unreachable" end
	if taken < price then return false, "buckme_poor" end
	return true
end

local function finish(p)
	local t = drill.t
	drill = nil
	clear_tasks(p)
	if use_charges then
		charges -= 1
		menu_stale = true
		vise.storage.set("charges", charges)
	end
	-- The money is whatever the game put in there; the mod only opens the way.
	say("cracked")
	local x, y = coords(p)
	if x then bypass:drilled(p, x, y, math.floor(settings.wanted)) end
	if t.kind == "vault" then
		local ent = t.ent or (t.bank and bank_door(p, t.bank))
		if ent then
			local x, y = coords(p)
			local from = if x then math.sqrt((x - t.x) ^ 2 + (y - t.y) ^ 2) else 0
			pending = { ent = ent, t = t, clear = from + settings.step_back }
			vise.log("[vault_drill] step back before the door opens")
		else
			vise.log("[vault_drill] no door object found at " .. t.key)
		end
	end
end

-- Puts loot in an opened vault, once you are close enough for it to be loaded. The mapped big banks have the
-- game's own money. Any cash seen nearby says nothing: small banks have it at the counters.
local function stock_vaults(p, x: number, y: number, z: number)
	for _, d in opened do
		if d.stocked or not d.x or math.sqrt((x - d.x) ^ 2 + (y - d.y) ^ 2) > 8 or (d.again or 0) > clock then continue end
		for _, b in Config.BANKS do
			if math.sqrt((d.x - b.x) ^ 2 + (d.y - b.y) ^ 2) < 8 then
				d.big = true
			end
		end
		d.tries = (d.tries or 0) + 1
		if d.big then
			-- the game fills these itself: only note what with
			loot:survey(p, x, y, z)
			d.stocked, d.again = d.tries >= 10, clock + 3
			return
		end
		loot.box_chance = settings.box_loot / 100
		loot.cart_stacks = settings.cart_stacks
		local count = loot:stock(d.key, p, x, y, z)
		-- keep looking after the cart is found too: more boxes come into view as you walk in
		d.stocked, d.again = d.tries >= (if loot.carts[d.key] then 10 else 20), clock + 2
		vise.log(`[vault_drill] put {count} loot items in {d.key} (search {d.tries})`)
		return
	end
end

local function remove_prop()
	if prop.ent and vise.native.handle_valid(prop.ent) then
		native("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(prop.ent))
	end
	table.clear(prop)
end

-- Lays the drill out at the shop while you are near, or the shaped charges once you have the drill. The object
-- appears a little after it is asked for, so this runs on every scan.
local function tend_prop(x: number, y: number)
	local at = store.drill
	if math.sqrt((x - at.x) ^ 2 + (y - at.y) ^ 2) > 40 then
		remove_prop()
		return
	end
	local model = if has_drill then Config.CHARGE_PROP else Config.DRILL_PROP
	if prop.at ~= at or prop.model ~= model then
		remove_prop()
		prop.at, prop.model = at, model
	end
	if prop.ent then return end
	if not prop.sent then
		native("0x9DB903CF05D701C5", "u64,b->", model, false) -- request the model
		prop.sent = (native("VISE::_CREATE_OBJECT", "u64,v3,b->i32", model, at.x, at.y, at.z, false) or 0) ~= 0
		return
	end
	local ent = closest(model, at.x, at.y, at.z, 1.5)
	if not ent then return end
	prop.ent = ent
	native("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", ent, false, false, false)
	native("0x294E68AB82610485", "h,b->", ent, true) -- freeze
	local lift = if has_drill then Config.CHARGE_LIFT else store.drill_lift or 0
	local shift = if not has_drill and store.drill_shift then store.drill_shift else { x = 0, y = 0 }
	native("0x53E25C7ADC65CCAE", "h,v3,b,b,b,f32->", ent, at.x + shift.x, at.y + shift.y, at.z + lift, false, false, false, 0.0)
	native("0x0121BBE16337CEB2", "h,v3,i32,b->", ent, math.rad(if has_drill then Config.CHARGE_PITCH else -270), 0, at.yaw, 2, false) -- drill flat, charges upright
end

local function store_use(p)
	if not has_drill then
		has_drill, charges = true, math.max(charges, math.floor(settings.free_charges))
		menu_stale = true
		vise.storage.set("has_drill", true)
		vise.storage.set("charges", charges)
		remove_prop()
		say(if charges == 1 then "collected_one" else "collected_many", { charges = charges })
	else
		request.buy = true
	end
end

local function give_drill()
	has_drill = true
	charges += math.max(1, math.floor(settings.free_charges))
	menu_stale = true
	vise.storage.set("has_drill", true)
	vise.storage.set("charges", charges)
	say(if charges == 1 then "given_one" else "given_many", { charges = charges })
end

local function handle_menu()
	if request.save then
		vise.storage.set("settings", settings)
		vise.storage.set("use_charges", use_charges)
		vise.storage.set("off_models", off_models)
		vise.storage.set("binds", binds)
	end
	if request.close_doors then
		for _, d in opened do close_door(d) end
		table.clear(opened)
		loot:clear()
		pending = nil
		say("vaults_closed")
	end
	if request.give then give_drill() end
	if request.practice then
		local p = ped()
		if p then
			local x, y, z = coords(p)
			if x then offer = { x = x, y = y, z = z, practice = true } end
		end
	end
	if request.search then
		local p = ped()
		if p then
			local x, y, z = coords(p)
			if x then
				if bypass:dispatch(p, x, y, z) then
					vise.storage.set("police_set", bypass.search)
					say("search_accepted")
				else
					say("search_refused")
				end
			end
		end
	end
	if request.mark then
		local p = ped()
		if p then
			local x, y, z = coords(p)
			if x then
				local removed = false
				for i = #rooms, 1, -1 do
					if math.sqrt((x - rooms[i].x) ^ 2 + (y - rooms[i].y) ^ 2) < 3 then
						table.remove(rooms, i)
						removed = true
					end
				end
				if not removed then table.insert(rooms, { x = x, y = y, z = z }) end
				bypass.finished = nil
				vise.storage.set("rooms", rooms)
				say(if removed then "room_removed" else "room_saved",
					{ x = string.format("%.2f", x), y = string.format("%.2f", y), z = string.format("%.2f", z) })
			end
		end
	end
	if request.buy then
		local paid, why = pay(math.floor(settings.charge_price))
		if paid then
			charges += 1
			vise.storage.set("charges", charges)
			say("bought", { charges = charges })
			menu_stale = true
		else
			say(why)
		end
	end
	table.clear(request)
end

-- Lets another script (or a test) change settings: vise.events.emit("vault_drill:set", { zone = 0.3 })
vise.events.on("vault_drill:set", function(data)
	if type(data) ~= "table" then return end
	for k, v in data do
		if type(v) == type(settings[k]) then settings[k] = v end
	end
	if type(data.use_charges) == "boolean" then use_charges = data.use_charges end
	if type(data.charges) == "number" then charges = data.charges end
	if type(data.has_drill) == "boolean" then has_drill = data.has_drill end
	Text.load(settings.language)
	menu_stale = true
end)

vise.on_tick(function(dt: number)
	clock += dt
	update_menu()
	handle_menu()
	store = if settings.before_ch3 then Config.PAWN else Config.STORE
	local p = ped()
	if not p then return end
	local x, y, z = coords(p)
	if not x then return end
	read_controls() -- every tick, drilling or not, so each new press is seen
	if native("DLC::GET_IS_LOADING_SCREEN_ACTIVE", "->b") then
		bypass:reset()
		offer = nil
		if hack then end_hack(p, "bypass_aborted") end
	end
	local protection = bypass:tend(p, x, y, z, dt)
	if protection then
		say(protection)
		if protection == "witness" then message_until, witness_until = 0, clock + 6 end -- bottom centre instead
	end
	if hack then
		tend_hack(p, dt)
		return
	end
	if pending and math.sqrt((x - pending.t.x) ^ 2 + (y - pending.t.y) ^ 2) >= pending.clear then
		local ent, key = pending.ent, pending.t.key
		pending = nil
		say("opening")
		open_door(ent, key)
	end
	-- once after each loading screen, so the message is not lost behind it
	if native("DLC::GET_IS_LOADING_SCREEN_ACTIVE", "->b") then
		greeted = false
	elseif not greeted then
		greeted = true
		if not has_drill then
			notice_until = clock + 10
			vise.log("[vault_drill] " .. Text.plain("no_drill_notice", { store = shop_name() }))
		end
		vise.log(`[vault_drill] v{Config.VERSION} drill={has_drill} charges={charges} at {math.floor(x)},{math.floor(y)},{math.floor(z)} pad={vise.input.pad_connected()}`)
	end

	if drill then
		local t = drill.t
		if drill.check_anim and clock >= drill.check_anim then
			drill.check_anim = nil
			local playing = native("ENTITY::IS_ENTITY_PLAYING_ANIM", "h,u32,u32,i32->b", p, DRILL_DICT, DRILL_CLIP, 3)
			vise.log(`[vault_drill] drill animation playing={playing}`)
		end
		if math.sqrt((x - t.x) ^ 2 + (y - t.y) ^ 2) > settings.reach + 0.8 then
			stop("drill_moved")
		elseif pressed.stop then
			stop("drill_stopped")
		else
			block_controls()
			local left, left_analog = level("left")
			local right, right_analog = level("right")
			local result = Minigame.step(drill.g, dt, left, right, settings, left_analog, right_analog)
			if result == "overheat" then
				if math.random() < settings.alarm_chance and settings.wanted > 0 and not bypass:alarm_off(x, y) then
					native("PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", p, math.floor(settings.wanted))
					say("alarm_tripped")
				else
					say("overheated")
				end
			elseif result == "done" then
				finish(p)
			end
		end
		return
	end

	scan_t -= dt
	if scan_t <= 0 then
		scan_t = 0.3
		local found = find_target(p, x, y, z)
		if found and found.kind == "vault" and in_open_vault(x, y, z) then found = nil end
		if found and (not target or target.key ~= found.key) then
			vise.log(`[vault_drill] in reach: {found.key}{if found.bank then " (bank)" else ""}`)
		end
		target = found
		local spot = if store.radius then store.drill else store
		local shift = if not has_drill and store.drill_shift then store.drill_shift else { x = 0, y = 0 }
		local away = math.sqrt((x - spot.x - shift.x) ^ 2 + (y - spot.y - shift.y) ^ 2)
		at_store = away <= (store.radius or settings.store_radius) and math.abs(z - store.z) <= 3
		tend_prop(x, y)
		tend_doors(x, y, z, 0.3)
		stock_vaults(p, x, y, z)
		local destroyed = bypass:watch(p, function()
			local fx, fy = native("ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", p)
			return if fx then (ray(p, x, y, z, fx, fy, 3)) else nil
		end)
		if destroyed and settings.hack_alarm and not bypass:active() and bypass:in_bank(p, x, y, z, Config.BANKS) then
			offer = { x = x, y = y, z = z }
		elseif settings.hack_alarm and settings.hack_room and not offer and not bypass:active()
			and bypass:security_room(p, x, y, z, rooms, Config.BANKS) then
			offer = { x = x, y = y, z = z, room = true }
			vise.log(string.format("[vault_drill] security room at %.2f,%.2f,%.2f", x, y, z))
		end
	end
	loot:spawn(dt)
	if offer then
		-- stays until you say no, win or lose; "no" is a hold, so a button mashed in a fight does not throw it away
		-- a vault door in reach comes first, so the start button still drills it
		offer.near = math.sqrt((x - offer.x) ^ 2 + (y - offer.y) ^ 2) <= (if offer.room then 3 else 8)
			and (offer.practice == true or (not (target and not is_open(target.key))
				and (native("INTERIOR::GET_INTERIOR_FROM_ENTITY", "h->i32", p) or 0) ~= 0))
		if not offer.near or not held.stop then
			offer.no = nil
		elseif pressed.stop then
			offer.no = 0
		end
		if offer.room and not offer.near then
			offer = nil -- offered again when you step back in
		elseif offer.near and pressed.start then
			start_hack(p)
			return
		elseif offer.no then
			offer.no += dt
			if offer.no >= 1 then
				bypass:done(offer.x, offer.y)
				offer = nil
				say("alarm_left")
			end
		end
	end
	if pressed.start and not (offer and offer.near) then
		if at_store then
			store_use(p)
		elseif not target then
			local _, model = door_ahead(p, x, y, z)
			local heading = native("ENTITY::GET_ENTITY_HEADING", "h->f32", p) or 0
			vise.log(string.format("[vault_drill] pressed with nothing in reach at %.2f,%.2f,%.2f heading %.2f, facing model %s",
				x, y, z, heading, model or "none"))
		elseif not is_open(target.key) then
			start(p, target)
		end
	end
end)

-- Drawn every frame, laid out like the game's own drill screen: text top left, two gauges mid screen. Its
-- own tick, so the waits while a door opens do not blank it. Draw works in a 1080-high screen, colours 0..255.
local SIZE, LINE = 25, 30
local FACE = { 249, 249, 249, 1 }
local INK, FADED = { 28, 28, 33, 1 }, { 190, 185, 192, 1 }
local OUTLINE = { 0, 0, 0, 1 }
local KEY_TEXT = { size = 20, align = "center", face = "bold", capline = true, color = INK }
local PANEL, CENTRE = { 20, 20, 24, 0.75 }, { 20, 18, 22, 0.35 }
	local PINK = { 249, 172, 226, 1 }
-- filled band, over the level, unfilled band, level arc
local NORMAL = { PINK, { 255, 255, 255, 1 }, { 146, 124, 140, 0.9 }, { 250, 180, 228, 1 } }
local HOT = { { 255, 55, 45, 1 }, { 255, 130, 120, 1 }, { 150, 55, 55, 0.9 }, { 255, 55, 45, 1 } }
local WEAK = { { 255, 215, 0, 1 }, { 255, 255, 255, 1 }, { 140, 122, 50, 0.9 }, { 255, 225, 40, 1 } }
	local OUTER, BAND, HOLE = 55.5, 51.5, 37 -- radii, measured from the game on a 1080-high screen
local BAR_W = 420
local DRAIN = 0.6 -- of the bar per second, when progress drops back to a pin

local function disc(cx: number, cy: number, r: number, color)
	Draw.shape("circle", cx - r, cy - r, r * 2, r * 2, color)
end

local function key_width(label: string): number
	if label:sub(1, 4) == "pad:" then return 32 end
	return math.max(29, Draw.measure(label, KEY_TEXT.size, KEY_TEXT.face) + 8)
end

-- A button badge shaped like the game's trigger icons: rounder on the outer side. side is -1 left, 1 right.
local function key_badge(cx: number, cy: number, label: string, side: number?, faded: boolean?)
	KEY_TEXT.color = if faded then FADED else INK
	local button = label:match("^pad:(.+)")
	if button and #button == 1 then -- A, B, X, Y: a white disc with a thin black outline
		disc(cx, cy, 16, OUTLINE)
		disc(cx, cy, 14, FACE)
		Draw.text(button, cx, cy - Draw.cap_height(KEY_TEXT.size, KEY_TEXT.face) / 2, KEY_TEXT)
		return
	end
	if button then -- the d-pad: the game's own icon
		if Draw.icon("btn_" .. button:lower(), cx - 16, cy - 16, 32, 32, FACE) then return end
		label = button:gsub("DPAD_", "")
	end
	local w = key_width(label)
	Draw.round_rect(cx - w / 2, cy - 15, w, 30, 10, FACE)
	Draw.round_rect(if (side or -1) < 0 then cx - w / 2 else cx, cy - 15, w / 2, 30, 3, FACE)
	Draw.text(label, cx, cy - Draw.cap_height(KEY_TEXT.size, KEY_TEXT.face) / 2 + 1, KEY_TEXT)
end

-- One level (0..1) of the filling band, cut from the sheet tools/make_ring.cjs makes.
local function band(cx: number, cy: number, level: number, color)
	local sheet = Draw.picture("lib/vault_drill_ring.png", "vault_drill_ring")
	if not sheet then return end
	local frame = math.floor(math.clamp(level, 0, 1) * 127 + 0.5)
	if frame == 0 then return end
	local u, v = (frame % 16) / 16, math.floor(frame / 16) / 8
	local half = BAND * 64 / 62 -- the sheet leaves a 2 px margin round each ring
	Draw.image(sheet, cx - half, cy - half, half * 2, half * 2, color, { u, v, u + 1 / 16, v + 1 / 8 })
end

-- The level arc: overlapping short pieces, each already drawn in its place on the sheet tools/make_arc.ps1
-- makes. Not one turned sprite: the game turns a sprite before allowing for the screen shape, and stretches it.
local PIECE = 0.05 -- of the circle, as in make_arc.ps1
local function arc(cx: number, cy: number, middle: number, width: number, color)
	local sheet = Draw.picture("lib/vault_drill_arc.png", "vault_drill_arc")
	if not sheet then return end
	local span = math.max(0, width - PIECE)
	local count = math.ceil(span / (PIECE * 0.9)) + 1
	local half = (OUTER + 1.75) * 64 / 62
	for i = 0, count - 1 do
		local at = middle - span / 2 + (if count > 1 then span * i / (count - 1) else 0)
		local frame = math.floor((225 / 360 + at) * 256 + 0.5) % 256 -- level 0 is at 225 degrees, as the fill
		local u, v = (frame % 16) / 16, math.floor(frame / 16) / 16
		Draw.image(sheet, cx - half, cy - half, half * 2, half * 2, color, { u, v, u + 1 / 16, v + 1 / 16 })
	end
end

local function ring(cx: number, cy: number, side, label: string, hot: boolean, way: number, squeezed: boolean, weak: boolean?, pinned: boolean?)
	if hot then
		cx, cy = cx + math.random(-5, 5), cy + math.random(-5, 5)
	elseif pinned then -- drilling through a pin: a slighter shake
		cx, cy = cx + math.random(-2, 2), cy + math.random(-2, 2)
	end
	local c = if hot then HOT elseif weak then WEAK else NORMAL
	disc(cx, cy, HOLE + 1, CENTRE)
	band(cx, cy, 1, c[3])
	band(cx, cy, side.pressure, if side.over then c[2] else c[1]) -- white while over the level, as in the game
	-- the zone: a thin line just outside the band, on the same clock face as the fill
	arc(cx, cy, side.target, settings.zone, c[4])
	key_badge(cx, cy, label, way, squeezed)
end

-- The pins on the progress bar: white and sunk into it until drilled through, then pink and lifted.
local function pins(left: number, m)
	for i, at in Minigame.PINS do
		local x, lifted = left + BAR_W * at, i <= m.pins
		-- the newest one rises over the first quarter of its shake
		local rise = if not lifted then 0 elseif i < m.pins then 1 else math.min(1, (1 - m.shake) * 4)
		local top, color = 993 - 12 * rise, if lifted then PINK else FACE
		Draw.rect(x - 3.5, top - 1, 7, 22, OUTLINE)
		disc(x, top, 7, OUTLINE)
		Draw.rect(x - 2, top, 4, 20, color)
		disc(x, top, 5.5, color)
	end
end

local function badge(x: number, y: number, label: string)
	key_badge(x, y, label)
end

-- Draws a line from the language file.
local function write(key: string, vars, x: number, y: number, size: number, align: string, shadow: boolean, rise: number?)
	Text.draw(Text.parse(key, vars), x, y,
		{ size = size, align = align, shadow = shadow, rise = rise, button_width = key_width, button_draw = badge })
end

-- The shop and door prompts, centred where subtitles show. The rise lifts the words only; a button stays put.
local function subtitle(key: string, vars)
	write(key, vars, Draw.width() / 2, 980, 23, "center", true, 4)
end

-- The box in the top left. A line is a language file entry: { key, vars }.
local function panel(lines)
	if #lines == 0 then return end
	local parsed, widest = {}, 0
	for i, line in lines do
		parsed[i] = Text.parse(line.key, line.vars)
		local w = 0
		for _, p in parsed[i] do
			w += if p.button then key_width(p.button) else Draw.measure(p.s, SIZE, if p.bold then "bold" else nil)
		end
		widest = math.max(widest, w)
	end
	Draw.rect(32, 288, widest + 34, #lines * LINE + 20, PANEL)
	for i, pieces in parsed do
		-- words sit at the top of their line, buttons in the middle of it
		Text.draw(pieces, 49, 298 + (i - 1) * LINE, { size = SIZE, align = "left", button_width = key_width,
			button_draw = function(x: number, y: number, label: string) key_badge(x, y + (LINE - SIZE) / 2, label) end })
	end
end
vise.on_tick(function(dt: number)
	Draw.begin_frame(dt)
	local cx = Draw.width() / 2
	if hack then
		HackView.draw(hack.s, clock, if use_pad then "hack_pad" else "hack_keys")
		Draw.end_frame()
		return
	end
	local lines = {}
	local function add(key: string, vars) table.insert(lines, { key = key, vars = vars }) end
	if drill then
		local m = drill.g
		local hot = m.warn ~= nil
		add("drill_help_1")
		add("drill_help_2")
		add("drill_help_3")
		ring(cx - 4, 562, m.left, name_of("left"), hot, -1, held.left, m.weak, m.shake > 0)
		ring(cx + 138, 562, m.right, name_of("right"), hot, 1, held.right, m.weak, m.shake > 0)
		if m.weak and not hot then write("drill_weak", nil, cx + 67, 640, 25, "center", true) end
		if hot then
			write("drill_hot", nil, cx + 67, 640, 25, "center", true)
			local left = math.ceil(m.warn)
			write(if left == 1 then "drill_fail_one" else "drill_fail_many", { seconds = left }, cx + 67, 674, 20, "center", true)
		end
		-- the bar runs down to lost progress rather than jumping there
		m.shown = math.max(m.progress, (m.shown or 0) - DRAIN * dt)
		write("drill_progress", { percent = math.floor(m.shown * 100) }, cx, 950, 20, "center", true) -- above the lifted pins
		Draw.rect(cx - BAR_W / 2, 1000, BAR_W, 10, PANEL)
		Draw.rect(cx - BAR_W / 2, 1000, BAR_W * m.shown, 10, PINK)
		pins(cx - BAR_W / 2, m)
	elseif bypass:warning() then
		subtitle("police_warning", { seconds = bypass:warning() })
	elseif clock < witness_until then
		subtitle("witness")
	elseif clock < bypassed_until then
		subtitle("bypass_success", { seconds = Bypass.GRACE })
	elseif offer and offer.near then
		subtitle("prompt_bypass")
	elseif at_store then
		if has_drill then
			subtitle("prompt_buy", { price = math.floor(settings.charge_price), charges = charges })
		else
			subtitle("prompt_collect")
		end
	elseif target then
		if not is_open(target.key) then subtitle("prompt_drill") end
	end
	if pending then add("step_back") end
	if clock < message_until and message then add(message.key, message.vars) end
	panel(lines)
	if not has_drill and not at_store and clock < notice_until then
		write("no_drill_notice", { store = shop_name() }, cx, 1000, 18, "center", true)
	end
	Draw.end_frame()end)

-- The pages under VISE menu > Extensions & Custom Menus. They only hold toggles and buttons.

-- Next entry after current that no other action is using.
local function cycle(list, current: string, action: string, field: string): string
	local at = table.find(list, current) or 0
	for step = 1, #list do
		local choice = list[(at + step - 1) % #list + 1]
		local taken = false
		for other, bind in binds do
			if other ~= action and bind[field] == choice then taken = true end
		end
		if not taken then return choice end
	end
	return current
end

local SPEC = {}
for _, spec in Config.SETTINGS do SPEC[spec[1]] = spec end

local refreshers = {} -- each rewrites one label or toggle from the current values

-- Every change goes through here: save it and redraw the labels.
local function changed()
	request.save, menu_stale = true, true
end

local L = Text.plain

-- menu_bridge has no setter for titles or help text, which change with the language.
local function retext(item, field: string, value: string)
	local clean = MenuBridge.sanitize_text(value, if field == "title" then 80 else 240)
	if item[field] ~= clean then
		item[field] = clean
		bridge._dirty = true
	end
end

local function add_page(id: string, title: () -> string, help: () -> string)
	local page = bridge:add_menu(id, title(), help())
	table.insert(refreshers, function()
		retext(page, "title", title())
		retext(page, "description", help())
	end)
	return page
end

local function button(page, id: string, label: () -> string, help: () -> string, run: () -> ())
	page:add_action(id, label(), help(), run)
	table.insert(refreshers, function()
		page:set_label(id, label())
		retext(page._items_by_id[MenuBridge.sanitize_id(id)], "description", help())
	end)
end

local function switch(page, id: string, label: () -> string, get: () -> boolean, set: (boolean) -> ())
	page:add_toggle(id, label(), "", get(), function(on)
		set(on)
		changed()
	end)
	table.insert(refreshers, function()
		page:set_label(id, label())
		page:set_toggle(id, get())
	end)
end

-- a fixed line from the language file, read again each time the menu is redrawn
local function line(key: string): () -> string
	return function() return L(key) end
end

local function ask(name: string)
	return function()
		request[name], menu_stale = true, true
	end
end

local main = add_page("vault_drill", line("menu_title"), function() return L("menu_about", { version = Config.VERSION }) end)
button(main, "language", function() return L("menu_language", { name = Text.name }) end, line("menu_language_help"), function()
	local at = table.find(Text.CODES, settings.language) or 1
	settings.language = Text.CODES[at % #Text.CODES + 1]
	Text.load(settings.language)
	changed()
end)
for _, name in { "Easy", "Normal", "Hard" } do
	button(main, "preset_" .. name, function() return L("menu_difficulty", { name = L("preset_" .. name) }) end, line("menu_difficulty_help"), function()
		for k, v in Config.PRESETS[name] do settings[k] = v end
		changed()
	end)
end
for _, o in Config.TOGGLES do
	switch(main, o[1], line("toggle_" .. o[1]), function() return settings[o[1]] end, function(on) settings[o[1]] = on end)
end
switch(main, "use_charges", line("menu_use_charges"), function() return use_charges end, function(on) use_charges = on end)
button(main, "buy", function() return L("menu_buy", { charges = charges }) end, line("menu_buy_help"), ask("buy"))
button(main, "give", line("menu_give"), line("menu_give_help"), ask("give"))
button(main, "close", line("menu_close"), function() return "" end, ask("close_doors"))
button(main, "mark", line("menu_mark"), line("menu_mark_help"), ask("mark"))
button(main, "practice", line("menu_practice"), line("menu_practice_help"), ask("practice"))
button(main, "search", line("menu_search"), line("menu_search_help"), ask("search"))
button(main, "reset_all", line("menu_reset"), line("menu_reset_help"), function()
	defaults()
	Text.load(settings.language)
	use_charges = true
	table.clear(off_models)
	for name, c in Config.CONTROLS do binds[name] = { key = c.key, pad = c.pad } end
	changed()
end)
for _, model in Config.DOORS do
	switch(main, model[2], function() return L("menu_door", { name = model[2] }) end, function() return not off_models[model[1]] end, function(on)
		off_models[model[1]] = if on then nil else true
	end)
end

local pages = {}
for _, group in Config.PAGES do
	local page = add_page("vault_drill_" .. group[1], line("page_" .. group[1]), line("page_help"))
	pages[group[1]] = page
	for _, entry in group[2] do
		local name, step = entry[1], entry[2]
		local spec = SPEC[name]
		local low, high = spec[3], spec[4]
		for _, way in { { "up", "+", 1 }, { "down", "-", -1 } } do
			button(page, name .. "_" .. way[1], function()
				return `{way[2]}  {L("setting_" .. name)}: {math.round(settings[name] * 100) / 100}`
			end, function() return L("menu_range", { low = low, high = high, step = step }) end, function()
				local value = math.clamp(settings[name] + step * way[3], low, high)
				settings[name] = math.round(value * 10000) / 10000
				changed()
			end)
		end
	end
end

-- controls share the minigame page
for _, action in { "start", "left", "right", "stop" } do
	for _, field in { { "key", "key", Config.KEYS }, { "pad", "button", Config.PAD_ORDER } } do
		button(pages.drill, action .. "_" .. field[1], function() return L("menu_control", { action = L("action_" .. action), kind = L("kind_" .. field[2]:gsub("button", "pad")), value = binds[action][field[1]] }) end, function() return "" end, function()
			binds[action][field[1]] = cycle(field[3], binds[action][field[1]], action, field[1])
			changed()
		end)
	end
end
if not bridge:sync(true) then vise.log("[vault_drill] VISE menu pages were rejected") end

-- lets the offline tests press a menu item
vise.events.on("vault_drill:menu", function(json) bridge:dispatch_command_json(json) end)

function update_menu()
	-- refresh before polling, so a button press is handled before its labels are redrawn
	if menu_stale then
		menu_stale = false
		for _, refresh in refreshers do refresh() end
		if not bridge:sync(false) then vise.log("[vault_drill] VISE menu update failed") end
	end
	bridge:poll()
end

vise.on_unload(function()
	if not vise.native.available() then return end
	bypass:stop_ignoring()
	for _, d in opened do close_door(d) end
	loot:clear()
	remove_prop()
	if hack then
		local p = ped()
		if p then freeze(p, false) end
	end
	if drill then
		local p = ped()
		if p then clear_tasks(p) end
	end
end)

vise.log("[vault_drill] loaded")
