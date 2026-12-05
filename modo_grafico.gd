extends Node

const RUTA_CONFIG := "user://ajustes_graficos.cfg"

var limite_fps: int = 0 # 0 = sin limite
signal ajustes_graficos_cambiados()
signal mostrar_fps_cambiado(activo: bool)
var mostrar_fps: bool = false
var vsync_activo: bool = true
var sombras_activas: bool = true
var reflejos_activos: bool = true
var resolucion_dinamica: bool = true
var indice_aa: int = 0 # 0 OFF,1 FXAA,2 MSAA2x,3 MSAA4x,4 TAA
var indice_res: int = 2
var indice_ventana: int = 0

const RESOLUCIONES := [
	Vector2i(1280,720),
	Vector2i(1366,768),
	Vector2i(1600,900),
	Vector2i(1920,1080),
	Vector2i(2560,1440),
	Vector2i(3840,2160)
]
const NOMBRES_AA := ["OFF","FXAA","MSAA 2x","MSAA 4x","TAA"]
const MODOS_VENTANA := ["Ventana","Pantalla completa","Pantalla sin bordes"]

func _ready() -> void:
	_cargar()
	_aplicar()
	if OS.has_feature("editor"):
		return
	var config := ConfigFile.new()
	if config.load(RUTA_CONFIG) == OK:
		var quiere_compatible: bool = config.get_value("graficos", "modo_compatible", false) == true
		var ya_esta_en_compatible := es_modo_compatible()
		if quiere_compatible and not ya_esta_en_compatible and not "--desde-config" in OS.get_cmdline_args():
			reiniciar_con_modo(true)
		elif not quiere_compatible and ya_esta_en_compatible and not "--desde-config" in OS.get_cmdline_args():
			reiniciar_con_modo(false)

func _cargar() -> void:
	var config := ConfigFile.new()
	if config.load(RUTA_CONFIG) == OK:
		limite_fps = int(config.get_value("graficos", "limite_fps", 0))
		mostrar_fps = bool(config.get_value("graficos", "mostrar_fps", false))
		vsync_activo = bool(config.get_value("graficos", "vsync", true))
		sombras_activas = bool(config.get_value("graficos", "sombras", true))
		reflejos_activos = bool(config.get_value("graficos", "reflejos", true))
		resolucion_dinamica = bool(config.get_value("graficos", "resolucion_dinamica", true))
		indice_aa = clampi(int(config.get_value("graficos", "aa", 0)), 0, NOMBRES_AA.size()-1)
		indice_res = clampi(int(config.get_value("graficos", "res_index", 2)), 0, RESOLUCIONES.size()-1)
		indice_ventana = clampi(int(config.get_value("graficos", "ventana", 0)), 0, MODOS_VENTANA.size()-1)

func _guardar_ajustes() -> void:
	var config := ConfigFile.new()
	config.load(RUTA_CONFIG)
	config.set_value("graficos", "limite_fps", limite_fps)
	config.set_value("graficos", "mostrar_fps", mostrar_fps)
	config.set_value("graficos", "vsync", vsync_activo)
	config.set_value("graficos", "sombras", sombras_activas)
	config.set_value("graficos", "reflejos", reflejos_activos)
	config.set_value("graficos", "resolucion_dinamica", resolucion_dinamica)
	config.set_value("graficos", "aa", indice_aa)
	config.set_value("graficos", "res_index", indice_res)
	config.set_value("graficos", "ventana", indice_ventana)
	config.save(RUTA_CONFIG)

func _aplicar() -> void:
	Engine.physics_ticks_per_second = 60
	Engine.max_fps = limite_fps
	_aplicar_vsync()
	_aplicar_aa()
	_aplicar_resolucion()
	_aplicar_ventana()

func es_modo_compatible() -> bool:
	var driver := RenderingServer.get_current_rendering_driver_name().to_lower()
	return "opengl" in driver or "gl" == driver

func cambiar_modo_grafico(usar_compatible: bool) -> void:
	var config := ConfigFile.new()
	config.load(RUTA_CONFIG)
	config.set_value("graficos", "modo_compatible", usar_compatible)
	_guardar_ajustes()
	if OS.has_feature("editor"):
		print("Preferencia guardada. En exportado reiniciará en modo: ", "Compatible" if usar_compatible else "Realista")
		return
	reiniciar_con_modo(usar_compatible)

