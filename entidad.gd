# Nodo: CharacterBody3D (Criatura base: Normal, Sordo, Ciego, Espectro, Guardia o Tímido)
extends CharacterBody3D

enum Estado { PATRULLA, INVESTIGANDO, PERSIGUIENDO, ATURDIDA, HUYENDO }

signal golpe_a_jugador()
signal espectro_desfasado(nueva_posicion: Vector3)
signal ruido_entidad_emitido(nivel: float, posicion: Vector3)
# El Guardia avisa al mundo cuando llega al escondite donde perdió al jugador.
signal sacar_jugador_de_escondite(escondite: Node3D)

var _snd_golpe: AudioStreamPlayer3D = null
var _snd_grito: AudioStreamPlayer3D = null
var _snd_grito_cegado: AudioStreamPlayer3D = null
var _grito_cooldown: float = 0.0

@export_group("Tipo de Criatura")
@export var es_sordo: bool = false
var tipo_criatura: int = 0
@export var es_ciego: bool = false
@export var es_espectro: bool = false
@export var es_guardia: bool = false
@export var es_timido: bool = false

@export_group("Movimiento y Ataque")
# Punto al que se dirige la criatura cuando patrulla (centro de la sala escalada).
@export var centro_patrulla: Vector3 = Vector3(0, 0, -21)
@export var radio_patrulla_x: float = 28.0
@export var radio_patrulla_z: float = 28.0
@export var velocidad_patrulla: float = 3.4
@export var velocidad_persecucion: float = 6.8
@export var distancia_ataque: float = 1.6
@export var cooldown_ataque: float = 1.5
@export var dano_a_caja_por_seg: float = 18.0
@export var intervalo_ruido_propio: float = 0.85

@export_group("Patrulla Inteligente")
# La criatura encadena varias paradas en terminales y luego recorre zonas libres.
@export var paradas_por_ronda_terminales: int = 4
@export var paradas_por_ronda_libre: int = 3
@export var radio_alrededor_terminal: float = 2.6

@export_group("Teletransporte (El Espectro)")
@export var puntos_teletransporte: Array[Node3D] = []
# Nunca aparecerá a menos de esta distancia del jugador.
@export var distancia_segura_jugador: float = 14.0

@export_group("Comportamiento Tímido y Guardia")
@export var distancia_huida_ruido: float = 14.0
@export var velocidad_huida: float = 5.8
@export var escondites_sala: Array[Node3D] = []
@export var radio_sospecha_escondite: float = 4.5
@export var distancia_registro_escondite: float = 2.4
@export var tiempo_registro_escondite: float = 8.0

@onready var sensor = $SensorDeteccion

var estado_actual: Estado = Estado.PATRULLA
var punto_patrulla: Vector3 = Vector3.ZERO
var temporizador_patrulla: float = 0.0
var objetivo_posicion: Vector3 = Vector3.ZERO
var caja_objetivo: Node = null
var escondite_objetivo: Node3D = null
var _registrando_escondite: bool = false
var _tiempo_registro_restante: float = 0.0
var en_casillero: bool = false
var temporizador_ataque: float = 0.0
var tiempo_stun_restante: float = 0.0
var tiempo_ralentizado_restante: float = 0.0
var factor_ralentizacion: float = 1.0
var gravedad: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
var nivel_ruido_jugador: int = 0
# Detecta si la criatura se queda empujando una pared y elige otro destino.
var _tiempo_chequeo_avance: float = 0.0
var _pos_chequeo_avance: Vector3 = Vector3.ZERO
var _mask_colision_original: int = 1
var _desatascando: bool = false
var _tiempo_desatasco: float = 0.0
var _pos_desatasco: Vector3 = Vector3.ZERO
var _intentos_atasco: int = 0
var _tiempo_ruido_propio: float = 0.0
var jugador_visto: bool = false
var _tiempo_animacion: float = 0.0
var posicion_jugador: Vector3 = Vector3.ZERO
var _mat_ojos_rojos: Material = null
var _mat_ojos_verdes: Material = null
var _mat_ojos_blancos: Material = null
var _siendo_iluminada_en_cara: bool = false
var _stun_duracion_total: float = 0.0
var _t_stun_anim: float = 0.0
# Patrulla con memoria: recuerda qué terminales ya visitó y alterna con zonas libres.
var _terminales_patrulla: Array[Node] = []
var _indice_terminal_patrulla: int = 0
var _paradas_terminales: int = 0
var _paradas_libres: int = 0
var _ronda_por_terminales: bool = true
var _terminal_patrulla_objetivo: Node = null
var _terminal_destino_puntual: Vector3 = Vector3.ZERO
# Rejilla sencilla para rodear muros sin navegación externa.
var _nav_celdas: Dictionary = {}
var _nav_ruta: Array[Vector3] = []
var _nav_indice: int = 0
var _nav_destino: Vector3 = Vector3.ZERO
# Escape temporal cuando empuja un muro: tiene prioridad sobre la patrulla.
var _tiempo_escape: float = 0.0
var _direccion_escape: Vector3 = Vector3.FORWARD

func _ready():
	_mask_colision_original = collision_mask
	if sensor:
		sensor.deteccion_visual_cambiada.connect(_al_cambiar_vision)
		sensor.ruido_detectado.connect(_al_detectar_ruido)
	call_deferred("_ajustar_extremidades")

func _ajustar_extremidades() -> void:
	var forma: Node3D = get_node_or_null("FormaEnemigo") as Node3D
	if forma == null:
		return
	_agregar_articulaciones(forma)

