# Portal de salida: se activa con clic izquierdo, igual que los terminales,
# pero solo después de reparar los tres bloques del puzzle.
extends StaticBody3D

signal portal_activado()
# Se emite cuando el jugador entra de verdad en el portal ya abierto.
signal portal_cruzado()

@export var distancia_maxima: float = 3.5
@export var velocidad_activacion: float = 20.0
# Distancia al centro del anillo que cuenta como "entrar".
@export var distancia_entrada: float = 1.7
# Evita salir disparado justo al terminar de reparar, si aún estás pegado.
@export var espera_antes_cruzar: float = 0.8

var progreso: float = 0.0
var activado: bool = false
var jugador_cerca: bool = false
var puede_activar: bool = false
var _posicion_jugador: Vector3 = Vector3.ZERO
var _tiempo_activado: float = 0.0
var _cruce_disparado: bool = false

var _marco: MeshInstance3D = null
var _nucleo: MeshInstance3D = null
var _luz: OmniLight3D = null
var _mat_marco: StandardMaterial3D = null
var _mat_nucleo: StandardMaterial3D = null
var _base_marco: float = 0.6
var _base_nucleo: float = 0.5
var _base_luz: float = 0.4
var _tiempo: float = 0.0

func _ready() -> void:
	_construir_portal()
	_aplicar_estado_visual()

func _construir_portal() -> void:
	_mat_marco = StandardMaterial3D.new()
	_mat_marco.albedo_color = Color(0.04, 0.2, 0.08, 1)
	_mat_marco.emission_enabled = true
	_mat_marco.emission = Color(0.2, 1.0, 0.35, 1)

	var torus := TorusMesh.new()
	torus.inner_radius = 0.9
	torus.outer_radius = 1.15
	torus.rings = 12
	torus.ring_segments = 32
	_marco = MeshInstance3D.new()
	_marco.name = "Marco"
	_marco.mesh = torus
	_marco.material_override = _mat_marco
	_marco.position = Vector3(0, 1.6, 0)
	_marco.rotation.x = PI * 0.5
	_marco.scale = Vector3(1.0, 1.0, 1.3)
	add_child(_marco)

	var quad := QuadMesh.new()
	quad.size = Vector2(1.9, 2.8)
	_mat_nucleo = StandardMaterial3D.new()
	_mat_nucleo.albedo_color = Color(0.1, 0.9, 0.35, 0.12)
	_mat_nucleo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_nucleo.emission_enabled = true
	_mat_nucleo.emission = Color(0.1, 1.0, 0.35, 1)
	_nucleo = MeshInstance3D.new()
	_nucleo.name = "Nucleo"
	_nucleo.mesh = quad
	_nucleo.material_override = _mat_nucleo
	_nucleo.position = Vector3(0, 1.6, 0)
	add_child(_nucleo)

	_luz = OmniLight3D.new()
	_luz.name = "LuzPortal"
	_luz.light_color = Color(0.3, 1.0, 0.45, 1)
	_luz.omni_range = 7.0
	_luz.omni_attenuation = 1.6
	_luz.light_indirect_energy = 0.8
	_luz.position = Vector3(0, 1.6, 0.4)
	add_child(_luz)

func actualizar_estado_jugador(pos_jug: Vector3, puede: bool) -> void:
	_posicion_jugador = pos_jug
	jugador_cerca = global_position.distance_to(pos_jug) <= distancia_maxima
	if puede != puede_activar:
		puede_activar = puede
		_aplicar_estado_visual()

func _process(delta: float) -> void:
	_tiempo += delta
	if _mat_nucleo:
		_mat_nucleo.emission_energy_multiplier = _base_nucleo * (1.0 + sin(_tiempo * 2.2) * 0.08)
	if _luz:
		_luz.light_energy = _base_luz * (1.0 + sin(_tiempo * 2.2) * 0.08)

	if activado:
		# Ya abierto: basta con acercarse al centro para considerar que entras.
		if not _cruce_disparado:
			_tiempo_activado += delta
			if _tiempo_activado >= espera_antes_cruzar and jugador_cerca and global_position.distance_to(_posicion_jugador) <= distancia_entrada:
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

func _aplicar_estado_visual() -> void:
	# Apagado mientras faltan terminales, encendido cuando ya puede activarse.
	var fuerza: float = 1.0 if activado else (0.65 if puede_activar else 0.18)
	_base_marco = 0.35 + 1.25 * fuerza
	_base_nucleo = 0.25 + 1.35 * fuerza
	_base_luz = 0.2 + 1.1 * fuerza
	if _mat_marco:
		_mat_marco.emission_energy_multiplier = _base_marco
	if _mat_nucleo:
		_mat_nucleo.albedo_color.a = 0.06 + 0.16 * fuerza
		_mat_nucleo.emission_energy_multiplier = _base_nucleo
	if _luz:
		_luz.light_energy = _base_luz
	# Abierto = se puede atravesar; cerrado = muro sólido.
	var col := get_node_or_null("Col") as CollisionShape3D
	if col:
		col.disabled = activado

func reiniciar() -> void:
	progreso = 0.0
	activado = false
	jugador_cerca = false
	puede_activar = false
	_posicion_jugador = Vector3.ZERO
	_tiempo_activado = 0.0
	_cruce_disparado = false
	_aplicar_estado_visual()

func reactivar() -> void:
	progreso = 100.0
	activado = true
	puede_activar = true
	_posicion_jugador = Vector3.ZERO
	_tiempo_activado = 0.0
	_cruce_disparado = false
	_aplicar_estado_visual()
