extends Control

@export var escena_juego: String = "res://escenas/MundoPrincipal.tscn"

@onready var btn_jugar: Button = $ContenedorMenu/CenterContainer/VBoxContainer/BtnJugar
@onready var btn_graficos: Button = $ContenedorMenu/CenterContainer/VBoxContainer/BtnGraficos
@onready var btn_salir: Button = $ContenedorMenu/CenterContainer/VBoxContainer/BtnSalir
@onready var panel_graficos: PanelContainer = $PanelGraficos
var _btn_continuar: Button = null

var _luz_fondo: SpotLight3D = null
var _bestia: Node3D = null
var _cam_preview: Camera3D = null
var _tiempo_preview: float = 0.0

func _ready() -> void:
	# La raíz debe ocupar toda la ventana para que el CenterContainer pueda centrar.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_crear_boton_continuar_si_hay_guardado()
	btn_jugar.pressed.connect(_on_jugar_pressed)
	btn_graficos.pressed.connect(_on_graficos_pressed)
	btn_salir.pressed.connect(_on_salir_pressed)
	if _btn_continuar:
		_btn_continuar.grab_focus()
	else:
		btn_jugar.grab_focus()
	panel_graficos.visible = false
	_crear_preview()

func _process(delta: float) -> void:
	_tiempo_preview += delta
	if _luz_fondo:
		var flick := sin(_tiempo_preview * 12.0) * 1.8 + sin(_tiempo_preview * 29.0) * 1.4 + sin(_tiempo_preview * 55.0) * 0.9
		if fmod(_tiempo_preview, 0.7) < 0.07 or fmod(_tiempo_preview, 1.6) < 0.06 or fmod(_tiempo_preview, 2.3) < 0.05:
			flick -= 12.0
		_luz_fondo.light_energy = clampf(28.0 + flick, 0.5, 34.0)

	if _bestia:
		# No flotando: base fija, glitch breve (sin desaparecer)
		var base_pos := Vector3(-0.1, 0.9, -12.5)
		var glitch := randf() < 0.06
		_bestia.visible = true
		if glitch:
			_bestia.position = base_pos + Vector3(randf_range(-0.03, 0.03), 0.0, randf_range(-0.03, 0.03))
			_bestia.rotation_degrees = Vector3(0, -8.0 + randf_range(-4, 4), 0.0 + randf_range(-1.5, 1.5))
		else:
			_bestia.position = base_pos
			_bestia.rotation_degrees = Vector3(0, -8.0 + sin(_tiempo_preview * 0.25) * 1.5, sin(_tiempo_preview * 0.7) * 0.5)
		_bestia.scale = Vector3.ONE

	if _cam_preview:
		_cam_preview.position.x = -1.2 + sin(_tiempo_preview * 0.35) * 0.12
		_cam_preview.position.y = 1.55 + sin(_tiempo_preview * 0.6) * 0.04
		_cam_preview.look_at(Vector3(0.4, 1.6, -12.5), Vector3.UP)

func _crear_boton_continuar_si_hay_guardado() -> void:
	if not FileAccess.file_exists("user://partida.cfg"):
		return
	var vbox := btn_jugar.get_parent()
	if vbox == null:
		return
	_btn_continuar = Button.new()
	_btn_continuar.name = "BtnContinuar"
	_btn_continuar.text = "Continuar"
	_btn_continuar.custom_minimum_size = btn_jugar.custom_minimum_size
	vbox.add_child(_btn_continuar)
	vbox.move_child(_btn_continuar, btn_jugar.get_index())
	_btn_continuar.pressed.connect(_on_continuar_pressed)

func _on_continuar_pressed() -> void:
	var f := FileAccess.open("user://continuar.flag", FileAccess.WRITE)
	if f:
		f.store_string("1")
		f.close()
	get_tree().change_scene_to_file(escena_juego)