func _agregar_articulaciones(forma: Node3D) -> void:
	if forma.get_node_or_null("HombroIzq") != null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.05, 0.05, 0.06, 1)
	mat.roughness = 0.9
	# Posiciones basadas en el modelo procedural de mundo_principal.gd
	var joints := {
		"HombroIzq": Vector3(-0.38, 1.42, -0.28),
		"HombroDer": Vector3(0.38, 1.42, -0.28),
		"CaderaIzq": Vector3(-0.16, 0.05, -0.04),
		"CaderaDer": Vector3(0.16, 0.05, -0.04),
		"Cuello": Vector3(0.0, 1.72, -0.42),
	}
	for k in joints.keys():
		var mi := MeshInstance3D.new()
		mi.name = k
		var sm := SphereMesh.new()
		sm.radius = 0.11
		sm.height = 0.22
		mi.mesh = sm
		mi.position = joints[k]
		mi.material_override = mat
		forma.add_child(mi)

# Permite al gestor de sala convertir este nodo en la criatura sorteada.
# 0=Guardia, 1=Tímido, 2=Ciego, 3=Sordo, 4=Espectro (gestor_sala.TipoCriatura).
func configurar_tipo(tipo: int) -> void:
	tipo_criatura = tipo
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
	_registrando_escondite = false
	_tiempo_registro_restante = 0.0
	tiempo_stun_restante = 0.0
	temporizador_ataque = 0.0
	velocity = Vector3.ZERO
	nivel_ruido_jugador = 0
	_tiempo_chequeo_avance = 0.0
	_pos_chequeo_avance = global_position
	_tiempo_ruido_propio = 0.0
	_terminales_patrulla.clear()
	_indice_terminal_patrulla = 0
	_paradas_terminales = 0
	_paradas_libres = 0
	_ronda_por_terminales = true
	_terminal_patrulla_objetivo = null
	_terminal_destino_puntual = Vector3.ZERO
	_nav_ruta.clear()
	_nav_indice = 0
	_nav_destino = Vector3.ZERO
	_tiempo_escape = 0.0
	_direccion_escape = Vector3.FORWARD

func aplicar_ralentizacion(duracion: float, factor: float = 0.35) -> void:
	tiempo_ralentizado_restante = maxf(tiempo_ralentizado_restante, duracion)
	factor_ralentizacion = minf(factor_ralentizacion, factor)

func _physics_process(delta):
	if not is_on_floor():
		velocity.y -= gravedad * delta
	tiempo_ralentizado_restante = maxf(0.0, tiempo_ralentizado_restante - delta)
	if tiempo_ralentizado_restante <= 0.0:
		factor_ralentizacion = 1.0

	if temporizador_ataque > 0.0:
		temporizador_ataque = maxf(0.0, temporizador_ataque - delta)
	if _grito_cooldown > 0.0:
		_grito_cooldown = maxf(0.0, _grito_cooldown - delta)

	if estado_actual == Estado.ATURDIDA:
		tiempo_stun_restante = maxf(0.0, tiempo_stun_restante - delta)
		velocity.x = move_toward(velocity.x, 0.0, velocidad_patrulla * 2.0)
		velocity.z = move_toward(velocity.z, 0.0, velocidad_patrulla * 2.0)
		move_and_slide()
		# Aunque esté aturdida, los ojos verdes deben seguir visibles.
		_actualizar_animacion(delta)
		if tiempo_stun_restante <= 0.0:
			estado_actual = Estado.PATRULLA
		return

	match estado_actual:
		Estado.PATRULLA:
			caja_objetivo = null
			# Nunca se detiene: al llegar a un punto ya elige el siguiente.
			if punto_patrulla == Vector3.ZERO or global_position.distance_to(punto_patrulla) < 1.4:
				_elegir_punto_patrulla()
			_mover_hacia(punto_patrulla, velocidad_patrulla, delta)

		Estado.INVESTIGANDO:
			_mover_hacia(objetivo_posicion, velocidad_patrulla * factor_ralentizacion, delta)

			# El Guardia recorre el escondite donde te vio entrar: si llega,
			# te saca del casillero en vez de quedarse mirando la puerta.
			if _registrando_escondite:
				_tiempo_registro_restante -= delta
				if escondite_objetivo == null or not is_instance_valid(escondite_objetivo) or _tiempo_registro_restante <= 0.0:
					_cancelar_registro_escondite()
				elif global_position.distance_to(escondite_objetivo.global_position) <= maxf(distancia_registro_escondite, 3.2):
					var escondite_encontrado: Node3D = escondite_objetivo
					_cancelar_registro_escondite()
					objetivo_posicion = posicion_jugador
					estado_actual = Estado.PERSIGUIENDO
					sacar_jugador_de_escondite.emit(escondite_encontrado)
					return

			if caja_objetivo != null and is_instance_valid(caja_objetivo):
				if global_position.distance_to(caja_objetivo.global_position) <= distancia_ataque + 0.9:
					# Daña la caja sin quedarse quieta: rodea el objetivo mientras golpea.
					_rodear_objetivo(caja_objetivo.global_position, velocidad_patrulla * 0.45 * factor_ralentizacion)
					if caja_objetivo.has_method("recibir_dano_criatura"):
						caja_objetivo.recibir_dano_criatura(dano_a_caja_por_seg * delta)
					return

			if global_position.distance_to(objetivo_posicion) < 1.2:
				caja_objetivo = null
				escondite_objetivo = null
				estado_actual = Estado.PATRULLA

		Estado.PERSIGUIENDO:
			caja_objetivo = null
			var pos_ataque := objetivo_posicion
			if es_ciego:
				# El ciego golpea por contacto real con el jugador.
				pos_ataque = posicion_jugador
				objetivo_posicion = posicion_jugador
			if global_position.distance_to(pos_ataque) <= distancia_ataque:
				# Al alcance sigue rodeando al jugador en vez de plantarse.
				_rodear_objetivo(pos_ataque, velocidad_patrulla * 0.5 * factor_ralentizacion)
			else:
				_mover_hacia(pos_ataque, velocidad_persecucion * factor_ralentizacion, delta)
			if global_position.distance_to(pos_ataque) <= distancia_ataque + 0.3 and temporizador_ataque <= 0.0:
				temporizador_ataque = cooldown_ataque
				_reproducir_quejido_golpe()
				golpe_a_jugador.emit()

		Estado.HUYENDO:
			_mover_hacia(objetivo_posicion, velocidad_huida * factor_ralentizacion, delta)
			if global_position.distance_to(objetivo_posicion) < 1.5:
				estado_actual = Estado.PATRULLA

	# Si está escapando de un muro, ignora la patrulla un momento para avanzar
	# de verdad; si no, el siguiente frame volvería a apuntar al mismo obstáculo.
	if _tiempo_escape > 0.0:
		_tiempo_escape = maxf(0.0, _tiempo_escape - delta)
		velocity.x = _direccion_escape.x * velocidad_patrulla
		velocity.z = _direccion_escape.z * velocidad_patrulla
		punto_patrulla = _limitar_a_sala(global_position + _direccion_escape * 6.0)

	move_and_slide()
	_comprobar_atasco(delta)
	_actualizar_desatasco(delta)
	_actualizar_ruido_propio(delta)
	_actualizar_animacion(delta)

