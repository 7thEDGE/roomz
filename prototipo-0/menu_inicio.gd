extends Control

@export var escena_juego: String = "res://escenas/MundoPrincipal.tscn"

@onready var btn_jugar: Button = $ContenedorMenu/CenterContainer/VBoxContainer/BtnJugar
@onready var btn_graficos: Button = $ContenedorMenu/CenterContainer/VBoxContainer/BtnGraficos
@onready var btn_salir: Button = $ContenedorMenu/CenterContainer/VBoxContainer/BtnSalir
@onready var panel_graficos: PanelContainer = $PanelGraficos

var _luz_fondo: SpotLight3D = null
var _bestia: Node3D = null
var _tiempo_preview: float = 0.0

func _ready() -> void:
	# La raíz debe ocupar toda la ventana para que el CenterContainer pueda centrar.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	btn_jugar.pressed.connect(_on_jugar_pressed)
	btn_graficos.pressed.connect(_on_graficos_pressed)
	btn_salir.pressed.connect(_on_salir_pressed)
	btn_jugar.grab_focus()
	panel_graficos.visible = false
	_crear_preview()

func _process(delta: float) -> void:
	if _luz_fondo == null:
		return
	_tiempo_preview += delta
	# Parpadeo muy leve: la luz del fondo no es estable del todo.
	_luz_fondo.light_energy = 9.0 + sin(_tiempo_preview * 2.3) * 0.35 + sin(_tiempo_preview * 7.1) * 0.15
	if _bestia:
		_bestia.position.y = 1.0 + sin(_tiempo_preview * 1.1) * 0.03

func _on_jugar_pressed() -> void:
	get_tree().change_scene_to_file(escena_juego)

func _on_graficos_pressed() -> void:
	panel_graficos.visible = not panel_graficos.visible
	if panel_graficos.visible:
		var boton := panel_graficos.get_node_or_null("VBox/BotonCambiarGraficos") as Button
		if boton:
			boton.grab_focus()
	else:
		btn_graficos.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	# ESC cierra el panel de gráficos antes de cualquier otra cosa.
	if event.is_action_pressed("ui_cancel") and panel_graficos.visible:
		panel_graficos.visible = false
		btn_graficos.grab_focus()
		get_viewport().set_input_as_handled()

func _on_salir_pressed() -> void:
	get_tree().quit()

