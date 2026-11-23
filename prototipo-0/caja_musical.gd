# Nodo: RigidBody3D (Caja Musical lanzable)
extends RigidBody3D

enum EstadoCaja { EN_MANO, SONANDO, DESTRUIDA, LISTA_PARA_RECOGER }

signal ruido_caja_emitido(nivel_ruido: float, posicion_ruido: Vector3)
signal caja_destruida(posicion_caja: Vector3)
signal caja_reparada()
signal caja_recogida()
signal carga_cambiada(cargada: bool)

@export var fuerza_lanzamiento: float = 11.0
@export var impulso_arriba: float = 3.5
@export var radio_ruido: float = 16.0
@export var carga_maxima: float = 3.0
@export var duracion_sonido_minima: float = 2.0
@export var duracion_sonido_maxima: float = 10.0
@export var vida_maxima_caja: float = 30.0
@export var velocidad_reparacion: float = 35.0
@export var distancia_interaccion: float = 3.0
# Un emisor por frame llenaba el bus de señales; 4 emisiones/segundo bastan.
@export var intervalo_ruido: float = 0.25

var estado_caja: EstadoCaja = EstadoCaja.EN_MANO
# Se carga manteniendo clic derecho; el tiempo cargado decide la duración del sonido.
var cargada: bool = false
var tiempo_carga: float = 0.0
var porcentaje_carga: float = 0.0
var vida_actual: float = 30.0
var tiempo_restante_sonido: float = 0.0
var progreso_reparacion: float = 0.0
var jugador_cerca: bool = false
var _acumulador_ruido: float = 0.0

func _ready():
	vida_actual = vida_maxima_caja
	cargada = false
	_aplicar_estado_fisico(EstadoCaja.EN_MANO)

# Mantener clic derecho: apuntar y llenar la barra de carga.
func apuntar(delta: float) -> void:
	if estado_caja != EstadoCaja.EN_MANO:
		return
	tiempo_carga = minf(carga_maxima, tiempo_carga + delta)
	porcentaje_carga = 100.0 * tiempo_carga / carga_maxima
	if not cargada:
		cargada = true
		carga_cambiada.emit(true)

# Soltar clic derecho: lanzar. Cuanta más carga, más dura el sonido.
func lanzar_desde(origen: Vector3, direccion_frente: Vector3):
	if estado_caja != EstadoCaja.EN_MANO or tiempo_carga <= 0.0:
		return false

	var direccion: Vector3 = direccion_frente.normalized()
	var factor: float = clampf(tiempo_carga / carga_maxima, 0.0, 1.0)
	tiempo_restante_sonido = lerp(duracion_sonido_minima, duracion_sonido_maxima, factor)
	cargada = false
	carga_cambiada.emit(false)
	tiempo_carga = 0.0
	porcentaje_carga = 0.0
	vida_actual = vida_maxima_caja
	progreso_reparacion = 0.0
	_acumulador_ruido = 0.0

	global_position = origen + direccion * 0.8
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO

	_aplicar_estado_fisico(EstadoCaja.SONANDO)
	var impulso: Vector3 = direccion * fuerza_lanzamiento + Vector3.UP * impulso_arriba
	apply_central_impulse(impulso)
	return true

func recibir_dano_criatura(cantidad: float):
	if estado_caja != EstadoCaja.SONANDO:
		return

	vida_actual = maxf(0.0, vida_actual - cantidad)
	if vida_actual <= 0.0:
		_aplicar_estado_fisico(EstadoCaja.DESTRUIDA)
		caja_destruida.emit(global_position)

func actualizar_jugador(pos_jugador: Vector3):
	jugador_cerca = global_position.distance_to(pos_jugador) <= distancia_interaccion

func _process(delta):
	match estado_caja:
		EstadoCaja.SONANDO:
			tiempo_restante_sonido -= delta
			_acumulador_ruido += delta
			if _acumulador_ruido >= intervalo_ruido:
				_acumulador_ruido = 0.0
				ruido_caja_emitido.emit(1.0, global_position)
			if tiempo_restante_sonido <= 0.0:
				_aplicar_estado_fisico(EstadoCaja.LISTA_PARA_RECOGER)

		EstadoCaja.DESTRUIDA:
			if jugador_cerca and Input.is_action_pressed("interactuar"):
				progreso_reparacion = minf(100.0, progreso_reparacion + velocidad_reparacion * delta)
				if progreso_reparacion >= 100.0:
					vida_actual = vida_maxima_caja
					progreso_reparacion = 0.0
					_aplicar_estado_fisico(EstadoCaja.LISTA_PARA_RECOGER)
					caja_reparada.emit()

		EstadoCaja.LISTA_PARA_RECOGER:
			if jugador_cerca and Input.is_action_just_pressed("interactuar"):
				recoger_y_cargar()

func recoger_y_cargar():
	# Al recogerla hay que volver a cargarla manteniendo clic derecho.
	cargada = false
	carga_cambiada.emit(false)
	tiempo_carga = 0.0
	porcentaje_carga = 0.0
	progreso_reparacion = 0.0
	_aplicar_estado_fisico(EstadoCaja.EN_MANO)
	caja_recogida.emit()

func _aplicar_estado_fisico(nuevo_estado: EstadoCaja):
	estado_caja = nuevo_estado
	match estado_caja:
		EstadoCaja.EN_MANO:
			visible = false
			freeze = true
		EstadoCaja.SONANDO:
			visible = true
			freeze = false
		EstadoCaja.DESTRUIDA, EstadoCaja.LISTA_PARA_RECOGER:
			visible = true
			freeze = true

func reiniciar() -> void:
	cargada = false
	carga_cambiada.emit(false)
	tiempo_carga = 0.0
	porcentaje_carga = 0.0
	vida_actual = vida_maxima_caja
	tiempo_restante_sonido = 0.0
	progreso_reparacion = 0.0
	_acumulador_ruido = 0.0
	jugador_cerca = false
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_aplicar_estado_fisico(EstadoCaja.EN_MANO)
