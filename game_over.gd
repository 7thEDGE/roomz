extends CanvasLayer

signal reintentar_sala_solicitado()

@export var escena_menu_inicio: String = "res://escenas/MenuInicio.tscn"

@onready var contenedor: Control = $ContenedorGameOver
@onready var lbl_motivo: Label = $ContenedorGameOver/CenterContainer/VBoxContainer/LblMotivo
@onready var btn_reintentar: Button = $ContenedorGameOver/CenterContainer/VBoxContainer/BtnReintentar
@onready var btn_menu: Button = $ContenedorGameOver/CenterContainer/VBoxContainer/BtnMenu

func _ready() -> void:
	# Los botones deben seguir respondiendo aunque el árbol esté pausado.
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("pantalla_game_over")
	contenedor.visible = false
	btn_reintentar.pressed.connect(_on_reintentar_pressed)
	btn_menu.pressed.connect(_on_menu_pressed)

func mostrar_game_over(motivo: String = "GAME OVER") -> void:
	lbl_motivo.text = motivo
	contenedor.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	btn_reintentar.grab_focus()

func ocultar_game_over() -> void:
	contenedor.visible = false

func _on_reintentar_pressed() -> void:
	ocultar_game_over()
	reintentar_sala_solicitado.emit()

func _on_menu_pressed() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(escena_menu_inicio)
