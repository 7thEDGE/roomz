extends CharacterBody3D

# Velocidades
const VEL_CAMINAR = 4.0
const VEL_CORRER = 7.0
const VEL_AGACHADO = 2.0
const SENSIBILIDAD_RATON = 0.002

# Stamina
const STAMINA_MAX = 100.0
const GASTO_CORRER = 25.0
const RECUPERACION_STAMINA = 15.0

var stamina_actual: float = STAMINA_MAX

# Alturas de cámara
const ALTURA_PIE = 1.6
const ALTURA_AGACHADO = 0.9

@onready var cabeza = $Cabeza
@onready var colision = $CollisionShape3D

var gravedad: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
# Expuesto para el gestor de audio (evita leer nodos ajenos desde otros scripts).
var agachado_actual: bool = false

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event):
	# Rotación de cámara con el ratón
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * SENSIBILIDAD_RATON)
		cabeza.rotate_x(-event.relative.y * SENSIBILIDAD_RATON)
		cabeza.rotation.x = clampf(cabeza.rotation.x, deg_to_rad(-85), deg_to_rad(85))
	# ui_cancel lo gestiona MenuPausa para no pelear el modo de ratón.

func _physics_process(delta):
	# Aplicar gravedad
	if not is_on_floor():
		velocity.y -= gravedad * delta

	# Leer dirección de movimiento
	var input_dir: Vector2 = Input.get_vector("izquierda", "derecha", "adelante", "atras")
	var direccion: Vector3 = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	# Agacharse y correr (Stamina)
	agachado_actual = Input.is_action_pressed("agacharse")
	var quiere_correr: bool = Input.is_action_pressed("correr") and not agachado_actual and input_dir != Vector2.ZERO

	var velocidad_actual: float = VEL_CAMINAR

	if agachado_actual:
		velocidad_actual = VEL_AGACHADO
		cabeza.position.y = lerp(cabeza.position.y, ALTURA_AGACHADO, delta * 10.0)
	else:
		cabeza.position.y = lerp(cabeza.position.y, ALTURA_PIE, delta * 10.0)

	if quiere_correr and stamina_actual > 0.0:
		velocidad_actual = VEL_CORRER
		stamina_actual = maxf(0.0, stamina_actual - GASTO_CORRER * delta)
	else:
		stamina_actual = minf(STAMINA_MAX, stamina_actual + RECUPERACION_STAMINA * delta)

	# Aplicar velocidad horizontal
	if input_dir != Vector2.ZERO:
		velocity.x = direccion.x * velocidad_actual
		velocity.z = direccion.z * velocidad_actual
	else:
		velocity.x = move_toward(velocity.x, 0.0, velocidad_actual)
		velocity.z = move_toward(velocity.z, 0.0, velocidad_actual)

	move_and_slide()

func reiniciar() -> void:
	stamina_actual = STAMINA_MAX
	agachado_actual = false
	cabeza.position.y = ALTURA_PIE
	velocity = Vector3.ZERO
