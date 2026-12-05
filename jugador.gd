extends CharacterBody3D

# Velocidades
const VEL_CAMINAR = 4.0
const VEL_CORRER = 7.0
const VEL_AGACHADO = 2.0
const SENSIBILIDAD_BASE = 0.002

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
@onready var camara: Camera3D = $Cabeza/Camera3D
@onready var modelo: MeshInstance3D = $Mesh

var gravedad: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
# Expuesto para el gestor de audio (evita leer nodos ajenos desde otros scripts).
var agachado_actual: bool = false
var oculto: bool = false
var _tween_escondite: Tween = null
var _pos_antes_esconder: Vector3 = Vector3.ZERO
var _rot_antes_esconder: float = 0.0
var _cam_pos_normal: Vector3 = Vector3.ZERO
var _cam_rot_normal: Vector3 = Vector3.ZERO
var _cabeza_rot_y_normal: float = 0.0
var _en_tercera_persona: bool = false
var _snd_golpe: AudioStreamPlayer = null
var _luz_propia: OmniLight3D = null
# Arranca en true para que la primera llamada a configurar_luz_nocturna(false)
# aplique los valores tenues iniciales.
var _luz_nocturna_activa: bool = true
# Con la cámara-visor desplegada el paso es caminar (sin correr).
var _visor_activo: bool = false
# Head bob / sacudida de cabeza
var _bob_t: float = 0.0
var _bob_activo: bool = false

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_snd_golpe = AudioStreamPlayer.new()
	_snd_golpe.stream = _crear_golpe()
	_snd_golpe.volume_db = -2.0
	add_child(_snd_golpe)
	if camara:
		_cam_pos_normal = camara.position
		_cam_rot_normal = camara.rotation
		# Luz suave para ver un poco en la oscuridad. No llama a las criaturas:
		# solo ilumina, nunca pasa por recibir_estimulo_luz().
		_luz_propia = OmniLight3D.new()
		_luz_propia.name = "LuzPropia"
		_luz_propia.shadow_enabled = false
		camara.add_child(_luz_propia)
		configurar_luz_nocturna(false)

func _unhandled_input(event):
	# Mirar con el ratón también dentro del casillero: allí gira la cámara en
	# tercera persona alrededor del jugador. Con Q se mira en primera persona.
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# Multiplicador configurable desde Ajustes (menú de inicio y pausa).
		var sensibilidad: float = SENSIBILIDAD_BASE * GestorAjustes.sensibilidad_camara
		if oculto and _en_tercera_persona and camara:
			# En el casillero el giro horizontal es completo; el ratón
			# hacia delante o atrás sigue sin hacer nada.
			cabeza.rotate_y(-event.relative.x * sensibilidad)
		else:
			rotate_y(-event.relative.x * sensibilidad)
			cabeza.rotate_x(-event.relative.y * sensibilidad)
			cabeza.rotation.x = clampf(cabeza.rotation.x, deg_to_rad(-85), deg_to_rad(85))
	# ui_cancel lo gestiona MenuPausa para no pelear el modo de ratón.

func _physics_process(delta):
	if oculto:
		velocity = Vector3.ZERO
		# En tercera persona el cuerpo sí se ve (en primera persona se oculta al agacharse).
		if modelo:
			modelo.visible = true
		return

	# Red de seguridad: si cae fuera del mapa, vuelve al lobby.
	if global_position.y < -30.0:
		global_position = Vector3(0, 1, 23)
		velocity = Vector3.ZERO
		return

	# Aplicar gravedad
	if not is_on_floor():
		velocity.y -= gravedad * delta

	# Leer dirección de movimiento
	var input_dir: Vector2 = Input.get_vector("izquierda", "derecha", "adelante", "atras")
	var direccion: Vector3 = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	# Agacharse y correr (Stamina)
	agachado_actual = Input.is_action_pressed("agacharse")
	# Al agacharse el cuerpo se esconde de tu propia cámara en primera persona,
	# para que no se vea la cápsula cruzando la vista.
	if modelo:
		modelo.visible = not agachado_actual
	# Al usar la cámara solo se camina, aunque se mantenga Shift pulsado.
	var quiere_correr: bool = Input.is_action_pressed("correr") and not agachado_actual and not _visor_activo and input_dir != Vector2.ZERO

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
	_actualizar_head_bob(delta, input_dir != Vector2.ZERO, velocidad_actual)

