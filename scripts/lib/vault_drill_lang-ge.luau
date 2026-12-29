-- The Ultimate Bank Heist Mod: alle Texte des Mods auf Deutsch und ihre Farben. Bearbeite diese Datei, um sie zu ändern.
-- Speichern, dann die Skripte neu laden oder das Spiel neu starten. Das Installationsprogramm behält deine Datei bei Updates.
--
-- FARBEN
--   {red}Wort                färbt das Wort nach dem Tag
--   Wort{red}                färbt das Wort vor dem Tag
--   {red}zwei Wörter{/}      färbt alles bis {/}
--   {bold}                   funktioniert genauso, für fette Schrift
--   Jeder Name aus der Liste "colors" unten ist ein Tag, und du kannst eigene hinzufügen.
--
-- TASTEN (zeigen das im Menü Eingestellte als Tastenbild)
--   {button}        die Taste, um die es in der Meldung geht (die Starttaste)
--   {start_button}  {left_button}  {right_button}  {stop_button}
--
-- Andere Wörter in {Klammern}, etwa {price} oder {charges}, setzt der Mod ein.
-- Das VISE-Menü kann weder Farben noch Tastenbilder zeigen, sein Text ist schlicht.
-- Hat diese Datei einen Fehler, nutzt der Mod den eingebauten englischen Text und nennt den Grund in vise.log.

local Lang = {}

-- So nennt die Sprachtaste im Menü diese Datei.
Lang.name = "Deutsch"

-- { Rot, Grün, Blau } von 0 bis 255. "text" ist die Farbe von allem ohne Farb-Tag.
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
	mint = { 77, 255, 158 }, -- der Bildschirm zum Umgehen des Alarms
	teal = { 46, 168, 111 }, -- der Bildschirm zum Umgehen des Alarms
}

-- Was auf den Tastenbildern steht.
Lang.buttons = { LB = "L1", RB = "R1", LT = "L2", RT = "R2" }

