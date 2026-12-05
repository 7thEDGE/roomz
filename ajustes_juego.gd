# Autoload: GestorAjustes
# Guarda ajustes de juego que no son gráficos (por ahora, la sensibilidad).
# La configuración se mantiene entre escenas y entre partidas.
extends Node

signal sensibilidad_cambiada(valor: float)
signal sensibilidad_mando_cambiada(valor: float)
signal dispositivo_entrada_cambiado(es_mando: bool)
signal volumen_cambiado()
signal controles_cambiados()

var usando_mando: bool = false
var tipo_mando: String = "generico" # xbox, playstation, switch, generico
var volumen_musica: float = 0.8
var volumen_sfx: float = 0.8

const RUTA_CONFIG := "user://ajustes_juego.cfg"
const SENSIBILIDAD_MIN := 0.25
const SENSIBILIDAD_MAX := 2.5
const SENSIBILIDAD_DEFECTO := 1.0
const SENSIBILIDAD_MANDO_MIN := 0.25
const SENSIBILIDAD_MANDO_MAX := 3.0
const SENSIBILIDAD_MANDO_DEFECTO := 1.0

var sensibilidad_camara: float = SENSIBILIDAD_DEFECTO
var sensibilidad_mando: float = SENSIBILIDAD_MANDO_DEFECTO

const ACCIONES_REMAPEABLES := [
	"izquierda", "derecha", "adelante", "atras",
	"correr", "agacharse", "interactuar", "esconderse",
	"accion_principal", "reparar_terminal", "alternar_camara"
]
const NOMBRES_ACCIONES := {
	"izquierda":"Mover izquierda", "derecha":"Mover derecha", "adelante":"Mover adelante", "atras":"Mover atrás",
	"correr":"Correr", "agacharse":"Agacharse", "interactuar":"Interactuar", "esconderse":"Esconderse/Salir",
	"accion_principal":"Usar objeto", "reparar_terminal":"Reparar/Confirmar", "alternar_camara":"Cámara/Visor"
}

func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(RUTA_CONFIG) == OK:
		var valor: float = float(config.get_value("controles", "sensibilidad", SENSIBILIDAD_DEFECTO))
		sensibilidad_camara = clampf(valor, SENSIBILIDAD_MIN, SENSIBILIDAD_MAX)
		var valor_mando: float = float(config.get_value("controles", "sensibilidad_mando", SENSIBILIDAD_MANDO_DEFECTO))
		sensibilidad_mando = clampf(valor_mando, SENSIBILIDAD_MANDO_MIN, SENSIBILIDAD_MANDO_MAX)
		volumen_musica = clampf(float(config.get_value("audio", "musica", 0.8)), 0.0, 1.0)
		volumen_sfx = clampf(float(config.get_value("audio", "sfx", 0.8)), 0.0, 1.0)
	_cargar_remapeos()
	_aplicar_buses_audio()

func establecer_sensibilidad(valor: float) -> void:
	var nuevo: float = clampf(snappedf(valor, 0.05), SENSIBILIDAD_MIN, SENSIBILIDAD_MAX)
	if is_equal_approx(nuevo, sensibilidad_camara):
		return
	sensibilidad_camara = nuevo
	_guardar()
	sensibilidad_cambiada.emit(sensibilidad_camara)

func establecer_sensibilidad_mando(valor: float) -> void:
	var nuevo: float = clampf(snappedf(valor, 0.05), SENSIBILIDAD_MANDO_MIN, SENSIBILIDAD_MANDO_MAX)
	if is_equal_approx(nuevo, sensibilidad_mando):
		return
	sensibilidad_mando = nuevo
	_guardar()
	sensibilidad_mando_cambiada.emit(sensibilidad_mando)

func _detectar_tipo_mando() -> void:
	var nombre := ""
	for i in Input.get_connected_joypads():
		nombre = Input.get_joy_name(i).to_lower()
		break
	if nombre == "":
		tipo_mando = "generico"
		return
	if "dualsense" in nombre or "dualshock" in nombre or "ps4" in nombre or "ps5" in nombre or "playstation" in nombre or "sony" in nombre:
		tipo_mando = "playstation"
	elif "nintendo" in nombre or "switch" in nombre or "joy-con" in nombre or "pro controller" in nombre:
		tipo_mando = "switch"
	elif "xbox" in nombre or "xinput" in nombre or "microsoft" in nombre:
		tipo_mando = "xbox"
	else:
		# Muchos DirectInput genéricos; dejamos genérico/xbox-like
		tipo_mando = "generico"

func _input(event: InputEvent) -> void:
	var nuevo := usando_mando
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		# Ignorar drift pequeño
		if event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) < 0.25:
			return
		nuevo = true
		_detectar_tipo_mando()
	elif event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion:
		# Mouse motion pequeño siempre cuenta como teclado/mouse? solo si se mueve algo
		if event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length() < 0.5:
			return
		nuevo = false
	if nuevo != usando_mando:
		usando_mando = nuevo
		dispositivo_entrada_cambiado.emit(usando_mando)

func es_mando() -> bool:
	return usando_mando

