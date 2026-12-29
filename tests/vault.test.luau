-- Offline tests against VISE's fake game. See README.md for how to run them.
local T = require("vise_test")

local FIND = "OBJECT::GET_CLOSEST_OBJECT_OF_TYPE"

local function world(settings)
	-- Finish whatever the last test left: step back so a pending door opens, then leave so it closes.
	for _, x in { 12, 200 } do
		T.fake("ENTITY::GET_ENTITY_COORDS", "v3", x, 20, 3)
		T.wait(5000)
	end
	T.reset()
	T.fake("PLAYER::PLAYER_PED_ID", "h", 1)
	T.fake("ENTITY::GET_ENTITY_COORDS", "v3", 10, 20, 3)
	T.fake(FIND, "h", 5)
	T.fake("VISE::_ADD_CASH", "i64", 100000)
	T.fake("VISE::_BANK_DEBIT", "i64", 2500)
	T.fake("STREAMING::HAS_ANIM_DICT_LOADED", "b", true)
	settings.has_drill = if settings.has_drill == nil then true else settings.has_drill
	vise.events.emit("vault_drill:set", settings)
	T.wait(500)
end

local EASY = { use_charges = false, drill_seconds = 1, zone = 1 }

local function drill(ms)
	T.press("F")
	T.wait(200)
	T.hold("O")
	T.hold("P")
	T.wait(ms)
	T.release("O")
	T.release("P")
end

