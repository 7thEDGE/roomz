# Nodo: RigidBody3D (Caja Musical lanzable)
extends RigidBody3D

enum EstadoCaja { EN_MANO, SONANDO, DESTRUIDA, LISTA_PARA_RECOGER }

signal ruido_caja_emitido(nivel_ruido: float, posicion_ruido: Vector3)
signal caja_destruida(posicion_caja: Vector3)
signal caja_reparada()
signal caja_recogida()
signal carga_cambiada(cargada: bool)

@export var fuerza_lanzamiento: float = 11.0
@export var impulso_arriba: float = 3.5
@export var radio_ruido: float = 90.0
@export var carga_maxima: float = 3.0
@export var duracion_sonido_minima: float = 2.0
@export var duracion_sonido_maxima: float = 10.0
@export var vida_maxima_caja: float = 30.0
@export var velocidad_reparacion: float = 35.0
@export var distancia_interaccion: float = 3.0
# Un emisor por frame llenaba el bus de señales; 4 emisiones/segundo bastan.
@export var intervalo_ruido: float = 0.25

var estado_caja: EstadoCaja = EstadoCaja.EN_MANO
# Se carga manteniendo clic derecho; el tiempo cargado decide la duración del sonido.
var cargada: bool = false
var tiempo_carga: float = 0.0
var porcentaje_carga: float = 0.0
var vida_actual: float = 30.0
var tiempo_restante_sonido: float = 0.0
var progreso_reparacion: float = 0.0
var jugador_cerca: bool = false
var _acumulador_ruido: float = 0.0
var _snd_musica: AudioStreamPlayer3D = null
# Modelo procedural: una cajita de madera con tapa, cilindro y manivela.
var _modelo: Node3D = null
var _tapa: Node3D = null
var _manivela: Node3D = null

func _ready():
	vida_actual = vida_maxima_caja
	cargada = false
	distancia_interaccion = 2.2
	# Físicas realistas: rebote, fricción, gravedad normal y CCD para no atravesar paredes.
	mass = 1.6
	gravity_scale = 1.0
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 6
	linear_damp = 0.05
	angular_damp = 0.12
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.bounce = 0.48
	physics_material_override.friction = 0.65
	physics_material_override.absorbent = false
	body_entered.connect(_al_chocar)
	_snd_musica = AudioStreamPlayer3D.new()
	_snd_musica.stream = _crear_musica_caja()
	_snd_musica.unit_size = 8.0
	_snd_musica.max_distance = 30.0
	_snd_musica.volume_db = -4.0
	add_child(_snd_musica)
	# El cubo simple del .tscn se sustituye por un modelo con más detalle.
	var malla_simple = get_node_or_null("Mesh")
	if malla_simple:
		malla_simple.visible = false
	_crear_modelo()
	_aplicar_estado_fisico(EstadoCaja.EN_MANO)

# Mantener clic derecho: apuntar y llenar la barra de carga.
func apuntar(delta: float) -> void:
	if estado_caja != EstadoCaja.EN_MANO:
		return
	tiempo_carga = minf(carga_maxima, tiempo_carga + delta)
	porcentaje_carga = 100.0 * tiempo_carga / carga_maxima
	if not cargada:
		cargada = true
		carga_cambiada.emit(true)

func cancelar_carga() -> void:
	if tiempo_carga <= 0.0 and not cargada:
		return
	tiempo_carga = 0.0
	porcentaje_carga = 0.0
	if cargada:
		cargada = false
		carga_cambiada.emit(false)

