-- The Ultimate Bank Heist Mod: every word the mod shows, and its colours. Edit this file to change them.
-- Save it, then reload the scripts or restart the game. The installer keeps your edited copy when it updates the mod.
--
-- COLOURS
--   {red}word          colours the word after the tag
--   word{red}          colours the word before the tag
--   {red}two words{/}  colours everything up to {/}
--   {bold}             works the same way, for bold letters
--   Any name in the "colors" list below works as a tag, and you can add your own.
--
-- BUTTONS (show whatever is set in the menu, as a button picture)
--   {button}        the button the message is about (the start button)
--   {start_button}  {left_button}  {right_button}  {stop_button}
--
-- Other words in {braces}, such as {price} or {charges}, are filled in by the mod.
-- The VISE menu cannot show colours or button pictures, so its text is plain.
-- If this file has a mistake, the mod uses its built-in text and says why in vise.log.

local Lang = {}

-- What the Language button in the menu calls this file.
Lang.name = "English"

-- { red, green, blue } from 0 to 255. "text" is the colour of everything that has no colour tag.
Lang.colors = {
	text = { 255, 255, 255 },
	white = { 255, 255, 255 },
	red = { 255, 55, 45 },
	darkred = { 175, 15, 15 },
	green = { 80, 220, 100 },
	yellow = { 255, 225, 40 },
	pink = { 249, 172, 226 },
	blue = { 80, 160, 255 },
	orange = { 255, 150, 40 },
	purple = { 180, 110, 255 },
	black = { 0, 0, 0 },
	mint = { 77, 255, 158 }, -- the alarm bypass screen
	teal = { 46, 168, 111 }, -- the alarm bypass screen
}

-- What the button pictures say.
Lang.buttons = { LB = "L1", RB = "R1", LT = "L2", RT = "R2" }

