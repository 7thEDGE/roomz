# Nodo: StaticBody3D (Terminal de datos / Objetivo)
extends Node3D

signal progreso_reparacion(porcentaje: float)
signal datos_reparados(nombre_nodo: String)

@export var nombre_datos: String = "Bloque_01"
@export var velocidad_reparacion: float = 20.0 # Porcentaje por segundo
@export var distancia_maxima: float = 3.0

var progreso: float = 0.0
var completado: bool = false
var jugador_cerca: bool = false
var posicion_jugador: Vector3 = Vector3.ZERO

func actualizar_estado_jugador(pos_jug: Vector3) -> void:
	posicion_jugador = pos_jug
	jugador_cerca = global_position.distance_to(posicion_jugador) <= distancia_maxima

func _process(delta):
	if completado:
		return

	# Clic izquierdo mantiene la reparación; el clic derecho queda para el objeto.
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
			datos_reparados.emit(nombre_datos)

func reiniciar() -> void:
	progreso = 0.0
	completado = false
	jugador_cerca = false
	progreso_reparacion.emit(0.0)
