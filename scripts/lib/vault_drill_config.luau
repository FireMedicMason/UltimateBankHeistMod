-- Everything you can tune. The in-game menu changes SETTINGS; edit this file for the rest.
local Config = {}

-- name, default, min, max, whole number. Their menu labels are in vault_drill_lang.luau.
Config.SETTINGS = {
	{ "drill_seconds", 30, 1, 180, false },
	{ "zone", 0.35, 0.05, 1, false },
	{ "zone_hold", 6, 2, 20, false },
	{ "heat_up", 0.45, 0, 3, false },
	{ "cool", 0.20, 0.02, 2, false },
	{ "jam_seconds", 3, 0, 15, false },
	{ "low_seconds", 3, 0.5, 15, false },
	{ "alarm_chance", 0.5, 0, 1, false },
	{ "wanted", 3, 0, 5, true },
	{ "charge_price", 5000, 0, 50000, true },
	{ "free_charges", 1, 0, 20, true },
	{ "reach", 3.0, 1, 8, false },
	{ "height", 2.5, 1, 6, false },
	{ "step_back", 1.5, 0, 6, false },
	{ "cash_radius", 12, 2, 30, false },
	{ "store_radius", 5, 1, 20, false },
	{ "box_loot", 85, 0, 100, true },
	{ "cart_stacks", 8, 0, 16, true },
	{ "hack_speed", 8, 3, 20, false },
	{ "hack_lives", 3, 1, 9, true },
	{ "hack_levels", 3, 1, 18, true },
}

Config.VERSION = "0.2.5-ALPHA"

-- Pages in the VISE menu: name, then { setting, amount one press changes it } pairs.
Config.PAGES = {
	{ "drill", { { "drill_seconds", 5 }, { "zone", 0.02 }, { "zone_hold", 1 }, { "heat_up", 0.05 },
		{ "cool", 0.05 }, { "jam_seconds", 0.5 }, { "low_seconds", 0.5 }, { "hack_speed", 1 }, { "hack_lives", 1 },
		{ "hack_levels", 1 } } },
	{ "money", { { "box_loot", 5 }, { "cart_stacks", 1 }, { "charge_price", 500 }, { "free_charges", 1 }, { "alarm_chance", 0.1 }, { "wanted", 1 },
		{ "reach", 0.25 }, { "height", 0.25 }, { "step_back", 0.25 },
		{ "cash_radius", 1 }, { "store_radius", 1 } } },
}

Config.PRESETS = {
	Easy = { drill_seconds = 20, zone = 0.45, zone_hold = 9, heat_up = 0.25, alarm_chance = 0.2, hack_speed = 6 },
	Normal = { drill_seconds = 30, zone = 0.35, zone_hold = 6, heat_up = 0.45, alarm_chance = 0.5, hack_speed = 8 },
	Hard = { drill_seconds = 60, zone = 0.20, zone_hold = 3.5, heat_up = 0.90, alarm_chance = 1.0, hack_speed = 11 },
}

-- On/off options: name, default.
Config.TOGGLES = {
	{ "keep_open", false },
	{ "include_banks", true },
	{ "include_vaults", true },
	{ "before_ch3", false }, -- drill and charges at the pawn shop
	{ "hack_alarm", true },
	{ "hack_room", true },
	{ "hack_reset", true },
	{ "return_stars", true }, -- going back into the bank after the robbery gets 2 stars
}

-- Default bindings; change them in the menu. The keys and buttons below are what the menu cycles through.
Config.CONTROLS = { start = { key = "F", pad = "Y" }, left = { key = "O", pad = "LT" }, right = { key = "P", pad = "RT" }, stop = { key = "X", pad = "B" } }
Config.KEYS = { "O", "P", "F", "E", "X", "Q", "R", "G", "H", "Z", "C", "V", "B", "N", "SPACE", "SHIFT", "NUMPAD0", "NUMPAD5", "F5", "F6", "F7", "F8" }
Config.PAD_ORDER = { "LT", "RT", "Y", "A", "B", "X", "LB", "RB", "DPAD_UP", "DPAD_DOWN", "DPAD_LEFT", "DPAD_RIGHT" }
-- The game's own control actions per button, for controllers the runner reads itself (from VISE's ui_kit_game).
Config.PADS = {
	LT = { 0xF84FA74F },
	RT = { 0x07CE1E61 },
	A = { 0x43DBF61F, 0x37933367, 0xC7B5340A },
	B = { 0x308588E6, 0x22A3B800, 0x156F7119 },
	X = { 0xFBD7B3E6, 0xA4DB0458, 0x6DB8C62F },
	Y = { 0xD596CFB0, 0x771D6E13, 0x7C0162C0 },
	LB = { 0xCBD5B26E, 0xE624C062, 0xE885EF16 },
	RB = { 0x110AD1D2, 0x91E9231C, 0x17BEC168 },
	DPAD_UP = { 0x911CB09E, 0x0DC15ADD, 0x6319DB71 },
	DPAD_DOWN = { 0x4403F97F, 0xB1DA5574, 0x05CA7C52 },
	DPAD_LEFT = { 0xAD7FCC5B, 0x1AF81D9E, 0xA65EBAB4 },
	DPAD_RIGHT = { 0x65F9EC5B, 0x82A9B758, 0xDEB34313 },
}
-- Switched off while drilling so the character does not react to the same buttons.
Config.BLOCK = { 0x07CE1E61, 0xF84FA74F, 0xB2F377E8, 0xD9D0E1C0, 0x8FFC75D6, 0xCEFD9220, 0xDE794E3E, 0xE30CD707 }

