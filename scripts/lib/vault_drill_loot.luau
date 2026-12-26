-- Loot for vaults the game leaves empty (the small banks): the game's own cash props on the cart and in deposit
-- boxes you shoot open. The mod only places them: picking up and bagging is left to the game.
local Loot = {}
Loot.__index = Loot

local NULL = "0x0000000000000000"
local CART = "0x084638FBEBC5B0B0" -- prop_am_cart_medical_01a, the "tray"
local BOXES = {
	{ model = "0xA46BCC5B8CC063F4" }, -- prop_am_safety_deposit_box_02a (large)
	{ model = "0xE4A78CEC641A1112" }, -- prop_am_safety_deposit_box_01a (small)
}
-- The "rob_vault_strap" props are ratchet straps, not money.
-- Marked bills (the cart gets only these) and loose cash are models a big vault was logged holding.
local MARKED = { "prop_am_com_cash_strap_bagged_01a", "prop_am_com_cash_strap_bagged_01b" }
local LOOSE = { "prop_am_com_cash_envelope_pocket_01b", "prop_am_com_cash_pile_pocket_01f" }
local JEWELLERY = { "prop_am_com_gems_bagged_01a", "prop_am_jewel_ring_01c", "prop_am_jewel_necklace_01a",
	"prop_am_jewel_bracelet_01a", "prop_am_jewel_watch_01a" }
local BOXED = { MARKED, LOOSE, JEWELLERY } -- each box item is one of these at random
-- Names tried against what a big vault holds, so its log lines can be read.
local NAMES = {
	"prop_am_com_cash_bundle_01e", "prop_am_com_cash_bundle_bagged_01d",
	"prop_am_com_cash_bundle_bagged_01f", "prop_am_com_cash_bundle_bagged_01g",
	"prop_am_com_cash_bundle_bagged_01h", "prop_am_com_cash_bundle_bagged_01i",
	"prop_am_com_cash_envelope_pocket_01b", "prop_am_com_cash_pile_pocket_01d",
	"prop_am_com_cash_pile_pocket_01e", "prop_am_com_cash_pile_pocket_01f",
	"prop_am_com_cash_pile_used_01a", "prop_am_com_cash_pile_used_01b",
	"prop_am_com_cash_pile_used_02b", "prop_am_com_cash_pile_used_03b",
	"prop_am_com_cash_pile_used_04a", "prop_am_com_cash_pile_used_04b",
	"prop_am_com_cash_roll_pocket_01b", "prop_am_com_cash_strap_bagged_01a",
	"prop_am_com_cash_strap_bagged_02a", "prop_am_com_cash_strap_bagged_03a",
	"prop_am_com_cash_strap_bagged_04a",
	"prop_am_rob_vault_trolley_01a", "prop_am_rob_vault_practice_01a", "prop_am_rob_vault_practice_01c",
	"prop_am_ld_mission_dyepack_01a", "prop_am_com_jewelrybag_01a", "prop_am_jewellery_bag_01a",
	"prop_am_cs_jewel_tray_01a", "prop_am_cs_jewel_bracelet_01a", "prop_am_com_gems_bagged_01a",
	"prop_am_com_bearerbonds_01a", "prop_am_excon_gold_bar_01a", "prop_am_com_cash_pile_pocket_01a",
	"prop_am_com_cash_pile_pocket_01c", "prop_am_com_cash_pile_pocket_02a", "prop_am_com_cash_roll_pocket_01a",
	"prop_am_com_cash_envelope_pocket_01a" }
local MAX_BOXES, MAX_ITEMS, REACH = 24, 96, 8
-- Places on the cart top, as fractions of its length and width. Past eight, a second layer goes on the first.
local SPOTS = { { 0.2, 0.3 }, { 0.4, 0.3 }, { 0.6, 0.3 }, { 0.8, 0.3 }, { 0.2, 0.7 }, { 0.4, 0.7 }, { 0.6, 0.7 }, { 0.8, 0.7 } }

function Loot.new(native)
	return setmetatable({ native = native, items = {}, surveyed = {}, done = {}, carts = {}, box_chance = 1, cart_stacks = 8 }, Loot)
end

function Loot:closest(model: string, x: number, y: number, z: number, radius: number)
	local ent = self.native("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h", x, y, z, radius, model, NULL, false)
	return if ent and vise.native.handle_valid(ent) then ent else nil
end