# ---------- Preview del pasillo ----------
# Se construye por código para no ensuciar el .tscn con decenas de mallas.
func _crear_preview() -> void:
	var viewport := get_node_or_null("VistaPrevia/EscenaPreview") as SubViewport
	if viewport == null:
		return

	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = Color(0.01, 0.015, 0.03, 1)
	ambiente.ambient_light_color = Color(0.24, 0.31, 0.45, 1)
	ambiente.ambient_light_energy = 0.8
	var nodo_ambiente := WorldEnvironment.new()
	nodo_ambiente.environment = ambiente
	viewport.add_child(nodo_ambiente)

	var mat_pared := StandardMaterial3D.new()
	mat_pared.albedo_color = Color(0.12, 0.14, 0.18, 1)
	mat_pared.roughness = 0.95
	var mat_suelo := StandardMaterial3D.new()
	mat_suelo.albedo_color = Color(0.09, 0.10, 0.13, 1)
	mat_suelo.roughness = 1.0
	var mat_viga := StandardMaterial3D.new()
	mat_viga.albedo_color = Color(0.055, 0.065, 0.085, 1)
	var mat_bestia := StandardMaterial3D.new()
	mat_bestia.albedo_color = Color(0.008, 0.008, 0.01, 1)
	mat_bestia.roughness = 1.0
	var mat_brillo := StandardMaterial3D.new()
	mat_brillo.albedo_color = Color(1.0, 0.72, 0.42, 1)
	mat_brillo.emission_enabled = true
	mat_brillo.emission = Color(1.0, 0.55, 0.25, 1)
	mat_brillo.emission_energy_multiplier = 3.0

	# Pasillo largo: suelo, techo, paredes y fondo.
	_crear_caja(viewport, "Suelo", Vector3(4.4, 0.2, 38), Vector3(0, -0.1, -18), mat_suelo)
	_crear_caja(viewport, "Techo", Vector3(4.4, 0.2, 38), Vector3(0, 3.6, -18), mat_pared)
	_crear_caja(viewport, "ParedIzq", Vector3(0.2, 3.6, 38), Vector3(-2.2, 1.8, -18), mat_pared)
	_crear_caja(viewport, "ParedDer", Vector3(0.2, 3.6, 38), Vector3(2.2, 1.8, -18), mat_pared)
	_crear_caja(viewport, "Fondo", Vector3(4.4, 3.6, 0.2), Vector3(0, 1.8, -37), mat_pared)

	# Vigas cada 4 m para que se aprecie la profundidad.
	for i in range(9):
		var z: float = -2.0 - i * 4.0
		_crear_caja(viewport, "VigaTecho%d" % i, Vector3(4.4, 0.18, 0.18), Vector3(0, 3.45, z), mat_viga)
		_crear_caja(viewport, "VigaIzq%d" % i, Vector3(0.18, 3.6, 0.18), Vector3(-2.05, 1.8, z), mat_viga)
		_crear_caja(viewport, "VigaDer%d" % i, Vector3(0.18, 3.6, 0.18), Vector3(2.05, 1.8, z), mat_viga)

	# Puerta luminosa al final: recorta la silueta de la criatura.
	_crear_caja(viewport, "ResplandorFondo", Vector3(2.8, 3.8, 0.06), Vector3(0, 1.9, -36.8), mat_brillo)

	# La criatura, lejos, con la luz por detrás.
	_bestia = Node3D.new()
	_bestia.name = "BestiaPreview"
	_bestia.position = Vector3(0, 1.0, -33.5)
	viewport.add_child(_bestia)

	var torso := CapsuleMesh.new()
	torso.radius = 0.38
	torso.height = 1.5
	var cabeza := SphereMesh.new()
	cabeza.radius = 0.32
	cabeza.height = 0.64
	var hombros := BoxMesh.new()
	hombros.size = Vector3(1.05, 0.18, 0.38)
	var caderas := BoxMesh.new()
	caderas.size = Vector3(0.72, 0.18, 0.34)
	var brazo := CapsuleMesh.new()
	brazo.radius = 0.12
	brazo.height = 1.35
	var pierna := CapsuleMesh.new()
	pierna.radius = 0.16
	pierna.height = 1.1

	_crear_parte(_bestia, "Tronco", torso, Vector3(0, 0.8, 0), mat_bestia)
	_crear_parte(_bestia, "Hombros", hombros, Vector3(0, 1.45, 0), mat_bestia)
	_crear_parte(_bestia, "Cabeza", cabeza, Vector3(0, 2.0, 0), mat_bestia)
	_crear_parte(_bestia, "Caderas", caderas, Vector3(0, 0.05, 0), mat_bestia)
	_crear_parte(_bestia, "BrazoIzq", brazo, Vector3(-0.58, 0.75, 0), mat_bestia, Vector3(0, 0, 12))
	_crear_parte(_bestia, "BrazoDer", brazo, Vector3(0.58, 0.75, 0), mat_bestia, Vector3(0, 0, -12))
	_crear_parte(_bestia, "PiernaIzq", pierna, Vector3(-0.2, -0.45, 0), mat_bestia)
	_crear_parte(_bestia, "PiernaDer", pierna, Vector3(0.2, -0.45, 0), mat_bestia)

	# Luz detrás de la criatura, apuntando hacia la cámara.
	_luz_fondo = SpotLight3D.new()
	_luz_fondo.name = "LuzDetrasBestia"
	_luz_fondo.light_color = Color(1.0, 0.68, 0.38, 1)
	_luz_fondo.light_energy = 9.0
	_luz_fondo.spot_range = 30.0
	_luz_fondo.spot_angle = deg_to_rad(50.0)
	_luz_fondo.shadow_enabled = false
	_luz_fondo.position = Vector3(0, 2.6, -35.5)
	viewport.add_child(_luz_fondo)
	_luz_fondo.look_at(Vector3(0, 1.4, -20), Vector3.UP)

	# Un poco de relleno azulado cerca de la cámara para ver el pasillo.
	var relleno := OmniLight3D.new()
	relleno.name = "RellenoPasillo"
	relleno.light_color = Color(0.35, 0.5, 0.8, 1)
	relleno.light_energy = 1.2
	relleno.omni_range = 18.0
	relleno.shadow_enabled = false
	relleno.position = Vector3(0, 2.8, 2.0)
	viewport.add_child(relleno)

	var relleno_lejano := OmniLight3D.new()
	relleno_lejano.name = "RellenoLejano"
	relleno_lejano.light_color = Color(0.3, 0.42, 0.65, 1)
	relleno_lejano.light_energy = 0.9
	relleno_lejano.omni_range = 14.0
	relleno_lejano.shadow_enabled = false
	relleno_lejano.position = Vector3(0, 2.6, -14.0)
	viewport.add_child(relleno_lejano)

	var camara := Camera3D.new()
	camara.name = "CamaraPreview"
	camara.fov = 70.0
	camara.near = 0.1
	camara.far = 100.0
	camara.position = Vector3(0, 1.6, 0)
	viewport.add_child(camara)
	camara.look_at(Vector3(0, 1.6, -33.0), Vector3.UP)
	camara.current = true

func _crear_caja(raiz: Node, nombre: String, tam: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var malla := MeshInstance3D.new()
	malla.name = nombre
	var mesh := BoxMesh.new()
	mesh.size = tam
	malla.mesh = mesh
	malla.position = pos
	malla.material_override = mat
	raiz.add_child(malla)
	return malla

func _crear_parte(raiz: Node, nombre: String, mesh: Mesh, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var malla := MeshInstance3D.new()
	malla.name = nombre
	malla.mesh = mesh
	malla.position = pos
	malla.rotation_degrees = rot_deg
	malla.material_override = mat
	raiz.add_child(malla)
	return malla
