-- What surrounds the alarm bypass minigame in the world: noticing that the CCTV footage was destroyed, and after a
-- win, quietening the bank's alarm, sending the police there away and keeping them off until you have left, unless
-- someone outside the bank sees you and calls it in.
local Bypass = {}
Bypass.__index = Bypass

local GRACE = 30 -- seconds without a wanted level after leaving the bank
-- the circle drawn where the police search: radius in metres (the game's own search is 125), seconds on the map
local CIRCLE_RADIUS, CIRCLE_LASTS = 125, 90
local CIRCLE_MIDDLE = 38 -- the darker middle
local CIRCLE_STYLE, CIRCLE_BLUE = vise.joaat("BLIP_STYLE_WAYPOINT"), vise.joaat("COLOR_BLUE")
local DOORWAY = 0.5 -- going back in after less than this outside does not count as coming back
local RETURN_STARS = 2 -- for going back into the bank after the robbery
local WITNESS_MEMORY = 30 -- a wanted level this soon after a witness was busy counts as their report
local FAR = 40 -- metres that count as having left, where the game reports no interior
local NOTICE = 5 -- seconds the warning shows as you leave
local COP = 0xA49E591C -- the police relationship group (Kerosene's research)
local SWEEP = 100 -- metres around the bank cleared of police
local SIGHT = 40 -- metres within which someone outside can see you
Bypass.GRACE = GRACE
-- The heat area left by a quiet robbery: coming back inside AREA metres makes you a suspect, once you have been
-- ARM metres away. It fades after AREA_LASTS seconds.
local AREA, ARM, AREA_LASTS = 40, 55, 600

-- The game's "CCTV FOOTAGE DESTROYED" stat: base, qualifier, owner, unused. Which owner the game counts it
-- under is not documented, so all three candidates are read. (GTA 6 Hash Database names.)
local STAT_OWNERS = { 0x5b5eeffe, 0x25350e5c, 0xb3634b85 } -- story, Jason, Lucia

-- Recorder and server props (Florinida Research Library and Kerosene asset names).
local SERVERS = {
	["0xe5cf894b2a796b36"] = "prop_am_dvr_cctv_02a",
	["0x448f470678b08058"] = "prop_am_ld_bk04_apt_1_server_01a",
	["0x0e1ce2a605967815"] = "prop_am_server_01a",
	["0x8e00e7bd58804666"] = "prop_am_server_02a",
	["0x9db598579d13b77e"] = "prop_am_server_04b",
	["0xdbd931c574195cd2"] = "prop_am_server_05a",
	["0xf15d73c723e9ecea"] = "prop_am_server_06a",
	["0x4d15c5aa9026b3ec"] = "prop_am_server_07a",
	["0x1d76c3a09945f3a7"] = "prop_am_server_small_01a",
}

-- The game's robbery sites that are banks (GTA 6 Hash Database, robbery_locations; jewelers and shops left out).
local BANK_SITES = {
	[0x03aa7058] = true, -- ShoreFront - Ocean Beach
	[0x07b6e194] = true, -- ShoreFront - Downtown
	[0x0c2f516b] = true, -- Fleeca - Peacock Bay
	[0x1566072a] = true, -- Fleeca - Washington Beach
	[0x1dcac6d7] = true, -- Lombank - Ocean Beach
	[0x22c7ce5a] = true, -- Fleeca - Tequesta
	[0x2b180578] = true, -- Fleeca - Ocean Beach
	[0x2b79e9b6] = true, -- ShoreFront - Rockridge
	[0x4e0ef11d] = true, -- Lombank - Ocean Beach
	[0x6f955edd] = true, -- Fleeca - Ocean Beach
	[0x7766a407] = true, -- Fleeca - Key Lento
	[0x7e8e1a62] = true, -- Lombank - Bayside
	[0x9b0e2588] = true, -- Gibson Brothers Bank
	[0x9daaa2f6] = true, -- Lombank - Peacock Bay
	[0xa1eac464] = true, -- ShoreFront - Ambrosia
	[0xa973392d] = true, -- Druthers State Bank
	[0xb23735cd] = true, -- Fleeca - VCIA
	[0xc55cca6c] = true, -- Lombank - Downtown
	[0xe5ca5fc6] = true, -- ShoreFront - Ocean Beach
	[0xe9f95df9] = true, -- Lombank - Ocean Beach
	[0xed362a35] = true, -- ShoreFront - Watson Bay
	[0xf11a988d] = true, -- Fleeca - Downtown
	[0xff95e1f1] = true, -- not in the database: seen in game at Druthers State Bank
}
local VAULT_REACH = 25 -- metres from a mapped bank vault that are certainly that bank
-- Banks by map position, for where the game's site is not one listed above. First from Kerosene's location list.
local BANK_PLACES = {
	{ x = -1392.9, y = 2791.9 }, -- Druthers State Bank
	{ x = -6935.2, y = 281.5 }, -- Gibson Brothers Bank
	{ x = -2694.1, y = -6147.9 }, -- Fleeca, Key Lento
	{ x = 1706.7, y = 1360.8 }, -- Leonida National Bank, Ocean Beach
	{ x = 1751.0, y = 1308.8 }, -- Lombank, Ocean Beach
	{ x = 1629.8, y = 36.8 }, -- Lombank, Vice Beach
	{ x = -525.8, y = -292.9 }, -- Leonida National Bank, Downtown
	{ x = -1111.8, y = -1461.7 }, -- Lombank, Tequesta
	-- the rest: Florinida Research Library, Business-locations.csv, category Bank
	{ x = -1393.4, y = 2803.1 }, -- Druthers State Bank
	{ x = -722.7, y = -179.6 }, -- Fleeca, Downtown
	{ x = -2685.3, y = -6152.2 }, -- Fleeca, Key Lento
	{ x = 1679.6, y = 57.4 }, -- Fleeca, Ocean Beach
	{ x = 1796.3, y = 507.1 }, -- Fleeca, Ocean Beach
	{ x = -1263.5, y = -1698.5 }, -- Fleeca, Peacock Bay
	{ x = -942.8, y = -1104.8 }, -- Fleeca, Tequesta
	{ x = -1726.4, y = -487.0 }, -- Fleeca, VCIA
	{ x = 1500.1, y = 1811.9 }, -- Fleeca, Washington Beach
	{ x = -6933.6, y = 269.8 }, -- Gibson Brothers Bank
	{ x = -346.7, y = 1613.9 }, -- Lombank, Bayside
	{ x = -585.5, y = -309.5 }, -- Lombank, Downtown
	{ x = 1410.4, y = 354.2 }, -- Lombank, Ocean Beach
	{ x = 1655.3, y = 32.9 }, -- Lombank, Ocean Beach
	{ x = 1745.5, y = 1317.1 }, -- Lombank, Ocean Beach
	{ x = -1317.5, y = -1802.9 }, -- Lombank, Peacock Bay
	{ x = -2761.6, y = 4373.2 }, -- ShoreFront, Ambrosia
	{ x = -761.8, y = -228.4 }, -- ShoreFront, Downtown
	{ x = 1621.4, y = 231.4 }, -- ShoreFront, Ocean Beach
	{ x = 1766.4, y = 1144.7 }, -- ShoreFront, Ocean Beach
	{ x = -1354.7, y = 801.4 }, -- ShoreFront, Rockridge
	{ x = -5055.2, y = -3273.2 }, -- ShoreFront, Watson Bay
	{ x = -940.5, y = -1249.0 }, -- Sinfrontera National Bank
}
local PLACE_REACH = 35 -- metres
-- The game's own "police sent to a place, suspect unknown" response. SEARCH_TYPE was read from the game while its
-- blue search area was showing with no stars. The other values the call takes are not known, so they are tried in
-- turn until the game accepts them (self.search).
local SEARCH_TYPE = 1533223899

function Bypass.new(native)
	return setmetatable({ native = native, t = 0, count = nil, server = nil, dead = {}, guard = nil }, Bypass)
end

local function send(self, p, x: number, y: number, z: number, set): boolean
	local result = self.native("LAW::_CREATE_LAW_DISPATCH_RESPONSE_FOR_COORDS", "h,v3,i32,i32,u32,i32,b->i32",
		p, x, y, z, set[1], set[2], SEARCH_TYPE, set[3], set[4])
	if type(result) ~= "number" or result == -1 then return false end
	vise.log(`[vault_drill] police search accepted: {set[1]},{set[2]},{set[3]},{set[4]} returned {result}`)
	return true
end

-- Sends the police to search around (x, y, z) without telling them who to look for.
function Bypass:dispatch(p, x: number, y: number, z: number): boolean
	if self.search and send(self, p, x, y, z, self.search) then return true end
	for _, a in { 0, 1, 2, 3, 4 } do
		for _, units in { 0, 1, 2, 4 } do
			for _, extra in { 0, 1, -1 } do
				for _, flag in { false, true } do
					local set = { a, units, extra, flag }
					if send(self, p, x, y, z, set) then
						self.search = set
						return true
					end
				end
			end
		end
	end
	vise.log(`[vault_drill] police search refused at {math.floor(x)},{math.floor(y)}`)
	return false
end
local function closest(self, model: string, x: number, y: number, z: number, radius: number)
	local ent = self.native("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h", x, y, z, radius, model,
		"0x0000000000000000", false)
	return if ent and vise.native.handle_valid(ent) then ent else nil
end

local function near(a, x: number, y: number, range: number): boolean
	return a ~= nil and math.sqrt((x - a.x) ^ 2 + (y - a.y) ^ 2) < range
end

-- "No thanks", a win or a loss: not offered again in this security room until you have been well away.
function Bypass:done(x: number, y: number)
	self.finished = { x = x, y = y }
end

-- Whether the player is inside a bank: indoors, and either by one of the mapped vaults (vaults) or with a bank as
-- the nearest robbery site.
function Bypass:in_bank(p, x: number, y: number, z: number, vaults): boolean
	if (self.native("INTERIOR::GET_INTERIOR_FROM_ENTITY", "h->i32", p) or 0) == 0 then return false end
	for _, v in vaults or {} do
		if near(v, x, y, VAULT_REACH) and math.abs(z - v.z) < 6 then return true end
	end
	for _, b in BANK_PLACES do
		if near(b, x, y, PLACE_REACH) then return true end
	end
	local site = self.native("SCRIPT::_GET_NEAREST_ROBBERY_SITE", "v3,f32,b,b->u32", x, y, z, 30.0, false, false)
	if type(site) == "number" and BANK_SITES[site] then return true end
	if site ~= self.refused then -- once per place, so a bank missing from the list can be found in the log
		self.refused = site
		vise.log(string.format("[vault_drill] not a bank here (robbery site 0x%08x), no alarm bypass", site or 0))
	end
	return false
end

-- Whether the bypass can be had here without destroying footage: at a bank's server rack, or at a security room the
-- player marked by hand.
function Bypass:security_room(p, x: number, y: number, z: number, marks, vaults): boolean
	if self.finished then
		if near(self.finished, x, y, 60) then return false end
		self.finished = nil
	end
	for _, m in marks do
		if near(m, x, y, 2.5) and math.abs(z - m.z) < 2 then return self:in_bank(p, x, y, z, vaults) end
	end
	return self.rack == true and self:in_bank(p, x, y, z, vaults)
end

local function interior(self, p): number
	return self.native("INTERIOR::GET_INTERIOR_FROM_ENTITY", "h->i32", p) or 0
end

local function stat_total(self): number?
	local total = nil
	for _, owner in STAT_OWNERS do
		local key, out = buffer.create(16), buffer.create(16)
		buffer.writeu32(key, 0, 0x5534050d) -- destroyed
		buffer.writeu32(key, 4, 0x1d793667) -- cctv
		buffer.writeu32(key, 8, owner)
		buffer.writeu32(key, 12, 0xffffffff)
		if self.native("STATS::STAT_ID_IS_VALID", "buf->b", key) == true
			and self.native("STATS::STAT_ID_GET_INT", "buf,buf->b", key, out) == true then
			total = (total or 0) + buffer.readi32(out, 0)
		end
	end
	return total
end

local function remove_area(self)
	self.area = nil
end

-- The police neither notice the player nor get sent after them.
local function shield(self, p)
	if self.ignoring then return end
	self.ignoring = { p = p }
	self.native("PLAYER::SET_POLICE_IGNORE_PLAYER", "h,b->", p, true)
	self.native("PLAYER::SET_DISPATCH_COPS_FOR_PLAYER", "h,b->", p, false)
	vise.log("[vault_drill] police ignore the player")
end

function Bypass:stop_ignoring()
	if not self.ignoring then return end
	self.native("PLAYER::SET_POLICE_IGNORE_PLAYER", "h,b->", self.ignoring.p, false)
	self.native("PLAYER::SET_DISPATCH_COPS_FOR_PLAYER", "h,b->", self.ignoring.p, true)
	self.ignoring = nil
	vise.log("[vault_drill] police notice the player again")
end

local function remove_circle(self)
	if not self.circle then return end
	for _, id in self.circle.ids do
		local ref = buffer.create(4) -- the game takes the blip's number by reference
		buffer.writei32(ref, 0, id)
		self.native("MAP::REMOVE_BLIP", "buf->", ref)
	end
	if self.circle.text then pcall(function() (vise :: any).gameui.text_key_release(self.circle.text) end) end
	self.circle = nil
end

-- The game's key for words of our own, to name a blip with. Nil where VISE cannot make one.
local function text_key(words: string?): number?
	if not words then return nil end
	local ok, key = pcall(function() return (vise :: any).gameui.text_key(words) end)
	if ok and type(key) == "number" and key ~= 0 then return key end
	vise.log("[vault_drill] no text for the map marker: " .. tostring(key))
	return nil
end

-- Police sent to the bank, knowing nothing about the player, and a blue circle there on the map. The circle is the
-- mod's own: the game only draws its search area around a wanted player, never at a place (checked in game 2026-12-29).
local function call_police(self, p, x: number, y: number, z: number)
	self:dispatch(p, x, y, z)
	remove_circle(self)
	local circle = { ids = {}, left = CIRCLE_LASTS, text = text_key(self.marker_text and self.marker_text()) }
	-- as the game's own looks: a see-through circle with a stronger middle. Drawn twice over, the big one is darker.
	for _, radius in { CIRCLE_RADIUS, CIRCLE_RADIUS, CIRCLE_MIDDLE } do
		local id = self.native("MAP::BLIP_ADD_FOR_RADIUS", "u32,v3,f32,b->i32", CIRCLE_STYLE, x, y, z, radius, false)
		if type(id) == "number" and id ~= 0 then
			self.native("MAP::_BLIP_OVERRIDE_COLOUR", "i32,b,u32->b", id, true, CIRCLE_BLUE)
			if circle.text then self.native("MAP::_BLIP_SET_TEXT_BY_HASH", "i32,u32->", id, circle.text) end
			table.insert(circle.ids, id)
		end
	end
	if #circle.ids == 0 then vise.log("[vault_drill] the game made no circle on the map") end
	self.circle = circle
end

function Bypass:remove_circle()
	remove_circle(self)
end
-- Forgets the last reading, so loading a save does not look like destroying footage.
function Bypass:reset()
	self.count, self.server = nil, nil
	self.guard, self.quiet = nil, nil -- dying or loading a save ends the robbery
	remove_circle(self)
	remove_area(self)
	self:stop_ignoring()
end

-- Call a few times a second. True when the footage has just been destroyed. look(dx...) returns what is ahead.
function Bypass:watch(p, look): boolean
	local found = false
	local count = stat_total(self)
	if count then
		if self.count and count > self.count then
			vise.log(`[vault_drill] CCTV footage stat rose to {count}`)
			found = true
		end
		self.count = count
	end
	-- the stat may not count in every bank, so a damaged recorder or server in front of you counts too
	local ent = look(p)
	self.rack = false -- a server rack right in front of you, this time round
	if ent then
		local model = self.native("ENTITY::GET_ENTITY_MODEL", "h->u64", ent)
		local name = type(model) == "string" and SERVERS[model:lower()]
		self.rack = name ~= nil and name ~= false and name:find("_server_") ~= nil
		if name and not self.dead[ent] and (not self.server or self.server.ent ~= ent) then
			self.server = { ent = ent, name = name, health = self.native("ENTITY::GET_ENTITY_HEALTH", "h->i32", ent) or 0 }
			vise.log(`[vault_drill] looking at {name}`)
		end
	end
	local s = self.server
	if s then
		local gone = not vise.native.handle_valid(s.ent)
			or self.native("ENTITY::DOES_ENTITY_EXIST", "h->b", s.ent) == false
		local hit = not gone and (self.native("ENTITY::_HAS_ENTITY_BEEN_DAMAGED_BY_ANY_ENTITY", "h->b", s.ent) == true
			or (self.native("ENTITY::GET_ENTITY_HEALTH", "h->i32", s.ent) or 0) < s.health)
		if hit then
			vise.log(`[vault_drill] {s.name} damaged`)
			self.dead[s.ent] = true
			self.server = nil
			found = true
		end
	end
	return found
end

-- Stops the alarm of the robbery site around (x, y, z). The game only offers a reset of the whole site.
local function quiet_alarm(self, x: number, y: number, z: number)
	local site = self.native("SCRIPT::_GET_NEAREST_ROBBERY_SITE", "v3,f32,b,b->u32", x, y, z, 60.0, false, false)
	if type(site) ~= "number" or site == 0 then -- 0 would reset every loaded site
		vise.log("[vault_drill] no robbery site found here, no alarm to reset")
		return
	end
	self.native("SCRIPT::_FORCE_RESET_ROBBERY_SITE", "u32,b,b,b->", site, false, false, false)
	vise.log(string.format("[vault_drill] reset robbery site 0x%08x", site))
end

local function wanted(self, p): number
	return self.native("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", p) or 0
end

local function clear_wanted(self, p)
	self.native("PLAYER::CLEAR_PLAYER_WANTED_LEVEL", "h->", p)
end

-- Every ped (kind 0) or vehicle (kind 1) the game has loaded.
local function loaded(self, kind: number): { string }
	local out = {}
	local count = self.native("VISE::_POOL_SNAPSHOT", "i32->i32", kind)
	for i = 0, (if type(count) == "number" then count else 0) - 1 do
		local ent = self.native("VISE::_POOL_SNAPSHOT_AT", "i32,i32->h", kind, i)
		if ent and vise.native.handle_valid(ent) then table.insert(out, ent) end
	end
	return out
end

local function within(self, ent, x: number, y: number, range: number): boolean
	local ex, ey = self.native("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ent, true)
	return type(ex) == "number" and (ex - x) ^ 2 + (ey - y) ^ 2 < range * range
end

local function is_cop(self, ped): boolean
	return self.native("PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", ped) == COP
end

local function delete(self, ent, kind: string)
	self.native("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", ent, true, true)
	local ref = buffer.create(16)
	buffer.copy(ref, 0, buffer.fromstring(ent))
	self.native(kind, "buf->", ref)
end

-- Removes the police and their vehicles around the bank at (x, y), but never what the player last drove.
local function clear_police(self, p, x: number, y: number)
	local officers, cars = 0, 0
	for _, ped in loaded(self, 0) do
		if ped ~= p and is_cop(self, ped) and within(self, ped, x, y, SWEEP) then
			delete(self, ped, "PED::DELETE_PED")
			officers += 1
		end
	end
	local mine = self.native("PLAYER::GET_PLAYERS_LAST_VEHICLE", "->h")
	for _, car in loaded(self, 1) do
		if car ~= mine and self.native("VEHICLE::_IS_LAW_ENFORCEMENT_VEHICLE", "h->b", car) == true
			and within(self, car, x, y, SWEEP) then
			delete(self, car, "VEHICLE::DELETE_VEHICLE")
			cars += 1
		end
	end
	if officers + cars > 0 then vise.log(`[vault_drill] removed {officers} police and {cars} police vehicles`) end
end

-- Someone who is not in the bank and can see the player. People inside the bank do not count.
local function seen_from_outside(self, p, x: number, y: number, bank: number): boolean
	for _, ped in loaded(self, 0) do
		if ped ~= p and within(self, ped, x, y, SIGHT) and not is_cop(self, ped)
			and self.native("PED::IS_PED_HUMAN", "h->b", ped) == true
			and self.native("ENTITY::IS_ENTITY_DEAD", "h->b", ped) ~= true
			and (bank == 0 or interior(self, ped) ~= bank)
			and self.native("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY", "h,h,b,b->b", ped, p, false, false) == true then
			return true
		end
	end
	return false
end

-- A heist with stars showing, or a vault drilled, ends in a police search. A quiet one with neither ends in nothing.
function Bypass:success(p, x: number, y: number, z: number, reset_alarm: boolean)
	if reset_alarm then quiet_alarm(self, x, y, z) end
	local had = wanted(self, p)
	clear_wanted(self, p)
	self.quiet = { x = x, y = y, z = z } -- the alarm is out of action at this bank
	self.guard = { x = x, y = y, z = z, interior = interior(self, p), left = GRACE, witness = 0, stars = had }
	shield(self, p) -- until they leave the bank
	clear_police(self, p, x, y)
	if self.end_heat then self.end_heat() end
end

-- The vault was drilled after the bypass was won.
function Bypass:drilled(p, x: number, y: number, level: number)
	if not self:alarm_off(x, y) then return end
	if not self.guard then -- back again after the protection ended
		local q = self.quiet
		self.guard = { x = q.x, y = q.y, z = q.z, interior = interior(self, p), left = GRACE, witness = 0, stars = 0 }
	end
	self.guard.level = level
end

-- Whether going back into the bank is punished: the "return_stars" switch.
local function returns(self): boolean
	return self.return_stars == nil or self.return_stars() == true
end

-- Whether the player has left the bank the guard is at.
local function outside(self, p, x: number, y: number, g): boolean
	if g.interior ~= 0 then return interior(self, p) ~= g.interior end
	return math.sqrt((x - g.x) ^ 2 + (y - g.y) ^ 2) > FAR
end

local function come_back(self, p, x: number, y: number, stars: number): string
	self.quiet = nil
	clear_police(self, p, x, y) -- nobody on the spot to know them: the stars start as a search of the area
	self.native("PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", p, stars)
	return "suspect"
end

-- What the police remember once they have been called: going back into the bank is noticed, and after a robbery that was
-- drilled or had stars, so is going back near it once you have been away.
local function add_area(self, g, near_too: boolean)
	self.area = { x = g.x, y = g.y, interior = g.interior, near_too = near_too, left = AREA_LASTS, armed = false }
end

local function tend_area(self, p, x: number, y: number, dt: number): string?
	local a = self.area
	a.left -= dt
	local away = math.sqrt((x - a.x) ^ 2 + (y - a.y) ^ 2)
	if a.left <= 0 then
		remove_area(self)
	elseif returns(self) and (not outside(self, p, x, y, a) or (a.near_too and a.armed and away <= AREA)) then
		remove_area(self)
		return come_back(self, p, x, y, RETURN_STARS)
	elseif away > ARM then
		a.armed = true
	end
	return nil
end

function Bypass:active(): boolean
	return self.guard ~= nil
end

-- Whether drilling here cannot set off the alarm: the bypass was won at this bank.
function Bypass:alarm_off(x: number, y: number): boolean
	return self.guard ~= nil or near(self.quiet, x, y, 60)
end

-- Every tick while protected. Returns a message when the protection ends, and nil otherwise. Messages are keys into the language file.
function Bypass:tend(p, x: number, y: number, z: number, dt: number): string?
	if self.quiet and not near(self.quiet, x, y, 150) and not self.guard then self.quiet = nil end

	if self.circle then
		self.circle.left -= dt
		if self.circle.left <= 0 then remove_circle(self) end
	end
	local g = self.guard
	if not g then
		return if self.area then tend_area(self, p, x, y, dt) else nil
	end
	if self.native("LAW::ARE_WITNESSES_ACTIVE", "h->b", p) == true and seen_from_outside(self, p, x, y, g.interior) then
		if g.witness <= 0 then vise.log("[vault_drill] a witness outside the bank is busy") end
		g.witness = WITNESS_MEMORY
	else
		g.witness -= dt
	end
	local stars = wanted(self, p)
	if stars > 0 then
		if g.witness > 0 then
			self.guard = nil
			self:stop_ignoring()
			return "witness"
		end
		clear_wanted(self, p)
	end
	-- with the switch off, once you have left, the 30 seconds run on wherever you go
	if not (g.out and not returns(self)) and not outside(self, p, x, y, g) then
		-- back inside before the police were due: they are waiting for you
		if g.out and GRACE - g.left >= DOORWAY then
			self.guard = nil
			return come_back(self, p, x, y, math.max(RETURN_STARS, g.stars))
		end
		shield(self, p)
		g.sweep = (g.sweep or 2) - dt
		if g.sweep <= 0 then -- more may have arrived since
			g.sweep = 2
			clear_police(self, p, g.x, g.y)
		end
		return nil
	end
	g.out = true
	self:stop_ignoring()
	if not g.told then -- once a robbery
		g.told, g.notice = true, NOTICE
		if self.end_heat then self.end_heat() end -- heat raised since the win
	end
	g.notice -= dt
	g.left -= dt
	if g.left <= 0 then
		self.guard = nil
		local level = math.max(g.level or 0, g.stars)
		-- the police are always called to the bank, knowing nothing about you; only a robbery that was drilled or had
		-- stars also leaves the area that makes you a suspect for going back
		call_police(self, p, g.x, g.y, g.z)
		add_area(self, g, level > 0)
		return "police_searching"
	end	return nil
end

-- The warning shown bottom centre for a few seconds as you leave.
function Bypass:warning(): number?
	local g = self.guard
	if not g or not g.out or (g.notice or 0) <= 0 then return nil end
	return math.ceil(g.left)
end

return Bypass
