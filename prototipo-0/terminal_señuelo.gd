# Nodo: StaticBody3D (Terminal señuelo / objetivo secundario)
# La criatura lo patrulla como a un terminal normal, pero ahora también se
# puede reparar. No cuenta para abrir el portal: completa el puzzle secundario
# de señuelos, que se muestra aparte en el HUD.
extends StaticBody3D

signal progreso_reparacion(porcentaje: float)
signal datos_reparados(nombre_nodo: String)

@export var nombre_datos: String = ""
@export var velocidad_reparacion: float = 18.0
@export var distancia_maxima: float = 3.0

var progreso: float = 0.0
var completado: bool = false
var jugador_cerca: bool = false
var posicion_jugador: Vector3 = Vector3.ZERO
var es_senuelo: bool = true

var _luz_reparado: OmniLight3D = null

func _ready() -> void:
	if nombre_datos == "":
		nombre_datos = name
	if not is_in_group("terminal_datos"):
		add_to_group("terminal_datos")
	if not is_in_group("senuelos"):
		add_to_group("senuelos")
	if not is_in_group("patrulla_terminal"):
		add_to_group("patrulla_terminal")
	_crear_luz_reparado()
	_aplicar_estado_visual()

func actualizar_estado_jugador(pos_jug: Vector3) -> void:
	posicion_jugador = pos_jug
	jugador_cerca = global_position.distance_to(posicion_jugador) <= distancia_maxima

func _process(delta: float) -> void:
	if completado:
		return
	# Igual que los terminales principales: clic izquierdo mantenido.
	# No se puede reparar mientras la cámara/visor está abierta.
	var visor_activo := false
	var nodo_visor = get_tree().root.find_child("CamaraVisor", true, false)
	if nodo_visor:
		visor_activo = nodo_visor.get("visor_activo") == true
	if jugador_cerca and Input.is_action_pressed("reparar_terminal") and not visor_activo:
		progreso = minf(100.0, progreso + velocidad_reparacion * delta)
		progreso_reparacion.emit(progreso)
		if progreso >= 100.0:
			completado = true
			_aplicar_estado_visual()
			datos_reparados.emit(nombre_datos)

func reiniciar() -> void:
	progreso = 0.0
	completado = false
	jugador_cerca = false
	posicion_jugador = Vector3.ZERO
	_aplicar_estado_visual()
	progreso_reparacion.emit(0.0)

func _crear_luz_reparado() -> void:
	if get_node_or_null("LuzReparado") != null:
		return
	_luz_reparado = OmniLight3D.new()
	_luz_reparado.name = "LuzReparado"
	_luz_reparado.light_color = Color(0.35, 1.0, 0.55, 1)
	_luz_reparado.light_energy = 0.0
	_luz_reparado.omni_range = 3.5
	_luz_reparado.omni_attenuation = 1.7
	_luz_reparado.shadow_enabled = false
	_luz_reparado.position = Vector3(0, 1.7, 0)
	add_child(_luz_reparado)

func _aplicar_estado_visual() -> void:
	if _luz_reparado == null:
		return
	_luz_reparado.light_energy = 0.75 if completado else 0.0