func icono(accion: String) -> String:
	var ev := _evento_para_dispositivo(accion, usando_mando)
	if ev:
		return _texto_evento(ev)
	# fallback
	if usando_mando:
		var es_ps := tipo_mando == "playstation"
		var es_sw := tipo_mando == "switch"
		match accion:
			"interactuar", "interact": return "X" if es_ps else ("B" if es_sw else "A")
			"reparar", "accion_secundaria", "reparar_terminal": return "R2" if es_ps else ("ZR" if es_sw else "RT")
			"usar", "accion_principal": return "L2" if es_ps else ("ZL" if es_sw else "LT")
			"correr", "sprint": return "L3"
			"agacharse", "ctrl": return "O" if es_ps else ("A" if es_sw else "B")
			"camara", "visor", "alternar_camara": return "Triángulo" if es_ps else ("X" if es_sw else "Y")
			"saltar", "esconderse": return "X" if es_ps else ("B" if es_sw else "A")
			_: return accion.to_upper()
	else:
		match accion:
			"interactuar", "interact": return "E"
			"reparar", "accion_secundaria", "reparar_terminal": return "Clic Izq"
			"usar", "accion_principal": return "Clic Der"
			"correr", "sprint": return "Shift"
			"agacharse", "ctrl": return "Ctrl"
			"camara", "visor", "alternar_camara": return "Q"
			"linterna": return "F"
			"saltar", "esconderse": return "Espacio"
			_: return accion.to_upper()

func prompt_interactuar(texto: String) -> String:
	return "[%s] %s" % [icono("interactuar"), texto]

func prompt_mantener_interactuar(texto: String) -> String:
	if usando_mando:
		return "Mantén [%s] %s" % [icono("interactuar"), texto]
	return "Mantén [%s] %s" % [icono("interactuar"), texto]

func establecer_volumen_musica(v: float) -> void:
	volumen_musica = clampf(v, 0.0, 1.0)
	_aplicar_buses_audio()
	_guardar()
	volumen_cambiado.emit()

func establecer_volumen_sfx(v: float) -> void:
	volumen_sfx = clampf(v, 0.0, 1.0)
	_aplicar_buses_audio()
	_guardar()
	volumen_cambiado.emit()

func _asegurar_bus(nombre: String) -> int:
	var idx := AudioServer.get_bus_index(nombre)
	if idx == -1:
		AudioServer.add_bus(AudioServer.bus_count)
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, nombre)
		AudioServer.set_bus_send(idx, "Master")
	return idx

func _aplicar_buses_audio() -> void:
	var mi := _asegurar_bus("Musica")
	var si := _asegurar_bus("SFX")
	AudioServer.set_bus_volume_db(mi, linear_to_db(maxf(volumen_musica, 0.001)))
	AudioServer.set_bus_mute(mi, volumen_musica <= 0.001)
	AudioServer.set_bus_volume_db(si, linear_to_db(maxf(volumen_sfx, 0.001)))
	AudioServer.set_bus_mute(si, volumen_sfx <= 0.001)

func _guardar() -> void:
	var config := ConfigFile.new()
	config.load(RUTA_CONFIG)
	config.set_value("controles", "sensibilidad", sensibilidad_camara)
	config.set_value("controles", "sensibilidad_mando", sensibilidad_mando)
	config.set_value("audio", "musica", volumen_musica)
	config.set_value("audio", "sfx", volumen_sfx)
	# remapeos
	for accion in ACCIONES_REMAPEABLES:
		if not InputMap.has_action(accion):
			continue
		var eventos := InputMap.action_get_events(accion)
		var arr: Array = []
		for ev in eventos:
			arr.append(_serializar_evento(ev))
		config.set_value("remapeos", accion, arr)
	config.save(RUTA_CONFIG)

func _cargar_remapeos() -> void:
	var config := ConfigFile.new()
	if config.load(RUTA_CONFIG) != OK:
		return
	for accion in ACCIONES_REMAPEABLES:
		if not config.has_section_key("remapeos", accion):
			continue
		var arr = config.get_value("remapeos", accion, [])
		if typeof(arr) != TYPE_ARRAY or arr.is_empty():
			continue
		if not InputMap.has_action(accion):
			continue
		InputMap.action_erase_events(accion)
		for d in arr:
			var ev = _deserializar_evento(d)
			if ev:
				InputMap.action_add_event(accion, ev)

func _serializar_evento(ev: InputEvent) -> Dictionary:
	if ev is InputEventKey:
		var k := ev as InputEventKey
		return {"tipo":"key","keycode":k.keycode,"physical":k.physical_keycode}
	if ev is InputEventMouseButton:
		var m := ev as InputEventMouseButton
		return {"tipo":"mouse","button":m.button_index}
	if ev is InputEventJoypadButton:
		var j := ev as InputEventJoypadButton
		return {"tipo":"joybtn","button":j.button_index}
	if ev is InputEventJoypadMotion:
		var jm := ev as InputEventJoypadMotion
		return {"tipo":"joyaxis","axis":jm.axis,"value":jm.axis_value}
	return {}