# Animación procedural de la silueta: brazos y piernas alternos. Al correr el
# paso es más rápido y amplio; al estar quieta todo vuelve a su sitio.
func _actualizar_animacion(delta: float) -> void:
	var forma: Node3D = get_node_or_null("FormaEnemigo") as Node3D
	if forma == null:
		return

	var vel_plana: float = Vector2(velocity.x, velocity.z).length()
	var corriendo: bool = estado_actual == Estado.PERSIGUIENDO or vel_plana > 3.8
	var frecuencia: float = 9.0 if corriendo else 4.5
	var amplitud: float = deg_to_rad(38.0 if corriendo else 22.0)
	if vel_plana > 0.15:
		_tiempo_animacion += delta * frecuencia
	else:
		_tiempo_animacion = 0.0

	var swing: float = sin(_tiempo_animacion) * amplitud
	var brazo_izq = forma.get_node_or_null("BrazoIzq") as MeshInstance3D
	var brazo_der = forma.get_node_or_null("BrazoDer") as MeshInstance3D
	var pierna_izq = forma.get_node_or_null("PiernaIzq") as MeshInstance3D
	var pierna_der = forma.get_node_or_null("PiernaDer") as MeshInstance3D
	if brazo_izq:
		brazo_izq.rotation_degrees.x = rad_to_deg(swing)
	if brazo_der:
		brazo_der.rotation_degrees.x = rad_to_deg(-swing)
	if pierna_izq:
		pierna_izq.rotation_degrees.x = rad_to_deg(-swing)
	if pierna_der:
		pierna_der.rotation_degrees.x = rad_to_deg(swing)

	var tronco = forma.get_node_or_null("Tronco") as MeshInstance3D
	var cabeza = forma.get_node_or_null("Cabeza") as MeshInstance3D
	if tronco:
		var salto: float = sin(_tiempo_animacion * 2.0) * (0.05 if corriendo else 0.03) if vel_plana > 0.15 else 0.0
		tronco.position.y = 0.8 + salto
	if cabeza:
		cabeza.rotation_degrees.z = sin(_tiempo_animacion) * (3.0 if corriendo else 2.0)

	# Aturdida: se frota la cara con las manos y sacude la cabeza.
	if estado_actual == Estado.ATURDIDA:
		_t_stun_anim += delta
		if brazo_izq:
			brazo_izq.rotation_degrees = Vector3(-145.0 + sin(_t_stun_anim * 9.0) * 18.0, 0.0, 30.0)
		if brazo_der:
			brazo_der.rotation_degrees = Vector3(-145.0 - sin(_t_stun_anim * 9.0) * 18.0, 0.0, -30.0)
		if cabeza:
			cabeza.rotation_degrees.z = sin(_t_stun_anim * 13.0) * 8.0
	else:
		_t_stun_anim = 0.0

	# Ojos: rojos al verte, verdes al ser iluminada/cegada, blancos en cegada total.
	var aturdida: bool = estado_actual == Estado.ATURDIDA and tiempo_stun_restante > 0.0
	var cegada_total: bool = aturdida and tiempo_stun_restante > maxf(0.0, _stun_duracion_total - 1.2)
	var ojos_encendidos: bool = aturdida or _siendo_iluminada_en_cara or (jugador_visto and not es_ciego and not aturdida)
	var ojo_izq = forma.get_node_or_null("OjoIzq") as MeshInstance3D
	var ojo_der = forma.get_node_or_null("OjoDer") as MeshInstance3D
	if ojo_izq and _mat_ojos_verdes == null:
		_mat_ojos_rojos = ojo_izq.material_override
		_mat_ojos_verdes = StandardMaterial3D.new()
		_mat_ojos_verdes.albedo_color = Color(0.15, 1.0, 0.25, 1)
		_mat_ojos_verdes.emission = Color(0.1, 1.0, 0.2, 1)
		_mat_ojos_verdes.emission_enabled = true
		_mat_ojos_verdes.emission_energy_multiplier = 4.0
		_mat_ojos_blancos = StandardMaterial3D.new()
		_mat_ojos_blancos.albedo_color = Color(1, 1, 1, 1)
		_mat_ojos_blancos.emission = Color(1, 1, 1, 1)
		_mat_ojos_blancos.emission_enabled = true
		_mat_ojos_blancos.emission_energy_multiplier = 5.0
	var mat_ojo: Material = _mat_ojos_rojos
	if aturdida:
		mat_ojo = _mat_ojos_blancos if cegada_total else _mat_ojos_verdes
	elif _siendo_iluminada_en_cara:
		mat_ojo = _mat_ojos_verdes
	for ojo in [ojo_izq, ojo_der]:
		if ojo == null:
			continue
		ojo.visible = ojos_encendidos
		ojo.material_override = mat_ojo

