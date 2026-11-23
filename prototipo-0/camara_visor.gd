# Nodo: Control / CanvasLayer del visor
extends CanvasLayer

signal sonar_actualizado(angulo_radianes: float, intensidad: float)
signal entidad_revelada_cambiada(revelando: bool, estatica_actual: float)
signal salida_sonar_actualizada(visible_en_sonar: bool, angulo_radianes: float, distancia: float)

@export var rango_sonar: float = 20.0
@export var estatica_normal: float = 0.15
@export var estatica_revelando: float = 0.95

var visor_activo: bool = false
var energia_ilimitada: bool = true
var nivel_estatica: float = 0.0
var revelando_entidad: bool = false
var salida_revelada_en_sonar: bool = false

func _unhandled_input(event):
	if event.is_action_pressed("alternar_camara"):
		visor_activo = !visor_activo
		visible = visor_activo

		if visor_activo:
			revelando_entidad = false
			nivel_estatica = estatica_normal
			emit_signal("sonar_actualizado", 0.0, 0.0)
			emit_signal("entidad_revelada_cambiada", false, nivel_estatica)
		else:
			revelando_entidad = false
			nivel_estatica = 0.0
			emit_signal("sonar_actualizado", 0.0, 0.0)
			emit_signal("entidad_revelada_cambiada", false, 0.0)
			emit_signal("salida_sonar_actualizada", false, 0.0, 0.0)

func establecer_salida_revelada(revelada: bool):
	salida_revelada_en_sonar = revelada
	if not salida_revelada_en_sonar:
		emit_signal("salida_sonar_actualizada", false, 0.0, 0.0)

func procesar_deteccion(pos_jugador: Vector3, frente_jugador: Vector3, pos_enemigo: Vector3):
	if not visor_activo:
		return

	var vector_hacia_enemigo = pos_enemigo - pos_jugador
	vector_hacia_enemigo.y = 0.0
	var distancia = vector_hacia_enemigo.length()

	if distancia > rango_sonar:
		revelando_entidad = false
		nivel_estatica = estatica_normal
		emit_signal("sonar_actualizado", 0.0, 0.0)
		emit_signal("entidad_revelada_cambiada", false, nivel_estatica)
		return

	# Revelando entidad dentro del rango: sube fuerte la estática y el ruido
	revelando_entidad = true
	var intensidad = clamp(1.0 - (distancia / rango_sonar), 0.0, 1.0)
	nivel_estatica = lerp(0.45, estatica_revelando, intensidad)

	var dir_enemigo = vector_hacia_enemigo.normalized()
	var frente_plano = Vector3(frente_jugador.x, 0.0, frente_jugador.z).normalized()
	var angulo = frente_plano.signed_angle_to(dir_enemigo, Vector3.UP)

	emit_signal("sonar_actualizado", angulo, intensidad)
	emit_signal("entidad_revelada_cambiada", true, nivel_estatica)

func procesar_salida_sonar(pos_jugador: Vector3, frente_jugador: Vector3, pos_salida: Vector3):
	# Solo se muestra en el sonar si el visor está encendido y el puzzle ya se completó
	if not visor_activo or not salida_revelada_en_sonar:
		emit_signal("salida_sonar_actualizada", false, 0.0, 0.0)
		return

	var vector_salida = pos_salida - pos_jugador
	vector_salida.y = 0.0
	var distancia = vector_salida.length()
	if distancia <= 0.01:
		emit_signal("salida_sonar_actualizada", true, 0.0, 0.0)
		return

	var frente_plano = Vector3(frente_jugador.x, 0.0, frente_jugador.z).normalized()
	var angulo = frente_plano.signed_angle_to(vector_salida.normalized(), Vector3.UP)
	emit_signal("salida_sonar_actualizada", true, angulo, distancia)
