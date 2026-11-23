# Nodo: CharacterBody3D (Criatura base: Normal, Sordo, Ciego, Espectro, Guardia o Tímido)
extends CharacterBody3D

enum Estado { PATRULLA, INVESTIGANDO, PERSIGUIENDO, ATURDIDA, HUYENDO }

signal golpe_a_jugador()
signal espectro_desfasado(nueva_posicion: Vector3)

@export_group("Tipo de Criatura")
@export var es_sordo: bool = false
@export var es_ciego: bool = false
@export var es_espectro: bool = false
@export var es_guardia: bool = false
@export var es_timido: bool = false

@export_group("Movimiento y Ataque")
# Punto al que se dirige la criatura cuando patrulla (centro de la sala 40x40).
@export var centro_patrulla: Vector3 = Vector3(0, 0, -8)
@export var radio_patrulla_x: float = 15.0
@export var radio_patrulla_z: float = 15.0
@export var velocidad_patrulla: float = 2.2
@export var velocidad_persecucion: float = 5.4
@export var distancia_ataque: float = 1.6
@export var cooldown_ataque: float = 1.5
@export var dano_a_caja_por_seg: float = 18.0

@export_group("Teletransporte (El Espectro)")
@export var puntos_teletransporte: Array[Node3D] = []
@export var radio_teletransporte_fallback: float = 18.0

@export_group("Comportamiento Tímido y Guardia")
@export var distancia_huida_ruido: float = 14.0
@export var velocidad_huida: float = 4.6
@export var escondites_sala: Array[Node3D] = []

@onready var sensor = $SensorDeteccion

var estado_actual: Estado = Estado.PATRULLA
var punto_patrulla: Vector3 = Vector3.ZERO
var temporizador_patrulla: float = 0.0
var objetivo_posicion: Vector3 = Vector3.ZERO
var caja_objetivo: Node = null
var escondite_objetivo: Node3D = null
var en_casillero: bool = false
var temporizador_ataque: float = 0.0
var tiempo_stun_restante: float = 0.0
var gravedad: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))

func _ready():
	if sensor:
		sensor.deteccion_visual_cambiada.connect(_al_cambiar_vision)
		sensor.ruido_detectado.connect(_al_detectar_ruido)

# Permite al gestor de sala convertir este nodo en la criatura sorteada.
# 0=Guardia, 1=Tímido, 2=Ciego, 3=Sordo, 4=Espectro (gestor_sala.TipoCriatura).
func configurar_tipo(tipo: int) -> void:
	es_guardia = tipo == 0
	es_timido = tipo == 1
	es_ciego = tipo == 2
	es_sordo = tipo == 3
	es_espectro = tipo == 4
	estado_actual = Estado.PATRULLA
	objetivo_posicion = global_position
	_elegir_punto_patrulla()
	caja_objetivo = null
	escondite_objetivo = null
	tiempo_stun_restante = 0.0
	temporizador_ataque = 0.0
	velocity = Vector3.ZERO

func _physics_process(delta):
	if not is_on_floor():
		velocity.y -= gravedad * delta

	if temporizador_ataque > 0.0:
		temporizador_ataque = maxf(0.0, temporizador_ataque - delta)

	if estado_actual == Estado.ATURDIDA:
		tiempo_stun_restante = maxf(0.0, tiempo_stun_restante - delta)
		velocity.x = move_toward(velocity.x, 0.0, velocidad_patrulla * 2.0)
		velocity.z = move_toward(velocity.z, 0.0, velocidad_patrulla * 2.0)
		move_and_slide()
		if tiempo_stun_restante <= 0.0:
			estado_actual = Estado.PATRULLA
		return

	match estado_actual:
		Estado.PATRULLA:
			caja_objetivo = null
			if temporizador_patrulla > 0.0:
				# Breve pausa al llegar a un punto, para que no parezca una máquina.
				temporizador_patrulla = maxf(0.0, temporizador_patrulla - delta)
				velocity.x = move_toward(velocity.x, 0.0, velocidad_patrulla)
				velocity.z = move_toward(velocity.z, 0.0, velocidad_patrulla)
			else:
				if punto_patrulla == Vector3.ZERO or global_position.distance_to(punto_patrulla) < 1.2:
					_elegir_punto_patrulla()
				_mover_hacia(punto_patrulla, velocidad_patrulla, delta)

		Estado.INVESTIGANDO:
			_mover_hacia(objetivo_posicion, velocidad_patrulla, delta)

			if caja_objetivo != null and is_instance_valid(caja_objetivo):
				if global_position.distance_to(caja_objetivo.global_position) <= distancia_ataque + 0.5:
					velocity.x = 0.0
					velocity.z = 0.0
					if caja_objetivo.has_method("recibir_dano_criatura"):
						caja_objetivo.recibir_dano_criatura(dano_a_caja_por_seg * delta)
					return

			if global_position.distance_to(objetivo_posicion) < 1.2:
				caja_objetivo = null
				escondite_objetivo = null
				estado_actual = Estado.PATRULLA

		Estado.PERSIGUIENDO:
			caja_objetivo = null
			_mover_hacia(objetivo_posicion, velocidad_persecucion, delta)
			if global_position.distance_to(objetivo_posicion) <= distancia_ataque and temporizador_ataque <= 0.0:
				temporizador_ataque = cooldown_ataque
				golpe_a_jugador.emit()

		Estado.HUYENDO:
			_mover_hacia(objetivo_posicion, velocidad_huida, delta)
			if global_position.distance_to(objetivo_posicion) < 1.5:
				estado_actual = Estado.PATRULLA

	move_and_slide()