# Todas las criaturas suenan al moverse menos el Tímido, que va en silencio.
func _actualizar_ruido_propio(delta: float) -> void:
	if es_timido or estado_actual == Estado.ATURDIDA:
		return
	var vel_plana: float = Vector2(velocity.x, velocity.z).length()
	if vel_plana < 0.4:
		_tiempo_ruido_propio = 0.0
		return
	_tiempo_ruido_propio += delta
	if _tiempo_ruido_propio < intervalo_ruido_propio:
		return
	_tiempo_ruido_propio = 0.0
	var nivel: float = clampf(vel_plana / maxf(velocidad_persecucion, 0.1), 0.25, 1.0)
	ruido_entidad_emitido.emit(nivel, global_position)

func _comprobar_atasco(delta: float) -> void:
	# Se mide avance real, no velocidad: así también detecta si empuja un muro.
	_tiempo_chequeo_avance += delta
	if _tiempo_chequeo_avance < 1.2:
		return
	var avance: float = global_position.distance_to(_pos_chequeo_avance)
	_tiempo_chequeo_avance = 0.0
	_pos_chequeo_avance = global_position
	if avance >= 0.6:
		_intentos_atasco = 0
		return
	_intentos_atasco += 1
	# Si lleva varios chequeos sin avanzar y no está aturdida, se permite
	# desactivar temporalmente la colisión con objetos hasta salir del atasco.
	if _intentos_atasco >= 2 and not _desatascando and estado_actual != Estado.ATURDIDA:
		_desatascando = true
		_tiempo_desatasco = 0.0
		_pos_desatasco = global_position
		collision_mask = 0
	# Está empujando una pared: caminar un momento en dirección libre.
	_direccion_escape = _elegir_direccion_libre()
	_tiempo_escape = 1.2
	_terminal_patrulla_objetivo = null
	_terminal_destino_puntual = Vector3.ZERO
	_nav_ruta.clear()
	if estado_actual == Estado.INVESTIGANDO or estado_actual == Estado.HUYENDO:
		caja_objetivo = null
		escondite_objetivo = null
		estado_actual = Estado.PATRULLA

func _actualizar_desatasco(delta: float) -> void:
	if not _desatascando:
		return
	_tiempo_desatasco += delta
	if estado_actual == Estado.ATURDIDA:
		_terminar_desatasco()
		return
	# Avanza en la dirección libre sin colisión con objetos.
	velocity.x = _direccion_escape.x * velocidad_patrulla * 1.3
	velocity.z = _direccion_escape.z * velocidad_patrulla * 1.3
	global_position = _limitar_a_sala(global_position)
	if global_position.distance_to(_pos_desatasco) > 1.6 or _tiempo_desatasco > 1.6:
		_terminar_desatasco()

func _terminar_desatasco() -> void:
	collision_mask = _mask_colision_original
	_desatascando = false
	_intentos_atasco = 0
	_tiempo_chequeo_avance = 0.0
	_pos_chequeo_avance = global_position

func _elegir_direccion_libre() -> Vector3:
	var espacio = get_world_3d().direct_space_state
	if espacio == null:
		return Vector3.FORWARD
	# Prueba 16 rumbos y elige el primero con 3 m despejados por delante.
	for i in range(16):
		var angulo: float = TAU * float(i) / 16.0 + randf_range(-0.18, 0.18)
		var rumbo := Vector3(cos(angulo), 0.0, sin(angulo))
		var consulta := PhysicsRayQueryParameters3D.create(
			global_position + Vector3.UP,
			global_position + Vector3.UP + rumbo * 3.0
		)
		consulta.exclude = [get_rid()]
		if espacio.intersect_ray(consulta).is_empty():
			return rumbo
	return Vector3.FORWARD

func _elegir_punto_patrulla() -> void:
	# 1) Ronda de terminales: encadena destinos cerca de los bloques del puzzle.
	_terminales_patrulla = get_tree().get_nodes_in_group("patrulla_terminal")
	if _ronda_por_terminales and not _terminales_patrulla.is_empty():
		if _terminal_patrulla_objetivo == null or not is_instance_valid(_terminal_patrulla_objetivo) or _terminal_patrulla_objetivo.get("completado") == true or global_position.distance_to(_terminal_patrulla_objetivo.global_position) < 4.0:
			_terminal_patrulla_objetivo = _siguiente_terminal_patrulla()
			if _terminal_patrulla_objetivo != null:
				_terminal_destino_puntual = _punto_alrededor_de(_terminal_patrulla_objetivo.global_position)
				_nav_ruta.clear()
		if _terminal_patrulla_objetivo != null:
			var deseado: Vector3 = _terminal_destino_puntual
			if deseado.distance_to(global_position) >= 3.0 and _punto_alcanzable(deseado):
				punto_patrulla = deseado
				_paradas_terminales += 1
				_terminal_patrulla_objetivo = null
				_terminal_destino_puntual = Vector3.ZERO
				_nav_ruta.clear()
				if _paradas_terminales >= maxi(1, paradas_por_ronda_terminales):
					_ronda_por_terminales = false
					_paradas_terminales = 0
					_paradas_libres = 0
				temporizador_patrulla = 0.0
				return
			# Sin línea directa: seguir una ruta por la rejilla para rodear muros.
			if _nav_destino.distance_to(deseado) > 1.0 or _nav_ruta.is_empty():
				_construir_navegacion()
				_nav_destino = deseado
				_nav_ruta = _ruta_a(deseado)
				_nav_indice = 0
			if _nav_indice < _nav_ruta.size():
				if global_position.distance_to(_nav_ruta[_nav_indice]) < 1.6:
					_nav_indice += 1
				if _nav_indice < _nav_ruta.size() and not _punto_alcanzable(_nav_ruta[_nav_indice]):
					_nav_ruta = _ruta_a(deseado)
					_nav_indice = 0
				if _nav_indice < _nav_ruta.size():
					punto_patrulla = _nav_ruta[_nav_indice]
					temporizador_patrulla = 0.0
					return
			if _nav_indice >= _nav_ruta.size() and not _nav_ruta.is_empty():
				punto_patrulla = deseado if _punto_alcanzable(deseado) else _nav_ruta[_nav_ruta.size() - 1]
				temporizador_patrulla = 0.0
				return
			_nav_ruta.clear()
			var intermedio = _buscar_paso_hacia(deseado)
			if intermedio != null:
				punto_patrulla = intermedio
				temporizador_patrulla = 0.0
				return
			_terminal_patrulla_objetivo = null
			_terminal_destino_puntual = Vector3.ZERO
			_nav_ruta.clear()

	# 2) Zonas libres: varias paradas y luego vuelve a la ronda de terminales.
	_paradas_libres += 1
	if _paradas_libres >= maxi(1, paradas_por_ronda_libre):
		_ronda_por_terminales = true
		_paradas_libres = 0
	for _intento in range(14):
		var candidato_libre := Vector3(
			centro_patrulla.x + randf_range(-radio_patrulla_x, radio_patrulla_x),
			global_position.y,
			centro_patrulla.z + randf_range(-radio_patrulla_z, radio_patrulla_z)
		)
		if candidato_libre.distance_to(global_position) < 4.0:
			continue
		if _punto_alcanzable(candidato_libre):
			punto_patrulla = candidato_libre
			temporizador_patrulla = 0.0
			return

	# 3) Fallback: destino lejano dentro de la sala, nunca el sitio actual.
	var alternativo := _limitar_a_sala(global_position + Vector3(randf_range(-10.0, 10.0), 0.0, randf_range(-10.0, 10.0)))
	if alternativo.distance_to(global_position) < 2.0:
		alternativo = _limitar_a_sala(Vector3(
			centro_patrulla.x + randf_range(-radio_patrulla_x, radio_patrulla_x),
			global_position.y,
			centro_patrulla.z + randf_range(-radio_patrulla_z, radio_patrulla_z)
		))
	punto_patrulla = alternativo
	temporizador_patrulla = 0.0

