-- The Ultimate Bank Heist Mod : tous les textes du mod en français, et leurs couleurs. Modifiez ce fichier pour les changer.
-- Enregistrez, puis rechargez les scripts ou redémarrez le jeu. L'installateur garde votre version lors des mises à jour.
--
-- COULEURS
--   {red}mot               colore le mot après la balise
--   mot{red}               colore le mot avant la balise
--   {red}deux mots{/}      colore tout jusqu'à {/}
--   {bold}                 fonctionne pareil, pour les lettres grasses
--   Chaque nom de la liste "colors" ci-dessous sert de balise, et vous pouvez en ajouter.
--
-- BOUTONS (affichent la touche choisie dans le menu, en image)
--   {button}        le bouton dont parle le message (le bouton de départ)
--   {start_button}  {left_button}  {right_button}  {stop_button}
--
-- Les autres mots entre {accolades}, comme {price} ou {charges}, sont remplis par le mod.
-- Le menu VISE ne peut pas afficher de couleurs ni d'images de boutons : son texte est simple.
-- Si ce fichier contient une erreur, le mod utilise le texte anglais intégré et explique pourquoi dans vise.log.

local Lang = {}

-- Le nom affiché par le bouton Langue du menu.
Lang.name = "Français"

-- { rouge, vert, bleu } de 0 à 255. "text" est la couleur de tout ce qui n'a pas de balise de couleur.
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
	mint = { 77, 255, 158 }, -- l'écran de piratage de l'alarme
	teal = { 46, 168, 111 }, -- l'écran de piratage de l'alarme
}

-- Ce qu'affichent les images de boutons.
Lang.buttons = { LB = "L1", RB = "R1", LT = "L2", RT = "R2" }