func _on_jugar_pressed() -> void:
	# nuevo juego: no usar continuar
	if FileAccess.file_exists("user://continuar.flag"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://continuar.flag"))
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
	ambiente.ambient_light_color = Color(0.08, 0.1, 0.16, 1)
	ambiente.ambient_light_energy = 0.05
	ambiente.fog_enabled = true
	ambiente.fog_light_color = Color(0.03, 0.04, 0.06, 1)
	ambiente.fog_density = 0.02
	ambiente.fog_light_energy = 0.6
	ambiente.volumetric_fog_enabled = false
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
	mat_brillo.albedo_color = Color(0.3, 0.55, 1.0, 1)
	mat_brillo.emission_enabled = true
	mat_brillo.emission = Color(0.2, 0.45, 1.0, 1)
	mat_brillo.emission_energy_multiplier = 1.5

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
	_bestia.position = Vector3(-0.1, 0.9, -12.5)
	_bestia.rotation_degrees = Vector3(0, -8, 0)
	viewport.add_child(_bestia)

	var torso := CapsuleMesh.new()
	torso.radius = 0.55
	torso.height = 2.0
	var cabeza := SphereMesh.new()
	cabeza.radius = 0.38
	cabeza.height = 0.76
	var hombros := BoxMesh.new()
	hombros.size = Vector3(1.55, 0.28, 0.55)
	var caderas := BoxMesh.new()
	caderas.size = Vector3(0.95, 0.2, 0.45)
	var brazo := CapsuleMesh.new()
	brazo.radius = 0.2
	brazo.height = 1.8
	var pierna := CapsuleMesh.new()
	pierna.radius = 0.26
	pierna.height = 1.7

	# Silueta tipo Tank (L4D2): enorme arriba, brazos masivos, cabeza hundida
	_crear_parte(_bestia, "Tronco", torso, Vector3(0, 1.25, 0.15), mat_bestia, Vector3(18, 0, 0))
	_crear_parte(_bestia, "Pecho", SphereMesh.new(), Vector3(0, 1.45, 0.38), mat_bestia)
	var pecho := _bestia.get_node_or_null("Pecho") as MeshInstance3D
	if pecho and pecho.mesh is SphereMesh:
		(pecho.mesh as SphereMesh).radius = 0.55
		(pecho.mesh as SphereMesh).height = 1.0
	_crear_parte(_bestia, "Hombros", hombros, Vector3(0, 1.95, 0.28), mat_bestia, Vector3(12, 0, 0))
	_crear_parte(_bestia, "Cabeza", cabeza, Vector3(0.0, 2.15, 0.45), mat_bestia, Vector3(20, -8, 0))
	_crear_parte(_bestia, "Caderas", caderas, Vector3(0, 0.25, 0.0), mat_bestia)
	_crear_parte(_bestia, "BrazoIzq", brazo, Vector3(-0.95, 0.95, 0.35), mat_bestia, Vector3(18, 0, 8))
	_crear_parte(_bestia, "BrazoDer", brazo, Vector3(0.95, 0.95, 0.35), mat_bestia, Vector3(18, 0, -8))
	_crear_parte(_bestia, "PiernaIzq", pierna, Vector3(-0.28, -0.75, 0.0), mat_bestia)
	_crear_parte(_bestia, "PiernaDer", pierna, Vector3(0.28, -0.75, 0.0), mat_bestia)

	var joint := SphereMesh.new()
	joint.radius = 0.18
	joint.height = 0.36
	var joint_h := SphereMesh.new()
	joint_h.radius = 0.26
	joint_h.height = 0.52
	_crear_parte(_bestia, "HombroIzq", joint_h, Vector3(-0.72, 1.9, 0.32), mat_bestia)
	_crear_parte(_bestia, "HombroDer", joint_h, Vector3(0.72, 1.9, 0.32), mat_bestia)
	_crear_parte(_bestia, "CaderaIzq", joint, Vector3(-0.3, 0.2, 0.0), mat_bestia)
	_crear_parte(_bestia, "CaderaDer", joint, Vector3(0.3, 0.2, 0.0), mat_bestia)
	_crear_parte(_bestia, "Cuello", joint, Vector3(0.0, 2.05, 0.38), mat_bestia)
	# Niebla oscura alrededor (oculta un poco la figura)
	var niebla := CPUParticles3D.new()
	niebla.name = "NieblaOscura"
	niebla.amount = 28
	niebla.lifetime = 2.2
	niebla.local_coords = true
	niebla.emitting = true
	niebla.position = Vector3(0, 1.2, 0)
	var box := BoxMesh.new()
	box.size = Vector3(0.8, 0.8, 0.8)
	niebla.mesh = box
	niebla.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	niebla.emission_sphere_radius = 1.2
	niebla.direction = Vector3(0, 1, 0)
	niebla.spread = 180.0
	niebla.gravity = Vector3(0, 0.1, 0)
	niebla.initial_velocity_min = 0.05
	niebla.initial_velocity_max = 0.2
	niebla.scale_amount_min = 0.8
	niebla.scale_amount_max = 1.8
	var mat_n := StandardMaterial3D.new()
	mat_n.albedo_color = Color(0.01, 0.01, 0.015, 0.22)
	mat_n.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_n.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_n.cull_mode = BaseMaterial3D.CULL_DISABLED
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0,0,0,0.0), Color(0.02,0.02,0.03,0.22), Color(0,0,0,0.0)])
	niebla.color_ramp = grad
	niebla.material_override = mat_n
	_bestia.add_child(niebla)

	# Luz detrás de la criatura, apuntando hacia la cámara.
	# TV en el piso: única fuente de luz (azul)
	var tv := Node3D.new()
	tv.name = "TVMenu"
	tv.position = Vector3(0.8, 0.45, -14.8)
	tv.rotation_degrees = Vector3(-8, -25, 0)
	viewport.add_child(tv)
	var tv_body := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(1.2, 0.75, 0.2)
	tv_body.mesh = bm
	var mat_tv := StandardMaterial3D.new()
	mat_tv.albedo_color = Color(0.08,0.08,0.09,1)
	tv_body.material_override = mat_tv
	tv.add_child(tv_body)
	var tv_screen := MeshInstance3D.new()
	var sm2 := BoxMesh.new(); sm2.size = Vector3(1.0, 0.58, 0.03)
	tv_screen.mesh = sm2
	tv_screen.position = Vector3(0,0,0.1)
	var mat_scr := StandardMaterial3D.new()
	mat_scr.albedo_color = Color(0.2,0.4,0.9,1)
	mat_scr.emission_enabled = true
	mat_scr.emission = Color(0.25,0.55,1.0,1)
	mat_scr.emission_energy_multiplier = 6.0
	tv_screen.material_override = mat_scr
	tv.add_child(tv_screen)

	_luz_fondo = SpotLight3D.new()
	_luz_fondo.name = "LuzTV"
	_luz_fondo.light_color = Color(0.35, 0.65, 1.0, 1)
	_luz_fondo.light_energy = 30.0
	_luz_fondo.spot_range = 45.0
	_luz_fondo.spot_angle = 70.0
	_luz_fondo.shadow_enabled = true
	_luz_fondo.shadow_bias = 0.03
	_luz_fondo.position = Vector3(0.8, 0.55, -14.5)
	viewport.add_child(_luz_fondo)
	_luz_fondo.look_at(Vector3(-0.1, 1.3, -12.5), Vector3.UP)

	# Un poco de relleno azulado cerca de la cámara para ver el pasillo.
	# Sin luces de relleno: solo TV

	var camara := Camera3D.new()
	camara.name = "CamaraPreview"
	camara.fov = 68.0
	camara.near = 0.1
	camara.far = 100.0
	camara.position = Vector3(-1.2, 1.55, 0)
	viewport.add_child(camara)
	camara.look_at(Vector3(0.6, 1.5, -10.5), Vector3.UP)
	camara.current = true
	_cam_preview = camara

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