-- The drill store (Yasmani's counter) and the standing spots at the 8 bank vaults, as mapped by
-- Bank Heist Mod 1.0.4 (MIT). h is the heading that faces the door.
-- Where the drill and charges are. x, y, z is where you stand; drill is where the drill object sits.
Config.STORE = { name = "store_name", x = -1215.05, y = 85.14, z = 1.06,
	radius = 1, drill_lift = 0.05, -- as at the pawn shop
	drill = { x = -1214.99, y = 85.61, z = 1.01, yaw = 2.07 } } -- aim point picked in game; turned as at the pawn shop
-- drill is the aim point on the spot the user picked in the pawn shop, measured in game by a camera ray
Config.PAWN = { name = "pawn_name", x = -1179.96, y = 226.99, z = 1.54,
	radius = 1, -- metres from the drill or charges themselves
	drill_lift = 0.05, -- metres the drill alone is raised, so it does not sink into the bench
	drill_shift = { x = -0.06, y = 0.14 }, -- metres the drill alone is moved, towards where you stand
	drill = { x = -1179.51, y = 225.90, z = 1.49, yaw = 0 } }
Config.DRILL_PROP = "0x608107FCED69F20E"
Config.CHARGE_PROP = "0xB2B62A11DCDF59C3" -- prop_am_cs_shapecharge_01a, shown once you have the drill
Config.CHARGE_PITCH, Config.CHARGE_LIFT = -90, 0.08 -- degrees to stand the charges up, metres above the surface
Config.BANKS = {
	{ x = -947.54, y = -1089.72, z = 2.58, h = 1.3422 },
	{ x = 1704.29, y = 61.10, z = 3.30, h = 0.0486 },
	{ x = 1626.97, y = 39.61, z = 3.10, h = 0.1175 },
	{ x = 1398.60, y = 371.78, z = 3.66, h = 1.5694 },
	{ x = 1786.91, y = 1166.22, z = 4.03, h = 0.0847 },
	{ x = -606.76, y = -292.14, z = 3.39, h = 3.1026 },
	{ x = -725.24, y = -157.03, z = 2.94, h = 1.6495 },
	{ x = -1740.97, y = -497.27, z = 4.65, h = 1.4768 },
}

-- Model names and 64-bit keys from the Florinida Research Library (asset names).
Config.DOORS = {
	{ "0x2167A5E9E590C6EC", "mint_door_vault_03a_l" },
	{ "0x593D0F01F431B29B", "mint_door_vault_03a_r" },
	{ "0x2297531653899C58", "mint_door_vault_03b_l" },
	{ "0xEBCC816B989EA5C7", "mint_door_vault_03b_r" },
	{ "0x282240104F130B51", "mint_door_vault_01a_1m1_l" },
	{ "0x6019027016986FC1", "mint_door_vault_01a_1m1_r" },
	{ "0x88F8E77793317CE0", "mint_door_vault_01b_1m1_l" },
	{ "0xEE9320A659DC5F42", "mint_door_vault_01b_1m1_r" },
	{ "0xB905E4442E4CE47F", "mint_door_vault_02a_2m5_r" },
	{ "0x35B017BFD2270403", "mint_door_vault_02b_2m5_r" },
}

-- Cash that can sit in a vault (Florinida Research Library prop names).
Config.CASH = {
	"0x30310B5AE0CB1AA4", -- prop_am_com_cash_bundle_01e
	"0x7C2A6834E8126EBC", -- prop_am_com_cash_bundle_bagged_01d
	"0x04AEB13B59C6E82E", -- prop_am_com_cash_bundle_bagged_01f
	"0x5BB1AE42914D08D8", -- prop_am_com_cash_bundle_bagged_01g
	"0x431D7D57B87B378B", -- prop_am_com_cash_bundle_bagged_01h
	"0x2575665343C693A1", -- prop_am_com_cash_bundle_bagged_01i
	"0xE80FA4F45C021B76", -- prop_am_com_cash_envelope_pocket_01a
	"0x5470C83CD5D34AB5", -- prop_am_com_cash_envelope_pocket_01b
	"0xEFFFD54F1D2716A5", -- prop_am_com_cash_pile_pocket_01a
	"0xB8F7F201163058E3", -- prop_am_com_cash_pile_pocket_01c
	"0x02F0A54EDC3001D2", -- prop_am_com_cash_pile_pocket_01d
	"0xA696888355E27D7A", -- prop_am_com_cash_pile_pocket_01e
	"0x835467D409DEC45F", -- prop_am_com_cash_pile_pocket_01f
	"0xA52EB6EE3D6D2989", -- prop_am_com_cash_pile_pocket_02a
	"0x4AC0C875D0CA22B7", -- prop_am_com_cash_pile_used_01a
	"0x6AEB78E1D02E5460", -- prop_am_com_cash_pile_used_01b
	"0x8670CFF00E6A21A2", -- prop_am_com_cash_pile_used_02b
	"0x553E0B96439B7133", -- prop_am_com_cash_pile_used_03b
	"0xA58F01EEDEA115E1", -- prop_am_com_cash_pile_used_04a
	"0x36B249628227C613", -- prop_am_com_cash_pile_used_04b
	"0xC8EBED70ABE6C7A3", -- prop_am_com_cash_roll_pocket_01a
	"0x6E0051F4509277B7", -- prop_am_com_cash_roll_pocket_01b
	"0x96CBFC2474941578", -- prop_am_com_cash_strap_bagged_01a
	"0xCD618C56171950A2", -- prop_am_com_cash_strap_bagged_02a
	"0xBD2A16E130122F21", -- prop_am_com_cash_strap_bagged_03a
	"0x12ED3C80EFE31982", -- prop_am_com_cash_strap_bagged_04a
}

return Config