# Soltar clic derecho: lanzar. Cuanta más carga, más dura el sonido.
func lanzar_desde(origen: Vector3, direccion_frente: Vector3):
	if estado_caja != EstadoCaja.EN_MANO:
		return false
	# Un clic muy rápido puede soltar antes de que el primer frame cargue:
	# se lanza igualmente con la duración mínima.
	if tiempo_carga <= 0.0:
		tiempo_carga = 0.001

	var direccion: Vector3 = direccion_frente.normalized()
	var factor: float = clampf(tiempo_carga / carga_maxima, 0.0, 1.0)
	tiempo_restante_sonido = lerp(duracion_sonido_minima, duracion_sonido_maxima, factor)
	cargada = false
	carga_cambiada.emit(false)
	tiempo_carga = 0.0
	porcentaje_carga = 0.0
	vida_actual = vida_maxima_caja
	progreso_reparacion = 0.0
	_acumulador_ruido = 0.0

	global_position = origen + direccion * 0.8
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO

	_aplicar_estado_fisico(EstadoCaja.SONANDO)
	var impulso: Vector3 = direccion * fuerza_lanzamiento + Vector3.UP * impulso_arriba
	apply_central_impulse(impulso)
	# Giro al lanzarla (rotación realista en el aire).
	angular_velocity = Vector3(randf_range(-6.0, 6.0), randf_range(-4.0, 4.0), randf_range(-6.0, 6.0))
	return true

# Al rebotar contra el suelo/pared conserva parte del giro y del impulso.
func _al_chocar(_body: Node) -> void:
	if estado_caja != EstadoCaja.SONANDO:
		return
	var choque: float = linear_velocity.length()
	if choque > 2.0:
		angular_velocity += Vector3(randf_range(-2.5, 2.5), randf_range(-1.5, 1.5), randf_range(-2.5, 2.5))

func recibir_dano_criatura(cantidad: float):
	if estado_caja != EstadoCaja.SONANDO:
		return

	vida_actual = maxf(0.0, vida_actual - cantidad)
	if vida_actual <= 0.0:
		_aplicar_estado_fisico(EstadoCaja.DESTRUIDA)
		# Pequeño golpe fisico al ser destruida
		apply_impulse(Vector3(randf_range(-1.5, 1.5), 2.0, randf_range(-1.5, 1.5)))
		angular_velocity = Vector3(randf_range(-6,6), randf_range(-6,6), randf_range(-6,6))
		caja_destruida.emit(global_position)

func actualizar_jugador(pos_jugador: Vector3):
	jugador_cerca = global_position.distance_to(pos_jugador) <= distancia_interaccion

func _process(delta):
	match estado_caja:
		EstadoCaja.SONANDO:
			tiempo_restante_sonido -= delta
			_acumulador_ruido += delta
			if _acumulador_ruido >= intervalo_ruido:
				_acumulador_ruido = 0.0
				ruido_caja_emitido.emit(1.0, global_position)
			if tiempo_restante_sonido <= 0.0:
				_aplicar_estado_fisico(EstadoCaja.LISTA_PARA_RECOGER)

		EstadoCaja.DESTRUIDA:
			# Se puede recoger directamente (tambien desde mundo_principal).
			pass

		EstadoCaja.LISTA_PARA_RECOGER:
			if jugador_cerca and Input.is_action_just_pressed("interactuar"):
				recoger_y_cargar()
	_actualizar_modelo(delta)

# La recogida también se gestiona desde MundoPrincipal._unhandled_input para
# que funcione aunque este _process aún no haya refrescado jugador_cerca.
func puede_recoger() -> bool:
	return estado_caja == EstadoCaja.SONANDO or estado_caja == EstadoCaja.LISTA_PARA_RECOGER or estado_caja == EstadoCaja.DESTRUIDA

func puede_reparar() -> bool:
	return estado_caja == EstadoCaja.DESTRUIDA

func recoger_y_cargar():
	if not puede_recoger():
		return
	# Al recogerla hay que volver a cargarla manteniendo clic derecho.
	cargada = false
	carga_cambiada.emit(false)
	tiempo_carga = 0.0
	porcentaje_carga = 0.0
	progreso_reparacion = 0.0
	vida_actual = vida_maxima_caja
	tiempo_restante_sonido = 0.0
	_acumulador_ruido = 0.0
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_aplicar_estado_fisico(EstadoCaja.EN_MANO)
	caja_recogida.emit()

