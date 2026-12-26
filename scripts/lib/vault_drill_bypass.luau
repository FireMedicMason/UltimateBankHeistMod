-- What surrounds the alarm bypass minigame in the world: noticing that the CCTV footage was destroyed, and after a
-- win, quietening the bank's alarm and keeping the police off until you are away or a witness calls it in.
local Bypass = {}
Bypass.__index = Bypass

local GRACE = 30 -- seconds without a wanted level after leaving the bank
local WITNESS_MEMORY = 30 -- a wanted level this soon after a witness was busy counts as their report
local FAR = 40 -- metres that count as having left, where the game reports no interior
local NOTICE = 5 -- seconds the warning shows as you leave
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

-- Whether the bypass can be had here without destroying footage: at a bank's server rack, or at a security room the
-- player marked by hand.
function Bypass:security_room(p, x: number, y: number, z: number, marks): boolean
	if self.finished then
		if near(self.finished, x, y, 60) then return false end
		self.finished = nil
	end
	for _, m in marks do
		if near(m, x, y, 2.5) and math.abs(z - m.z) < 2 then return true end
	end
	if not self.rack then return false end
	if (self.native("INTERIOR::GET_INTERIOR_FROM_ENTITY", "h->i32", p) or 0) == 0 then return false end
	local site = self.native("SCRIPT::_GET_NEAREST_ROBBERY_SITE", "v3,f32,b,b->u32", x, y, z, 60.0, false, false)
	return type(site) == "number" and site ~= 0 -- not a police station or a shop counter elsewhere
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

-- The drill alarm went off at (x, y).
function Bypass:tripped(x: number, y: number)
	self.alarm = { x = x, y = y }
end

function Bypass:stop_ignoring()
	if not self.ignoring then return end
	self.native("PLAYER::SET_POLICE_IGNORE_PLAYER", "h,b->", self.ignoring.p, false)
	self.ignoring = nil
	vise.log("[vault_drill] police notice the player again")
end

-- Forgets the last reading, so loading a save does not look like destroying footage.
function Bypass:reset()
	self.count, self.server = nil, nil
	self.guard, self.quiet = nil, nil -- dying or loading a save ends the robbery
	remove_area(self)
	self.alarm = nil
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

-- A heist with stars showing, or a vault drilled, ends in a police search. A quiet one with neither ends in nothing.
function Bypass:success(p, x: number, y: number, z: number, reset_alarm: boolean)
	if reset_alarm then quiet_alarm(self, x, y, z) end
	local had = wanted(self, p)
	clear_wanted(self, p)
	self.quiet = { x = x, y = y, z = z } -- the alarm is out of action at this bank
	self.guard = { x = x, y = y, z = z, interior = interior(self, p), left = GRACE, witness = 0, stars = had }
	if near(self.alarm, x, y, 60) then
		self.alarm = nil
		self.ignoring = { p = p } -- until they leave the bank
		self.native("PLAYER::SET_POLICE_IGNORE_PLAYER", "h,b->", p, true)
		vise.log("[vault_drill] police ignore the player")
	end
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

local function add_area(self, p, x: number, y: number, z: number, level: number)
	self.area = { x = x, y = y, level = level, left = AREA_LASTS, armed = false }
	self:dispatch(p, x, y, z)
end

local function tend_area(self, p, x: number, y: number, dt: number): string?
	local a = self.area
	a.left -= dt
	local away = math.sqrt((x - a.x) ^ 2 + (y - a.y) ^ 2)
	if a.left <= 0 then
		remove_area(self)
	elseif away > ARM then
		a.armed = true
	elseif a.armed and away <= AREA then
		self.native("PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", p, a.level)
		remove_area(self)
		return "suspect"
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

	if self.alarm and not near(self.alarm, x, y, 150) and wanted(self, p) == 0 then self.alarm = nil end

	local g = self.guard
	if not g then
		return if self.area then tend_area(self, p, x, y, dt) else nil
	end
	if self.native("LAW::ARE_WITNESSES_ACTIVE", "h->b", p) == true then
		if g.witness <= 0 then vise.log("[vault_drill] a witness is busy") end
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
	local out
	if g.interior ~= 0 then
		out = interior(self, p) ~= g.interior
	else
		out = math.sqrt((x - g.x) ^ 2 + (y - g.y) ^ 2) > FAR
	end
	if not out then
		g.left, g.out = GRACE, false
		return nil
	end
	g.out = true
	self:stop_ignoring()
	if not g.told then g.told, g.notice = true, NOTICE end -- once a robbery
	g.notice -= dt
	g.left -= dt
	if g.left <= 0 then
		self.guard = nil
		local level = math.max(g.level or 0, g.stars)
		if level <= 0 then return "protection_ended" end
		add_area(self, p, g.x, g.y, g.z, level)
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