Lang.text = {
	-- Meldungen unten auf dem Bildschirm
	prompt_collect = "{button} {yellow}Bohrer abholen",
	prompt_buy = "{button} Eine {yellow}Ladung für ${price} kaufen (du hast {charges})",
	prompt_drill = "{button} um diesen {green}Tresor aufzubohren.",
	prompt_bypass = "{button} {green}Alarm umgehen    {stop_button} halten: Nein danke",
	police_warning = "Der Polizeischutz endet in {seconds} Sekunden.",
	bypass_success = "Alarm {green}erfolgreich umgangen, beim Verlassen der Bank greift die Polizei {seconds} Sekunden lang nicht ein.",
	witness = "Ein {red}Zeuge hat den Überfall gemeldet. Die Polizei ist unterwegs.",
	no_drill_notice = "Du hast keinen Tresorbohrer. Hol dir einen bei {store} oder im Menü von The Ultimate Bank Heist Mod.",

	-- Beim Bohren
	drill_help_1 = "Halte {left_button} und {right_button} leicht gedrückt und bleib",
	drill_help_2 = "innerhalb der angezeigten Bohrstufen.",
	drill_help_3 = "{stop_button} Beenden",
	drill_weak = "{yellow}Zu wenig Bohrdruck, drück fester.",
	drill_hot = "{darkred}{bold}Überhitzung!{/}{/} {red}Nimm Druck vom Bohrer.{/}",
	drill_fail_one = "{red}Noch {seconds} Sekunde bis zum Ausfall des Bohrers.{/}",
	drill_fail_many = "{red}Noch {seconds} Sekunden bis zum Ausfall des Bohrers.{/}",
	drill_progress = "Tresor wird aufgebohrt: {percent}%",

	-- Meldungen im Kasten oben links
	need_drill = "Du brauchst einen Bohrer. Hol ihn bei {store}.",
	need_charges = "Keine Bohrladungen mehr. Kauf neue bei {store}.",
	drill_moved = "Bohren abgebrochen: Du hast dich entfernt.",
	drill_stopped = "Bohren abgebrochen.",
	alarm_tripped = "Der Bohrer ist überhitzt und hat den Alarm ausgelöst!",
	overheated = "Der Bohrer ist überhitzt.",
	cracked = "Tresor geknackt: Hol dir das Geld.",
	step_back = "Geh zurück. Die Tresortür öffnet sich, sobald du Abstand hast.",
	opening = "Tresor wird geöffnet.",
	emptied = "Tresor geleert.",
	vaults_closed = "Offene Tresore geschlossen.",
	collected_one = "The Ultimate Bank Heist Mod bereit. Bohrer abgeholt, mit {charges} Ladung.",
	collected_many = "The Ultimate Bank Heist Mod bereit. Bohrer abgeholt, mit {charges} Ladungen.",
	given_one = "Du hast den Tresorbohrer und {charges} Ladung.",
	given_many = "Du hast den Tresorbohrer und {charges} Ladungen.",
	bought = "Ladung gekauft. Du hast {charges}.",
	buckme_unreachable = "BuckMe ist nicht erreichbar. Versuch es gleich noch einmal.",
	buckme_poor = "Nicht genug Geld bei BuckMe für eine Ladung.",
	bypass_practice_done = "Übungsrunde abgeschlossen.",
	bypass_failed = "Umgehung fehlgeschlagen.",
	bypass_hit = "Umgehung unterbrochen: Du wurdest getroffen. Du kannst es erneut versuchen.",
	bypass_aborted = "Umgehung abgebrochen.",
	alarm_left = "Alarm bleibt unverändert.",
	protection_ended = "Der Polizeischutz ist beendet.",
	police_searching = "Die Polizei durchsucht die Umgebung der Bank. Sie weiß nicht, wer du bist.",
	search_marker = "Die Polizei sucht in der Gegend nach Verdächtigen.",
	suspect = "Die Polizei hält dich für verdächtig.",
	search_accepted = "Das Spiel hat hier eine Polizeisuche angenommen.",
	search_refused = "Das Spiel hat jede Variante abgelehnt.",
	room_saved = "Sicherheitsraum bei {x}, {y}, {z} gespeichert.",
	room_removed = "Sicherheitsraum bei {x}, {y}, {z} entfernt.",

	-- Namen der Läden
	store_name = "Yasmani's Smoke Shop",
	pawn_name = "dem Pfandhaus Fast Cash",

	-- Der Bildschirm zum Umgehen des Alarms
	hack_title = "{teal}GHOSTLINE  ALARMUMGEHUNG{/}",
	hack_subtitle = "{teal}- KEINE SPUREN HINTERLASSEN -{/}",
	hack_level = "{mint}LEVEL {level} / {levels}{/}",
	hack_lives = "{mint}LEBEN {lives}{/}",
	hack_keys = "{teal}WASD / PFEILTASTEN: STEUERN     RÜCKTASTE: ABBRECHEN{/}",
	hack_pad = "{teal}STEUERKREUZ / LINKER STICK: STEUERN     B: ABBRECHEN{/}",
	hack_lost = "{red}SIGNAL VERLOREN{/}",
	hack_cleared = "SCHALTKREIS UMGANGEN",

	-- VISE-Menü: Hauptseite
	menu_language = "Sprache: {name}",
	menu_language_help = "Drücken, um zur nächsten Sprache zu wechseln.",
	menu_title = "The Ultimate Bank Heist Mod",
	menu_about = "Version {version}. Voreinstellungen und Optionen.",
	menu_difficulty = "Schwierigkeit: {name}",
	menu_difficulty_help = "Diese Voreinstellung übernehmen.",
	preset_Easy = "Leicht",
	preset_Normal = "Normal",
	preset_Hard = "Schwer",
	toggle_keep_open = "Tresor offen halten, bis das ganze Geld genommen ist",
	toggle_include_banks = "Die 8 erfassten Banktresore aufbohren",
	toggle_include_vaults = "Andere per Modell gefundene Tresortüren aufbohren",
	toggle_before_ch3 = "Tresore schon vor Kapitel 3 aufbohren",
	toggle_hack_alarm = "Alarmumgehung nach Zerstören der Aufnahmen anbieten",
	toggle_hack_room = "Umgehung an Servern und Sicherheitsräumen anbieten",
	toggle_hack_reset = "Gelungene Umgehung setzt auch den Überfallalarm zurück",
	toggle_return_stars = "Rückkehr in die Bank nach dem Überfall gibt 2 Sterne",
	menu_use_charges = "Bohren kostet eine Ladung",
	menu_buy = "Eine Ladung kaufen (du hast {charges})",
	menu_buy_help = "Bezahlt den Preis einer Ladung.",
	menu_give = "Gib mir Bohrer und Ladungen",
	menu_give_help = "Kostenlos. Jeder Druck gibt weitere Ladungen.",
	menu_close = "Offene Tresore jetzt schließen",
	menu_mark = "Sicherheitsraum hier markieren oder entfernen",
	menu_mark_help = "Für Banken, in denen die Umgehung nicht angeboten wird.",
	menu_practice = "Alarmumgehung hier üben",
	menu_practice_help = "Menü schließen, dann die Starttaste drücken.",
	menu_search = "Polizeisuche hier testen",
	menu_search_help = "Zum Testen: Das Spiel soll die Polizei hier suchen lassen.",
	menu_reset = "Alle Einstellungen zurücksetzen",
	menu_reset_help = "Bohrer und Ladungen bleiben erhalten.",
	menu_door = "Tür: {name}",

	-- VISE-Menü: Zahlenseiten
	page_drill = "Ultimate Bank Heist: Minispiel und Steuerung",
	page_money = "Ultimate Bank Heist: Beute, Alarm und Abstände",
	page_help = "Jeder Druck ändert den Wert um einen Schritt.",
	menu_range = "Von {low} bis {high}, in Schritten von {step}.",
	setting_drill_seconds = "Bohrzeit (Sekunden in der Zone)",
	setting_zone = "Größe der idealen Zone",
	setting_zone_hold = "Sekunden, die eine Stufe bleibt",
	setting_heat_up = "Erhitzung bei zu viel Druck",
	setting_cool = "Abkühlung",
	setting_jam_seconds = "Warnung vor Überhitzung (Sekunden)",
	setting_low_seconds = "Warnung bei zu wenig Druck (Sekunden)",
	setting_alarm_chance = "Alarmchance je Überhitzung",
	setting_wanted = "Fahndungssterne bei Alarm",
	setting_charge_price = "Preis einer Bohrladung",
	setting_free_charges = "Ladungen beim Bohrer dabei",
	setting_reach = "Reichweite zur Tresortür (Meter)",
	setting_height = "Erlaubter Höhenunterschied (Meter)",
	setting_step_back = "Abstand bis die Tür öffnet (Meter)",
	setting_cash_radius = "Suche nach Tresorgeld (Meter)",
	setting_store_radius = "Größe von Yasmani's Smoke Shop (Meter)",
	setting_box_loot = "Schließfächer mit Beute, kleine Banken (%)",
	setting_cart_stacks = "Markierte Geldbündel auf dem Wagen",
	setting_hack_speed = "Tempo des Umgehungssignals",
	setting_hack_lives = "Leben bei der Umgehung",
	setting_hack_levels = "Zu schaffende Level",

	-- VISE-Menü: Steuerung
	menu_control = "{action}, {kind}: {value}",
	action_start = "Start",
	action_left = "Links",
	action_right = "Rechts",
	action_stop = "Stopp",
	kind_key = "Taste",
	kind_pad = "Controllertaste",
}

return Lang
