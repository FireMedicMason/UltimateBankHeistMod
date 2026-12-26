-- Turns the language file's text into coloured pieces and draws them.
local Draw = require("ui_kit_draw")
local Default = require("vault_drill_lang_default") -- the shipped copy: fills in anything the player's file lacks

-- CODES: one file each, lib/vault_drill_lang-<code>.luau, in the order the menu steps through them.
local Text = { colors = {}, buttons = {}, strings = {}, CODES = { "en", "fr", "sp", "ge", "il" }, code = "en", name = "English" }

-- Switches to a language. Anything its file lacks, or gets wrong, stays in the built-in English.
function Text.load(code: string)
	if not table.find(Text.CODES, code) then code = "en" end
	local ok, user = pcall(require, "vault_drill_lang-" .. code)
	if not ok or type(user) ~= "table" then
		vise.log(`[vault_drill] the language file lang-{code} could not be read, using the built-in text: {user}`)
		user = {}
	end
	Text.code = code
	Text.name = if type(user.name) == "string" then user.name else code
	for field, into in { colors = Text.colors, buttons = Text.buttons, text = Text.strings } do
		table.clear(into)
		for k, v in Default[field] do into[k] = v end
		if type(user[field]) == "table" then
			for k, v in user[field] do
				local valid = if field == "colors"
					then type(v) == "table" and type(v[1]) == "number" and type(v[2]) == "number" and type(v[3]) == "number"
					else type(v) == "string"
				if valid then into[k] = v else vise.log(`[vault_drill] language file lang-{code}: {field}.{k} is not valid, using the built-in one`) end
			end
		end
	end
end
Text.load("en")

local ACTIONS = { start_button = "start", left_button = "left", right_button = "right", stop_button = "stop" }

local button_name = function(action: string): string return action end

-- How to name the button set for an action, as the mod shows it.
function Text.set_buttons(name: (string) -> string)
	button_name = name
end

local function is_style(tag: string): boolean
	return tag == "bold" or Text.colors[tag] ~= nil
end

-- A tag followed by its {/} covers everything up to it; other tags right after it do not count.
local function has_close(rest: string): boolean
	while true do
		local next_tag = rest:match("^{([%w_]+)}")
		if not next_tag or not is_style(next_tag) then break end
		rest = rest:sub(#next_tag + 3)
	end
	for tag in rest:gmatch("{([%w_/]+)}") do
		if tag == "/" then return true end
		if is_style(tag) then return false end
	end
	return false
end

-- Pieces are { s = text, color = name, bold = bool } or { button = label }.
function Text.parse(key: string, vars: { [string]: any }?)
	local template = Text.strings[key] or key
	local values = vars or {}
	local pieces = {}
	local open = {} -- tags waiting for {/}
	local word = {} -- tags for the next word only
	local started = false -- that word has begun, so a space ends it

	local function style()
		local color, bold = "text", false
		for _, list in { open, word } do
			for _, tag in list do
				if tag == "bold" then bold = true else color = tag end
			end
		end
		return color, bold
	end

	local function add(s: string, color: string, bold: boolean)
		if s == "" then return end
		local last = pieces[#pieces]
		if last and last.s and last.color == color and last.bold == bold then
			last.s ..= s
		else
			table.insert(pieces, { s = s, color = color, bold = bold })
		end
	end

	-- Literal text, ending any one-word tags at the end of their word.
	local function literal(s: string)
		while s ~= "" and #word > 0 do
			local lead = s:match("^%s+")
			if lead then
				if started then
					word, started = {}, false
					break
				end
				local color, bold = "text", false
				local held = word
				word = {}
				color, bold = style()
				word = held
				add(lead, color, bold)
				s = s:sub(#lead + 1)
				continue
			end
			local run = s:match("^[^%s%.,!%?:;]+")
			if not run then break end
			local color, bold = style()
			add(run, color, bold)
			s = s:sub(#run + 1)
			started = true
			if s ~= "" then word, started = {}, false end
		end
		if s == "" then return end
		word, started = {}, false
		local color, bold = style()
		add(s, color, bold)
	end

	-- "word{red}": colour the word already written.
	local function behind(tag: string)
		local last = pieces[#pieces]
		local head, tail = last.s:match("^(.-)([^%s]+)$")
		if not tail then return end
		last.s = head
		if head == "" then table.remove(pieces) end
		local color, bold = last.color, last.bold
		if tag == "bold" then bold = true else color = tag end
		add(tail, color, bold)
	end

	local at = 1
	while at <= #template do
		local from, to, tag = template:find("{([%w_/]+)}", at)
		if not from then
			literal(template:sub(at))
			break
		end
		literal(template:sub(at, from - 1))
		at = to + 1
		local action = if tag == "button" then "start" else ACTIONS[tag]
		if values[tag] ~= nil then
			literal(tostring(values[tag]))
		elseif action then
			table.insert(pieces, { button = button_name(action) })
			word = {}
		elseif tag == "/" then
			table.remove(open)
		elseif is_style(tag) then
			local rest = template:sub(at)
			local last = pieces[#pieces]
			if has_close(rest) then
				table.insert(open, tag)
			elseif from > 1 and template:sub(from - 1, from - 1):match("[^%s}]") and last and last.s
				and (rest == "" or rest:match("^[%s%.,!%?:;]")) then
				behind(tag)
			else
				table.insert(word, tag)
			end
		else
			literal("{" .. tag .. "}") -- not one of ours: shown as written
		end
	end
	return pieces
end

-- The words alone, for the menu and the log.
function Text.plain(key: string, vars: { [string]: any }?): string
	local out = {}
	for _, p in Text.parse(key, vars) do
		table.insert(out, p.s or (p.button:gsub("^pad:", "")))
	end
	return table.concat(out)
end

function Text.rgba(name: string)
	local c = Text.colors[name] or Text.colors.text
	return { c[1], c[2], c[3], 1 }
end

local function width(p, size: number, button_width): number
	if p.button then return button_width(p.button) end
	return Draw.measure(p.s, size, if p.bold then "bold" else nil)
end

-- opts: size, shadow, align ("left", "center" or "right" of x), bold, scale, rise (lifts the words only),
-- button (draws one: x, y, label) and button_width.
function Text.draw(pieces, x: number, y: number, opts)
	local size = opts.size
	local total = 0
	for _, p in pieces do
		if opts.bold then p.bold = true end
		total += width(p, size, opts.button_width)
	end
	if opts.align == "center" then x -= total / 2 elseif opts.align == "right" then x -= total end
	for _, p in pieces do
		local w = width(p, size, opts.button_width)
		if p.button then
			opts.button_draw(x + w / 2, y + size / 2, p.button)
		else
			Draw.text(p.s, x, y - (opts.rise or 0), { size = size, color = Text.rgba(p.color), shadow = opts.shadow,
				face = if p.bold then "bold" else nil })
		end
		x += w
	end
end

return Text
