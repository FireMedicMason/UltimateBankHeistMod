-- The Ultimate Bank Heist Mod: todos los textos del mod en español, y sus colores. Edita este archivo para cambiarlos.
-- Guárdalo y recarga los scripts o reinicia el juego. El instalador conserva tu versión al actualizar el mod.
--
-- COLORES
--   {red}palabra              colorea la palabra que sigue a la etiqueta
--   palabra{red}              colorea la palabra anterior a la etiqueta
--   {red}dos palabras{/}      colorea todo hasta {/}
--   {bold}                    funciona igual, para la letra negrita
--   Cualquier nombre de la lista "colors" de abajo sirve de etiqueta, y puedes añadir los tuyos.
--
-- BOTONES (muestran lo elegido en el menú, como imagen de botón)
--   {button}        el botón del que habla el mensaje (el de inicio)
--   {start_button}  {left_button}  {right_button}  {stop_button}
--
-- Las demás palabras entre {llaves}, como {price} o {charges}, las rellena el mod.
-- El menú de VISE no puede mostrar colores ni imágenes de botones, así que su texto es simple.
-- Si este archivo tiene un error, el mod usa el texto en inglés incluido y explica el motivo en vise.log.

local Lang = {}

-- El nombre que muestra el botón Idioma del menú.
Lang.name = "Español"

-- { rojo, verde, azul } de 0 a 255. "text" es el color de todo lo que no tiene etiqueta de color.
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
	mint = { 77, 255, 158 }, -- la pantalla para anular la alarma
	teal = { 46, 168, 111 }, -- la pantalla para anular la alarma
}

-- Lo que dicen las imágenes de los botones.
Lang.buttons = { LB = "L1", RB = "R1", LT = "L2", RT = "R2" }

