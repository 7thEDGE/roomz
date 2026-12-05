# Puerta de salida: se abre con clic izquierdo cuando se completo el 80% de modulos.
# Al entrar al pasillo claro con estatica, se gana la sala.
extends StaticBody3D

signal portal_activado()
signal portal_cruzado()

@export var distancia_maxima: float = 3.5
@export var velocidad_activacion: float = 20.0
@export var distancia_entrada: float = 2.2
@export var espera_antes_cruzar: float = 0.35

var progreso: float = 0.0
var activado: bool = false
var jugador_cerca: bool = false
var puede_activar: bool = false
var _posicion_jugador: Vector3 = Vector3.ZERO
var _tiempo_activado: float = 0.0
var _cruce_disparado: bool = false

var _pivote_puerta: Node3D = null
var _luz_estado: OmniLight3D = null
var _mat_estado: StandardMaterial3D = null
var _mat_estatica: StandardMaterial3D = null
var _tex_estatica: ImageTexture = null
var _img_estatica: Image = null
var _tiempo: float = 0.0
var _tween_puerta: Tween = null
var _col_bloqueo: CollisionShape3D = null

func _ready() -> void:
	_col_bloqueo = get_node_or_null("Col") as CollisionShape3D
	_construir_puerta_salida()
	_aplicar_estado_visual()

func _construir_puerta_salida() -> void:
	# Marco
	_pivote_puerta = Node3D.new()
	_pivote_puerta.name = "PivotePuertaSalida"
	_pivote_puerta.position = Vector3(-1.0, 0, 0)
	add_child(_pivote_puerta)

	var marco := Node3D.new()
	marco.name = "Marco"
	add_child(marco)
	_mat_estado = StandardMaterial3D.new()
	_mat_estado.albedo_color = Color(0.28, 0.22, 0.16, 1)
	_mat_estado.roughness = 0.9
	_mat_estado.emission_enabled = false

	_crear_caja(marco, Vector3(-1.2, 1.7, 0), Vector3(0.2, 3.6, 0.35), _mat_estado)
	_crear_caja(marco, Vector3(1.2, 1.7, 0), Vector3(0.2, 3.6, 0.35), _mat_estado)
	_crear_caja(marco, Vector3(0.0, 3.5, 0), Vector3(2.6, 0.2, 0.35), _mat_estado)
	# Colisión del marco
	_crear_colision(Vector3(-1.2, 1.7, 0), Vector3(0.2, 3.6, 0.35))
	_crear_colision(Vector3(1.2, 1.7, 0), Vector3(0.2, 3.6, 0.35))
	_crear_colision(Vector3(0.0, 3.5, 0), Vector3(2.6, 0.2, 0.35))

	# Hoja de puerta
	var hoja := MeshInstance3D.new()
	hoja.name = "Hoja"
	var bm := BoxMesh.new()
	bm.size = Vector3(2.0, 3.2, 0.16)
	hoja.mesh = bm
	hoja.position = Vector3(1.0, 1.6, 0)
	var mat_hoja := StandardMaterial3D.new()
	mat_hoja.albedo_color = Color(0.35, 0.24, 0.14, 1)
	mat_hoja.roughness = 0.85
	hoja.material_override = mat_hoja
	_pivote_puerta.add_child(hoja)

	var manija := MeshInstance3D.new()
	var mm := BoxMesh.new()
	mm.size = Vector3(0.12, 0.35, 0.08)
	manija.mesh = mm
	manija.position = Vector3(0.75, 0.0, 0.12)
	var mat_m := StandardMaterial3D.new()
	mat_m.albedo_color = Color(0.8, 0.75, 0.55, 1)
	mat_m.metallic = 0.8
	mat_m.roughness = 0.25
	manija.material_override = mat_m
	hoja.add_child(manija)

	# Pasillo claro con estatica dentro de la puerta (hacia afuera de la sala / -Z)
	var pasillo := Node3D.new()
	pasillo.name = "PasilloVictoria"
	pasillo.position = Vector3(0, 0, -2.2)
	add_child(pasillo)

	var mat_claro := StandardMaterial3D.new()
	mat_claro.albedo_color = Color(0.9, 0.9, 0.92, 1)
	mat_claro.emission_enabled = true
	mat_claro.emission = Color(0.95, 0.96, 1.0, 1)
	mat_claro.emission_energy_multiplier = 0.8
	mat_claro.roughness = 0.6
	_crear_caja(pasillo, Vector3(-1.5, 1.7, 0.0), Vector3(0.2, 3.6, 4.4), mat_claro)
	_crear_caja(pasillo, Vector3(1.5, 1.7, 0.0), Vector3(0.2, 3.6, 4.4), mat_claro)
	_crear_caja(pasillo, Vector3(0.0, 3.5, 0.0), Vector3(3.2, 0.2, 4.4), mat_claro)
	_crear_caja(pasillo, Vector3(0.0, -0.1, 0.0), Vector3(3.2, 0.2, 4.4), mat_claro)
	_crear_caja(pasillo, Vector3(0.0, 1.7, -2.2), Vector3(3.2, 3.6, 0.2), mat_claro)
	# Colisión de las paredes del pasillo de salida (relativas al pasillo)
	var off := pasillo.position
	_crear_colision(off + Vector3(-1.5, 1.7, 0.0), Vector3(0.2, 3.6, 4.4))
	_crear_colision(off + Vector3(1.5, 1.7, 0.0), Vector3(0.2, 3.6, 4.4))
	_crear_colision(off + Vector3(0.0, 3.5, 0.0), Vector3(3.2, 0.2, 4.4))
	_crear_colision(off + Vector3(0.0, -0.1, 0.0), Vector3(3.2, 0.2, 4.4))
	_crear_colision(off + Vector3(0.0, 1.7, -2.2), Vector3(3.2, 3.6, 0.2))

	# Pantalla de estatica al fondo
	_img_estatica = Image.create(96, 64, false, Image.FORMAT_RGB8)
	_rellenar_estatica()
	_tex_estatica = ImageTexture.create_from_image(_img_estatica)
	_mat_estatica = StandardMaterial3D.new()
	_mat_estatica.albedo_texture = _tex_estatica
	_mat_estatica.emission_enabled = true
	_mat_estatica.emission = Color(1, 1, 1, 1)
	_mat_estatica.emission_energy_multiplier = 1.2
	_mat_estatica.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var quad := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2.6, 2.2)
	quad.mesh = qm
	quad.position = Vector3(0, 1.7, -2.05)
	quad.material_override = _mat_estatica
	pasillo.add_child(quad)

	# Luz clara del pasillo
	var luz := OmniLight3D.new()
	luz.name = "LuzPasilloVictoria"
	luz.position = Vector3(0, 2.5, 0.0)
	luz.light_color = Color(0.95, 0.97, 1.0, 1)
	luz.light_energy = 2.2
	luz.omni_range = 6.0
	luz.shadow_enabled = false
	pasillo.add_child(luz)

	# Sin luz de estado: la puerta no debe verse evidente.

