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
var _shake_golpe_t: float = 0.0
var _shake_golpe_fuerza: float = 0.0
var _knockback: Vector3 = Vector3.ZERO
# Modelo humanoide procedural
var _humano: Node3D = null
var _brazo_izq: Node3D = null
var _brazo_der: Node3D = null
var _pierna_izq: Node3D = null
var _pierna_der: Node3D = null
var _anim_paso: float = 0.0

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_snd_golpe = AudioStreamPlayer.new()
	_snd_golpe.bus = "SFX"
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
	_construir_modelo_humanoide()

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
		# En tercera persona el cuerpo se ve.
		_actualizar_animacion_humanoide(delta, false, 0.0)
		return

	# Red de seguridad: si cae fuera del mapa, vuelve al lobby.
	if global_position.y < -30.0:
		global_position = Vector3(0, 1, 23)
		velocity = Vector3.ZERO
		return

	# Aplicar gravedad
	if not is_on_floor():
		velocity.y -= gravedad * delta

	# Leer direcci�n de movimiento
	var input_dir: Vector2 = Input.get_vector("izquierda", "derecha", "adelante", "atras")
	var direccion: Vector3 = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	# Agacharse y correr (Stamina)
	agachado_actual = Input.is_action_pressed("agacharse")
	# Cuerpo humanoide: en primera persona se renderiza solo sombra (evita clipping con camara).
	_actualizar_visibilidad_humanoide()
	# Al usar la camara o un objeto solo se camina (se puede usar mientras corres, pero limita a caminar).
	# Mouse fisico para evitar falso positivo por drift de eje de gamepad en accion_principal.
	var usando_objeto_o_camara: bool = _visor_activo or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	var quiere_correr: bool = Input.is_action_pressed("correr") and not agachado_actual and not usando_objeto_o_camara and input_dir != Vector2.ZERO

	var velocidad_actual: float = VEL_CAMINAR

	if agachado_actual:
		velocidad_actual = VEL_AGACHADO
		cabeza.position.y = lerp(cabeza.position.y, ALTURA_AGACHADO, delta * 10.0)
	else:
		cabeza.position.y = lerp(cabeza.position.y, ALTURA_PIE, delta * 10.0)

	if quiere_correr:
		velocidad_actual = VEL_CORRER
	# Stamina desactivada: correr no se corta.

	# Aplicar velocidad horizontal
	if input_dir != Vector2.ZERO:
		velocity.x = direccion.x * velocidad_actual
		velocity.z = direccion.z * velocidad_actual
	else:
		velocity.x = move_toward(velocity.x, 0.0, velocidad_actual)
		velocity.z = move_toward(velocity.z, 0.0, velocidad_actual)

	# Empujón por golpe (decay)
	if _knockback.length() > 0.05:
		velocity.x += _knockback.x
		velocity.z += _knockback.z
		_knockback = _knockback.move_toward(Vector3.ZERO, delta * 18.0)
	else:
		_knockback = Vector3.ZERO

	move_and_slide()
	# Mirar con stick derecho del mando
	_aplicar_mirada_mando(delta)
	_actualizar_head_bob(delta, input_dir != Vector2.ZERO, velocidad_actual)
	_actualizar_animacion_humanoide(delta, input_dir != Vector2.ZERO, velocidad_actual)

func _aplicar_mirada_mando(delta: float) -> void:
	if oculto:
		return
	var x := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	var y := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	if absf(x) < 0.18: x = 0.0
	if absf(y) < 0.18: y = 0.0
	if x == 0.0 and y == 0.0:
		return
	var sens := 2.2
	if typeof(GestorAjustes) != TYPE_NIL and "sensibilidad_mando" in GestorAjustes:
		sens *= float(GestorAjustes.sensibilidad_mando)
	rotate_y(-x * sens * delta)
	cabeza.rotate_x(-y * sens * delta)
	cabeza.rotation.x = clamp(cabeza.rotation.x, deg_to_rad(-85), deg_to_rad(85))

