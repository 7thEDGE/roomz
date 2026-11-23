extends Control

@export var escena_juego: String = "res://escenas/MundoPrincipal.tscn"

@onready var btn_jugar: Button = $CenterContainer/VBoxContainer/BtnJugar
@onready var btn_salir: Button = $CenterContainer/VBoxContainer/BtnSalir

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	btn_jugar.pressed.connect(_on_jugar_pressed)
	btn_salir.pressed.connect(_on_salir_pressed)
	btn_jugar.grab_focus()

func _on_jugar_pressed() -> void:
	get_tree().change_scene_to_file(escena_juego)

func _on_salir_pressed() -> void:
	get_tree().quit()