T.test("drilling a vault opens the door and adds no cash", function()
	world(EASY)
	drill(8000)
	T.logged("Vault cracked")
	T.assert_not_called("VISE::_ADD_CASH")
	T.logged("step back")
	local function door_calls()
		return #T.calls("OBJECT::_SET_DOOR_OPEN_RATIO", "u64,f32,b,i32") + #T.calls("ENTITY::SET_ENTITY_VISIBLE", "h,b")
	end
	T.equal(door_calls(), 0, "the door moved while the player was still close")
	T.fake("ENTITY::GET_ENTITY_COORDS", "v3", 12, 20, 3) -- 2 m back from the door
	T.wait(6000)
	T.logged("Vault opening")
	T.truthy(door_calls() > 0, "door untouched")
	-- cash is visible nearby (as at a small bank's counters): the vault is still searched and filled
	T.wait(8000)
	T.logged("loot items in vault:")
end)

T.test("an open vault is not drilled again, and can be once it has closed", function()
	T.fake("ENTITY::GET_ENTITY_COORDS", "v3", 10, 20, 3) -- the fake shares this between player and door
	T.wait(500)
	drill(8000)
	T.equal(T.log_count("Vault cracked"), 1)
	T.fake("ENTITY::GET_ENTITY_COORDS", "v3", 16, 20, 3) -- inside the open vault: another door is not offered
	T.wait(500)
	drill(8000)
	T.equal(T.log_count("Vault cracked"), 1)
	T.fake("ENTITY::GET_ENTITY_COORDS", "v3", 200, 20, 3) -- walk away so it closes
	T.wait(1000)
	T.fake("ENTITY::GET_ENTITY_COORDS", "v3", 10, 20, 3)
	T.wait(500)
	drill(8000)
	T.equal(T.log_count("Vault cracked"), 2)
end)

T.test("pushing too hard overheats and trips the alarm", function()
	world({ zone = 0.05, zone_hold = 20, heat_up = 3, alarm_chance = 1, wanted = 4 })
	drill(9000)
	T.logged("tripped the alarm")
	T.truthy(#T.calls("PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32") > 0, "no wanted level")
	T.press("X")
	T.wait(200)
end)

T.test("stop key cancels without paying", function()
	world(EASY)
	T.press("F")
	T.wait(200)
	T.press("X")
	T.wait(200)
	T.logged("Drilling stopped.")
	T.assert_not_called("VISE::_ADD_CASH")
end)

T.test("no charges means no drilling", function()
	world({ use_charges = true, charges = 0 })
	T.press("F")
	T.wait(300)
	T.logged("No drill charges")
end)

T.test("controller: Triangle starts and L2 + R2 drill", function()
	world(EASY)
	T.pad_press("Y")
	T.wait(200)
	T.pad_hold("LT")
	T.pad_hold("RT")
	T.wait(8000)
	T.pad_release("LT")
	T.pad_release("RT")
	T.logged("Vault cracked")
end)

T.test("game control actions work for a controller VISE cannot see", function()
	world(EASY)
	T.fake("PAD::IS_CONTROL_PRESSED", "b", true)
	T.wait(8000)
	T.logged("Vault cracked")
end)

T.test("keys and mouse switch the names to keyboard, controller input switches them back", function()
	world(EASY)
	T.pad_press("LS") -- a controller is plugged in and in use
	T.wait(200)
	T.logged("input: controller")
	T.press("W")
	T.wait(200)
	T.logged("input: keyboard and mouse")
	T.fake("PAD::IS_CONTROL_PRESSED", "b", true) -- as when aiming or clicking with the mouse
	local before = T.log_count("Vault cracked")
	T.wait(8000)
	T.equal(T.log_count("Vault cracked"), before)
	local switched = T.log_count("input: controller")
	T.pad_press("RS")
	T.wait(200)
	T.truthy(T.log_count("input: controller") > switched, "controller input did not switch back")
end)

T.test("a stick or trigger stuck on does not take the names back from the keyboard", function()
	world(EASY)
	T.pad_axis("RX", 0.9)
	T.pad_hold("LT")
	T.wait(200)
	T.press("W")
	T.wait(200)
	local switched = T.log_count("input: controller")
	T.wait(2000)
	T.equal(T.log_count("input: controller"), switched)
	T.pad_axis("RX", 0)
	T.pad_release("LT")
end)

T.test("a mapped bank vault works with no door model found", function()
	world(EASY)
	T.fake("ENTITY::GET_ENTITY_COORDS", "v3", -947.0, -1089.0, 3.5)
	T.fake(FIND, "h", 0)
	T.wait(500)
	drill(8000)
	T.logged("Vault cracked")
end)

T.test("the store gives the drill, then sells charges", function()
	world({ has_drill = false, use_charges = true, charges = 0, charge_price = 2500 })
	T.fake("ENTITY::GET_ENTITY_COORDS", "v3", -1215.05, 85.14, 1.06)
	T.wait(500)
	T.press("F")
	T.wait(300)
	T.logged("Drill collected, with 1 charge.")
	T.press("F")
	T.wait(300)
	T.logged("Bought a charge. You have 2")
	T.truthy(#T.calls("VISE::_BANK_DEBIT", "i64") > 0, "BuckMe not charged")
	T.assert_not_called("VISE::_ADD_CASH")
	T.fake("VISE::_BANK_DEBIT", "i64", 0) -- BuckMe holds less than the price
	T.press("F")
	T.wait(300)
	T.logged("Not enough money in BuckMe")
	T.equal(T.log_count("Bought a charge."), 1)
end)

local seq = 0
local function menu(menu_id, item_id, kind)
	seq += 1
	vise.events.emit("vault_drill:menu",
		`\{"session":"test","seq":{seq},"menu_id":"{menu_id}","item_id":"{item_id}","type":"{kind}","value":true}`)
	T.wait(300)
end

T.test("no drill: one message after loading, and the menu gives a drill and charges", function()
	world({ has_drill = false, use_charges = true, charges = 0, free_charges = 2 })
	T.fake("DLC::GET_IS_LOADING_SCREEN_ACTIVE", "b", true)
	T.wait(300)
	local before = T.log_count("have a vault drill. Collect")
	T.fake("DLC::GET_IS_LOADING_SCREEN_ACTIVE", "b", false)
	T.wait(2000)
	T.equal(T.log_count("have a vault drill. Collect"), before + 1)
	menu("vault_drill", "give", "action")
	T.logged("You have the vault drill and 2 charges")
end)

T.test("before Chapter 3 the drill lies at the pawn shop and is collected there", function()
	world({ has_drill = false, before_ch3 = true, use_charges = true, charges = 0 })
	T.fake("ENTITY::GET_ENTITY_COORDS", "v3", -1179.7, 226.4, 1.54)
	T.wait(1500)
	T.truthy(#T.calls("VISE::_CREATE_OBJECT", "u64,v3,b") > 0, "no drill object")
	local before = T.log_count("Drill collected")
	T.press("F")
	T.wait(300)
	T.equal(T.log_count("Drill collected"), before + 1)
	local drawn = #T.calls("VISE::_CREATE_OBJECT", "u64,v3,b")
	T.wait(1500)
	T.truthy(#T.calls("VISE::_CREATE_OBJECT", "u64,v3,b") > drawn, "no shaped charges after collecting")
	vise.events.emit("vault_drill:set", { before_ch3 = false })
end)

T.test("keep open holds the door while cash remains, then lets it close", function()
	local EMPTIED = { use_charges = false, keep_open = true, drill_seconds = 1, zone = 1,
	}
	world(EMPTIED)
	T.fake("ENTITY::IS_ENTITY_VISIBLE", "b", true)
	local function door_shown()
		local n = 0
		for _, call in T.calls("ENTITY::SET_ENTITY_VISIBLE", "h,b") do
			if call[2] == true then n += 1 end
		end
		return n
	end
	local function stand(px)
		T.fake("ENTITY::GET_ENTITY_COORDS", "v3", px, 20, 3)
	end
	drill(8000)
	stand(12)
	T.wait(6000)
	stand(200) -- walk away with the cash still inside
	T.wait(2000)
	T.equal(door_shown(), 0, "closed while cash was left")
	stand(12)
	T.fake(FIND, "h", 0) -- the cash is gone
	T.wait(5000)
	T.logged("Vault emptied")
	stand(200)
	T.wait(2000)
	T.truthy(door_shown() > 0, "did not close after the cash was taken")
end)

T.test("the VISE menu pages change settings and run actions", function()
	world({ use_charges = false, charges = 0 })
	menu("vault_drill", "use_charges", "toggle")
	T.press("F")
	T.wait(300)
	T.logged("No drill charges")
	menu("vault_drill", "close", "action")
	T.logged("Opened vaults closed")
end)

T.test("bypass: practice from the menu runs in the mod and can be aborted", function()
	world({ hack_levels = 3, hack_lives = 3 })
	menu("vault_drill", "practice", "action")
	T.press("F")
	T.wait(500)
	T.logged("alarm bypass started")
	T.truthy(#T.calls("ENTITY::FREEZE_ENTITY_POSITION", "h,b") > 0, "not frozen")
	T.hold("BACKSPACE")
	T.wait(200)
	T.release("BACKSPACE")
	T.logged("Bypass aborted")
end)

T.test("bypass: a punch ends the game but not the offer; only holding stop declines", function()
	world({ hack_levels = 1 })
	T.fake("ENTITY::GET_ENTITY_HEALTH", "i32", 200)
	menu("vault_drill", "practice", "action")
	local started = T.log_count("alarm bypass started")
	T.press("F")
	T.wait(300)
	T.fake("ENTITY::GET_ENTITY_HEALTH", "i32", 150)
	T.wait(300)
	T.logged("you were hit")
	T.press("X") -- a tap, as in a fight
	T.wait(200000)
	T.press("F")
	T.wait(300)
	T.equal(T.log_count("alarm bypass started"), started + 2, "no retry")
	T.hold("BACKSPACE")
	T.wait(200)
	T.release("BACKSPACE")
	T.hold("X")
	T.wait(1500)
	T.release("X")
	T.logged("Alarm left as it is")
	T.press("F")
	T.wait(300)
	T.equal(T.log_count("alarm bypass started"), started + 2, "offered after no thanks")
end)

T.test("bypass: a marked security room offers the game until no thanks", function()
	world({ hack_levels = 1, hack_room = true, include_banks = false, include_vaults = false })
	T.fake("INTERIOR::GET_INTERIOR_FROM_ENTITY", "i32", 5)
	T.fake("SCRIPT::_GET_NEAREST_ROBBERY_SITE", "u32", 0x03aa7058)
	menu("vault_drill", "mark", "action")
	T.wait(600)
	T.logged("security room at")
	local started = T.log_count("alarm bypass started")
	T.press("F")
	T.wait(300)
	T.equal(T.log_count("alarm bypass started"), started + 1, "not offered")
	T.hold("BACKSPACE")
	T.wait(200)
	T.release("BACKSPACE")
	T.hold("X")
	T.wait(1500)
	T.release("X")
	T.press("F")
	T.wait(600)
	T.equal(T.log_count("alarm bypass started"), started + 1, "offered again after no thanks")
	menu("vault_drill", "mark", "action") -- unmark, so later tests are not offered it
	T.logged("Security room removed")
	T.fake("INTERIOR::GET_INTERIOR_FROM_ENTITY", "i32", 0)
	vise.events.emit("vault_drill:set", { include_banks = true, include_vaults = true })
end)

T.test("bypass: a server rack in front of you in a bank offers the game, a recorder does not", function()
	local Bypass = require("vault_drill_bypass")
	local model = "0x1D76C3A09945F3A7" -- prop_am_server_small_01a
	local site, indoors = 0x03aa7058, 5 -- ShoreFront - Ocean Beach
	local b = Bypass.new(function(name: string)
		if name == "ENTITY::GET_ENTITY_MODEL" then return model end
		if name == "INTERIOR::GET_INTERIOR_FROM_ENTITY" then return indoors end
		if name == "SCRIPT::_GET_NEAREST_ROBBERY_SITE" then return site end
		return nil
	end)
	local function ahead() return T.handle(9) end
	b:watch(1, ahead)
	T.truthy(b:security_room(1, 0, 0, 0, {}), "rack not offered")
	b:done(0, 0)
	T.truthy(not b:security_room(1, 0, 0, 0, {}), "offered after no thanks")
	T.truthy(b:security_room(1, 100, 0, 0, {}), "not offered at another bank")
	b.finished = nil
	model = "0xE5CF894B2A796B36" -- the recorder
	b:watch(1, ahead)
	T.truthy(not b:security_room(1, 0, 0, 0, {}), "offered at a recorder")
	-- only inside a bank
	local mark = { { x = 0, y = 0, z = 0 } }
	site = 0x02ac6134 -- a convenience shop
	T.truthy(not b:in_bank(1, 0, 0, 0, {}), "a shop counted as a bank")
	T.truthy(not b:security_room(1, 0, 0, 0, mark), "a marked room outside a bank offered")
	T.truthy(b:in_bank(1, 0, 0, 0, { { x = 5, y = 0, z = 0 } }), "a mapped bank vault not counted")
	T.truthy(b:in_bank(1, -1405, 2789, 10, {}), "Druthers State Bank refused")
	T.truthy(b:in_bank(1, -5055, -3273, 5, {}), "ShoreFront, Watson Bay refused")
	site, indoors = 0x03aa7058, 0
	T.truthy(not b:in_bank(1, 0, 0, 0, {}), "out in the street counted as inside")
end)

T.test("the overheat warning can be saved by easing off, else progress restarts", function()
	local Minigame = require("vault_drill_minigame")
	local cfg = { drill_seconds = 30, zone = 0.2, heat_up = 2, cool = 0.2, zone_hold = 100, jam_seconds = 3 }
	local g = Minigame.new(cfg, 1)
	local function run(input, seconds)
		local seen = {}
		for _ = 1, seconds * 20 do seen[Minigame.step(g, 0.05, input, input, cfg)] = true end
		return seen
	end
	for _, side in { g.left, g.right } do side.target, side.goal = 0.3, 0.3 end
	g.progress = 0.2 -- short of the first pin
	T.truthy(run(1, 2).warn, "no warning")
	T.truthy(not run(0, 2).overheat and g.warn == nil and g.progress > 0.15, "easing off did not save it")
	T.truthy(run(1, 6).overheat, "no overheat")
	T.truthy(g.progress < 0.2, "progress kept")
end)

T.test("pins: passing one shakes, and overheating drops back to the last, easing off slides to it", function()
	local Minigame = require("vault_drill_minigame")
	local cfg = { drill_seconds = 10, zone = 0.2, heat_up = 2, cool = 0.2, zone_hold = 100, jam_seconds = 1, low_seconds = 2 }
	local g = Minigame.new(cfg, 1)
	for _, side in { g.left, g.right } do side.target, side.goal = 0.3, 0.3 end
	local function run(input, seconds)
		for _ = 1, seconds * 20 do Minigame.step(g, 0.05, input, input, cfg, true, true) end
	end
	run(0.3, 3)
	T.truthy(g.pins == 1 and g.shake > 0 and g.progress > 0.25, "first pin not lifted")
	run(0.3, 1)
	T.truthy(g.shake == 0, "still shaking")
	local before = g.progress
	Minigame.step(g, 0.1, 0, 0, cfg, true, true)
	T.truthy(g.progress < before, "did not start dropping at once")
	run(0, 1)
	T.truthy(g.progress > 0.25 and g.progress > before - 0.1, "dropped too fast")
	run(0, 3)
	T.equal(g.progress, 0.25)
	run(0.3, 4)
	T.truthy(g.pins == 2 and g.progress > 0.5, "second pin not lifted")
	run(1, 3)
	T.truthy(g.progress >= 0.5 and g.progress < 0.52, "not back to the second pin")
end)

T.test("bypass: the police ignore the player until they leave the bank", function()
	local Bypass = require("vault_drill_bypass")
	local ignored, stars = false, 3
	local b = Bypass.new(function(name: string, _sig: string, ...)
		local args = { ... }
		if name == "PLAYER::SET_POLICE_IGNORE_PLAYER" then ignored = args[2]
		elseif name == "PLAYER::GET_PLAYER_WANTED_LEVEL" then return stars
		elseif name == "PLAYER::CLEAR_PLAYER_WANTED_LEVEL" then stars = 0
		end
		return nil
	end)
	b:success(1, 0, 0, 0, false)
	T.truthy(ignored and stars == 0, "not ignored after the bypass")
	T.equal(Bypass.GRACE, 30) -- the messages quote it
	b:tend(1, 10, 0, 0, 1)
	T.truthy(ignored, "ended inside the bank")
	b:tend(1, 100, 0, 0, 1)
	T.truthy(not ignored, "still ignored after leaving")
end)

T.test("a vault door you are facing is found by its short hash when the model search misses it", function()
	world(EASY)
	T.fake(FIND, "h", 0)
	T.fake("ENTITY::GET_ENTITY_COORDS", "v3", 300, 20, 3)
	T.fake("ENTITY::GET_ENTITY_FORWARD_VECTOR", "v3", 0, 1, 0)
	T.fake("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "i32", 1)
	T.fake_out_buf("SHAPETEST::GET_SHAPE_TEST_RESULT", 2, "i32", 1)
	T.fake_out_buf("SHAPETEST::GET_SHAPE_TEST_RESULT", 3, "v3", 300, 21, 3)
	T.fake_out_buf("SHAPETEST::GET_SHAPE_TEST_RESULT", 5, "u64", 7)
	T.fake("ENTITY::GET_ENTITY_MODEL", "u64", 0x59DC5F42)
	T.wait(500)
	drill(8000)
	T.logged("Vault cracked")
end)

T.test("an empty vault gets loot; box loot needs the box shot open", function()
	local Loot = require("vault_drill_loot")
	local CART, LARGE = "0x084638FBEBC5B0B0", "0xA46BCC5B8CC063F4"
	local cart, box, shot, spawned = T.handle(1), T.handle(2), false, 0
	local side = cart
	local registered, passable, nearest, found = 0, 0, 0, 100
	local me = T.handle(9)
	local loot = Loot.new(function(name, _, ...)
		local args = { ... }
		if name == "OBJECT::GET_CLOSEST_OBJECT_OF_TYPE" then
			found += 1 -- each spawned thing has its own handle
			return if spawned > 0 then T.handle(found) else nil -- interior props are never returned
		elseif name == "SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE" then
			side = if args[4] > 0 then box else cart
			return 1
		elseif name == "SHAPETEST::GET_SHAPE_TEST_RESULT" then
			buffer.writei32(args[2], 0, 1)
			buffer.copy(args[5], 0, buffer.fromstring(side))
			return 2
		elseif name == "ENTITY::GET_ENTITY_MODEL" then
			return if args[1] == cart then "0x00000000EBC5B0B0" else LARGE
		elseif name == "MISC::GET_MODEL_DIMENSIONS" then
			for at = 0, 8, 4 do
				buffer.writef32(args[2], at, -0.2)
				buffer.writef32(args[3], at, 0.2)
			end
		elseif name == "ENTITY::GET_ENTITY_COORDS" then
			if args[1] == me then return 5, -2, 0 end
			return if args[1] == cart then 0 else 5, 0, 0
		elseif name == "ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS" then
			if args[1] == cart then return 0, 0, 1 end
			return 5 + args[2], args[3], 1 + args[4]
		elseif name == "ENTITY::GET_ENTITY_HEALTH" then
			return if shot then 0 else 100
		elseif name == "ENTITY::_REGISTER_LOOTABLE_ENTITY" then
			registered += 1
		elseif name == "ENTITY::SET_ENTITY_COLLISION" then
			passable += 1
		elseif name == "VISE::_CREATE_OBJECT" then
			spawned += 1
			nearest = math.min(nearest, args[3])
			return 1
		end
		return if name == "ENTITY::DOES_ENTITY_EXIST" then true else nil
	end)
	local total = loot:stock("v", me, 0, 0, 0)
	T.truthy(total == 9 or total == 10, "eight piles on the cart and one or two things in the box")
	for _ = 1, 20 do loot:spawn(0.05) end
	T.equal(spawned, 8) -- the box is still shut
	shot = true
	for _ = 1, 20 do loot:spawn(0.05) end
	T.equal(spawned, total)
	T.truthy(nearest < -0.2, "box loot was not moved out to the face nearest the player")
	T.equal(registered, total)
	T.equal(passable, 1) -- the shot box no longer blocks its contents
	T.equal(loot:stock("v", T.handle(9), 0, 0, 0), 0) -- searching again adds nothing twice
	loot:clear("v")
	T.equal(#loot.items, 0)
	-- sixteen stacks: two layers of eight, the lower one spawned first
	loot.cart_stacks, loot.box_chance = 16, 0
	T.equal(loot:stock("v", me, 0, 0, 0), 16)
	local bottom, top = loot.items[16].z, loot.items[1].z
	T.truthy(top > bottom, "the second layer is not on top of the first")
	for _ = 1, 40 do loot:spawn(0.05) end
	local claimed = 0
	for _, item in loot.items do
		if item.ent then claimed += 1 end
	end
	T.equal(claimed, 16)
end)

T.test("too little pressure for the set time warns, and enough pressure clears it", function()
	local Minigame = require("vault_drill_minigame")
	local cfg = { drill_seconds = 30, zone = 0.2, heat_up = 0, cool = 0.2, zone_hold = 100, jam_seconds = 3, low_seconds = 2 }
	local g = Minigame.new(cfg, 1)
	local function run(seconds) for _ = 1, seconds * 20 do Minigame.step(g, 0.05, 0, 0, cfg) end end
	run(1)
	T.truthy(not g.weak, "warned too soon")
	run(2)
	T.truthy(g.weak, "no low pressure warning")
	g.left.pressure, g.right.pressure = g.left.target, g.right.target
	Minigame.step(g, 0.001, 1, 1, cfg)
	T.truthy(not g.weak, "warning did not clear")
end)

local Hack = require("vault_drill_hack")

T.test("bypass: every level can be solved", function()
	for n, level in Hack.LEVELS do
		vise.wait(0)
		local seen, open, found = {}, { { level.start.c, level.start.r } }, false
		while #open > 0 and not found do
			if #open % 8 == 0 then vise.wait(0) end
			local at = table.remove(open)
			for _, d in Hack.DIRS do
				local c, r = at[1] + d[1], at[2] + d[2]
				if Hack.is_exit(level, c, r) then found = true end
				local key = r * Hack.COLS + c
				if not Hack.blocked(level, c, r) and not seen[key] then
					seen[key] = true
					table.insert(open, { c, r })
				end
			end
		end
		T.truthy(found, `level {n} has no way out`)
		T.truthy(not Hack.blocked(level, level.start.c, level.start.r), `level {n} starts inside a block`)
	end
end)

local function run(s, seconds)
	local seen = {}
	for _ = 1, math.ceil(seconds / 0.02) do
		local e = Hack.step(s, 0.02)
		if e then seen[e] = (seen[e] or 0) + 1 end
	end
	return seen
end

T.test("bypass: no reversing, walls cost lives, a route clears the level", function()
	local s = Hack.new({ levels = 1, lives = 2, speed = 10, order = { 1 } })
	run(s, 2)
	Hack.steer(s, "down")
	T.equal(#s.queue, 0, "reversal was queued")
	local seen = run(s, 20) -- straight up into the top edge, twice
	T.equal(seen.crash, 2)
	T.equal(seen.failed, 1)
	s = Hack.new({ levels = 1, lives = 1, speed = 10, order = { 1 } })
	run(s, 1.9)
	-- level 1: up the left side to the exit row, then right, stepping under the block in the way
	local function goto_cell(c, r, dir)
		for _ = 1, 2000 do
			if (c == nil or s.c >= c) and (r == nil or s.r <= r) then break end
			Hack.step(s, 0.01)
		end
		Hack.steer(s, dir)
	end
	goto_cell(nil, 3, "right")
	goto_cell(19, nil, "down")
	for _ = 1, 2000 do
		if s.r >= 13 then break end
		Hack.step(s, 0.01)
	end
	Hack.steer(s, "right")
	goto_cell(31, nil, "up")
	goto_cell(nil, 3, "right")
	local result = run(s, 8)
	T.equal(result.clear, 1, `stopped at {s.c},{s.r} {s.state}`)
	T.equal(result.success, 1)
end)

T.test("bypass: police at the bank are removed, and only someone outside it counts as a witness", function()
	local Bypass = require("vault_drill_bypass")
	local me, cop, far_cop, teller, passer = T.handle(1), T.handle(2), T.handle(3), T.handle(4), T.handle(5)
	local cruiser, own = T.handle(6), T.handle(7)
	local peds, cars, gone = { me, cop, far_cop, teller }, { cruiser, own }, {}
	local stars, dispatch = 3, true
	local b = Bypass.new(function(name: string, _sig: string, ...)
		local args = { ... }
		if name == "VISE::_POOL_SNAPSHOT" then return #(if args[1] == 0 then peds else cars)
		elseif name == "VISE::_POOL_SNAPSHOT_AT" then return (if args[1] == 0 then peds else cars)[args[2] + 1]
		elseif name == "PED::GET_PED_RELATIONSHIP_GROUP_HASH" then
			return if args[1] == cop or args[1] == far_cop then 0xA49E591C else 1
		elseif name == "ENTITY::GET_ENTITY_COORDS" then return (if args[1] == far_cop then 500 else 5), 0, 0
		elseif name == "PLAYER::GET_PLAYERS_LAST_VEHICLE" then return own
		elseif name == "VEHICLE::_IS_LAW_ENFORCEMENT_VEHICLE" then return true
		elseif name == "PED::DELETE_PED" or name == "VEHICLE::DELETE_VEHICLE" then
			gone[buffer.tostring(args[1])] = true
		elseif name == "PED::IS_PED_HUMAN" or name == "ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY" then return true
		elseif name == "INTERIOR::GET_INTERIOR_FROM_ENTITY" then return if args[1] == passer then 0 else 7
		elseif name == "LAW::ARE_WITNESSES_ACTIVE" then return true
		elseif name == "PLAYER::GET_PLAYER_WANTED_LEVEL" then return stars
		elseif name == "PLAYER::CLEAR_PLAYER_WANTED_LEVEL" then stars = 0
		elseif name == "PLAYER::SET_DISPATCH_COPS_FOR_PLAYER" then dispatch = args[2]
		end
		return nil
	end)
	b:success(me, 0, 0, 0, false)
	T.truthy(gone[cop] and gone[cruiser], "police at the bank left there")
	T.truthy(not gone[far_cop] and not gone[own] and not gone[teller] and not gone[me], "removed too much")
	T.truthy(not dispatch, "more police can be sent")
	stars = 2 -- the teller calls it in: they are inside, so it does not count
	T.equal(b:tend(me, 0, 0, 0, 1), nil)
	T.equal(stars, 0)
	table.insert(peds, passer)
	stars = 2
	T.equal(b:tend(me, 0, 0, 0, 1), "witness")
	T.equal(stars, 2)
	T.truthy(dispatch, "police still held back after a witness outside")
end)

T.test("bypass: destroyed footage is noticed, police stay off unless a witness reports", function()
	local Bypass = require("vault_drill_bypass")
	local game = { count = 2, stars = 0, witness = false, inside = 7, resets = 0 }
	local passer = T.handle(5) -- someone on the pavement
	local heat = 0
	local b = Bypass.new(function(name: string, _sig: string, ...)
		local args = { ... }
		if name == "STATS::STAT_ID_IS_VALID" then return buffer.readu32(args[1], 8) == 0x5b5eeffe end
		if name == "STATS::STAT_ID_GET_INT" then buffer.writei32(args[2], 0, game.count) return true end
		if name == "SCRIPT::_GET_NEAREST_ROBBERY_SITE" then return 99 end
		if name == "SCRIPT::_FORCE_RESET_ROBBERY_SITE" then game.resets += 1 end
		if name == "PLAYER::GET_PLAYER_WANTED_LEVEL" then return game.stars end
		if name == "PLAYER::CLEAR_PLAYER_WANTED_LEVEL" then game.stars = 0 end
		if name == "PLAYER::SET_PLAYER_WANTED_LEVEL" then game.stars = args[2] end
		if name == "LAW::_GET_WANTED_INCIDENT_FOR_PED" then return 4 end
		if name == "LAW::_SET_INCIDENT_LAST_SEEN_COORDS" then game.seen = args[2] end
		if name == "LAW::ARE_WITNESSES_ACTIVE" then return game.witness end
		if name == "LAW::_CREATE_LAW_DISPATCH_RESPONSE_FOR_COORDS" then game.searches = (game.searches or 0) + 1 return 1 end
		if name == "MAP::BLIP_ADD_FOR_RADIUS" then game.circle = args[2] return 9 end
		if name == "MAP::REMOVE_BLIP" then game.circle = nil end
		if name == "INTERIOR::GET_INTERIOR_FROM_ENTITY" then return if args[1] == passer then 0 else game.inside end
		if name == "VISE::_POOL_SNAPSHOT" then return if args[1] == 0 then 1 else 0 end
		if name == "VISE::_POOL_SNAPSHOT_AT" then return passer end
		if name == "ENTITY::GET_ENTITY_COORDS" then return 1, 0, 0 end
		if name == "PED::IS_PED_HUMAN" or name == "ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY" then return true end
		return nil
	end)
	local function none() return nil end
	b.end_heat = function() heat += 1 end
	T.truthy(not b:watch(1, none), "first reading is the baseline")
	game.count = 3
	T.truthy(b:watch(1, none), "footage not noticed")
	game.stars = 3
	b:success(1, 0, 0, 0, true)
	T.equal(game.stars, 0)
	T.equal(game.resets, 1)
	T.equal(heat, 1, "no heat clear asked for on winning")
	game.stars = 2 -- the law on its own: cleared
	T.equal(b:tend(1, 0, 0, 0, 1), nil)
	T.equal(game.stars, 0)
	game.inside = 0 -- left the bank
	for _ = 1, 29 do T.equal(b:tend(1, 0, 0, 0, 1), nil) end
	T.equal(heat, 2, "heat clear asked for once on leaving")
	T.truthy(b:active(), "ended early")
	T.truthy(b:tend(1, 0, 0, 0, 1.5), "did not end after 30 seconds")
	T.truthy(not b:active())
	T.equal(game.stars, 0, "stars instead of a search")
	T.equal(game.searches, 1, "police not sent to search")
	T.equal(game.circle, 0, "no circle over the bank")
	b:tend(1, 0, 0, 0, 100)
	T.equal(game.circle, nil, "circle left on the map")
	game.searches = 0
	-- bypass first, then drill: nothing was showing, so nothing comes back
	game.inside, game.stars = 7, 0
	b:success(1, 0, 0, 0, false)
	T.truthy(b:alarm_off(5, 0), "drilling here could still trip the alarm")
	game.stars = 2 -- something set stars off inside: cleared, and not held against you
	b:tend(1, 0, 0, 0, 1)
	game.inside = 0
	T.equal(b:tend(1, 0, 0, 0, 31), "police_searching")
	T.equal(game.searches, 1, "police not called to the bank after a quiet heist")
	game.searches = 0
	T.equal(game.stars, 0, "a quiet heist got stars")
	T.truthy(b:alarm_off(5, 0), "alarm back while still at the bank")
	b:tend(1, 500, 0, 0, 1)
	T.truthy(not b:alarm_off(5, 0), "still off after driving away")
	-- bypass, then drill: after 30 s a heat area, and going back makes you a suspect
	game.inside, game.stars = 7, 0
	b:success(1, 0, 0, 0, false)
	b:drilled(1, 0, 0, 3)
	T.equal(b:warning(), nil)
	game.inside = 0
	b:tend(1, 0, 0, 0, 0.25)
	T.equal(b:warning(), 30)
	game.inside = 7 -- a step over the doorway is not coming back
	T.equal(b:tend(1, 0, 0, 0, 1), nil)
	T.equal(game.stars, 0, "stars for standing in the doorway")
	game.inside = 0
	b:tend(1, 0, 0, 0, 5)
	T.equal(b:warning(), nil, "warning stayed up")
	T.truthy(b:tend(1, 0, 0, 0, 31), "no heat area")
	T.equal(game.stars, 0, "stars before going back")
	T.equal(game.searches, 1, "police not sent to search")
	b:tend(1, 10, 0, 0, 1) -- still close: not yet
	T.equal(game.stars, 0)
	b:tend(1, 100, 0, 0, 1)
	T.truthy(b:tend(1, 10, 0, 0, 1), "not recognised on return")
	T.equal(game.stars, 2)
	game.stars, game.inside = 0, 7
	b:success(1, 0, 0, 0, false)
	game.witness, game.stars = true, 2
	T.truthy(b:tend(1, 0, 0, 0, 1), "witness report ignored")
	T.equal(game.stars, 2, "a reported robbery keeps its stars")
	-- back inside before the police are due: wanted, even after a quiet win
	game.inside, game.stars = 7, 0
	b:success(1, 0, 0, 0, false)
	game.inside = 0
	b:tend(1, 0, 0, 0, 10)
	game.inside = 7
	T.equal(b:tend(1, 0, 0, 0, 1), "suspect")
	T.equal(game.stars, 2, "no wanted level for coming back")
	-- and after the police have been called, however quiet it was
	game.inside, game.stars = 7, 0
	b:success(1, 0, 0, 0, false)
	game.inside = 0
	T.equal(b:tend(1, 0, 0, 0, 31), "police_searching")
	game.inside = 7
	T.equal(b:tend(1, 0, 0, 0, 1), "suspect")
	T.equal(game.stars, 2, "going back in after the search went unnoticed")
	T.truthy(not b:active())
	T.truthy(not b:alarm_off(0, 0), "drill alarm still off after coming back")
	-- switched off: no stars, and the 30 seconds run on as if still outside
	b.return_stars = function() return false end
	game.inside, game.stars = 7, 0
	b:success(1, 0, 0, 0, false)
	game.inside = 0
	b:tend(1, 0, 0, 0, 10)
	game.inside = 7
	T.equal(b:tend(1, 0, 0, 0, 10), nil)
	T.equal(game.stars, 0, "stars with the switch off")
	T.equal(b:tend(1, 0, 0, 0, 11), "police_searching")
	T.equal(b:tend(1, 0, 0, 0, 1), nil)
	T.equal(game.stars, 0, "stars after the search with the switch off")
end)

T.test("bypass: eighteen levels, and each run plays different ones picked at random", function()
	T.equal(#Hack.LEVELS, 18)
	local seen = {}
	for _ = 1, 200 do
		local s = Hack.new({ levels = 3, lives = 1, speed = 8 })
		T.equal(#s.order, 3)
		local mine = {}
		for _, n in s.order do
			T.truthy(Hack.LEVELS[n] and not mine[n], "a level twice or missing")
			mine[n], seen[n] = true, true
		end
	end
	for n = 1, 18 do T.truthy(seen[n], `level {n} is never picked`) end
	T.equal(#Hack.new({ levels = 18, lives = 1, speed = 8 }).order, 18)
	-- every level has a way through at least two cells wide, so none needs a perfect line
	for n, level in Hack.LEVELS do
		vise.wait(0)
		local function free(c, r)
			for dc = 0, 1 do
				for dr = 0, 1 do
					if Hack.blocked(level, c + dc, r + dr) then return false end
				end
			end
			return true
		end
		local open, visited, found = { { level.start.c, level.start.r - 1 } }, {}, false
		local steps = 0
		while #open > 0 and not found do
			if #open % 8 == 0 then vise.wait(0) end
			local at = table.remove(open)
			steps += 1
			if steps % 40 == 0 then vise.wait(0) end
			if at[1] == Hack.COLS - 2 and math.abs(at[2] + 0.5 - level.exit) <= 1.5 then found = true end
			for _, d in Hack.DIRS do
				local c, r = at[1] + d[1], at[2] + d[2]
				local key = r * Hack.COLS + c
				if free(c, r) and not visited[key] then
					visited[key] = true
					table.insert(open, { c, r })
				end
			end
		end
		T.truthy(found, `level {n} has no comfortable way out`)
	end
end)

T.test("language file: colour tags and button placeholders", function()
	local Text = require("vault_drill_text")
	Text.set_buttons(function(action) return ({ start = "F", stop = "X" })[action] or action end)
	local function shape(template, vars)
		local out = {}
		for _, p in Text.parse(template, vars) do
			table.insert(out, if p.button then `<{p.button}>` else `{p.color}{if p.bold then "!" else ""}:{p.s}`)
		end
		return table.concat(out, "|")
	end
	T.equal(shape("a {red}witness called"), "text:a |red:witness|text: called")
	T.equal(shape("a witness{red} called"), "text:a |red:witness|text: called")
	T.equal(shape("a {red} witness, called"), "text:a  |red:witness|text:, called")
	T.equal(shape("{green}two words{/} here"), "green:two words|text: here")
	T.equal(shape("{darkred}{bold}Hot!{/}{/} no"), "darkred!:Hot!|text: no")
	T.equal(shape("{button} go, {stop_button} no"), "<F>|text: go, |<X>|text: no")
	T.equal(shape("cost {yellow}${price} {oops}", { price = 5 }), "text:cost |yellow:$5|text: {oops}")
	T.equal(Text.plain("witness"), "A witness called the robbery in. The police are on their way.")
	T.equal(Text.plain("prompt_bypass"), "F Bypass the alarm    Hold X No thanks")
	-- the file players edit starts out the same as the built-in copy
	local mine, built = require("vault_drill_lang-en"), require("vault_drill_lang_default")
	for _, field in { "colors", "buttons", "text" } do
		for k, v in built[field] do
			local a, b = mine[field][k], v
			if type(b) == "table" then a, b = table.concat(a, ","), table.concat(b, ",") end
			T.equal(a, b, `{field}.{k} differs`)
		end
	end
end)
T.test("bypass: a new try does not replay the last one's levels", function()
	local last = nil
	for _ = 1, 100 do
		local s = Hack.new({ levels = 3, lives = 1, speed = 8, avoid = last })
		for _, n in s.order do T.truthy(not (last and table.find(last, n)), "a level from the last try") end
		last = s.order
	end
	for _ = 1, 100 do
		local s = Hack.new({ levels = 9, lives = 1, speed = 8, avoid = last })
		T.truthy(s.order[1] ~= last[1], "opens on the same level")
		last = s.order
	end
end)

T.test("languages: every file has every line, with the same placeholders, and fits the menu", function()
	local Text = require("vault_drill_text")
	local built = require("vault_drill_lang_default")
	local function marks(s)
		local out = {}
		for m in s:gmatch("{[%w_/]+}") do table.insert(out, m) end
		table.sort(out)
		return table.concat(out)
	end
	for _, code in Text.CODES do
		vise.wait(0)
		local lang = require("vault_drill_lang-" .. code)
		T.truthy(type(lang.name) == "string", `{code} has no name`)
		for k, english in built.text do
			local s = lang.text[k]
			T.truthy(s, `{code} lacks {k}`)
			T.equal(marks(s), marks(english), `{code}.{k} placeholders`)
			-- menu_bridge cuts labels at 80 bytes; leave room for what gets filled in
			if k:match("^menu_") or k:match("^toggle_") or k:match("^page_") or k:match("^setting_") then
				local limit = if k:match("_help$") or k == "menu_about" then 240 elseif k:match("^setting_") then 68 else 76
				T.truthy(#s <= limit, `{code}.{k} is too long for the menu`)
			end
		end
		for k in lang.text do T.truthy(built.text[k], `{code} has an unknown line {k}`) end
	end
	-- the running mod: the Language button steps en, fr, sp, ge, il and back, and what it says follows
	for _, code in { "fr", "sp", "ge", "il", "en" } do
		menu("vault_drill", "language", "action")
		menu("vault_drill", "close", "action")
		T.logged((require("vault_drill_lang-" .. code).text.vaults_closed))
	end
end)
