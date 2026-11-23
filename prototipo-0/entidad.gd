# Nodo: CharacterBody3D (Enemigo corrupto) con CollisionShape3D y SensorDeteccion hijos
extends CharacterBody3D

enum Estado { PATRULLA, INVESTIGANDO, PERSIGUIENDO }

@export var velocidad_patrulla: float = 2.2
@export var velocidad_persecucion: float = 5.4
@export var distancia_ataque: float = 1.6

@onready var sensor = $SensorDeteccion

var estado_actual: Estado = Estado.PATRULLA
var objetivo_posicion: Vector3 = Vector3.ZERO
var gravedad: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready():
	if sensor:
		sensor.deteccion_visual_cambiada.connect(_al_cambiar_vision)
		sensor.ruido_detectado.connect(_al_detectar_ruido)

func _physics_process(delta):
	if not is_on_floor():
		velocity.y -= gravedad * delta

	match estado_actual:
		Estado.PATRULLA:
			# Giro lento de vigilancia en su sitio (base simple para Prototipo 0)
			rotate_y(0.6 * delta)
			velocity.x = move_toward(velocity.x, 0, velocidad_patrulla)
			velocity.z = move_toward(velocity.z, 0, velocidad_patrulla)

		Estado.INVESTIGANDO:
			_mover_hacia(objetivo_posicion, velocidad_patrulla, delta)
			if global_position.distance_to(objetivo_posicion) < 1.2:
				estado_actual = Estado.PATRULLA

		Estado.PERSIGUIENDO:
			_mover_hacia(objetivo_posicion, velocidad_persecucion, delta)

	move_and_slide()

func _mover_hacia(destino: Vector3, velocidad: float, _delta: float):
	var direccion = destino - global_position
	direccion.y = 0
	if direccion.length() > 0.1:
		direccion = direccion.normalized()
		look_at(Vector3(destino.x, global_position.y, destino.z), Vector3.UP)
		velocity.x = direccion.x * velocidad
		velocity.z = direccion.z * velocidad

func actualizar_datos_jugador(pos_jugador: Vector3, velocidad_jugador: float):
	if estado_actual == Estado.PERSIGUIENDO:
		objetivo_posicion = pos_jugador
	if sensor:
		var frente = -global_transform.basis.z
		sensor.evaluar_entorno(global_position + Vector3.UP * 1.4, frente, pos_jugador + Vector3.UP * 1.2, velocidad_jugador)

func _al_cambiar_vision(ve_al_jugador: bool):
	if ve_al_jugador:
		estado_actual = Estado.PERSIGUIENDO
	elif estado_actual == Estado.PERSIGUIENDO:
		# Si lo pierde de vista, va hacia la última posición conocida
		estado_actual = Estado.INVESTIGANDO

func _al_detectar_ruido(_nivel: float, origen: Vector3):
	if estado_actual != Estado.PERSIGUIENDO:
		objetivo_posicion = origen
		estado_actual = Estado.INVESTIGANDO
