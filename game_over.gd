extends CanvasLayer

signal reintentar_sala_solicitado()

@export var escena_menu_inicio: String = "res://escenas/MenuInicio.tscn"

@onready var contenedor: Control = $ContenedorGameOver
@onready var lbl_motivo: Label = $ContenedorGameOver/CenterContainer/VBoxContainer/LblMotivo
@onready var btn_reintentar: Button = $ContenedorGameOver/CenterContainer/VBoxContainer/BtnReintentar
@onready var btn_menu: Button = $ContenedorGameOver/CenterContainer/VBoxContainer/BtnMenu

var _fx_root: Control = null
var _vigneta: ColorRect = null
var _sangre: ColorRect = null
var _estatica: ColorRect = null
var _pixeles_muertos: Control = null
var _personaje: Control = null
var _tiempo_fx: float = 0.0
var _activo_fx: bool = false

func _ready() -> void:
	# Los botones deben seguir respondiendo aunque el árbol esté pausado.
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("pantalla_game_over")
	contenedor.visible = false
	btn_reintentar.pressed.connect(_on_reintentar_pressed)
	btn_menu.pressed.connect(_on_menu_pressed)
	_crear_fx_muerte()

func _crear_fx_muerte() -> void:
	_fx_root = Control.new()
	_fx_root.name = "FXMuerte"
	_fx_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_root.visible = false
	add_child(_fx_root)
	move_child(_fx_root, 0)

	_vigneta = ColorRect.new()
	_vigneta.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vigneta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vigneta.color = Color(0.35, 0.0, 0.0, 0.0)
	_fx_root.add_child(_vigneta)

	_sangre = ColorRect.new()
	_sangre.anchor_left = 0.0
	_sangre.anchor_right = 1.0
	_sangre.anchor_top = 0.0
	_sangre.anchor_bottom = 0.0
	_sangre.offset_bottom = 0.0
	_sangre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sangre.color = Color(0.45, 0.02, 0.02, 0.55)
	_fx_root.add_child(_sangre)

	_estatica = ColorRect.new()
	_estatica.set_anchors_preset(Control.PRESET_FULL_RECT)
	_estatica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_estatica.color = Color(1,1,1,0.0)
	_fx_root.add_child(_estatica)

	_pixeles_muertos = Control.new()
	_pixeles_muertos.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pixeles_muertos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_root.add_child(_pixeles_muertos)
	# crear algunos pixeles muertos
	for i in range(40):
		var p := ColorRect.new()
		p.size = Vector2(randf_range(2, 8), randf_range(2, 8))
		p.position = Vector2(randf_range(0, 1280), randf_range(0, 720))
		p.color = Color(randf_range(0.2,1.0), randf_range(0.0,0.2), randf_range(0.0,0.2), randf_range(0.3,0.9))
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pixeles_muertos.add_child(p)

	# Personaje cayendo (silueta simple)
	_personaje = Control.new()
	_personaje.name = "PersonajeCayendo"
	_personaje.anchor_left = 0.5
	_personaje.anchor_right = 0.5
	_personaje.anchor_top = 0.0
	_personaje.anchor_bottom = 0.0
	_personaje.offset_left = -20.0
	_personaje.offset_right = 20.0
	_personaje.offset_top = -120.0
	_personaje.offset_bottom = -40.0
	_personaje.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_root.add_child(_personaje)
	_crear_silueta_personaje(_personaje)

func _crear_silueta_personaje(padre: Control) -> void:
	var c := Color(0.1, 0.1, 0.12, 0.95)
	var partes := [
		Rect2(Vector2(16, 0), Vector2(10, 10)), # cabeza
		Rect2(Vector2(13, 10), Vector2(16, 24)), # torso
		Rect2(Vector2(6, 12), Vector2(7, 18)), # brazo
		Rect2(Vector2(29, 12), Vector2(7, 18)), # brazo
		Rect2(Vector2(13, 34), Vector2(7, 24)), # pierna
		Rect2(Vector2(22, 34), Vector2(7, 24)), # pierna
	]
	for r in partes:
		var rc := ColorRect.new()
		rc.position = r.position
		rc.size = r.size
		rc.color = c
		rc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		padre.add_child(rc)

func _process(delta: float) -> void:
	if not _activo_fx or _fx_root == null:
		return
	_tiempo_fx += delta
	var t := clampf(_tiempo_fx / 1.8, 0.0, 1.0)
	# sangre baja desde arriba
	_sangre.offset_bottom = lerpf(0.0, get_viewport().get_visible_rect().size.y * 0.75, ease(t, 0.7))
	_sangre.color.a = lerpf(0.0, 0.62, t)
	# viñeta roja
	_vigneta.color = Color(0.35, 0.0, 0.0, lerpf(0.0, 0.35, t))
	# estática / parpadeo
	var flicker := 0.08 + 0.06 * sin(_tiempo_fx * 40.0)
	_estatica.color = Color(0.8, 0.8, 0.8, flicker * t)
	# pixeles muertos aparecen
	_pixeles_muertos.modulate.a = lerpf(0.0, 1.0, t)
	for ch in _pixeles_muertos.get_children():
		if randf() < 0.08:
			(ch as ColorRect).position = Vector2(randf_range(0, get_viewport().get_visible_rect().size.x), randf_range(0, get_viewport().get_visible_rect().size.y))
	# personaje cayendo
	_personaje.offset_top = lerpf(-120.0, get_viewport().get_visible_rect().size.y * 0.45, ease(minf(_tiempo_fx / 1.2, 1.0), 1.6))
	_personaje.offset_bottom = _personaje.offset_top + 80.0
	_personaje.rotation = sin(_tiempo_fx * 3.0) * 0.2

func mostrar_game_over(motivo: String = "GAME OVER") -> void:
	lbl_motivo.text = motivo
	contenedor.visible = true
	_fx_root.visible = true
	_activo_fx = true
	_tiempo_fx = 0.0
	_sangre.offset_bottom = 0.0
	_personaje.offset_top = -120.0
	_personaje.offset_bottom = -40.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	btn_reintentar.grab_focus()

func ocultar_game_over() -> void:
	contenedor.visible = false
	if _fx_root:
		_fx_root.visible = false
	_activo_fx = false

func _on_reintentar_pressed() -> void:
	ocultar_game_over()
	reintentar_sala_solicitado.emit()

func _on_menu_pressed() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(escena_menu_inicio)