func _siguiente_terminal_patrulla() -> Node:
	var cantidad: int = _terminales_patrulla.size()
	for desplazamiento in range(cantidad):
		var indice: int = (_indice_terminal_patrulla + desplazamiento) % cantidad
		var terminal = _terminales_patrulla[indice]
		if terminal == null or not is_instance_valid(terminal) or terminal.get("completado") == true:
			continue
		_indice_terminal_patrulla = (indice + 1) % cantidad
		return terminal
	return null

func _buscar_paso_hacia(destino: Vector3) -> Variant:
	# Elige un punto cercano que acorte la distancia al terminal y no choque.
	var mejor: Vector3 = global_position
	var mejor_dist: float = global_position.distance_to(destino) - 1.0
	var encontrado: bool = false
	for radio in [6.0, 10.0, 14.0]:
		for i in range(12):
			var angulo: float = TAU * float(i) / 12.0 + randf_range(-0.12, 0.12)
			var candidato := _limitar_a_sala(global_position + Vector3(cos(angulo) * radio, 0.0, sin(angulo) * radio))
			if candidato.distance_to(global_position) < 3.0:
				continue
			var dist: float = candidato.distance_to(destino)
			if dist >= mejor_dist:
				continue
			if _punto_alcanzable(candidato):
				mejor_dist = dist
				mejor = candidato
				encontrado = true
	if encontrado:
		return mejor
	return null

func _construir_navegacion() -> void:
	if not _nav_celdas.is_empty():
		return
	var espacio = get_world_3d().direct_space_state
	if espacio == null:
		return
	var forma := SphereShape3D.new()
	forma.radius = 0.6
	# La rejilla sigue al tamaño de la sala, así que funciona con el mapa ampliado.
	var min_ix: int = floori((centro_patrulla.x - radio_patrulla_x) / 3.0)
	var max_ix: int = ceili((centro_patrulla.x + radio_patrulla_x) / 3.0)
	var min_iz: int = floori((centro_patrulla.z - radio_patrulla_z) / 3.0)
	var max_iz: int = ceili((centro_patrulla.z + radio_patrulla_z) / 3.0)
	for ix in range(min_ix, max_ix + 1):
		for iz in range(min_iz, max_iz + 1):
			var centro := Vector3(float(ix) * 3.0, global_position.y + 0.8, float(iz) * 3.0)
			var consulta := PhysicsShapeQueryParameters3D.new()
			consulta.shape = forma
			consulta.transform = Transform3D.IDENTITY.translated(centro)
			var bloqueado := false
			for choque in espacio.intersect_shape(consulta, 16):
				var nombre = str(choque.collider.name)
				if nombre.begins_with("Pared") or nombre.begins_with("Muro") or nombre.begins_with("Terminal") or nombre.begins_with("Senuelo") or nombre == "Salida" or nombre.begins_with("Casillero"):
					bloqueado = true
					break
			if not bloqueado:
				_nav_celdas[Vector2i(ix, iz)] = true

func _celda_mas_cercana(punto: Vector3) -> Vector2i:
	var original := Vector2i(roundi(punto.x / 3.0), roundi(punto.z / 3.0))
	if _nav_celdas.has(original):
		return original
	var mejor: Vector2i = original
	var mejor_dist: float = 999.0
	for celda in _nav_celdas.keys():
		var dist: float = float((celda as Vector2i).distance_to(original))
		if dist < mejor_dist:
			mejor_dist = dist
			mejor = celda
	return mejor

func _centro_celda(celda: Vector2i) -> Vector3:
	return Vector3(float(celda.x) * 3.0, global_position.y, float(celda.y) * 3.0)

func _celdas_conectadas(a: Vector2i, b: Vector2i) -> bool:
	var espacio = get_world_3d().direct_space_state
	if espacio == null:
		return true
	var consulta := PhysicsRayQueryParameters3D.create(
		_centro_celda(a) + Vector3.UP,
		_centro_celda(b) + Vector3.UP
	)
	consulta.exclude = [get_rid()]
	return espacio.intersect_ray(consulta).is_empty()