Lang.text = {
	-- Messages en bas de l'écran
	prompt_collect = "{button} Récupérer votre {yellow}Perceuse",
	prompt_buy = "{button} Acheter une {yellow}charge pour ${price} (vous en avez {charges})",
	prompt_drill = "{button} pour commencer à percer ce {green}coffre.",
	prompt_bypass = "{button} Contourner l'{green}alarme    Maintenir {stop_button} Non merci",
	police_warning = "La protection contre la police s'arrête dans {seconds} secondes.",
	bypass_success = "Alarme {green}contournée avec succès, la police vous ignorera pendant {seconds} secondes à votre sortie de la banque.",
	witness = "Un {red}témoin a signalé le braquage. La police arrive.",
	no_drill_notice = "Vous n'avez pas de perceuse. Récupérez-en une chez {store} ou dans le menu The Ultimate Bank Heist Mod.",

	-- Pendant le perçage
	drill_help_1 = "Maintenez légèrement {left_button} et {right_button} et restez",
	drill_help_2 = "dans les niveaux de perçage indiqués.",
	drill_help_3 = "{stop_button} Quitter",
	drill_weak = "{yellow}Pression de perçage insuffisante, percez plus fort.",
	drill_hot = "{darkred}{bold}Surchauffe !{/}{/} {red}Relâchez un peu la perceuse.{/}",
	drill_fail_one = "{red}{seconds} seconde avant l'échec du perçage.{/}",
	drill_fail_many = "{red}{seconds} secondes avant l'échec du perçage.{/}",
	drill_progress = "Perçage du coffre : {percent}%",

	-- Messages dans le cadre en haut à gauche
	need_drill = "Il vous faut une perceuse. Allez chez {store}.",
	need_charges = "Plus de charges. Achetez-en chez {store}.",
	drill_moved = "Perçage arrêté : vous vous êtes éloigné.",
	drill_stopped = "Perçage arrêté.",
	alarm_tripped = "La perceuse a surchauffé et déclenché l'alarme !",
	overheated = "La perceuse a surchauffé.",
	cracked = "Coffre percé : prenez l'argent à l'intérieur.",
	step_back = "Reculez. La porte du coffre s'ouvre quand vous êtes dégagé.",
	opening = "Ouverture du coffre.",
	emptied = "Coffre vidé.",
	vaults_closed = "Coffres ouverts refermés.",
	collected_one = "The Ultimate Bank Heist Mod est prêt. Perceuse récupérée, avec {charges} charge.",
	collected_many = "The Ultimate Bank Heist Mod est prêt. Perceuse récupérée, avec {charges} charges.",
	given_one = "Vous avez la perceuse et {charges} charge.",
	given_many = "Vous avez la perceuse et {charges} charges.",
	bought = "Charge achetée. Vous en avez {charges}.",
	buckme_unreachable = "BuckMe est injoignable. Réessayez dans un instant.",
	buckme_poor = "Pas assez d'argent sur BuckMe pour une charge.",
	bypass_practice_done = "Essai terminé.",
	bypass_failed = "Piratage raté.",
	bypass_hit = "Piratage interrompu : vous avez été touché. Vous pouvez réessayer.",
	bypass_aborted = "Piratage abandonné.",
	alarm_left = "Alarme laissée en l'état.",
	protection_ended = "La protection contre la police est terminée.",
	police_searching = "La police fouille les abords de la banque. Elle ne sait pas qui vous êtes.",
	search_marker = "La police recherche des suspects dans le secteur.",
	suspect = "La police vous considère comme suspect.",
	search_accepted = "Le jeu a accepté une recherche de police ici.",
	search_refused = "Le jeu a refusé toutes les versions.",
	room_saved = "Salle de sécurité enregistrée en {x}, {y}, {z}.",
	room_removed = "Salle de sécurité retirée en {x}, {y}, {z}.",

	-- Noms des boutiques
	store_name = "Yasmani's Smoke Shop",
	pawn_name = "le prêteur sur gages Fast Cash",

	-- L'écran de piratage de l'alarme
	hack_title = "{teal}GHOSTLINE  PIRATAGE D'ALARME{/}",
	hack_subtitle = "{teal}- NE LAISSEZ AUCUNE TRACE -{/}",
	hack_level = "{mint}NIVEAU {level} / {levels}{/}",
	hack_lives = "{mint}VIES {lives}{/}",
	hack_keys = "{teal}FLÈCHES / WASD : DIRIGER     RETOUR ARRIÈRE : ABANDONNER{/}",
	hack_pad = "{teal}CROIX / STICK GAUCHE : DIRIGER     B : ABANDONNER{/}",
	hack_lost = "{red}SIGNAL PERDU{/}",
	hack_cleared = "CIRCUIT CONTOURNÉ",

	-- Menu VISE : page principale
	menu_language = "Langue : {name}",
	menu_language_help = "Appuyez pour passer à la langue suivante.",
	menu_title = "The Ultimate Bank Heist Mod",
	menu_about = "Version {version}. Préréglages et options.",
	menu_difficulty = "Difficulté : {name}",
	menu_difficulty_help = "Appliquer ce préréglage.",
	preset_Easy = "Facile",
	preset_Normal = "Normal",
	preset_Hard = "Difficile",
	toggle_keep_open = "Garder le coffre ouvert jusqu'à ce que l'argent soit pris",
	toggle_include_banks = "Percer les 8 coffres de banque répertoriés",
	toggle_include_vaults = "Percer les autres portes de coffre trouvées par modèle",
	toggle_before_ch3 = "Percer des coffres avant le chapitre 3",
	toggle_hack_alarm = "Proposer le piratage après destruction des images de caméra",
	toggle_hack_room = "Proposer le piratage aux serveurs et salles de sécurité",
	toggle_hack_reset = "Réussir le piratage réinitialise aussi l'alarme",
	toggle_return_stars = "Revenir dans la banque après le braquage donne 2 étoiles",
	menu_use_charges = "Chaque perçage coûte une charge",
	menu_buy = "Acheter une charge (vous en avez {charges})",
	menu_buy_help = "Paie le prix d'une charge.",
	menu_give = "Me donner une perceuse et des charges",
	menu_give_help = "Gratuit. Chaque appui ajoute des charges.",
	menu_close = "Fermer les coffres ouverts",
	menu_mark = "Marquer ou retirer une salle de sécurité ici",
	menu_mark_help = "Pour une banque où le piratage n'est pas proposé.",
	menu_practice = "S'entraîner au piratage ici",
	menu_practice_help = "Fermez le menu, puis appuyez sur votre bouton de départ.",
	menu_search = "Tester la recherche de police ici",
	menu_search_help = "Pour les tests : demande au jeu d'envoyer la police fouiller ici.",
	menu_reset = "Rétablir tous les réglages par défaut",
	menu_reset_help = "Conserve votre perceuse et vos charges.",
	menu_door = "Porte : {name}",

	-- Menu VISE : pages de valeurs
	page_drill = "Ultimate Bank Heist : mini-jeu et commandes",
	page_money = "Ultimate Bank Heist : butin, alarme et distances",
	page_help = "Chaque appui change la valeur d'un cran.",
	menu_range = "De {low} à {high}, par pas de {step}.",
	setting_drill_seconds = "Temps de perçage (secondes dans la zone)",
	setting_zone = "Taille de la zone idéale",
	setting_zone_hold = "Durée d'un niveau (secondes)",
	setting_heat_up = "Chauffe quand on force trop",
	setting_cool = "Refroidissement",
	setting_jam_seconds = "Alerte avant surchauffe (secondes)",
	setting_low_seconds = "Alerte de pression trop faible (secondes)",
	setting_alarm_chance = "Risque d'alarme par surchauffe",
	setting_wanted = "Étoiles de recherche si l'alarme sonne",
	setting_charge_price = "Prix d'une charge",
	setting_free_charges = "Charges fournies avec la perceuse",
	setting_reach = "Portée vers une porte de coffre (mètres)",
	setting_height = "Écart de hauteur permis (mètres)",
	setting_step_back = "Recul avant l'ouverture (mètres)",
	setting_cash_radius = "Recherche d'argent du coffre (mètres)",
	setting_store_radius = "Taille de Yasmani's Smoke Shop (mètres)",
	setting_box_loot = "Casiers garnis, petites banques (%)",
	setting_cart_stacks = "Liasses marquées sur le chariot",
	setting_hack_speed = "Vitesse du signal de piratage",
	setting_hack_lives = "Vies de piratage",
	setting_hack_levels = "Niveaux de piratage à réussir",

	-- Menu VISE : commandes
	menu_control = "{action}, {kind} : {value}",
	action_start = "Départ",
	action_left = "Gauche",
	action_right = "Droite",
	action_stop = "Arrêt",
	kind_key = "touche",
	kind_pad = "bouton",
}

return Lang
