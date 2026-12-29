-- The Ultimate Bank Heist Mod: tutti i testi della mod in italiano e i loro colori. Modifica questo file per cambiarli.
-- Salva, poi ricarica gli script o riavvia il gioco. Il programma di installazione conserva il tuo file negli aggiornamenti.
--
-- COLORI
--   {red}parola              colora la parola dopo il tag
--   parola{red}              colora la parola prima del tag
--   {red}due parole{/}       colora tutto fino a {/}
--   {bold}                   funziona allo stesso modo, per il grassetto
--   Ogni nome della lista "colors" qui sotto vale come tag, e puoi aggiungerne di tuoi.
--
-- PULSANTI (mostrano quello scelto nel menu, come immagine)
--   {button}        il pulsante di cui parla il messaggio (quello di avvio)
--   {start_button}  {left_button}  {right_button}  {stop_button}
--
-- Le altre parole tra {graffe}, come {price} o {charges}, le inserisce la mod.
-- Il menu di VISE non può mostrare colori né immagini dei pulsanti, quindi il suo testo è semplice.
-- Se questo file contiene un errore, la mod usa il testo inglese incorporato e spiega il motivo in vise.log.

local Lang = {}

-- Il nome mostrato dal pulsante Lingua del menu.
Lang.name = "Italiano"

-- { rosso, verde, blu } da 0 a 255. "text" è il colore di tutto ciò che non ha un tag di colore.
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
	mint = { 77, 255, 158 }, -- la schermata per aggirare l'allarme
	teal = { 46, 168, 111 }, -- la schermata per aggirare l'allarme
}

-- Cosa c'è scritto sulle immagini dei pulsanti.
Lang.buttons = { LB = "L1", RB = "R1", LT = "L2", RT = "R2" }