func _ruta_a(destino: Vector3) -> Array[Vector3]:
	var inicio := _celda_mas_cercana(global_position)
	var fin := _celda_mas_cercana(destino)
	if not _nav_celdas.has(inicio) or not _nav_celdas.has(fin):
		return []
	var anterior: Dictionary = {inicio: inicio}
	var cola: Array[Vector2i] = [inicio]
	var i: int = 0
	while i < cola.size():
		var actual: Vector2i = cola[i]
		i += 1
		if actual == fin:
			break
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var vecino: Vector2i = actual + d
			if _nav_celdas.has(vecino) and not anterior.has(vecino) and _celdas_conectadas(actual, vecino):
				anterior[vecino] = actual
				cola.append(vecino)
	if not anterior.has(fin):
		return []
	var resultado: Array[Vector3] = []
	var paso: Vector2i = fin
	while paso != inicio:
		resultado.append(_centro_celda(paso))
		paso = anterior[paso]
	resultado.reverse()
	return resultado

func _punto_alrededor_de(base: Vector3) -> Vector3:
	var punto: Vector3 = base + Vector3(
		randf_range(-radio_alrededor_terminal, radio_alrededor_terminal),
		0.0,
		randf_range(-radio_alrededor_terminal, radio_alrededor_terminal)
	)
	return _limitar_a_sala(punto)

func _rodear_objetivo(objetivo: Vector3, velocidad: float) -> void:
	var radial: Vector3 = global_position - objetivo
	radial.y = 0.0
	if radial.length() < 0.01:
		radial = Vector3.FORWARD
	radial = radial.normalized()
	var tangencial: Vector3 = Vector3(-radial.z, 0.0, radial.x)
	velocity.x = tangencial.x * velocidad
	velocity.z = tangencial.z * velocidad
	look_at(Vector3(objetivo.x, global_position.y, objetivo.z), Vector3.UP)

func _punto_alcanzable(destino: Vector3) -> bool:
	var espacio = get_world_3d().direct_space_state
	if espacio == null:
		return true
	var consulta := PhysicsRayQueryParameters3D.create(
		global_position + Vector3.UP,
		destino + Vector3.UP
	)
	consulta.exclude = [get_rid()]
	return espacio.intersect_ray(consulta).is_empty()

func _mover_hacia(destino: Vector3, velocidad: float, _delta: float):
	var direccion: Vector3 = destino - global_position
	direccion.y = 0.0
	if direccion.length() > 0.1:
		direccion = direccion.normalized()
		look_at(Vector3(destino.x, global_position.y, destino.z), Vector3.UP)
		velocity.x = direccion.x * velocidad
		velocity.z = direccion.z * velocidad

func actualizar_datos_jugador(pos_jugador: Vector3, velocidad_jugador: float):
	posicion_jugador = pos_jugador
	# Una criatura aturdida no debería seguir percibiendo al jugador.
	if estado_actual == Estado.ATURDIDA:
		return

	if estado_actual == Estado.PERSIGUIENDO:
		objetivo_posicion = pos_jugador

	# Ciego: si choca/está muy cerca, detecta por contacto y ataca.
	if es_ciego and estado_actual != Estado.PERSIGUIENDO and estado_actual != Estado.ATURDIDA:
		var d_cerca := global_position.distance_to(pos_jugador)
		if d_cerca <= 1.8:
			caja_objetivo = null
			_cancelar_registro_escondite()
			objetivo_posicion = pos_jugador
			jugador_visto = true
			estado_actual = Estado.PERSIGUIENDO

	if sensor:
		var frente: Vector3 = -global_transform.basis.z
		sensor.evaluar_entorno(global_position + Vector3.UP * 2.0, frente, pos_jugador + Vector3.UP * 1.2, velocidad_jugador)

func recibir_nivel_ruido_jugador(nivel: int, pos_jugador: Vector3) -> void:
	nivel_ruido_jugador = nivel
	# Solo reacciona desde patrulla: el ruido no debe fijar tu posición cada frame.
	if es_sordo or estado_actual != Estado.PATRULLA:
		return
	if nivel >= 2:
		objetivo_posicion = pos_jugador
		estado_actual = Estado.INVESTIGANDO

func recibir_molestia_luz(activa: bool) -> void:
	_siendo_iluminada_en_cara = activa

func aplicar_stun(duracion: float, es_cegado: bool = false):
	if _desatascando:
		_terminar_desatasco()
	if es_cegado:
		_gritar_cegada()
	if es_ciego:
		return
	_cancelar_registro_escondite()
	_stun_duracion_total = maxf(_stun_duracion_total, duracion)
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
	_registrando_escondite = true
	_tiempo_registro_restante = tiempo_registro_escondite
	objetivo_posicion = escondite.global_position
	estado_actual = Estado.INVESTIGANDO

# Solo el Guardia hace esta lectura: al perderte de vista busca el mueble más
# cercano al último sitio donde te vio y va a registrar allí.
func _buscar_escondite_para_registrar() -> bool:
	if not es_guardia:
		return false
	var candidatos: Array[Node3D] = []
	for escondite in get_tree().get_nodes_in_group("escondites"):
		candidatos.append(escondite as Node3D)
	for escondite in escondites_sala:
		if escondite != null and is_instance_valid(escondite) and not candidatos.has(escondite):
			candidatos.append(escondite)
	var mejor: Node3D = null
	var mejor_dist: float = radio_sospecha_escondite
	for escondite in candidatos:
		if escondite == null or not is_instance_valid(escondite):
			continue
		var dist: float = escondite.global_position.distance_to(posicion_jugador)
		if dist < mejor_dist:
			mejor_dist = dist
			mejor = escondite
	if mejor == null:
		return false
	revisar_escondite(mejor)
	return true

func _cancelar_registro_escondite() -> void:
	_registrando_escondite = false
	_tiempo_registro_restante = 0.0
	escondite_objetivo = null

