# Nodo: Node (Gestor de audio, hijo de Mundo o Autoload)
extends Node

@export var velocidad_fade: float = 3.5

@export_group("Reproductores")
@export var player_ambiente: AudioStreamPlayer
@export var player_persecucion: AudioStreamPlayer
@export var player_estatica: AudioStreamPlayer
@export var player_pasos: AudioStreamPlayer

@export_group("Intervalos de pasos (segundos)")
@export var intervalo_caminar: float = 0.52
@export var intervalo_correr: float = 0.30

var en_persecucion: bool = false
var visor_activo: bool = false
var nivel_estatica: float = 0.0
var revelando_entidad: bool = false
var velocidad_jugador: float = 0.0
var esta_agachado: bool = false
var temporizador_pasos: float = 0.0

func _ready():
	if player_ambiente and not player_ambiente.playing:
		player_ambiente.volume_db = 0.0
		player_ambiente.play()

	if player_persecucion and not player_persecucion.playing:
		player_persecucion.volume_db = -80.0
		player_persecucion.play()

	if player_estatica and not player_estatica.playing:
		player_estatica.volume_db = -80.0
		player_estatica.play()

func _process(delta):
	_actualizar_musica(delta)
	_actualizar_estatica(delta)
	_actualizar_pasos(delta)

func _actualizar_musica(delta: float):
	# Transición suave entre música de tensión/ambiente y persecución confirmada
	var objetivo_persecucion_db = 0.0 if en_persecucion else -80.0
	var objetivo_ambiente_db = -10.0 if en_persecucion else 0.0

	if player_persecucion:
		player_persecucion.volume_db = lerp(player_persecucion.volume_db, objetivo_persecucion_db, delta * velocidad_fade)

	if player_ambiente:
		player_ambiente.volume_db = lerp(player_ambiente.volume_db, objetivo_ambiente_db, delta * velocidad_fade)

func _actualizar_estatica(delta: float):
	if not player_estatica:
		return

	var objetivo_db = -80.0
	if visor_activo:
		if revelando_entidad:
			# Ruido alto cuando estás revelando a la criatura/entidad
			var intensidad_segura = clamp(nivel_estatica, 0.0, 1.0)
			objetivo_db = lerp(-12.0, -2.0, intensidad_segura)
		else:
			# Estática normal encendida: más que apagada, pero sin hacer tanto ruido
			objetivo_db = -26.0

	player_estatica.volume_db = lerp(player_estatica.volume_db, objetivo_db, delta * 8.0)

func _actualizar_pasos(delta: float):
	if not player_pasos or esta_agachado or velocidad_jugador < 0.5:
		temporizador_pasos = 0.0
		return

	var es_corriendo = velocidad_jugador > 5.2
	var intervalo = intervalo_correr if es_corriendo else intervalo_caminar

	temporizador_pasos += delta
	if temporizador_pasos >= intervalo:
		temporizador_pasos = 0.0
		# Ligera variación de tono para que no suene robótico ni repetitivo
		player_pasos.pitch_scale = randf_range(0.94, 1.06)
		player_pasos.volume_db = -3.0 if es_corriendo else -11.0
		player_pasos.play()

# --- Métodos para conectar con el resto del juego ---

func establecer_persecucion(activa: bool):
	en_persecucion = activa

func actualizar_visor_audio(activo: bool, estatica: float, revelando: bool = false):
	visor_activo = activo
	nivel_estatica = estatica
	revelando_entidad = revelando

func actualizar_movimiento_jugador(velocidad: float, agachado: bool):
	velocidad_jugador = velocidad
	esta_agachado = agachado

