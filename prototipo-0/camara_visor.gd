# Nodo: Control / CanvasLayer del visor
extends CanvasLayer

signal sonar_actualizado(angulo_radianes: float, intensidad: float)

@export var rango_sonar: float = 20.0
@export var consumo_energia: float = 8.0

var visor_activo: bool = false
var energia_camara: float = 100.0
var nivel_estatica: float = 0.0

func _unhandled_input(event):
	if event.is_action_pressed("alternar_camara") and energia_camara > 0:
		visor_activo = !visor_activo
		visible = visor_activo

func _process(delta):
	if not visor_activo:
		# Recarga pasiva lenta cuando el visor está apagado
		energia_camara = min(100.0, energia_camara + 3.0 * delta)
		return

	# Gasto de energía mientras está encendido
	energia_camara = max(0.0, energia_camara - consumo_energia * delta)
	if energia_camara <= 0.0:
		visor_activo = false
		visible = false

func procesar_deteccion(pos_jugador: Vector3, frente_jugador: Vector3, pos_enemigo: Vector3):
	if not visor_activo:
		return

	var vector_hacia_enemigo = pos_enemigo - pos_jugador
	vector_hacia_enemigo.y = 0
	var distancia = vector_hacia_enemigo.length()

	if distancia > rango_sonar:
		nivel_estatica = 0.05
		emit_signal("sonar_actualizado", 0.0, 0.0)
		return

	# Intensidad inversa a la distancia (más cerca = más estática y señal)
	var intensidad = clamp(1.0 - (distancia / rango_sonar), 0.0, 1.0)
	nivel_estatica = lerp(0.1, 0.95, intensidad)

	# Ángulo relativo frente al jugador para dibujar en el semicírculo frontal
	var dir_enemigo = vector_hacia_enemigo.normalized()
	var frente_plano = Vector3(frente_jugador.x, 0, frente_jugador.z).normalized()
	var angulo = frente_plano.signed_angle_to(dir_enemigo, Vector3.UP)

	emit_signal("sonar_actualizado", angulo, intensidad)
