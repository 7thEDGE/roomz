# Nodo: Control / CanvasLayer del visor
extends CanvasLayer

signal sonar_actualizado(angulo_radianes: float, intensidad: float)
signal estado_revelacion_cambiado(revelando: bool, nivel_estatica_actual: float)

@export var rango_sonar: float = 20.0
@export var estatica_base_encendida: float = 0.18
@export var estatica_max_revelando: float = 0.95

var visor_activo: bool = false
var energia_ilimitada: bool = true
var nivel_estatica: float = 0.0
var entidad_revelada: bool = false

func _unhandled_input(event):
	if event.is_action_pressed("alternar_camara"):
		visor_activo = !visor_activo
		visible = visor_activo

		if visor_activo:
			entidad_revelada = false
			nivel_estatica = estatica_base_encendida
			emit_signal("sonar_actualizado", 0.0, 0.0)
			emit_signal("estado_revelacion_cambiado", false, nivel_estatica)
		else:
			entidad_revelada = false
			nivel_estatica = 0.0
			emit_signal("sonar_actualizado", 0.0, 0.0)
			emit_signal("estado_revelacion_cambiado", false, 0.0)

func procesar_deteccion(pos_jugador: Vector3, frente_jugador: Vector3, pos_enemigo: Vector3):
	if not visor_activo:
		return

	var vector_hacia_enemigo = pos_enemigo - pos_jugador
	vector_hacia_enemigo.y = 0
	var distancia = vector_hacia_enemigo.length()

	if distancia > rango_sonar:
		entidad_revelada = false
		nivel_estatica = estatica_base_encendida
		emit_signal("sonar_actualizado", 0.0, 0.0)
		emit_signal("estado_revelacion_cambiado", false, nivel_estatica)
		return

	# Entidad dentro del rango del visor/sonar: sube notablemente la estática y el ruido
	entidad_revelada = true
	var cercania = clamp(1.0 - (distancia / rango_sonar), 0.0, 1.0)
	nivel_estatica = lerp(estatica_base_encendida + 0.35, estatica_max_revelando, cercania)

	var dir_enemigo = vector_hacia_enemigo.normalized()
	var frente_plano = Vector3(frente_jugador.x, 0, frente_jugador.z).normalized()
	var angulo = frente_plano.signed_angle_to(dir_enemigo, Vector3.UP)

	emit_signal("sonar_actualizado", angulo, cercania)
	emit_signal("estado_revelacion_cambiado", true, nivel_estatica)
