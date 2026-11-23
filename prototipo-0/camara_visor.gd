# Nodo: Control / CanvasLayer del visor
extends CanvasLayer

signal sonar_actualizado(angulo_radianes: float, intensidad: float)
signal entidad_revelada_cambiada(revelando: bool, estatica_actual: float)
signal salida_sonar_actualizada(visible_en_sonar: bool, angulo_radianes: float, distancia: float)
signal energia_cambiada(energia_actual: float, energia_maxima: float)

@export var rango_sonar: float = 20.0
@export var estatica_normal: float = 0.15
@export var estatica_revelando: float = 0.95

@export_group("Energía")
@export var energia_ilimitada: bool = true
@export var energia_maxima: float = 100.0
@export var consumo_energia_por_seg: float = 10.0
@export var recarga_energia_por_seg: float = 15.0

var visor_activo: bool = false
var nivel_estatica: float = 0.0
var revelando_entidad: bool = false
var salida_revelada_en_sonar: bool = false
var energia_actual: float = energia_maxima

func _ready() -> void:
	energia_actual = energia_maxima
	_set_visor(false)

func _process(delta: float) -> void:
	# La cámara ya no se alterna con un toque: se mantiene Q para mirar por ella.
	# Al soltar Q se guarda y vuelve la vista normal.
	var quiere_visor: bool = Input.is_action_pressed("alternar_camara") and not get_tree().paused
	if quiere_visor and not energia_ilimitada and energia_actual <= 0.0:
		quiere_visor = false
	if quiere_visor != visor_activo:
		_set_visor(quiere_visor)

	if energia_ilimitada:
		return

	if visor_activo:
		energia_actual = maxf(0.0, energia_actual - consumo_energia_por_seg * delta)
		if energia_actual <= 0.0:
			_set_visor(false)
	else:
		energia_actual = minf(energia_maxima, energia_actual + recarga_energia_por_seg * delta)
	energia_cambiada.emit(energia_actual, energia_maxima)

func _set_visor(activo: bool) -> void:
	visor_activo = activo
	visible = activo
	revelando_entidad = false
	nivel_estatica = estatica_normal if activo else 0.0

	sonar_actualizado.emit(0.0, 0.0)
	entidad_revelada_cambiada.emit(false, nivel_estatica)
	if not activo:
		salida_sonar_actualizada.emit(false, 0.0, 0.0)

func establecer_salida_revelada(revelada: bool):
	salida_revelada_en_sonar = revelada
	if not salida_revelada_en_sonar:
		salida_sonar_actualizada.emit(false, 0.0, 0.0)

func procesar_deteccion(pos_jugador: Vector3, frente_jugador: Vector3, pos_enemigo: Vector3):
	if not visor_activo:
		return

	var vector_hacia_enemigo: Vector3 = pos_enemigo - pos_jugador
	vector_hacia_enemigo.y = 0.0
	var distancia: float = vector_hacia_enemigo.length()

	if distancia > rango_sonar:
		revelando_entidad = false
		nivel_estatica = estatica_normal
		sonar_actualizado.emit(0.0, 0.0)
		entidad_revelada_cambiada.emit(false, nivel_estatica)
		return

	# Revelando entidad dentro del rango: sube fuerte la estática y el ruido
	revelando_entidad = true
	var intensidad: float = clampf(1.0 - (distancia / rango_sonar), 0.0, 1.0)
	nivel_estatica = lerpf(0.45, estatica_revelando, intensidad)

	var dir_enemigo: Vector3 = vector_hacia_enemigo.normalized()
	var frente_plano: Vector3 = Vector3(frente_jugador.x, 0.0, frente_jugador.z).normalized()
	var angulo: float = frente_plano.signed_angle_to(dir_enemigo, Vector3.UP)

	sonar_actualizado.emit(angulo, intensidad)
	entidad_revelada_cambiada.emit(true, nivel_estatica)

func procesar_salida_sonar(pos_jugador: Vector3, frente_jugador: Vector3, pos_salida: Vector3):
	# Solo se muestra en el sonar si el visor está encendido y el puzzle ya se completó
	if not visor_activo or not salida_revelada_en_sonar:
		salida_sonar_actualizada.emit(false, 0.0, 0.0)
		return

	var vector_salida: Vector3 = pos_salida - pos_jugador
	vector_salida.y = 0.0
	var distancia: float = vector_salida.length()
	if distancia <= 0.01:
		salida_sonar_actualizada.emit(true, 0.0, 0.0)
		return

	var frente_plano: Vector3 = Vector3(frente_jugador.x, 0.0, frente_jugador.z).normalized()
	var angulo: float = frente_plano.signed_angle_to(vector_salida.normalized(), Vector3.UP)
	salida_sonar_actualizada.emit(true, angulo, distancia)

func reiniciar() -> void:
	energia_actual = energia_maxima
	salida_revelada_en_sonar = false
	_set_visor(false)