func _elegir_punto_patrulla() -> void:
	# Siempre dentro de la sala; la criatura camina de verdad entre puntos.
	punto_patrulla = Vector3(
		centro_patrulla.x + randf_range(-radio_patrulla_x, radio_patrulla_x),
		global_position.y,
		centro_patrulla.z + randf_range(-radio_patrulla_z, radio_patrulla_z)
	)
	temporizador_patrulla = randf_range(0.4, 1.2)

func _mover_hacia(destino: Vector3, velocidad: float, _delta: float):
	var direccion: Vector3 = destino - global_position
	direccion.y = 0.0
	if direccion.length() > 0.1:
		direccion = direccion.normalized()
		look_at(Vector3(destino.x, global_position.y, destino.z), Vector3.UP)
		velocity.x = direccion.x * velocidad
		velocity.z = direccion.z * velocidad

func actualizar_datos_jugador(pos_jugador: Vector3, velocidad_jugador: float):
	# Una criatura aturdida no debería seguir percibiendo al jugador.
	if estado_actual == Estado.ATURDIDA:
		return

	if estado_actual == Estado.PERSIGUIENDO:
		objetivo_posicion = pos_jugador

	if sensor:
		var frente: Vector3 = -global_transform.basis.z
		sensor.evaluar_entorno(global_position + Vector3.UP * 1.4, frente, pos_jugador + Vector3.UP * 1.2, velocidad_jugador)

func aplicar_stun(duracion: float):
	if es_ciego:
		return
	tiempo_stun_restante = maxf(tiempo_stun_restante, duracion)
	estado_actual = Estado.ATURDIDA
	caja_objetivo = null
	velocity.x = 0.0
	velocity.z = 0.0

func recibir_estimulo_luz(origen_luz: Vector3):
	if es_ciego or estado_actual == Estado.ATURDIDA:
		return
	if estado_actual != Estado.PERSIGUIENDO:
		objetivo_posicion = origen_luz
		estado_actual = Estado.INVESTIGANDO

func revisar_escondite(escondite: Node3D):
	if not es_guardia or escondite == null or not is_instance_valid(escondite):
		return
	if estado_actual == Estado.ATURDIDA:
		return
	escondite_objetivo = escondite
	objetivo_posicion = escondite.global_position
	estado_actual = Estado.INVESTIGANDO

func recibir_estimulo_ruido(origen_ruido: Vector3, caja: Node = null):
	if es_sordo or estado_actual == Estado.ATURDIDA:
		return

	# Al Tímido lo asusta el ruido excesivo (como la caja musical) y se aleja
	if es_timido:
		var direccion_contraria: Vector3 = global_position - origen_ruido
		direccion_contraria.y = 0.0
		if direccion_contraria.length() < 0.01:
			direccion_contraria = Vector3.FORWARD
		objetivo_posicion = global_position + direccion_contraria.normalized() * distancia_huida_ruido
		caja_objetivo = null
		estado_actual = Estado.HUYENDO
		return

	if estado_actual != Estado.PERSIGUIENDO:
		objetivo_posicion = origen_ruido
		caja_objetivo = caja
		estado_actual = Estado.INVESTIGANDO

func _al_cambiar_vision(ve_al_jugador: bool):
	if es_ciego:
		return

	if ve_al_jugador:
		caja_objetivo = null
		estado_actual = Estado.PERSIGUIENDO
	elif estado_actual == Estado.PERSIGUIENDO:
		# Conservar la última posición conocida como objetivo de investigación.
		caja_objetivo = null
		if es_espectro:
			_desfasar_y_teletransportar()
		estado_actual = Estado.INVESTIGANDO

func _desfasar_y_teletransportar():
	var destino_tp: Vector3 = global_position

	if puntos_teletransporte.size() > 0:
		var candidatos: Array[Node3D] = []
		for punto in puntos_teletransporte:
			if punto != null and is_instance_valid(punto) and punto.global_position.distance_to(global_position) > 4.0:
				candidatos.append(punto)
		if candidatos.size() > 0:
			destino_tp = candidatos.pick_random().global_position
	else:
		var angulo_aleatorio: float = randf_range(0.0, TAU)
		var distancia_aleatoria: float = randf_range(8.0, radio_teletransporte_fallback)
		destino_tp = global_position + Vector3(cos(angulo_aleatorio), 0.0, sin(angulo_aleatorio)) * distancia_aleatoria

	global_position = destino_tp
	velocity = Vector3.ZERO
	objetivo_posicion = destino_tp
	espectro_desfasado.emit(global_position)

func _al_detectar_ruido(_nivel: float, origen: Vector3):
	recibir_estimulo_ruido(origen, null)
