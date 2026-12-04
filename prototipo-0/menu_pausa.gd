extends CanvasLayer

@export var escena_menu_inicio: String = "res://escenas/MenuInicio.tscn"

@onready var contenedor: Control = $ContenedorPausa
@onready var btn_reanudar: Button = $ContenedorPausa/CenterContainer/VBoxContainer/BtnReanudar
@onready var btn_menu: Button = $ContenedorPausa/CenterContainer/VBoxContainer/BtnMenu
@onready var btn_graficos: Button = $ContenedorPausa/CenterContainer/VBoxContainer/BtnGraficos
@onready var panel_graficos: PanelContainer = $ContenedorPausa/PanelGraficos

var pausado: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	contenedor.visible = false
	btn_reanudar.pressed.connect(_on_reanudar_pressed)
	btn_menu.pressed.connect(_on_menu_pressed)
	if btn_graficos:
		btn_graficos.pressed.connect(_on_graficos_pressed)

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	# Si ya apareció el Game Over, ESC no debe abrir el menú de pausa encima.
	if _hay_game_over_visible():
		return
	alternar_pausa()

func _hay_game_over_visible() -> bool:
	for pantalla in get_tree().get_nodes_in_group("pantalla_game_over"):
		# El CanvasLayer siempre está visible; lo que se muestra u oculta es su panel.
		var panel = pantalla.get_node_or_null("ContenedorGameOver")
		if panel != null and panel.visible:
			return true
	return false

func alternar_pausa() -> void:
	pausado = !pausado
	get_tree().paused = pausado
	contenedor.visible = pausado
	if panel_graficos:
		panel_graficos.visible = false

	if pausado:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		btn_reanudar.grab_focus()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_graficos_pressed() -> void:
	if panel_graficos:
		panel_graficos.visible = not panel_graficos.visible

func _on_reanudar_pressed() -> void:
	if pausado:
		alternar_pausa()

func _on_menu_pressed() -> void:
	get_tree().paused = false
	pausado = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(escena_menu_inicio)