-- Carts and boxes are part of the building, and the game's closest-object search does not return those. So
-- cast a fan of rays all round the player and keep what they touch. Spread over frames.
function Loot:sweep(ped, x: number, y: number, z: number)
	local found, seen, asked = {}, {}, 0
	local hit, pos, normal, out = buffer.create(64), buffer.create(64), buffer.create(64), buffer.create(16)
	for degrees = 0, 357, 3 do
		local dx, dy = math.sin(math.rad(degrees)) * REACH, math.cos(math.rad(degrees)) * REACH
		for step = 0, 20 do
			asked += 1
			if asked % 80 == 0 then vise.wait(0) end
			-- flags 30: things only, not walls and floors
			local probe = self.native("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE",
				"v3,v3,i32,h,i32->i32", x, y, z, x + dx, y + dy, z - 4 + step * 0.3, 30, ped, 4)
			if not probe or probe == 0 then continue end
			buffer.fill(hit, 0, 0)
			self.native("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->i32", probe, hit, pos, normal, out, false)
			local ent = buffer.tostring(out)
			if buffer.readi32(hit, 0) == 0 or seen[ent] or not vise.native.handle_valid(ent) then continue end
			seen[ent] = true
			local model = self.native("ENTITY::GET_ENTITY_MODEL", "h->u64", ent)
			if type(model) ~= "string" then continue end
			local short = model:sub(-8):upper()
			found[short] = found[short] or {}
			local ex, ey, ez = self.native("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ent, true)
			if ex and #found[short] < MAX_BOXES then table.insert(found[short], { ent = ent, model = model, x = ex, y = ey, z = ez }) end
		end
	end
	return found
end

-- A model's two box corners, and the spacing of x, y, z in them.
function Loot:dimensions(model: string)
	local low, high = buffer.create(24), buffer.create(24)
	self.native("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", model, low, high)
	-- the game may pack x, y, z every 4 bytes or give each 8: a padded layout leaves bytes 4..7 empty
	local step = if buffer.readf32(low, 4) == 0 and buffer.readf32(high, 4) == 0 then 8 else 4
	return low, high, step
end

-- A point in an object's own space: across its box (0.5 = middle) in each direction.
function Loot:point(ent, model: string, fx: number, fy: number, fz: number, fallback_up: number)
	local low, high, step = self:dimensions(model)
	local function across(at, f)
		return buffer.readf32(low, at) + (buffer.readf32(high, at) - buffer.readf32(low, at)) * f
	end
	local ox, oy, oz = across(0, fx), across(step, fy), across(2 * step, fz)
	if buffer.readf32(high, 2 * step) == buffer.readf32(low, 2 * step) then ox, oy, oz = 0, 0, fallback_up end
	return self.native("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", ent, ox, oy, oz)
end

function Loot:add(owner: string, models: { string }, x: number?, y: number?, z: number?, box)
	if not x or #self.items >= MAX_ITEMS then return end
	local name = models[math.random(#models)]
	table.insert(self.items, { owner = owner, name = name, x = x, y = y, z = z, box = box, age = 0,
		model = vise.mm3_64(name) })
end

-- Logs each kind of thing found in a vault the game fills itself, once, to show which loot it really uses.
function Loot:survey(ped, x: number, y: number, z: number)
	local names = {}
	for _, list in { NAMES, MARKED, LOOSE, JEWELLERY } do
		for _, name in list do names[vise.mm3_64(name):sub(-8):upper()] = name end
	end
	for short, things in self:sweep(ped, x, y, z) do
		if not self.surveyed[short] and things[1] then
			self.surveyed[short] = true
			vise.log(`[vault_drill] big vault holds {#things}x {things[1].model} {names[short] or "?"}`)
		end
	end
end

-- Plans the loot for a vault from what can be seen around the player. Returns how many things will be put there.
function Loot:stock(owner: string, ped, x: number, y: number, z: number): number
	local before = #self.items
	self.ped = ped
	local seen = self:sweep(ped, x, y, z)
	-- called again until the cart is in view, so remember what already has loot
	local done = self.done[owner] or {}
	self.done[owner] = done
	local carts = seen[CART:sub(-8)] or {}
	vise.log(`[vault_drill] loot search: {#carts} carts`)
	for _, cart in carts do
		if done[cart.ent] then continue end
		done[cart.ent], self.carts[owner] = true, true
		local low, high, step = self:dimensions(vise.mm3_64(MARKED[1]))
		local thick = buffer.readf32(high, 2 * step) - buffer.readf32(low, 2 * step)
		thick = if thick > 0 then math.clamp(thick, 0.02, 0.08) else 0.04
		-- added top first: items spawn from the end of the list, so the lower layer is put down first
		for n = math.min(self.cart_stacks, 2 * #SPOTS), 1, -1 do
			local spot = SPOTS[(n - 1) % #SPOTS + 1]
			local px, py, pz = self:point(cart.ent, CART, spot[1], spot[2], 1, 0.9)
			if pz then self:add(owner, MARKED, px, py, pz + (n - 1) // #SPOTS * thick) end
		end
	end
	for _, box in BOXES do
		local boxes = seen[box.model:sub(-8)] or {}
		vise.log(`[vault_drill] loot search: {#boxes} boxes of {box.model}`)
		for _, found in boxes do
			if done[found.ent] then continue end
			done[found.ent] = true
			local health = self.native("ENTITY::GET_ENTITY_HEALTH", "h->i32", found.ent)
			local shared = { ent = found.ent, model = box.model, health = health }
			if math.random() >= self.box_chance then continue end -- an empty box
			local items = math.random(1, 2)
			for n = 1, items do
				local px, py, pz = self:point(found.ent, box.model, n / (items + 1), 0.5, 0.35, 0.05)
				self:add(owner, BOXED[math.random(#BOXED)], px, py, pz, shared)
			end
		end
	end
	return #self.items - before
end

-- How far to move a box's loot so it sits at its door: the side face nearest you as you shoot it.
function Loot:front(box): (number, number)
	local px, py = self.native("ENTITY::GET_ENTITY_COORDS", "h,b->v3", self.ped, true)
	local cx, cy = self:point(box.ent, box.model, 0.5, 0.5, 0.5, 0)
	if not px or not cx then return 0, 0 end
	local bx, by, best = 0, 0, math.huge
	for _, face in { { 0, 0.5 }, { 1, 0.5 }, { 0.5, 0 }, { 0.5, 1 } } do
		local x, y = self:point(box.ent, box.model, face[1], face[2], 0.5, 0)
		local away = if x then (x - px) ^ 2 + (y - py) ^ 2 else math.huge
		if away < best then bx, by, best = x - cx, y - cy, away end
	end
	local length = math.sqrt(bx ^ 2 + by ^ 2)
	if length == 0 then return 0, 0 end
	local scale = (length + 0.02) / length -- further in and some cannot be picked up
	return bx * scale, by * scale
end

-- A box keeps its loot until it has been shot open.
function Loot:open(box): boolean
	if box.open then return true end
	local health = self.native("ENTITY::GET_ENTITY_HEALTH", "h->i32", box.ent)
	box.open = self.native("ENTITY::DOES_ENTITY_EXIST", "h->b", box.ent) == false
		or (health ~= nil and box.health ~= nil and health < box.health)
		or self.native("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ANY_PED", "h,b,b->b", box.ent, false, false) == true
	-- the box's solid shape keeps the game from targeting what is inside it
	if box.open and vise.native.handle_valid(box.ent) then
		box.dx, box.dy = self:front(box)
		self.native("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", box.ent, false, false)
		vise.log("[vault_drill] box shot open")
	end
	return box.open
end

-- Spawns one waiting item and picks up the handles of those already asked for. Things in a box wait until it
-- has been shot open.
function Loot:spawn(dt: number)
	local sent = false
	for i = #self.items, 1, -1 do
		local item = self.items[i]
		if item.ent then continue end
		if item.sent then
			item.age += dt
			local ent = self:closest(item.model, item.x, item.y, item.z, 0.1)
			for _, other in self.items do
				if ent and other.ent == ent then ent = nil end
			end
			item.ent = ent
			if ent then
				-- a spawned prop is only scenery until the game is told it can be looted
				self.native("ENTITY::_REGISTER_LOOTABLE_ENTITY", "h->", item.ent)
			elseif item.age > 8 then
				vise.log(`[vault_drill] {item.name} never appeared (spawn asked: {item.sent})`)
				table.remove(self.items, i)
			end
		elseif not sent and (not item.box or self:open(item.box)) then
			sent = true
			if item.box then item.x, item.y = item.x + (item.box.dx or 0), item.y + (item.box.dy or 0) end
			item.sent = (self.native("VISE::_CREATE_OBJECT", "u64,v3,b->i32", item.model, item.x, item.y, item.z, false) or 0) ~= 0
		end
	end
end

-- Removes what is left of one vault's loot, or of all of it. Anything moved from where it was put is yours.
function Loot:clear(owner: string?)
	if owner then
		self.done[owner], self.carts[owner] = nil, nil
	else
		self.done, self.carts = {}, {}
	end
	for i = #self.items, 1, -1 do
		local item = self.items[i]
		if owner and item.owner ~= owner then continue end
		if item.ent then
			local x, y, z = self.native("ENTITY::GET_ENTITY_COORDS", "h,b->v3", item.ent, true)
			if x and math.sqrt((x - item.x) ^ 2 + (y - item.y) ^ 2 + (z - item.z) ^ 2) < 1.5 then
				self.native("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(item.ent))
			end
		end
		table.remove(self.items, i)
	end
end

return Loot