func _actualizar_head_bob(delta: float, moviendose: bool, velocidad_actual: float) -> void:
	if camara == null or oculto:
		return
	# Si hay un tween de escondite/camara, no pelear con la animacion.
	if _tween_escondite and _tween_escondite.is_running():
		return
	var objetivo := _cam_pos_normal
	if moviendose and is_on_floor():
		var velocidad_factor: float = clampf(velocidad_actual / VEL_CORRER, 0.4, 1.2)
		var corriendo: bool = velocidad_actual >= (VEL_CORRER - 0.1)
		var mult: float = 1.8 if corriendo else 1.0
		_bob_t += delta * (5.5 + velocidad_factor * 4.5) * (1.25 if corriendo else 1.0)
		var bob_y := sin(_bob_t * 2.0) * 0.035 * velocidad_factor * mult
		var bob_x := cos(_bob_t) * 0.02 * velocidad_factor * mult
		var bob_roll := sin(_bob_t) * 0.015 * velocidad_factor * mult
		objetivo = _cam_pos_normal + Vector3(bob_x, bob_y, 0.0)
		camara.rotation = _cam_rot_normal + Vector3(0.0, 0.0, bob_roll)
	else:
		_bob_t = lerpf(_bob_t, 0.0, delta * 4.0)
		camara.rotation = camara.rotation.lerp(_cam_rot_normal, delta * 8.0)
	camara.position = camara.position.lerp(objetivo, delta * 8.0)