func _crear_colision(pos: Vector3, tam: Vector3) -> void:
	var col := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tam
	col.shape = forma
	col.position = pos
	add_child(col)

func _crear_caja(padre: Node3D, pos: Vector3, tam: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	padre.add_child(mi)

func actualizar_estado_jugador(pos_jug: Vector3, puede: bool) -> void:
	_posicion_jugador = pos_jug
	jugador_cerca = global_position.distance_to(pos_jug) <= distancia_maxima
	if puede != puede_activar:
		puede_activar = puede
		_aplicar_estado_visual()

func _process(delta: float) -> void:
	_tiempo += delta
	# Actualizar estatica
	if _tex_estatica and _img_estatica and fmod(_tiempo, 0.08) < delta:
		_rellenar_estatica()
		_tex_estatica.update(_img_estatica)

	if activado:
		if not _cruce_disparado:
			_tiempo_activado += delta
			# Gana al entrar al pasillo (dentro de la puerta)
			var local := to_local(_posicion_jugador)
			var dentro_pasillo := local.z < -0.5 and absf(local.x) < 1.3 and local.y < 3.0
			if _tiempo_activado >= espera_antes_cruzar and dentro_pasillo:
				_cruce_disparado = true
				portal_cruzado.emit()
		return
	if not puede_activar or not jugador_cerca:
		return
	if Input.is_action_pressed("reparar_terminal"):
		progreso = minf(100.0, progreso + velocidad_activacion * delta)
		if progreso >= 100.0:
			activado = true
			_aplicar_estado_visual()
			portal_activado.emit()

func _rellenar_estatica() -> void:
	if _img_estatica == null:
		return
	for y in range(_img_estatica.get_height()):
		for x in range(_img_estatica.get_width()):
			var v := randf()
			# mezcla de blanco/negro con un poco de grises
			var c := 0.15 + v * 0.85
			_img_estatica.set_pixel(x, y, Color(c, c, c * (0.95 + randf() * 0.05), 1.0))

func _aplicar_estado_visual() -> void:
	# Sin iluminacion llamativa. Solo se abre cuando esta activada.
	if _col_bloqueo:
		_col_bloqueo.disabled = activado
	# Animar puerta al abrir.
	if activado and _pivote_puerta:
		_animar_puerta_salida()

func _animar_puerta_salida() -> void:
	if _pivote_puerta == null:
		return
	if _tween_puerta and _tween_puerta.is_running():
		return
	if absf(_pivote_puerta.rotation_degrees.y) > 5.0:
		return
	# Abre hacia afuera de la sala (hacia -Z), por eso signo negativo/positivo segun pivote.
	_tween_puerta = create_tween()
	_tween_puerta.tween_property(_pivote_puerta, "rotation_degrees:y", -85.0, 0.9)
	_tween_puerta.set_trans(Tween.TRANS_CUBIC)
	_tween_puerta.set_ease(Tween.EASE_IN_OUT)

func reiniciar() -> void:
	progreso = 0.0
	activado = false
	jugador_cerca = false
	puede_activar = false
	_posicion_jugador = Vector3.ZERO
	_tiempo_activado = 0.0
	_cruce_disparado = false
	if _pivote_puerta:
		_pivote_puerta.rotation_degrees.y = 0.0
	_aplicar_estado_visual()

func reactivar() -> void:
	progreso = 100.0
	activado = true
	puede_activar = true
	_posicion_jugador = Vector3.ZERO
	_tiempo_activado = 0.0
	_cruce_disparado = false
	if _pivote_puerta:
		_pivote_puerta.rotation_degrees.y = -85.0
	_aplicar_estado_visual()
