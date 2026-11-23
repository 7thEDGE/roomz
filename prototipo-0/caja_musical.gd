# Nodo: RigidBody3D (Caja Musical lanzable)
extends RigidBody3D

enum EstadoCaja { EN_MANO, SONANDO, DESTRUIDA, LISTA_PARA_RECOGER }

signal ruido_caja_emitido(nivel_ruido: float, posicion_ruido: Vector3)
signal caja_destruida(posicion_caja: Vector3)
signal caja_reparada()
signal caja_recogida()

@export var fuerza_lanzamiento: float = 11.0
@export var impulso_arriba: float = 3.5
@export var radio_ruido: float = 16.0
@export var duracion_sonido: float = 8.0
@export var vida_maxima_caja: float = 30.0
@export var velocidad_reparacion: float = 35.0
@export var distancia_interaccion: float = 3.0

var estado_caja: EstadoCaja = EstadoCaja.EN_MANO
var cargada: bool = true
var vida_actual: float = 30.0
var tiempo_restante_sonido: float = 0.0
var progreso_reparacion: float = 0.0
var jugador_cerca: bool = false

func _ready():
	vida_actual = vida_maxima_caja
	_aplicar_estado_fisico(EstadoCaja.EN_MANO)

func lanzar_desde(origen: Vector3, direccion_frente: Vector3):
	if estado_caja != EstadoCaja.EN_MANO or not cargada:
		return false

	cargada = false
	vida_actual = vida_maxima_caja
	progreso_reparacion = 0.0
	tiempo_restante_sonido = duracion_sonido

	global_position = origen + direccion_frente.normalized() * 0.8
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO

	_aplicar_estado_fisico(EstadoCaja.SONANDO)
	var impulso = (direccion_frente.normalized() * fuerza_lanzamiento) + (Vector3.UP * impulso_arriba)
	apply_central_impulse(impulso)
	return true

func recibir_dano_criatura(cantidad: float):
	if estado_caja != EstadoCaja.SONANDO:
		return

	vida_actual = max(0.0, vida_actual - cantidad)
	if vida_actual <= 0.0:
		_aplicar_estado_fisico(EstadoCaja.DESTRUIDA)
		emit_signal("caja_destruida", global_position)

func actualizar_jugador(pos_jugador: Vector3):
	jugador_cerca = global_position.distance_to(pos_jugador) <= distancia_interaccion

func _process(delta):
	match estado_caja:
		EstadoCaja.SONANDO:
			tiempo_restante_sonido -= delta
			emit_signal("ruido_caja_emitido", 1.0, global_position)
			if tiempo_restante_sonido <= 0.0:
				_aplicar_estado_fisico(EstadoCaja.LISTA_PARA_RECOGER)

		EstadoCaja.DESTRUIDA:
			if jugador_cerca and Input.is_action_pressed("reparar"):
				progreso_reparacion = min(100.0, progreso_reparacion + velocidad_reparacion * delta)
				if progreso_reparacion >= 100.0:
					vida_actual = vida_maxima_caja
					progreso_reparacion = 0.0
					_aplicar_estado_fisico(EstadoCaja.LISTA_PARA_RECOGER)
					emit_signal("caja_reparada")

		EstadoCaja.LISTA_PARA_RECOGER:
			if jugador_cerca and Input.is_action_just_pressed("reparar"):
				recoger_y_cargar()

func recoger_y_cargar():
	cargada = true
	progreso_reparacion = 0.0
	_aplicar_estado_fisico(EstadoCaja.EN_MANO)
	emit_signal("caja_recogida")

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