func _actualizar_head_bob(delta: float, moviendose: bool, velocidad_actual: float) -> void:
	if camara == null or oculto:
		return
	# Si hay un tween de escondite/camara, no pelear con la animacion.
	if _tween_escondite and _tween_escondite.is_running():
		return
	var objetivo := _cam_pos_normal
	var corriendo: bool = moviendose and is_on_floor() and velocidad_actual >= (VEL_CORRER - 0.1)
	if corriendo:
		var velocidad_factor: float = clampf(velocidad_actual / VEL_CORRER, 0.4, 1.2)
		var mult: float = 1.8
		_bob_t += delta * (5.5 + velocidad_factor * 4.5) * 1.25
		var bob_y := sin(_bob_t * 2.0) * 0.035 * velocidad_factor * mult
		var bob_x := cos(_bob_t) * 0.02 * velocidad_factor * mult
		var bob_roll := sin(_bob_t) * 0.015 * velocidad_factor * mult
		objetivo = _cam_pos_normal + Vector3(bob_x, bob_y, 0.0)
		camara.rotation = _cam_rot_normal + Vector3(0.0, 0.0, bob_roll)
	else:
		_bob_t = lerpf(_bob_t, 0.0, delta * 4.0)
		camara.rotation = camara.rotation.lerp(_cam_rot_normal, delta * 8.0)
	camara.position = camara.position.lerp(objetivo, delta * 8.0)
	# Sacudida fuerte por golpe
	if _shake_golpe_t > 0.0:
		_shake_golpe_t = maxf(0.0, _shake_golpe_t - delta)
		var k := _shake_golpe_t / 0.35
		var s := _shake_golpe_fuerza * k
		camara.position += Vector3(randf_range(-s, s), randf_range(-s * 0.6, s * 0.6), 0.0)
		camara.rotation += Vector3(randf_range(-s, s), randf_range(-s * 0.4, s * 0.4), randf_range(-s, s))