func _deserializar_evento(d) -> InputEvent:
	if typeof(d) != TYPE_DICTIONARY:
		return null
	match str(d.get("tipo","")):
		"key":
			var k := InputEventKey.new()
			k.keycode = int(d.get("keycode",0))
			k.physical_keycode = int(d.get("physical", k.keycode))
			return k
		"mouse":
			var m := InputEventMouseButton.new()
			m.button_index = int(d.get("button",1))
			return m
		"joybtn":
			var j := InputEventJoypadButton.new()
			j.button_index = int(d.get("button",0))
			return j
		"joyaxis":
			var jm := InputEventJoypadMotion.new()
			jm.axis = int(d.get("axis",0))
			jm.axis_value = float(d.get("value",0.0))
			return jm
	return null

func obtener_nombre_evento(accion: String) -> String:
	var ev := _evento_para_dispositivo(accion, usando_mando)
	if ev == null:
		ev = _evento_para_dispositivo(accion, not usando_mando)
	return _texto_evento(ev) if ev else "-"

func _evento_para_dispositivo(accion: String, mando: bool) -> InputEvent:
	if not InputMap.has_action(accion):
		return null
	for ev in InputMap.action_get_events(accion):
		if mando and (ev is InputEventJoypadButton or ev is InputEventJoypadMotion):
			return ev
		if not mando and (ev is InputEventKey or ev is InputEventMouseButton):
			return ev
	return null

func _texto_evento(ev: InputEvent) -> String:
	if ev is InputEventKey:
		var k := ev as InputEventKey
		var code := k.physical_keycode if k.physical_keycode != 0 else k.keycode
		var t := OS.get_keycode_string(code)
		return t if t != "" else "Tecla"
	if ev is InputEventMouseButton:
		match (ev as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT: return "Clic Izq"
			MOUSE_BUTTON_RIGHT: return "Clic Der"
			MOUSE_BUTTON_MIDDLE: return "Clic Medio"
			_: return "Mouse %d" % (ev as InputEventMouseButton).button_index
	if ev is InputEventJoypadButton:
		return _nombre_boton_joy((ev as InputEventJoypadButton).button_index)
	if ev is InputEventJoypadMotion:
		var jm := ev as InputEventJoypadMotion
		if jm.axis == JOY_AXIS_LEFT_X: return "Stick Izq X"
		if jm.axis == JOY_AXIS_LEFT_Y: return "Stick Izq Y"
		if jm.axis == JOY_AXIS_RIGHT_X: return "Stick Der X"
		if jm.axis == JOY_AXIS_RIGHT_Y: return "Stick Der Y"
		if jm.axis == JOY_AXIS_TRIGGER_LEFT: return "L2/LT"
		if jm.axis == JOY_AXIS_TRIGGER_RIGHT: return "R2/RT"
		return "Eje %d" % jm.axis
	return "-"

func _nombre_boton_joy(btn: int) -> String:
	var es_ps := tipo_mando == "playstation"
	var es_sw := tipo_mando == "switch"
	match btn:
		JOY_BUTTON_A: return "X" if es_ps else ("B" if es_sw else "A")
		JOY_BUTTON_B: return "O" if es_ps else ("A" if es_sw else "B")
		JOY_BUTTON_X: return "Cuadrado" if es_ps else ("Y" if es_sw else "X")
		JOY_BUTTON_Y: return "Triángulo" if es_ps else ("X" if es_sw else "Y")
		JOY_BUTTON_LEFT_SHOULDER: return "L1" if es_ps else ("L" if es_sw else "LB")
		JOY_BUTTON_RIGHT_SHOULDER: return "R1" if es_ps else ("R" if es_sw else "RB")
		JOY_BUTTON_LEFT_STICK: return "L3"
		JOY_BUTTON_RIGHT_STICK: return "R3"
		JOY_BUTTON_DPAD_UP: return "D-Pad Arriba"
		JOY_BUTTON_DPAD_DOWN: return "D-Pad Abajo"
		JOY_BUTTON_DPAD_LEFT: return "D-Pad Izq"
		JOY_BUTTON_DPAD_RIGHT: return "D-Pad Der"
		JOY_BUTTON_START: return "Options/Start"
		JOY_BUTTON_BACK: return "Share/Back"
		_: return "Botón %d" % btn

func remapear_accion(accion: String, evento: InputEvent) -> void:
	if not InputMap.has_action(accion):
		return
	# quitar eventos del mismo tipo de dispositivo para esa acción
	var mantener: Array = []
	var es_mando := (evento is InputEventJoypadButton or evento is InputEventJoypadMotion)
	for ev in InputMap.action_get_events(accion):
		var ev_mando := (ev is InputEventJoypadButton or ev is InputEventJoypadMotion)
		if ev_mando != es_mando:
			mantener.append(ev)
	InputMap.action_erase_events(accion)
	for ev in mantener:
		InputMap.action_add_event(accion, ev)
	InputMap.action_add_event(accion, evento)
	_guardar()
	controles_cambiados.emit()

func restablecer_controles() -> void:
	InputMap.load_from_project_settings()
	_guardar()
	controles_cambiados.emit()