Lang.text = {
	-- Mensajes en la parte inferior de la pantalla
	prompt_collect = "{button} Recoger tu {yellow}Taladro",
	prompt_buy = "{button} Comprar una {yellow}carga por ${price} (tienes {charges})",
	prompt_drill = "{button} para empezar a taladrar esta {green}bóveda.",
	prompt_bypass = "{button} Anular la {green}alarma    Mantén {stop_button} No, gracias",
	police_warning = "La protección contra la policía termina en {seconds} segundos.",
	bypass_success = "Alarma {green}anulada con éxito, la policía no actuará durante {seconds} segundos cuando salgas del banco.",
	witness = "Un {red}testigo ha denunciado el atraco. La policía está en camino.",
	no_drill_notice = "No tienes un taladro. Recoge uno en {store} o en el menú de The Ultimate Bank Heist Mod.",

	-- Mientras taladras
	drill_help_1 = "Mantén ligeramente {left_button} y {right_button} y quédate",
	drill_help_2 = "dentro de los niveles de taladrado indicados.",
	drill_help_3 = "{stop_button} Salir",
	drill_weak = "{yellow}Presión de taladrado insuficiente, aprieta más.",
	drill_hot = "{darkred}{bold}¡Sobrecalentamiento!{/}{/} {red}Afloja el taladro.{/}",
	drill_fail_one = "{red}{seconds} segundo para que falle el taladro.{/}",
	drill_fail_many = "{red}{seconds} segundos para que falle el taladro.{/}",
	drill_progress = "Taladrando la bóveda: {percent}%",

	-- Mensajes en el cuadro de arriba a la izquierda
	need_drill = "Necesitas un taladro. Consíguelo en {store}.",
	need_charges = "No quedan cargas. Compra más en {store}.",
	drill_moved = "Taladrado detenido: te has alejado.",
	drill_stopped = "Taladrado detenido.",
	alarm_tripped = "¡El taladro se sobrecalentó y disparó la alarma!",
	overheated = "El taladro se sobrecalentó.",
	cracked = "Bóveda abierta: llévate el dinero de dentro.",
	step_back = "Retrocede. La puerta de la bóveda se abre cuando te apartes.",
	opening = "Abriendo la bóveda.",
	emptied = "Bóveda vaciada.",
	vaults_closed = "Bóvedas abiertas cerradas.",
	collected_one = "The Ultimate Bank Heist Mod listo. Taladro recogido, con {charges} carga.",
	collected_many = "The Ultimate Bank Heist Mod listo. Taladro recogido, con {charges} cargas.",
	given_one = "Tienes el taladro y {charges} carga.",
	given_many = "Tienes el taladro y {charges} cargas.",
	bought = "Carga comprada. Tienes {charges}.",
	buckme_unreachable = "No se pudo conectar con BuckMe. Inténtalo en un momento.",
	buckme_poor = "No hay dinero suficiente en BuckMe para una carga.",
	bypass_practice_done = "Práctica completada.",
	bypass_failed = "No se pudo anular la alarma.",
	bypass_hit = "Anulación interrumpida: te han golpeado. Puedes volver a intentarlo.",
	bypass_aborted = "Anulación abandonada.",
	alarm_left = "La alarma se queda como está.",
	protection_ended = "La protección contra la policía ha terminado.",
	police_searching = "La policía está registrando los alrededores del banco. No saben quién eres.",
	search_marker = "La policía busca sospechosos en la zona.",
	suspect = "La policía te considera sospechoso.",
	search_accepted = "El juego aceptó una búsqueda policial aquí.",
	search_refused = "El juego rechazó todas las versiones.",
	room_saved = "Sala de seguridad guardada en {x}, {y}, {z}.",
	room_removed = "Sala de seguridad eliminada en {x}, {y}, {z}.",

	-- Nombres de las tiendas
	store_name = "Yasmani's Smoke Shop",
	pawn_name = "la casa de empeños Fast Cash",

	-- La pantalla para anular la alarma
	hack_title = "{teal}GHOSTLINE  ANULACIÓN DE ALARMA{/}",
	hack_subtitle = "{teal}- NO DEJES RASTRO -{/}",
	hack_level = "{mint}NIVEL {level} / {levels}{/}",
	hack_lives = "{mint}VIDAS {lives}{/}",
	hack_keys = "{teal}WASD / FLECHAS: DIRIGIR     RETROCESO: ABORTAR{/}",
	hack_pad = "{teal}CRUCETA / STICK IZQUIERDO: DIRIGIR     B: ABORTAR{/}",
	hack_lost = "{red}SEÑAL PERDIDA{/}",
	hack_cleared = "CIRCUITO ANULADO",

	-- Menú de VISE: página principal
	menu_language = "Idioma: {name}",
	menu_language_help = "Pulsa para pasar al siguiente idioma.",
	menu_title = "The Ultimate Bank Heist Mod",
	menu_about = "Versión {version}. Ajustes predefinidos y opciones.",
	menu_difficulty = "Dificultad: {name}",
	menu_difficulty_help = "Aplicar este ajuste.",
	preset_Easy = "Fácil",
	preset_Normal = "Normal",
	preset_Hard = "Difícil",
	toggle_keep_open = "Mantener la bóveda abierta hasta llevarse todo el dinero",
	toggle_include_banks = "Taladrar las 8 bóvedas de banco registradas",
	toggle_include_vaults = "Taladrar otras puertas de bóveda halladas por modelo",
	toggle_before_ch3 = "Taladrar bóvedas antes del capítulo 3",
	toggle_hack_alarm = "Ofrecer anular la alarma al destruir las grabaciones",
	toggle_hack_room = "Ofrecerlo en servidores y salas de seguridad",
	toggle_hack_reset = "Anular la alarma también reinicia la alarma del atraco",
	toggle_return_stars = "Volver al banco después del atraco te da 2 estrellas",
	menu_use_charges = "Taladrar gasta una carga",
	menu_buy = "Comprar una carga (tienes {charges})",
	menu_buy_help = "Paga el precio de una carga.",
	menu_give = "Darme un taladro y cargas",
	menu_give_help = "Gratis. Cada pulsación añade cargas.",
	menu_close = "Cerrar ahora las bóvedas abiertas",
	menu_mark = "Marcar o quitar una sala de seguridad aquí",
	menu_mark_help = "Para un banco donde no se ofrece anular la alarma.",
	menu_practice = "Practicar la anulación de alarma aquí",
	menu_practice_help = "Cierra el menú y pulsa tu botón de inicio.",
	menu_search = "Probar la búsqueda policial aquí",
	menu_search_help = "Para pruebas: pide al juego que la policía registre donde estás.",
	menu_reset = "Restablecer todos los ajustes",
	menu_reset_help = "Conserva tu taladro y tus cargas.",
	menu_door = "Puerta: {name}",

	-- Menú de VISE: páginas de valores
	page_drill = "Ultimate Bank Heist: minijuego y controles",
	page_money = "Ultimate Bank Heist: botín, alarma y distancias",
	page_help = "Cada pulsación cambia el valor un paso.",
	menu_range = "De {low} a {high}, en pasos de {step}.",
	setting_drill_seconds = "Tiempo de taladrado (segundos en la zona)",
	setting_zone = "Tamaño de la zona ideal",
	setting_zone_hold = "Segundos que dura un nivel",
	setting_heat_up = "Calentamiento al apretar demasiado",
	setting_cool = "Enfriamiento",
	setting_jam_seconds = "Aviso antes de sobrecalentar (segundos)",
	setting_low_seconds = "Aviso de poca presión (segundos)",
	setting_alarm_chance = "Probabilidad de alarma por sobrecalentar",
	setting_wanted = "Estrellas de búsqueda si salta la alarma",
	setting_charge_price = "Precio de una carga",
	setting_free_charges = "Cargas incluidas con el taladro",
	setting_reach = "Alcance a la puerta de la bóveda (metros)",
	setting_height = "Diferencia de altura permitida (metros)",
	setting_step_back = "Retroceso antes de que abra (metros)",
	setting_cash_radius = "Buscar dinero de la bóveda en (metros)",
	setting_store_radius = "Tamaño de Yasmani's Smoke Shop (metros)",
	setting_box_loot = "Cajas con botín en bancos pequeños (%)",
	setting_cart_stacks = "Fajos marcados en el carrito",
	setting_hack_speed = "Velocidad de la señal",
	setting_hack_lives = "Vidas para anular la alarma",
	setting_hack_levels = "Niveles que superar",

	-- Menú de VISE: controles
	menu_control = "{action}, {kind}: {value}",
	action_start = "Inicio",
	action_left = "Izquierda",
	action_right = "Derecha",
	action_stop = "Parar",
	kind_key = "tecla",
	kind_pad = "botón",
}

return Lang