Lang.text = {
	-- Messages at the bottom of the screen
	prompt_collect = "{button} Collect your {yellow}Drill",
	prompt_buy = "{button} Buy a {yellow}charge for ${price} (you have {charges})",
	prompt_drill = "{button} to begin drilling this {green}vault.",
	prompt_bypass = "{button} Bypass the {green}alarm    Hold {stop_button} No thanks",
	police_warning = "Police protection algorithm fails in {seconds} seconds.",
	bypass_success = "Alarm {green}bypassed successfully, police presence will be negated for {seconds} seconds as you leave the bank.",
	witness = "A {red}witness called the robbery in. The police are on their way.",
	no_drill_notice = "You don't have a vault drill. Collect one at {store} or from The Ultimate Bank Heist Mod menu.",

	-- While drilling
	drill_help_1 = "Lightly hold {left_button} and {right_button} and stay",
	drill_help_2 = "within the indicated drill levels.",
	drill_help_3 = "{stop_button} Exit",
	drill_weak = "{yellow}Drilling pressure insufficient, drill harder.",
	drill_hot = "{darkred}{bold}Overheating!{/}{/} {red}Ease off the drill.{/}",
	drill_fail_one = "{red}{seconds} second until drill failure.{/}",
	drill_fail_many = "{red}{seconds} seconds until drill failure.{/}",
	drill_progress = "Drilling vault: {percent}%",

	-- Messages in the box at the top left
	need_drill = "You need a drill. Get one at {store}.",
	need_charges = "No drill charges. Buy more at {store}.",
	drill_moved = "Drilling stopped: you moved away.",
	drill_stopped = "Drilling stopped.",
	alarm_tripped = "The drill overheated and tripped the alarm!",
	overheated = "The drill overheated.",
	cracked = "Vault cracked: take the cash inside.",
	step_back = "Move back. The vault door opens once you are clear.",
	opening = "Vault opening.",
	emptied = "Vault emptied.",
	vaults_closed = "Opened vaults closed.",
	collected_one = "The Ultimate Bank Heist Mod ready. Drill collected, with {charges} charge.",
	collected_many = "The Ultimate Bank Heist Mod ready. Drill collected, with {charges} charges.",
	given_one = "You have the vault drill and {charges} charge.",
	given_many = "You have the vault drill and {charges} charges.",
	bought = "Bought a charge. You have {charges}.",
	buckme_unreachable = "Couldn't reach BuckMe. Try again in a moment.",
	buckme_poor = "Not enough money in BuckMe for a charge.",
	bypass_practice_done = "Practice run complete.",
	bypass_failed = "Bypass failed.",
	bypass_hit = "Bypass interrupted: you were hit. You can try again.",
	bypass_aborted = "Bypass aborted.",
	alarm_left = "Alarm left as it is.",
	protection_ended = "The police protection has ended.",
	police_searching = "The police are searching around the bank. They do not know who you are.",
	search_marker = "Police are searching for suspects in the area.",
	suspect = "The police have made you a suspect.",
	search_accepted = "The game accepted a police search here.",
	search_refused = "The game refused every version.",
	room_saved = "Security room saved at {x}, {y}, {z}.",
	room_removed = "Security room removed at {x}, {y}, {z}.",

	-- Shop names
	store_name = "Yasmani's Smoke Shop",
	pawn_name = "the Fast Cash pawn shop",

	-- The alarm bypass screen
	hack_title = "{teal}GHOSTLINE  ALARM BYPASS{/}",
	hack_subtitle = "{teal}- LEAVE NO TRACE -{/}",
	hack_level = "{mint}LEVEL {level} / {levels}{/}",
	hack_lives = "{mint}LIVES {lives}{/}",
	hack_keys = "{teal}WASD / ARROWS: STEER     BACKSPACE: ABORT{/}",
	hack_pad = "{teal}D-PAD / LEFT STICK: STEER     B: ABORT{/}",
	hack_lost = "{red}SIGNAL LOST{/}",
	hack_cleared = "CIRCUIT BYPASSED",

	-- VISE menu: main page
	menu_language = "Language: {name}",
	menu_language_help = "Press to switch to the next language.",
	menu_title = "The Ultimate Bank Heist Mod",
	menu_about = "Version {version}. Presets and options.",
	menu_difficulty = "Difficulty: {name}",
	menu_difficulty_help = "Apply this preset.",
	preset_Easy = "Easy",
	preset_Normal = "Normal",
	preset_Hard = "Hard",
	toggle_keep_open = "Keep the vault open until all its cash is taken",
	toggle_include_banks = "Drill the 8 mapped bank vaults",
	toggle_include_vaults = "Drill other bank vault doors found by model",
	toggle_before_ch3 = "Drill vaults before Chapter 3",
	toggle_hack_alarm = "Offer an alarm bypass after destroying CCTV footage",
	toggle_hack_room = "Offer the bypass at server racks and security rooms",
	toggle_hack_reset = "Winning the bypass also resets the robbery alarm",
	toggle_return_stars = "Going back into the bank after the robbery gets 2 stars",
	menu_use_charges = "Drilling costs a charge",
	menu_buy = "Buy a charge (you have {charges})",
	menu_buy_help = "Pays the charge price.",
	menu_give = "Give me a drill and charges",
	menu_give_help = "Free. Each press adds charges.",
	menu_close = "Close opened vaults now",
	menu_mark = "Mark or unmark a security room here",
	menu_mark_help = "For a bank where the bypass is not offered.",
	menu_practice = "Practise the alarm bypass here",
	menu_practice_help = "Close the menu, then press your start button.",
	menu_search = "Test the police search here",
	menu_search_help = "For testing: asks the game to send police to search where you stand.",
	menu_reset = "Reset all settings to default",
	menu_reset_help = "Keeps your drill and charges.",
	menu_door = "Door: {name}",

	-- VISE menu: number pages
	page_drill = "Ultimate Bank Heist: Minigame and Controls",
	page_money = "Ultimate Bank Heist: Loot, Alarm and Distances",
	page_help = "Each press changes the value one step.",
	menu_range = "From {low} to {high}, in steps of {step}.",
	setting_drill_seconds = "Drill time (seconds in the zone)",
	setting_zone = "Sweet zone size",
	setting_zone_hold = "Seconds a level stays put",
	setting_heat_up = "Heating when pushing too hard",
	setting_cool = "Cooling",
	setting_jam_seconds = "Warning before overheating (seconds)",
	setting_low_seconds = "Warning for too little pressure (seconds)",
	setting_alarm_chance = "Alarm chance per overheat",
	setting_wanted = "Wanted stars when the alarm trips",
	setting_charge_price = "Price of one drill charge",
	setting_free_charges = "Charges that come with the drill",
	setting_reach = "Reach to a vault door (metres)",
	setting_height = "Height difference allowed (metres)",
	setting_step_back = "Step back before the door opens (metres)",
	setting_cash_radius = "Search for vault cash within (metres)",
	setting_store_radius = "Yasmani's Smoke Shop size (metres)",
	setting_box_loot = "Small bank deposit boxes with loot (%)",
	setting_cart_stacks = "Marked bill stacks on a small bank cart",
	setting_hack_speed = "Bypass signal speed",
	setting_hack_lives = "Bypass lives",
	setting_hack_levels = "Bypass levels to beat",

	-- VISE menu: controls
	menu_control = "{action} {kind}: {value}",
	action_start = "start",
	action_left = "left",
	action_right = "right",
	action_stop = "stop",
	kind_key = "key",
	kind_pad = "button",
}

return Lang
