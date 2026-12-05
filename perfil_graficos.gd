extends Node

@export var world_env: WorldEnvironment
@export var linterna_jugador: SpotLight3D
@export var luces_secundarias: Array[Light3D] # Arrastra aquí luces ambientales o de terminales
@export var lightmap_gi: LightmapGI

func _ready() -> void:
	if GestorGraficos.es_modo_compatible():
		aplicar_perfil_compatible()
	else:
		aplicar_perfil_realista()

func aplicar_perfil_compatible() -> void:
	# 1. Ajuste de entorno ligero (OpenGL / Intel HD 4000)
	if world_env and world_env.environment:
		var env := world_env.environment
		env.ssao_enabled = false
		env.sdfgi_enabled = false
		env.glow_enabled = false
		env.volumetric_fog_enabled = false
		
		# Activa niebla clásica barata para mantener la atmósfera de terror
		env.fog_enabled = true
		env.fog_light_color = Color(0.05, 0.06, 0.08)
		env.fog_density = 0.04
	
	# 2. Sombras solo en la linterna y a menor resolución
	if linterna_jugador:
		linterna_jugador.shadow_enabled = true
		linterna_jugador.shadow_bias = 0.05
	
	# 3. Apagar sombras en luces secundarias para salvar FPS
	for luz in luces_secundarias:
		if luz:
			luz.shadow_enabled = false
			
	# 4. Asegurar que la iluminación horneada esté visible
	if lightmap_gi:
		lightmap_gi.visible = true

func aplicar_perfil_realista() -> void:
	# 1. Ajuste Forward+ pero oscuro (terror): sin glow/resplandor y sin volumetric fog.
	if world_env and world_env.environment:
		var env := world_env.environment
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.02, 0.02, 0.03, 1)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.08, 0.09, 0.11, 1)
		env.ambient_light_energy = 0.12
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.tonemap_exposure = 0.95
		env.ssao_enabled = false
		env.ssil_enabled = false
		env.sdfgi_enabled = false
		env.glow_enabled = false
		env.volumetric_fog_enabled = false
		env.fog_enabled = true
		env.fog_light_color = Color(0.05, 0.06, 0.08)
		env.fog_light_energy = 0.2
		env.fog_density = 0.015
	
	# 2. Activar sombras dinamicas en la linterna y luces clave
	if linterna_jugador:
		linterna_jugador.shadow_enabled = true
	
	for luz in luces_secundarias:
		if luz:
			luz.shadow_enabled = true