func recibir_estimulo_ruido(origen_ruido: Vector3, caja: Node = null):
	if es_sordo or estado_actual == Estado.ATURDIDA:
		return

	# Al Tímido lo asusta el ruido excesivo (como la caja musical) y se aleja
	if es_timido:
		var direccion_contraria: Vector3 = global_position - origen_ruido
		direccion_contraria.y = 0.0
		if direccion_contraria.length() < 0.01:
			direccion_contraria = Vector3.FORWARD
		objetivo_posicion = _limitar_a_sala(global_position + direccion_contraria.normalized() * distancia_huida_ruido)
		caja_objetivo = null
		estado_actual = Estado.HUYENDO
		return

	if estado_actual != Estado.PERSIGUIENDO:
		objetivo_posicion = origen_ruido
		caja_objetivo = caja
		estado_actual = Estado.INVESTIGANDO

func _al_cambiar_vision(ve_al_jugador: bool):
	jugador_visto = ve_al_jugador and not es_ciego
	if es_ciego:
		return

	if ve_al_jugador:
		var ya_perseguia := estado_actual == Estado.PERSIGUIENDO
		caja_objetivo = null
		_cancelar_registro_escondite()
		estado_actual = Estado.PERSIGUIENDO
		if not ya_perseguia:
			_gritar_persecucion()
	elif estado_actual == Estado.PERSIGUIENDO:
		# Conservar la última posición conocida como objetivo de investigación.
		caja_objetivo = null
		_registrando_escondite = false
		_tiempo_registro_restante = 0.0
		if es_espectro:
			_desfasar_y_teletransportar()
		estado_actual = Estado.INVESTIGANDO
		# Si la última visión fue junto a un casillero, el Guardia va a sacarte.
		_buscar_escondite_para_registrar()

# Al esconderte, la criatura deja de verte: apaga los ojos rojos y busca la
# última posición conocida, pero no sigue fijando tu sitio exacto.
func forzar_persecucion(posicion: Vector3) -> void:
	if es_ciego or estado_actual == Estado.ATURDIDA:
		return
	_cancelar_registro_escondite()
	objetivo_posicion = posicion
	jugador_visto = true
	estado_actual = Estado.PERSIGUIENDO

func perder_vision_jugador() -> void:
	jugador_visto = false
	if sensor and sensor.viendo_actualmente:
		sensor.viendo_actualmente = false
		sensor.deteccion_visual_cambiada.emit(false)

func _desfasar_y_teletransportar():
	# Leemos al jugador del grupo para no depender de un frame de retraso.
	var jugador := get_tree().get_first_node_in_group("jugador") as Node3D
	var pos_jug: Vector3 = jugador.global_position if jugador else posicion_jugador
	var destino_tp: Vector3 = global_position

	# 1) Puntos marcados en la sala: elección aleatoria entre los seguros.
	if puntos_teletransporte.size() > 0:
		var candidatos: Array[Node3D] = []
		for punto in puntos_teletransporte:
			if punto == null or not is_instance_valid(punto):
				continue
			var p: Vector3 = punto.global_position
			if p.distance_to(pos_jug) >= distancia_segura_jugador and p.distance_to(global_position) >= 4.0:
				candidatos.append(punto)
		if candidatos.size() > 0:
			_aplicar_teletransporte(candidatos.pick_random().global_position)
			return

	# 2) Si no hay puntos válidos, buscar un sitio aleatorio dentro de la sala.
	# Se prueban varios hasta encontrar uno lejos del jugador; si no, se usa
	# el más lejano de los intentos para no aparecer pegado a él.
	var mejor: Vector3 = global_position
	var mejor_dist: float = -1.0
	var encontrado: bool = false
	for _i in range(24):
		var candidato := Vector3(
			randf_range(centro_patrulla.x - radio_patrulla_x, centro_patrulla.x + radio_patrulla_x),
			global_position.y,
			randf_range(centro_patrulla.z - radio_patrulla_z, centro_patrulla.z + radio_patrulla_z)
		)
		var dist_jug: float = candidato.distance_to(pos_jug)
		if dist_jug >= distancia_segura_jugador and candidato.distance_to(global_position) >= 4.0:
			destino_tp = candidato
			encontrado = true
			break
		if dist_jug > mejor_dist:
			mejor_dist = dist_jug
			mejor = candidato
	if not encontrado:
		destino_tp = mejor

	_aplicar_teletransporte(destino_tp)

func _aplicar_teletransporte(destino: Vector3) -> void:
	global_position = destino
	velocity = Vector3.ZERO
	objetivo_posicion = destino
	espectro_desfasado.emit(global_position)

func _al_detectar_ruido(_nivel: float, origen: Vector3):
	recibir_estimulo_ruido(origen, null)

# Mantiene los destinos dentro del rectángulo jugable, sin atravesar los muros.
func _limitar_a_sala(punto: Vector3) -> Vector3:
	return Vector3(
		clampf(punto.x, centro_patrulla.x - radio_patrulla_x, centro_patrulla.x + radio_patrulla_x),
		punto.y,
		clampf(punto.z, centro_patrulla.z - radio_patrulla_z, centro_patrulla.z + radio_patrulla_z)
	)

func _gritar_cegada() -> void:
	# Grito corto, agresivo y errático al ser cegada por la linterna.
	if _snd_grito_cegado == null:
		_snd_grito_cegado = AudioStreamPlayer3D.new()
		_snd_grito_cegado.name = "SndGritoCegado"
		_snd_grito_cegado.max_distance = 50.0
		_snd_grito_cegado.unit_size = 9.0
		add_child(_snd_grito_cegado)
	_snd_grito_cegado.stream = _crear_grito_cegado()
	_snd_grito_cegado.pitch_scale = randf_range(1.05, 1.3)
	_snd_grito_cegado.play()

