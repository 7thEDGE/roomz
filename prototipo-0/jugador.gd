extends CharacterBody3D

# Velocidades
const VEL_CAMINAR = 4.0
const VEL_CORRER = 7.0
const VEL_AGACHADO = 2.0
const SENSIBILIDAD_RATON = 0.002

# Stamina
var stamina_max = 100.0
var stamina_actual = 100.0
var gastando_stamina = false

# Alturas de cámara
const ALTURA_PIE = 1.6
const ALTURA_AGACHADO = 0.9

@onready var cabeza = $Cabeza
@onready var colision = $CollisionShape3D

var gravedad = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready():
	# Captura el ratón en el centro de la pantalla
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _unhandled_input(event):
	# Rotación de cámara con el ratón
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * SENSIBILIDAD_RATON)
		cabeza.rotate_x(-event.relative.y * SENSIBILIDAD_RATON)
		cabeza.rotation.x = clamp(cabeza.rotation.x, deg_to_rad(-85), deg_to_rad(85))
	
	# Liberar ratón con ESC para poder cerrar el juego
	if event.is_action_pressed("ui_cancel"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _physics_process(delta):
	# Aplicar gravedad
	if not is_on_floor():
		velocity.y -= gravedad * delta

	# Leer dirección de movimiento
	var input_dir = Input.get_vector("izquierda", "derecha", "adelante", "atras")
	var direccion = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	# Agacharse y correr (Stamina)
	var esta_agachado = Input.is_action_pressed("agacharse")
	var quiere_correr = Input.is_action_pressed("correr") and not esta_agachado and direccion != Vector3.ZERO
	
	var velocidad_actual = VEL_CAMINAR

	if esta_agachado:
		velocidad_actual = VEL_AGACHADO
		cabeza.position.y = lerp(cabeza.position.y, ALTURA_AGACHADO, delta * 10.0)
	else:
		cabeza.position.y = lerp(cabeza.position.y, ALTURA_PIE, delta * 10.0)

	if quiere_correr and stamina_actual > 0:
		velocidad_actual = VEL_CORRER
		stamina_actual = max(0.0, stamina_actual - 25.0 * delta)
	else:
		stamina_actual = min(stamina_max, stamina_actual + 15.0 * delta)

	# Aplicar velocidad horizontal
	if direccion:
		velocity.x = direccion.x * velocidad_actual
		velocity.z = direccion.z * velocidad_actual
	else:
		velocity.x = move_toward(velocity.x, 0, velocidad_actual)
		velocity.z = move_toward(velocity.z, 0, velocidad_actual)

	move_and_slide()