func _aplicar_estado_fisico(nuevo_estado: EstadoCaja):
	estado_caja = nuevo_estado
	match estado_caja:
		EstadoCaja.EN_MANO:
			visible = false
			freeze = true
			collision_layer = 0
			collision_mask = 0
		EstadoCaja.SONANDO:
			visible = true
			freeze = false
			collision_layer = 1
			collision_mask = 1
			linear_damp = 0.08
			angular_damp = 0.12
		EstadoCaja.DESTRUIDA, EstadoCaja.LISTA_PARA_RECOGER:
			visible = true
			freeze = false
			collision_layer = 1
			collision_mask = 1
			linear_damp = 1.0
			angular_damp = 1.0
	# La música suena mientras la caja está sonando; se apaga al destruirse o recogerse.
	if _snd_musica:
		if estado_caja == EstadoCaja.SONANDO:
			if not _snd_musica.playing:
				_snd_musica.play()
		elif _snd_musica.playing:
			_snd_musica.stop()

func reiniciar() -> void:
	cargada = false
	carga_cambiada.emit(false)
	tiempo_carga = 0.0
	porcentaje_carga = 0.0
	vida_actual = vida_maxima_caja
	tiempo_restante_sonido = 0.0
	progreso_reparacion = 0.0
	_acumulador_ruido = 0.0
	jugador_cerca = false
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_aplicar_estado_fisico(EstadoCaja.EN_MANO)