Lang.text = {
	-- Messaggi in basso sullo schermo
	prompt_collect = "{button} Ritira il tuo {yellow}Trapano",
	prompt_buy = "{button} Compra una {yellow}carica per ${price} (ne hai {charges})",
	prompt_drill = "{button} per iniziare a trapanare questo {green}caveau.",
	prompt_bypass = "{button} Aggira l'{green}allarme    Tieni {stop_button} No, grazie",
	police_warning = "La protezione dalla polizia termina tra {seconds} secondi.",
	bypass_success = "Allarme {green}aggirato con successo, la polizia non interverrà per {seconds} secondi quando lasci la banca.",
	witness = "Un {red}testimone ha segnalato la rapina. La polizia sta arrivando.",
	no_drill_notice = "Non hai un trapano. Ritirane uno da {store} o dal menu di The Ultimate Bank Heist Mod.",

	-- Mentre trapani
	drill_help_1 = "Tieni premuti leggermente {left_button} e {right_button} e resta",
	drill_help_2 = "entro i livelli di trapanatura indicati.",
	drill_help_3 = "{stop_button} Esci",
	drill_weak = "{yellow}Pressione insufficiente, premi di più.",
	drill_hot = "{darkred}{bold}Surriscaldamento!{/}{/} {red}Allenta la pressione sul trapano.{/}",
	drill_fail_one = "{red}{seconds} secondo al guasto del trapano.{/}",
	drill_fail_many = "{red}{seconds} secondi al guasto del trapano.{/}",
	drill_progress = "Trapanatura del caveau: {percent}%",

	-- Messaggi nel riquadro in alto a sinistra
	need_drill = "Ti serve un trapano. Prendilo da {store}.",
	need_charges = "Cariche esaurite. Comprane altre da {store}.",
	drill_moved = "Trapanatura interrotta: ti sei allontanato.",
	drill_stopped = "Trapanatura interrotta.",
	alarm_tripped = "Il trapano si è surriscaldato e ha fatto scattare l'allarme!",
	overheated = "Il trapano si è surriscaldato.",
	cracked = "Caveau aperto: prendi il denaro all'interno.",
	step_back = "Indietreggia. La porta del caveau si apre quando sei lontano.",
	opening = "Apertura del caveau.",
	emptied = "Caveau svuotato.",
	vaults_closed = "Caveau aperti richiusi.",
	collected_one = "The Ultimate Bank Heist Mod pronta. Trapano ritirato, con {charges} carica.",
	collected_many = "The Ultimate Bank Heist Mod pronta. Trapano ritirato, con {charges} cariche.",
	given_one = "Hai il trapano e {charges} carica.",
	given_many = "Hai il trapano e {charges} cariche.",
	bought = "Carica acquistata. Ne hai {charges}.",
	buckme_unreachable = "Impossibile contattare BuckMe. Riprova tra poco.",
	buckme_poor = "Non hai abbastanza denaro su BuckMe per una carica.",
	bypass_practice_done = "Prova completata.",
	bypass_failed = "Aggiramento fallito.",
	bypass_hit = "Aggiramento interrotto: sei stato colpito. Puoi riprovare.",
	bypass_aborted = "Aggiramento annullato.",
	alarm_left = "Allarme lasciato com'è.",
	protection_ended = "La protezione dalla polizia è terminata.",
	police_searching = "La polizia sta cercando intorno alla banca. Non sanno chi sei.",
	search_marker = "La polizia sta cercando sospetti nella zona.",
	suspect = "La polizia ti considera un sospetto.",
	search_accepted = "Il gioco ha accettato una ricerca della polizia qui.",
	search_refused = "Il gioco ha rifiutato tutte le versioni.",
	room_saved = "Sala di sicurezza salvata in {x}, {y}, {z}.",
	room_removed = "Sala di sicurezza rimossa in {x}, {y}, {z}.",

	-- Nomi dei negozi
	store_name = "Yasmani's Smoke Shop",
	pawn_name = "il banco dei pegni Fast Cash",

	-- La schermata per aggirare l'allarme
	hack_title = "{teal}GHOSTLINE  AGGIRAMENTO ALLARME{/}",
	hack_subtitle = "{teal}- NON LASCIARE TRACCE -{/}",
	hack_level = "{mint}LIVELLO {level} / {levels}{/}",
	hack_lives = "{mint}VITE {lives}{/}",
	hack_keys = "{teal}WASD / FRECCE: GUIDA     BACKSPACE: ANNULLA{/}",
	hack_pad = "{teal}CROCE / LEVETTA SINISTRA: GUIDA     B: ANNULLA{/}",
	hack_lost = "{red}SEGNALE PERSO{/}",
	hack_cleared = "CIRCUITO AGGIRATO",

	-- Menu VISE: pagina principale
	menu_language = "Lingua: {name}",
	menu_language_help = "Premi per passare alla lingua successiva.",
	menu_title = "The Ultimate Bank Heist Mod",
	menu_about = "Versione {version}. Preimpostazioni e opzioni.",
	menu_difficulty = "Difficoltà: {name}",
	menu_difficulty_help = "Applica questa preimpostazione.",
	preset_Easy = "Facile",
	preset_Normal = "Normale",
	preset_Hard = "Difficile",
	toggle_keep_open = "Tieni aperto il caveau finché non è preso tutto il denaro",
	toggle_include_banks = "Trapana gli 8 caveau di banca mappati",
	toggle_include_vaults = "Trapana altre porte di caveau trovate per modello",
	toggle_before_ch3 = "Trapana i caveau prima del capitolo 3",
	toggle_hack_alarm = "Offri l'aggiramento dopo aver distrutto i filmati",
	toggle_hack_room = "Offrilo presso server e sale di sicurezza",
	toggle_hack_reset = "Riuscire azzera anche l'allarme della rapina",
	toggle_return_stars = "Tornare in banca dopo la rapina dà 2 stelle",
	menu_use_charges = "Trapanare costa una carica",
	menu_buy = "Compra una carica (ne hai {charges})",
	menu_buy_help = "Paga il prezzo di una carica.",
	menu_give = "Dammi un trapano e delle cariche",
	menu_give_help = "Gratis. Ogni pressione aggiunge cariche.",
	menu_close = "Chiudi ora i caveau aperti",
	menu_mark = "Segna o rimuovi qui una sala di sicurezza",
	menu_mark_help = "Per una banca dove l'aggiramento non viene offerto.",
	menu_practice = "Esercitati qui ad aggirare l'allarme",
	menu_practice_help = "Chiudi il menu, poi premi il pulsante di avvio.",
	menu_search = "Prova qui la ricerca della polizia",
	menu_search_help = "Per i test: chiede al gioco di mandare la polizia a cercare qui.",
	menu_reset = "Ripristina tutte le impostazioni",
	menu_reset_help = "Conserva trapano e cariche.",
	menu_door = "Porta: {name}",

	-- Menu VISE: pagine dei valori
	page_drill = "Ultimate Bank Heist: minigioco e comandi",
	page_money = "Ultimate Bank Heist: bottino, allarme e distanze",
	page_help = "Ogni pressione cambia il valore di un passo.",
	menu_range = "Da {low} a {high}, a passi di {step}.",
	setting_drill_seconds = "Tempo di trapanatura (secondi in zona)",
	setting_zone = "Ampiezza della zona ideale",
	setting_zone_hold = "Secondi di durata di un livello",
	setting_heat_up = "Riscaldamento se premi troppo",
	setting_cool = "Raffreddamento",
	setting_jam_seconds = "Avviso prima del surriscaldamento (sec.)",
	setting_low_seconds = "Avviso di pressione scarsa (secondi)",
	setting_alarm_chance = "Probabilità di allarme a surriscaldamento",
	setting_wanted = "Stelle di ricercato se scatta l'allarme",
	setting_charge_price = "Prezzo di una carica",
	setting_free_charges = "Cariche incluse con il trapano",
	setting_reach = "Distanza dalla porta del caveau (metri)",
	setting_height = "Dislivello consentito (metri)",
	setting_step_back = "Passi indietro prima che si apra (metri)",
	setting_cash_radius = "Ricerca del denaro del caveau (metri)",
	setting_store_radius = "Ampiezza di Yasmani's Smoke Shop (metri)",
	setting_box_loot = "Cassette con bottino, banche piccole (%)",
	setting_cart_stacks = "Mazzette segnate sul carrello",
	setting_hack_speed = "Velocità del segnale",
	setting_hack_lives = "Vite per l'aggiramento",
	setting_hack_levels = "Livelli da superare",

	-- Menu VISE: comandi
	menu_control = "{action}, {kind}: {value}",
	action_start = "Avvio",
	action_left = "Sinistra",
	action_right = "Destra",
	action_stop = "Stop",
	kind_key = "tasto",
	kind_pad = "pulsante",
}

return Lang
