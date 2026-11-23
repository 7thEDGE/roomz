extends CanvasLayer

@export var escena_menu_inicio: String = "res://escenas/MenuInicio.tscn"

@onready var contenedor: Control = $ContenedorPausa
@onready var btn_reanudar: Button = $ContenedorPausa/CenterContainer/VBoxContainer/BtnReanudar
@onready var btn_menu: Button = $ContenedorPausa/CenterContainer/VBoxContainer/BtnMenu

var pausado: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	contenedor.visible = false
	btn_reanudar.pressed.connect(_on_reanudar_pressed)
	btn_menu.pressed.connect(_on_menu_pressed)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		alternar_pausa()

func alternar_pausa() -> void:
	pausado = !pausado
	get_tree().paused = pausado
	contenedor.visible = pausado

	if pausado:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		btn_reanudar.grab_focus()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_reanudar_pressed() -> void:
	if pausado:
		alternar_pausa()

func _on_menu_pressed() -> void:
	get_tree().paused = false
	pausado = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(escena_menu_inicio)