func _mat_hum(color: Color, rug: float = 0.8, met: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rug
	m.metallic = met
	return m

func _box_hum(nombre: String, tam: Vector3, pos: Vector3, mat: Material, padre: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nombre
	var bm := BoxMesh.new()
	bm.size = tam
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	padre.add_child(mi)
	return mi

func _construir_modelo_humanoide() -> void:
	if _humano != null:
		return
	# Ocultar capsula original
	if modelo:
		modelo.visible = false
		modelo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_humano = Node3D.new()
	_humano.name = "ModeloHumanoide"
	add_child(_humano)

	var piel := _mat_hum(Color(0.86, 0.72, 0.62, 1.0), 0.7)
	var camisa := _mat_hum(Color(0.18, 0.35, 0.28, 1.0), 0.95) # hoodie/tee verde oscuro
	var pantalon := _mat_hum(Color(0.18, 0.24, 0.42, 1.0), 0.9) # jean
	var zapato := _mat_hum(Color(0.88, 0.88, 0.86, 1.0), 0.6)
	var suela := _mat_hum(Color(0.2, 0.2, 0.2, 1.0), 0.9)
	var pelo := _mat_hum(Color(0.12, 0.09, 0.07, 1.0), 0.95)

	# Torso
	_box_hum("Torso", Vector3(0.38, 0.45, 0.2), Vector3(0, 1.05, 0), camisa, _humano)
	# Cuello
	_box_hum("Cuello", Vector3(0.12, 0.1, 0.12), Vector3(0, 1.32, 0), piel, _humano)
	# Cabeza
	_box_hum("CabezaMesh", Vector3(0.24, 0.26, 0.24), Vector3(0, 1.5, 0), piel, _humano)
	_box_hum("Pelo", Vector3(0.26, 0.1, 0.26), Vector3(0, 1.62, 0), pelo, _humano)
	# Ojos simples
	_box_hum("OjoI", Vector3(0.04, 0.03, 0.01), Vector3(-0.05, 1.5, -0.125), _mat_hum(Color(0.1,0.1,0.1),0.4), _humano)
	_box_hum("OjoD", Vector3(0.04, 0.03, 0.01), Vector3(0.05, 1.5, -0.125), _mat_hum(Color(0.1,0.1,0.1),0.4), _humano)

	# Cintura/cadera
	_box_hum("Cadera", Vector3(0.36, 0.18, 0.2), Vector3(0, 0.78, 0), pantalon, _humano)

	# Brazos con pivote
	_brazo_izq = Node3D.new()
	_brazo_izq.name = "BrazoIzq"
	_brazo_izq.position = Vector3(-0.24, 1.22, 0)
	_humano.add_child(_brazo_izq)
	_box_hum("BrazoIzqM", Vector3(0.12, 0.34, 0.12), Vector3(0, -0.17, 0), camisa, _brazo_izq)
	_box_hum("ManoIzq", Vector3(0.1, 0.1, 0.1), Vector3(0, -0.38, 0), piel, _brazo_izq)

	_brazo_der = Node3D.new()
	_brazo_der.name = "BrazoDer"
	_brazo_der.position = Vector3(0.24, 1.22, 0)
	_humano.add_child(_brazo_der)
	_box_hum("BrazoDerM", Vector3(0.12, 0.34, 0.12), Vector3(0, -0.17, 0), camisa, _brazo_der)
	_box_hum("ManoDer", Vector3(0.1, 0.1, 0.1), Vector3(0, -0.38, 0), piel, _brazo_der)

	# Piernas con pivote
	_pierna_izq = Node3D.new()
	_pierna_izq.name = "PiernaIzq"
	_pierna_izq.position = Vector3(-0.1, 0.68, 0)
	_humano.add_child(_pierna_izq)
	_box_hum("PiernaIzqM", Vector3(0.14, 0.34, 0.14), Vector3(0, -0.17, 0), pantalon, _pierna_izq)
	_box_hum("PieIzq", Vector3(0.15, 0.1, 0.24), Vector3(0, -0.39, -0.03), zapato, _pierna_izq)
	_box_hum("SuelaIzq", Vector3(0.16, 0.03, 0.25), Vector3(0, -0.45, -0.03), suela, _pierna_izq)

	_pierna_der = Node3D.new()
	_pierna_der.name = "PiernaDer"
	_pierna_der.position = Vector3(0.1, 0.68, 0)
	_humano.add_child(_pierna_der)
	_box_hum("PiernaDerM", Vector3(0.14, 0.34, 0.14), Vector3(0, -0.17, 0), pantalon, _pierna_der)
	_box_hum("PieDer", Vector3(0.15, 0.1, 0.24), Vector3(0, -0.39, -0.03), zapato, _pierna_der)
	_box_hum("SuelaDer", Vector3(0.16, 0.03, 0.25), Vector3(0, -0.45, -0.03), suela, _pierna_der)

	_actualizar_visibilidad_humanoide()

func _actualizar_visibilidad_humanoide() -> void:
	if _humano == null:
		return
	# En primera persona ocultamos el cuerpo para no tapar la camara, pero deja sombra.
	# En tercera persona (escondite) se ve completo.
	var tercera := oculto and _en_tercera_persona
	_humano.visible = true
	for c in _humano.get_children():
		_set_shadow_mode_recursivo(c, tercera)

func _set_shadow_mode_recursivo(n: Node, visible_completo: bool) -> void:
	if n is GeometryInstance3D:
		var g := n as GeometryInstance3D
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		# En primera persona no renderizamos el cuerpo (solo sombra) para no estorbar camara.
		g.visible = visible_completo
	for ch in n.get_children():
		_set_shadow_mode_recursivo(ch, visible_completo)

func _actualizar_animacion_humanoide(delta: float, moviendose: bool, velocidad_actual: float) -> void:
	if _humano == null:
		return
	_actualizar_visibilidad_humanoide()
	var objetivo_paso := 0.0
	if moviendose and is_on_floor() and not oculto:
		var freq := 6.0
		if velocidad_actual >= (VEL_CORRER - 0.1):
			freq = 10.0
		elif velocidad_actual <= (VEL_AGACHADO + 0.2):
			freq = 4.0
		_anim_paso += delta * freq
		objetivo_paso = 1.0
	else:
		_anim_paso = lerpf(_anim_paso, 0.0, delta * 5.0)

	var swing := sin(_anim_paso) * 0.6 * objetivo_paso
	var swing_correr := 1.0
	if velocidad_actual >= (VEL_CORRER - 0.1):
		swing_correr = 1.35
	elif velocidad_actual <= (VEL_AGACHADO + 0.2):
		swing_correr = 0.6
	swing *= swing_correr

	if _pierna_izq:
		_pierna_izq.rotation.x = swing
	if _pierna_der:
		_pierna_der.rotation.x = -swing
	if _brazo_izq:
		_brazo_izq.rotation.x = -swing * 0.8
	if _brazo_der:
		_brazo_der.rotation.x = swing * 0.8

	# ligera respiracion/idle
	if not moviendose and not oculto:
		var idle := sin(Time.get_ticks_msec() * 0.002) * 0.02
		if _brazo_izq:
			_brazo_izq.rotation.z = 0.08 + idle
		if _brazo_der:
			_brazo_der.rotation.z = -0.08 - idle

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
	_tween_escondite.tween_property(self, "global_position", pos_destino, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# Cámara en tercera persona: detrás y arriba, mirando al jugador.
	if camara:
		# Muy cerca del hombro, sin perder de vista el casillero.
		_tween_escondite.tween_property(camara, "position", Vector3(0, 0.85, 1.25), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_tween_escondite.tween_property(camara, "rotation_degrees", Vector3(-8, 0, 0), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween_escondite.tween_property(cabeza, "rotation:x", 0.0, 0.1)
	_tween_escondite.tween_property(cabeza, "rotation:y", 0.0, 0.1)
	_tween_escondite.tween_property(cabeza, "position:y", ALTURA_PIE, 0.1)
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

func recibir_impacto_golpe(origen: Vector3) -> void:
	_shake_golpe_t = 0.35
	_shake_golpe_fuerza = 0.12
	var dir := global_position - origen
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = -global_transform.basis.z
	dir = dir.normalized()
	var moviendo := Vector2(Input.get_axis("mover_izquierda", "mover_derecha"), Input.get_axis("mover_adelante", "mover_atras")).length() > 0.1
	var corriendo := moviendo and Input.is_action_pressed("correr") and not agachado_actual
	var fuerza := 6.5 if corriendo else (4.0 if moviendo else 1.8)
	_knockback = dir * fuerza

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
		_luz_propia.light_energy = 1.2
		_luz_propia.light_indirect_energy = 0.6
		_luz_propia.omni_range = 14.0
		_luz_propia.omni_attenuation = 1.5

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
