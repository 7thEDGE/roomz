# Nodo: Node3D con un RayCast3D hijo llamado "RayoVision"
extends Node3D

signal deteccion_visual_cambiada(ve_al_jugador: bool)
signal ruido_detectado(nivel_ruido: float, origen_ruido: Vector3)

@export var distancia_vision: float = 14.0
@export var angulo_campo_vision_deg: float = 75.0
@export var umbral_ruido_alerta: float = 0.65
# Evita que el mismo paso dispare decenas de estímulos por segundo.
@export var intervalo_ruido: float = 0.5

@onready var rayo_vision: RayCast3D = $RayoVision

var viendo_actualmente: bool = false
var _tiempo_hasta_ruido: float = 0.0

func _ready() -> void:
	if rayo_vision == null:
		return
	# Ignorar el cuerpo de la propia criatura: si no, el rayo chocaría con él
	# y nunca habría "línea de visión limpia".
	rayo_vision.add_exception(get_parent())
	# El jugador se añade al grupo en MundoPrincipal._ready, que se ejecuta
	# después del _ready de este hijo. Lo diferimos para encontrarlo ya agrupado.
	call_deferred("_agregar_excepcion_jugador")

func _agregar_excepcion_jugador() -> void:
	if rayo_vision == null:
		return
	for jugador in get_tree().get_nodes_in_group("jugador"):
		rayo_vision.add_exception(jugador)

func _process(delta: float) -> void:
	_tiempo_hasta_ruido = maxf(0.0, _tiempo_hasta_ruido - delta)

func evaluar_entorno(pos_origen: Vector3, frente_origen: Vector3, pos_objetivo: Vector3, velocidad_objetivo: float) -> void:
	# 1. Revisar ángulo y distancia de visión
	var hacia_objetivo: Vector3 = pos_objetivo - pos_origen
	var distancia: float = hacia_objetivo.length()
	var ve_ahora: bool = false

	if distancia <= distancia_vision and distancia > 0.01:
		var angulo_deg: float = rad_to_deg(frente_origen.angle_to(hacia_objetivo.normalized()))
		if angulo_deg <= angulo_campo_vision_deg * 0.5 and rayo_vision != null:
			# target_position es local al RayCast, no al nodo sensor.
			rayo_vision.target_position = rayo_vision.to_local(pos_objetivo)
			rayo_vision.force_raycast_update()
			# Si no choca con obstáculos antes del objetivo, hay línea de visión limpia.
			if not rayo_vision.is_colliding():
				ve_ahora = true

	if ve_ahora != viendo_actualmente:
		viendo_actualmente = ve_ahora
		deteccion_visual_cambiada.emit(viendo_actualmente)

	# 2. Calcular nivel de ruido normalizado (0.0 a 1.0 aprox.) según velocidad
	var nivel_ruido: float = clampf(velocidad_objetivo / 7.0, 0.0, 1.0)
	if nivel_ruido >= umbral_ruido_alerta and _tiempo_hasta_ruido <= 0.0:
		_tiempo_hasta_ruido = intervalo_ruido
		ruido_detectado.emit(nivel_ruido, pos_objetivo)
