# Nodo: Node3D con un RayCast3D hijo llamado "RayoVision"
extends Node3D

signal deteccion_visual_cambiada(ve_al_jugador: bool)
signal ruido_detectado(nivel_ruido: float, origen_ruido: Vector3)

@export var distancia_vision: float = 14.0
@export var angulo_campo_vision_deg: float = 75.0
@export var umbral_ruido_alerta: float = 0.65

@onready var rayo_vision: RayCast3D = $RayoVision

var viendo_actualmente: bool = false

func evaluar_entorno(pos_origen: Vector3, frente_origen: Vector3, pos_objetivo: Vector3, velocidad_objetivo: float):
	# 1. Revisar ángulo y distancia de visión
	var hacia_objetivo = pos_objetivo - pos_origen
	var distancia = hacia_objetivo.length()
	var ve_ahora = false

	if distancia <= distancia_vision and distancia > 0.01:
		var angulo_deg = rad_to_deg(frente_origen.angle_to(hacia_objetivo.normalized()))
		if angulo_deg <= angulo_campo_vision_deg * 0.5 and rayo_vision != null:
			rayo_vision.target_position = to_local(pos_objetivo)
			rayo_vision.force_raycast_update()
			# Si no choca con obstáculos antes del objetivo, hay línea de visión limpia
			if not rayo_vision.is_colliding():
				ve_ahora = true

	if ve_ahora != viendo_actualmente:
		viendo_actualmente = ve_ahora
		emit_signal("deteccion_visual_cambiada", viendo_actualmente)

	# 2. Calcular nivel de ruido normalizado (0.0 a 1.0 aprox) según velocidad
	var nivel_ruido = clamp(velocidad_objetivo / 7.0, 0.0, 1.0)
	if nivel_ruido >= umbral_ruido_alerta:
		emit_signal("ruido_detectado", nivel_ruido, pos_objetivo)
