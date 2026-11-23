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
var agachado: bool = false
var temporizador_pasos: float = 0.0

func _ready():
	# Mientras no haya archivos de audio asignados, no intentar reproducir:
	# así el prototipo funciona en silencio sin llenar la consola de errores.
	_try_play(player_ambiente, 0.0)
	_try_play(player_persecucion, -80.0)
	_try_play(player_estatica, -80.0)

func _try_play(reproductor: AudioStreamPlayer, volumen: float) -> void:
	if reproductor == null or reproductor.stream == null or reproductor.playing:
		return
	reproductor.volume_db = volumen
	reproductor.play()

func _process(delta):
	_actualizar_musica(delta)
	_actualizar_estatica(delta)
	_actualizar_pasos(delta)

func _actualizar_musica(delta: float):
	var objetivo_persecucion_db: float = 0.0 if en_persecucion else -80.0
	var objetivo_ambiente_db: float = -10.0 if en_persecucion else 0.0
	var factor: float = clampf(delta * velocidad_fade, 0.0, 1.0)

	if player_persecucion:
		player_persecucion.volume_db = lerpf(player_persecucion.volume_db, objetivo_persecucion_db, factor)

	if player_ambiente:
		player_ambiente.volume_db = lerpf(player_ambiente.volume_db, objetivo_ambiente_db, factor)

func _actualizar_estatica(delta: float):
	if not player_estatica:
		return

	var objetivo_db: float = -80.0
	if visor_activo:
		if revelando_entidad:
			# Ruido alto cuando estás revelando a la criatura/entidad
			var intensidad_segura: float = clampf(nivel_estatica, 0.0, 1.0)
			objetivo_db = lerpf(-12.0, -2.0, intensidad_segura)
		else:
			# Estática normal encendida: más que apagada, pero sin hacer tanto ruido
			objetivo_db = -26.0

	player_estatica.volume_db = lerpf(player_estatica.volume_db, objetivo_db, clampf(delta * 8.0, 0.0, 1.0))

func _actualizar_pasos(delta: float):
	if not player_pasos or agachado or velocidad_jugador < 0.5:
		temporizador_pasos = 0.0
		return

	var es_corriendo: bool = velocidad_jugador > 5.2
	var intervalo: float = intervalo_correr if es_corriendo else intervalo_caminar

	temporizador_pasos += delta
	if temporizador_pasos >= intervalo:
		temporizador_pasos = 0.0
		player_pasos.pitch_scale = randf_range(0.94, 1.06)
		player_pasos.volume_db = -3.0 if es_corriendo else -11.0
		player_pasos.play()

func establecer_persecucion(activa: bool):
	en_persecucion = activa

func actualizar_visor_audio(activo: bool, estatica: float, revelando: bool = false):
	visor_activo = activo
	nivel_estatica = clampf(estatica, 0.0, 1.0)
	revelando_entidad = revelando and activo

func actualizar_movimiento_jugador(velocidad: float, esta_agachado: bool):
	velocidad_jugador = velocidad
	agachado = esta_agachado

func reiniciar() -> void:
	en_persecucion = false
	visor_activo = false
	nivel_estatica = 0.0
	revelando_entidad = false
	velocidad_jugador = 0.0
	agachado = false
	temporizador_pasos = 0.0
