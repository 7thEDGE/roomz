# Nodo: Node3D (Pista escaneable con el visor)
# Es una "señal residual" flotante. Con el visor abierto (Q) y apuntándola,
# el porcentaje sube y al 100% localiza un terminal señuelo reparable.
extends Node3D

signal pista_completada(indice_senuelo: int, texto_pista: String)

@export var indice_senuelo: int = 1
@export var texto_pista: String = "REGISTRO DE MANTENIMIENTO"
@export var color_pista: Color = Color(0.35, 0.85, 1.0, 1.0)
@export var velocidad_escaneo: float = 25.0
@export var rango_escaneo: float = 12.0

var progreso: float = 0.0
var completada: bool = false
var siendo_escaneada: bool = false

var _malla: MeshInstance3D = null
var _material: StandardMaterial3D = null
var _anillo: MeshInstance3D = null
var _luz: OmniLight3D = null
var _tiempo: float = 0.0
var _y_base: float = 0.0

func _ready() -> void:
	add_to_group("pistas_escaneables")
	_y_base = position.y
	_crear_visual()

func _process(delta: float) -> void:
	_tiempo += delta
	# Flota y gira despacio: se lee como un objeto artificial, no como basura.
	position.y = _y_base + sin(_tiempo * 1.5) * 0.05
	if _malla:
		_malla.rotation.y += delta * (2.4 if siendo_escaneada else 0.8)
	if _anillo and _anillo.visible:
		_anillo.rotation.z += delta * 0.6
	if _luz and not completada:
		_luz.light_energy = 0.55 + sin(_tiempo * 4.0) * 0.12

func _crear_visual() -> void:
	_malla = MeshInstance3D.new()
	_malla.name = "Nucleo"
	var esfera := SphereMesh.new()
	esfera.radius = 0.14
	esfera.height = 0.28
	esfera.radial_segments = 8
	esfera.rings = 4
	_malla.mesh = esfera

	_material = StandardMaterial3D.new()
	_material.albedo_color = color_pista
	_material.emission_enabled = true
	_material.emission = color_pista
	_material.emission_energy_multiplier = 1.6
	_material.roughness = 0.35
	_malla.material_override = _material
	add_child(_malla)

	# Anillo exterior: ayuda a distinguir la pista de un simple adorno.
	_anillo = MeshInstance3D.new()
	_anillo.name = "Anillo"
	var toro := TorusMesh.new()
	toro.inner_radius = 0.23
	toro.outer_radius = 0.27
	toro.rings = 12
	toro.ring_segments = 8
	_anillo.mesh = toro
	_anillo.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	var mat_anillo := StandardMaterial3D.new()
	mat_anillo.albedo_color = Color(color_pista.r, color_pista.g, color_pista.b, 0.55)
	mat_anillo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_anillo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_anillo.emission_enabled = true
	mat_anillo.emission = color_pista
	mat_anillo.emission_energy_multiplier = 1.2
	_anillo.material_override = mat_anillo
	add_child(_anillo)

	# Luz muy corta: se ve en la oscuridad sin iluminar la sala entera.
	_luz = OmniLight3D.new()
	_luz.name = "LuzPista"
	_luz.light_color = color_pista
	_luz.light_energy = 0.6
	_luz.omni_range = 2.6
	_luz.omni_attenuation = 1.8
	_luz.shadow_enabled = false
	add_child(_luz)

func escanear(delta: float) -> void:
	if completada:
		return
	siendo_escaneada = true
	progreso = minf(100.0, progreso + velocidad_escaneo * delta)
	_aplicar_estado_visual()
	if progreso >= 100.0:
		completada = true
		_aplicar_estado_visual()
		pista_completada.emit(indice_senuelo, texto_pista)

func dejar_de_escanear() -> void:
	siendo_escaneada = false

func reiniciar() -> void:
	progreso = 0.0
	completada = false
	siendo_escaneada = false
	_aplicar_estado_visual()

func _aplicar_estado_visual() -> void:
	if _material == null:
		return
	if completada:
		_material.albedo_color = Color(0.35, 1.0, 0.5, 1.0)
		_material.emission = Color(0.25, 1.0, 0.45, 1.0)
		_material.emission_energy_multiplier = 0.8
		if _anillo:
			_anillo.visible = false
		if _luz:
			_luz.light_color = Color(0.3, 1.0, 0.5, 1.0)
			_luz.light_energy = 0.25
	else:
		var t: float = clampf(progreso / 100.0, 0.0, 1.0)
		_material.emission_energy_multiplier = 1.2 + t * 2.0
		if _anillo:
			_anillo.visible = true
		if _luz:
			_luz.light_color = color_pista
			_luz.light_energy = 0.55 + t * 0.8