func _nueva_malla(nombre: String, mesh: Mesh, material: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var malla := MeshInstance3D.new()
	malla.name = nombre
	malla.mesh = mesh
	malla.material_override = material
	malla.position = pos
	malla.rotation = rot
	return malla

func _crear_modelo() -> void:
	_modelo = Node3D.new()
	_modelo.name = "ModeloCaja"
	add_child(_modelo)

	var madera := StandardMaterial3D.new()
	madera.albedo_color = Color(0.36, 0.13, 0.07, 1.0)
	madera.roughness = 0.45
	madera.metallic = 0.08
	var laton := StandardMaterial3D.new()
	laton.albedo_color = Color(0.86, 0.62, 0.22, 1.0)
	laton.metallic = 0.85
	laton.roughness = 0.28
	var oscuro := StandardMaterial3D.new()
	oscuro.albedo_color = Color(0.04, 0.03, 0.03, 1.0)
	oscuro.roughness = 0.8
	var terciopelo := StandardMaterial3D.new()
	terciopelo.albedo_color = Color(0.28, 0.02, 0.08, 1.0)
	terciopelo.roughness = 0.95

	var base_malla := BoxMesh.new()
	base_malla.size = Vector3(0.68, 0.38, 0.54)
	_modelo.add_child(_nueva_malla("Cuerpo", base_malla, madera, Vector3.ZERO))

	# Forro interior y cilindro de los pines, visibles al abrir la tapa.
	var forro := BoxMesh.new()
	forro.size = Vector3(0.6, 0.03, 0.46)
	_modelo.add_child(_nueva_malla("Forro", forro, terciopelo, Vector3(0, 0.2, 0)))
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = 0.1
	cilindro.bottom_radius = 0.1
	cilindro.height = 0.44
	_modelo.add_child(_nueva_malla("Cilindro", cilindro, laton, Vector3(0, 0.24, 0), Vector3(0, 0, deg_to_rad(90))))
	for i in range(7):
		var pin := BoxMesh.new()
		pin.size = Vector3(0.018, 0.05, 0.018)
		var x: float = -0.18 + float(i) * 0.06
		_modelo.add_child(_nueva_malla("Pin%d" % i, pin, oscuro, Vector3(x, 0.29, 0.02)))

	# Bisagra en la parte trasera: la tapa se levanta girando sobre X.
	_tapa = Node3D.new()
	_tapa.name = "BisagraTapa"
	_tapa.position = Vector3(0, 0.2, -0.27)
	var tapa_malla := BoxMesh.new()
	tapa_malla.size = Vector3(0.68, 0.07, 0.54)
	_tapa.add_child(_nueva_malla("Tapa", tapa_malla, madera, Vector3(0, 0, 0.27)))
	var marco := BoxMesh.new()
	marco.size = Vector3(0.6, 0.015, 0.46)
	_tapa.add_child(_nueva_malla("MarcoTapa", marco, laton, Vector3(0, 0.04, 0.27)))
	_modelo.add_child(_tapa)

	# Cierre frontal y manivela lateral.
	var cierre := BoxMesh.new()
	cierre.size = Vector3(0.12, 0.1, 0.02)
	_modelo.add_child(_nueva_malla("Cierre", cierre, laton, Vector3(0, 0.02, 0.28)))
	var ojo := SphereMesh.new()
	ojo.radius = 0.025
	ojo.height = 0.05
	_modelo.add_child(_nueva_malla("OjoCerradura", ojo, oscuro, Vector3(0, 0.02, 0.295)))

	_manivela = Node3D.new()
	_manivela.name = "Manivela"
	# Del lado izquierdo de la caja para que quede a la vista.
	_manivela.position = Vector3(-0.38, 0.0, 0.02)
	var eje := CylinderMesh.new()
	eje.top_radius = 0.022
	eje.bottom_radius = 0.022
	eje.height = 0.14
	_manivela.add_child(_nueva_malla("EjeManivela", eje, laton, Vector3.ZERO, Vector3(0, 0, deg_to_rad(90))))
	var pomo := SphereMesh.new()
	pomo.radius = 0.045
	pomo.height = 0.09
	_manivela.add_child(_nueva_malla("PomoManivela", pomo, laton, Vector3(-0.08, 0.04, 0)))
	_modelo.add_child(_manivela)

func _actualizar_modelo(delta: float) -> void:
	if _modelo == null:
		return
	var abierta: bool = estado_caja == EstadoCaja.SONANDO
	if _tapa:
		var angulo_objetivo: float = deg_to_rad(72.0) if abierta else 0.0
		_tapa.rotation.x = lerp(_tapa.rotation.x, angulo_objetivo, clampf(delta * 5.0, 0.0, 1.0))
	if _manivela and abierta:
		_manivela.rotation.x += delta * 7.0
	var inclinacion: float = deg_to_rad(-12.0) if estado_caja == EstadoCaja.DESTRUIDA else 0.0
	_modelo.rotation.z = lerp(_modelo.rotation.z, inclinacion, clampf(delta * 5.0, 0.0, 1.0))

func _crear_musica_caja() -> AudioStreamWAV:
	# Melodía corta generada por código (sin archivos externos).
	var sample_rate: int = 22050
	var notes: Array[float] = [659.25, 783.99, 987.77, 783.99, 587.33, 698.46, 880.0, 698.46]
	var note_len: float = 0.32
	var note_frames: int = int(sample_rate * note_len)
	var length: int = note_frames * notes.size()
	var data := PackedByteArray()
	data.resize(length * 2)
	for n in range(notes.size()):
		var freq: float = notes[n]
		for j in range(note_frames):
			var t: float = float(j) / float(sample_rate)
			var env: float = exp(-t * 4.5) * (1.0 - exp(-t * 60.0))
			var muestra: float = (sin(TAU * freq * t) + 0.32 * sin(TAU * freq * 2.0 * t)) * env * 0.42
			var val: int = int(clampf(muestra, -1.0, 1.0) * 32767.0)
			var idx: int = (n * note_frames + j) * 2
			data[idx] = val & 0xFF
			data[idx + 1] = (val >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = length
	return wav