func reiniciar_con_modo(usar_compatible: bool) -> void:
	var args: PackedStringArray = PackedStringArray()
	if usar_compatible:
		args = PackedStringArray(["--rendering-method", "gl_compatibility", "--rendering-driver", "opengl3", "--desde-config"])
	else:
		args = PackedStringArray(["--rendering-method", "forward_plus", "--desde-config"])
	OS.set_restart_on_exit(true, args)
	get_tree().quit()

# ---- FPS / VSync ----
func obtener_limite_fps() -> int: return limite_fps
func obtener_nombre_limite_fps() -> String:
	return "Sin límite" if limite_fps <= 0 else str(limite_fps) + " FPS"
func cambiar_limite_fps(valor: int) -> void:
	limite_fps = valor
	Engine.max_fps = limite_fps
	Engine.physics_ticks_per_second = 60
	_guardar_ajustes()
	ajustes_graficos_cambiados.emit()
func ciclar_limite_fps() -> void:
	var opciones := [30, 45, 60, 75, 90, 100, 120, 144, 180, 240, 0]
	var idx := opciones.find(limite_fps)
	idx = (idx + 1) % opciones.size()
	cambiar_limite_fps(opciones[idx])
func obtener_vsync() -> bool: return vsync_activo
func cambiar_vsync(activo: bool) -> void:
	vsync_activo = activo
	_aplicar_vsync()
	_guardar_ajustes()
	ajustes_graficos_cambiados.emit()
func _aplicar_vsync() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync_activo else DisplayServer.VSYNC_DISABLED)
func obtener_mostrar_fps() -> bool: return mostrar_fps
func cambiar_mostrar_fps(activo: bool) -> void:
	mostrar_fps = activo
	_guardar_ajustes()
	mostrar_fps_cambiado.emit(activo)

# ---- Calidad ----
func obtener_sombras() -> bool: return sombras_activas
func cambiar_sombras(activo: bool) -> void:
	sombras_activas = activo; _guardar_ajustes(); ajustes_graficos_cambiados.emit()
func obtener_reflejos() -> bool: return reflejos_activos
func cambiar_reflejos(activo: bool) -> void:
	reflejos_activos = activo; _guardar_ajustes(); ajustes_graficos_cambiados.emit()
func obtener_resolucion_dinamica() -> bool: return resolucion_dinamica
func cambiar_resolucion_dinamica(v: bool) -> void:
	resolucion_dinamica = v; _guardar_ajustes(); ajustes_graficos_cambiados.emit()

func obtener_nombre_aa() -> String: return NOMBRES_AA[indice_aa]
func cambiar_aa_siguiente() -> void:
	indice_aa = (indice_aa + 1) % NOMBRES_AA.size()
	_aplicar_aa(); _guardar_ajustes(); ajustes_graficos_cambiados.emit()
func _aplicar_aa() -> void:
	var vp := get_viewport()
	if vp == null: return
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if indice_aa == 1 else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.msaa_3d = Viewport.MSAA_2X if indice_aa == 2 else (Viewport.MSAA_4X if indice_aa == 3 else Viewport.MSAA_DISABLED)
	vp.use_taa = (indice_aa == 4)

func obtener_nombre_resolucion() -> String:
	var r: Vector2i = RESOLUCIONES[indice_res]
	return "%dx%d" % [r.x, r.y]
func cambiar_resolucion_siguiente() -> void:
	indice_res = (indice_res + 1) % RESOLUCIONES.size()
	_aplicar_resolucion(); _guardar_ajustes(); ajustes_graficos_cambiados.emit()
func _aplicar_resolucion() -> void:
	if indice_ventana != 0:
		return
	DisplayServer.window_set_size(RESOLUCIONES[indice_res])

func obtener_nombre_modo_ventana() -> String: return MODOS_VENTANA[indice_ventana]
func cambiar_modo_ventana_siguiente() -> void:
	indice_ventana = (indice_ventana + 1) % MODOS_VENTANA.size()
	_aplicar_ventana(); _guardar_ajustes(); ajustes_graficos_cambiados.emit()
func _aplicar_ventana() -> void:
	match indice_ventana:
		0:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			_aplicar_resolucion()
		1:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		2:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