func _gritar_persecucion() -> void:
	if _grito_cooldown > 0.0:
		return
	_grito_cooldown = 5.0
	if _snd_grito == null:
		_snd_grito = AudioStreamPlayer3D.new()
		_snd_grito.name = "SndGrito"
		_snd_grito.max_distance = 60.0
		_snd_grito.unit_size = 10.0
		add_child(_snd_grito)
		_snd_grito.stream = _crear_grito()
	_snd_grito.pitch_scale = randf_range(0.78, 0.95)
	_snd_grito.play()

func _crear_grito_cegado() -> AudioStreamWAV:
	# Variante corta (0.55s): chillido agresivo, saturado y errático.
	var sample_rate := 22050
	var dur := 0.55
	var length := int(sample_rate * dur)
	var data := PackedByteArray()
	data.resize(length * 2)
	var fase := 0.0
	var fase2 := 0.0
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var salto := 1.0
	var hold := 0.0
	var hold_n := 0
	for i in range(length):
		var tt := float(i) / float(sample_rate)
		var k := tt / dur
		var env := minf(1.0, k * 25.0) * pow(maxf(0.0, 1.0 - k), 0.8)
		if rng.randf() < 0.035:
			salto = rng.randf_range(0.3, 3.4)
		if rng.randf() < 0.02:
			hold_n = rng.randi_range(30, 320)
		var f1: float = (lerpf(760.0, 380.0, k) + sin(tt * 91.0) * 120.0) * salto
		var f2: float = (lerpf(190.0, 95.0, k) + sin(tt * 37.0) * 40.0)
		fase += TAU * f1 / float(sample_rate)
		fase2 += TAU * f2 / float(sample_rate)
		var val := sin(fase) * 0.45 + sin(fase * 1.87) * 0.25 + sin(fase2) * 0.3
		val *= 0.5 + 0.5 * sin(tt * 160.0) # ring mod agresivo
		val += (rng.randf() * 2.0 - 1.0) * 0.45
		val = round(val * 12.0) / 12.0 # bitcrush duro
		if int(tt * 35.0) % 5 == 0:
			val *= 0.1
		if hold_n > 0:
			hold_n -= 1
			val = hold
		else:
			hold = val
		val = clampf(val * env * 2.0, -1.0, 1.0)
		var s := int(val * 32767.0)
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	return wav

func _crear_grito() -> AudioStreamWAV:
	# Grito monstruoso: largo, grave y con textura orgánica (menos glitch).
	var sample_rate := 22050
	var dur := 2.4
	var length := int(sample_rate * dur)
	var data := PackedByteArray()
	data.resize(length * 2)
	var fase_sub := 0.0
	var fase_baja := 0.0
	var fase_media := 0.0
	var fase_alta := 0.0
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var temblor := 1.0
	var aspereza := 0.0
	for i in range(length):
		var tt := float(i) / float(sample_rate)
		var k := tt / dur
		# Envolvente larga: ataque, cuerpo sostenido y caída.
		var env := minf(1.0, k * 6.0) * pow(maxf(0.0, 1.0 - k), 0.75)
		# Rugido con temblor lento (orgánico, no glitch).
		temblor = 1.0 + sin(tt * 9.0) * 0.06 + sin(tt * 3.1) * 0.04
		var f_sub: float = lerpf(42.0, 28.0, k) * temblor
		var f_baja: float = (lerpf(105.0, 62.0, k) + sin(tt * 17.0) * 9.0) * temblor
		var f_media: float = (lerpf(230.0, 150.0, k) + sin(tt * 23.0) * 18.0) * temblor
		var f_alta: float = (lerpf(470.0, 310.0, k) + sin(tt * 41.0) * 30.0) * temblor
		fase_sub += TAU * f_sub / float(sample_rate)
		fase_baja += TAU * f_baja / float(sample_rate)
		fase_media += TAU * f_media / float(sample_rate)
		fase_alta += TAU * f_alta / float(sample_rate)
		var val := 0.0
		# Cuerpo grave del monstruo.
		val += sin(fase_sub) * 0.34 + sin(fase_baja) * 0.4
		val += sin(fase_baja * 2.02) * 0.16 + sin(fase_baja * 0.5) * 0.14
		# Formantes del aullido.
		val += sin(fase_media) * 0.18 + sin(fase_alta) * 0.08
		# Aspereza orgánica (ruido filtrado suave).
		aspereza = lerpf(aspereza, rng.randf() * 2.0 - 1.0, 0.08)
		val += aspereza * 0.16
		# Modulación lenta de garganta, sin cortes digitales.
		val *= 0.72 + 0.28 * sin(tt * 6.5)
		# Saturación suave (monstruosa) en vez de bitcrush.
		val = tanh(val * 1.6)
		val = clampf(val * env * 1.5, -1.0, 1.0)
		var s := int(val * 32767.0)
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	return wav

func _reproducir_quejido_golpe() -> void:
	if _snd_golpe == null:
		_snd_golpe = AudioStreamPlayer3D.new()
		_snd_golpe.name = "SndGolpe"
		_snd_golpe.max_distance = 20.0
		_snd_golpe.unit_size = 4.0
		add_child(_snd_golpe)
	_snd_golpe.stream = _crear_quejido_golpe()
	_snd_golpe.pitch_scale = randf_range(0.85, 1.05)
	_snd_golpe.play()

func _crear_quejido_golpe() -> AudioStreamWAV:
	# Quejido/grito corto procedural al golpear al jugador.
	var sample_rate := 22050
	var dur := 0.45
	var length := int(sample_rate * dur)
	var data := PackedByteArray()
	data.resize(length * 2)
	var fase := 0.0
	for i in range(length):
		var t := float(i) / float(sample_rate)
		var env := pow(1.0 - t / dur, 1.6)
		var freq := lerpf(220.0, 90.0, t / dur) + sin(t * 38.0) * 18.0
		fase += TAU * freq / float(sample_rate)
		var val := sin(fase) * 0.55
		val += sin(fase * 1.9) * 0.25
		val += (randf() * 2.0 - 1.0) * 0.18
		val = clampf(val * env, -1.0, 1.0)
		var s := int(val * 32767.0)
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	return wav