func entrar_escondite(pos_destino: Vector3, _ocultar_cuerpo: bool, mirar_a: Vector3) -> void:
	if oculto or _tween_escondite and _tween_escondite.is_running():
		return
	_pos_antes_esconder = global_position
	_rot_antes_esconder = rotation.y
	_cabeza_rot_y_normal = cabeza.rotation.y
	oculto = true
	_en_tercera_persona = true
	velocity = Vector3.ZERO
	# El modelo entra en el casillero y la colisión se apaga mientras estás dentro.
	if modelo:
		modelo.visible = true
	if colision:
		colision.disabled = true
	set_physics_process(false)
	if _tween_escondite:
		_tween_escondite.kill()
	_tween_escondite = create_tween()
	_tween_escondite.set_parallel(true)
	_tween_escondite.tween_property(self, "global_position", pos_destino, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Cámara en tercera persona: detrás y arriba, mirando al jugador.
	if camara:
		# Muy cerca del hombro, sin perder de vista el casillero.
		_tween_escondite.tween_property(camara, "position", Vector3(0, 0.85, 1.25), 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_tween_escondite.tween_property(camara, "rotation_degrees", Vector3(-8, 0, 0), 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween_escondite.tween_property(cabeza, "rotation:x", 0.0, 0.2)
	_tween_escondite.tween_property(cabeza, "rotation:y", 0.0, 0.2)
	_tween_escondite.tween_property(cabeza, "position:y", ALTURA_PIE, 0.2)
	_tween_escondite.set_parallel(false)
	_tween_escondite.tween_callback(func():
		if mirar_a != Vector3.ZERO:
			look_at(Vector3(mirar_a.x, global_position.y, mirar_a.z), Vector3.UP)
	)

# forzado=true lo usa el Guardia cuando te saca del casillero: no espera
# a que termine la animación de entrada ni admite un segundo "Espacio".
func salir_escondite(forzado: bool = false) -> void:
	if not oculto:
		return
	if _tween_escondite and _tween_escondite.is_running() and not forzado:
		return
	if _tween_escondite:
		_tween_escondite.kill()
	if forzado:
		global_position = _pos_antes_esconder
		if camara:
			camara.position = _cam_pos_normal
			camara.rotation = _cam_rot_normal
		cabeza.position.y = ALTURA_PIE
		cabeza.rotation.x = 0.0
		cabeza.rotation.y = _cabeza_rot_y_normal
		rotation.y = _rot_antes_esconder
		_en_tercera_persona = false
		oculto = false
		if colision:
			colision.disabled = false
		set_physics_process(true)
		return
	_tween_escondite = create_tween()
	_tween_escondite.set_parallel(true)
	_tween_escondite.tween_property(self, "global_position", _pos_antes_esconder, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Restaurar cámara a primera persona.
	if camara:
		_tween_escondite.tween_property(camara, "position", _cam_pos_normal, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_tween_escondite.tween_property(camara, "rotation", _cam_rot_normal, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween_escondite.tween_property(cabeza, "position:y", ALTURA_PIE, 0.2)
	_tween_escondite.tween_property(cabeza, "rotation:x", 0.0, 0.2)
	_tween_escondite.tween_property(cabeza, "rotation:y", _cabeza_rot_y_normal, 0.2)
	_tween_escondite.set_parallel(false)
	_tween_escondite.tween_callback(func():
		rotation.y = _rot_antes_esconder
		_en_tercera_persona = false
		oculto = false
		if colision:
			colision.disabled = false
		set_physics_process(true)
	)

func reiniciar() -> void:
	if _tween_escondite:
		_tween_escondite.kill()
	oculto = false
	_en_tercera_persona = false
	if colision:
		colision.disabled = false
	set_physics_process(true)
	stamina_actual = STAMINA_MAX
	agachado_actual = false
	if modelo:
		modelo.visible = true
	cabeza.position.y = ALTURA_PIE
	cabeza.rotation.x = 0.0
	if camara:
		camara.position = _cam_pos_normal
		camara.rotation = _cam_rot_normal
	velocity = Vector3.ZERO
	configurar_camara(false)
	configurar_luz_nocturna(false)

func configurar_camara(activa: bool) -> void:
	_visor_activo = activa

func reproducir_golpe() -> void:
	if _snd_golpe == null:
		return
	_snd_golpe.pitch_scale = randf_range(0.9, 1.1)
	_snd_golpe.play()

func configurar_luz_nocturna(activa: bool) -> void:
	if _luz_propia == null or activa == _luz_nocturna_activa:
		return
	_luz_nocturna_activa = activa
	if activa:
		# Visión nocturna: verde suave, realista con Forward+ (sin delatar con sombras).
		_luz_propia.light_color = Color(0.45, 1.0, 0.58, 1)
		_luz_propia.light_energy = 1.4
		_luz_propia.light_indirect_energy = 0.4
		_luz_propia.omni_range = 18.0
		_luz_propia.omni_attenuation = 1.6
	else:
		# Luz personal tenue y cálida: permite orientarse sin iluminar como una lámpara.
		# Sigue sin atraer a la criatura: nunca pasa por recibir_estimulo_luz().
		_luz_propia.light_color = Color(1.0, 0.93, 0.82, 1)
		_luz_propia.light_energy = 0.9
		_luz_propia.light_indirect_energy = 0.5
		_luz_propia.omni_range = 11.0
		_luz_propia.omni_attenuation = 1.6

func _crear_golpe() -> AudioStreamWAV:
	# Golpe seco generado por código: un tono bajo que cae y un poco de ruido.
	var sample_rate: int = 22050
	var dur: float = 0.22
	var length: int = int(sample_rate * dur)
	var data := PackedByteArray()
	data.resize(length * 2)
	for i in range(length):
		var t: float = float(i) / float(sample_rate)
		var fase: float = TAU * (105.0 * t - 45.0 * t * t)
		var tono: float = sin(fase) * exp(-t * 16.0) * 0.65
		var ruido: float = randf_range(-1.0, 1.0) * exp(-t * 55.0) * 0.28
		var muestra: float = clampf(tono + ruido, -1.0, 1.0)
		var val: int = int(muestra * 32767.0)
		data[i * 2] = val & 0xFF
		data[i * 2 + 1] = (val >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	return wav
