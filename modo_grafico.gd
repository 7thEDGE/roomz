extends Node

const RUTA_CONFIG := "user://ajustes_graficos.cfg"

var limite_fps: int = 0 # 0 = sin limite
signal ajustes_graficos_cambiados()
signal mostrar_fps_cambiado(activo: bool)
var mostrar_fps: bool = false
var vsync_activo: bool = true
var sombras_activas: bool = true
var reflejos_activos: bool = true

func _ready() -> void:
	_cargar()
	_aplicar()
	# Evitar bucles de reinicio dentro del editor de Godot
	if OS.has_feature("editor"):
		return

	var config := ConfigFile.new()
	if config.load(RUTA_CONFIG) == OK:
		var quiere_compatible: bool = config.get_value("graficos", "modo_compatible", false) == true
		var ya_esta_en_compatible := es_modo_compatible()

		# Si guardó "compatible" pero abrió con otro renderer, reinicia.
		# "--desde-config" evita bucles si la PC fuerza un modo distinto.
		if quiere_compatible and not ya_esta_en_compatible and not "--desde-config" in OS.get_cmdline_args():
			reiniciar_con_modo(true)
		# Si guardó "realista" pero está en compatible, también respeta.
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

func _guardar_ajustes() -> void:
	var config := ConfigFile.new()
	config.load(RUTA_CONFIG)
	config.set_value("graficos", "limite_fps", limite_fps)
	config.set_value("graficos", "mostrar_fps", mostrar_fps)
	config.set_value("graficos", "vsync", vsync_activo)
	config.set_value("graficos", "sombras", sombras_activas)
	config.set_value("graficos", "reflejos", reflejos_activos)
	config.save(RUTA_CONFIG)

func _aplicar() -> void:
	Engine.physics_ticks_per_second = 60
	Engine.max_fps = limite_fps
	_aplicar_vsync()

func es_modo_compatible() -> bool:
	# En Godot 4 el driver activo se consulta así (vulkan/d3d12/opengl3...).
	var driver := RenderingServer.get_current_rendering_driver_name().to_lower()
	return "opengl" in driver or "gl" == driver

func cambiar_modo_grafico(usar_compatible: bool) -> void:
	# Guardar la preferencia en el disco del usuario
	var config := ConfigFile.new()
	config.load(RUTA_CONFIG)
	config.set_value("graficos", "modo_compatible", usar_compatible)
	config.set_value("graficos", "limite_fps", limite_fps)
	config.set_value("graficos", "mostrar_fps", mostrar_fps)
	config.set_value("graficos", "vsync", vsync_activo)
	config.set_value("graficos", "sombras", sombras_activas)
	config.set_value("graficos", "reflejos", reflejos_activos)
	config.save(RUTA_CONFIG)

	if OS.has_feature("editor"):
		print("Preferencia guardada. En exportado reiniciará en modo: ", "Compatible" if usar_compatible else "Realista")
		return

	reiniciar_con_modo(usar_compatible)

func reiniciar_con_modo(usar_compatible: bool) -> void:
	# En Godot 4 "Compatibility" usa el renderer gl_compatibility (OpenGL).
	# Forzamos método + driver para que el cambio sea real al reiniciar.
	var args: PackedStringArray = PackedStringArray()
	if usar_compatible:
		args = PackedStringArray(["--rendering-method", "gl_compatibility", "--rendering-driver", "opengl3", "--desde-config"])
	else:
		args = PackedStringArray(["--rendering-method", "forward_plus", "--desde-config"])

	# Método principal: reiniciar el ejecutable actual con los argumentos.
	OS.set_restart_on_exit(true, args)
	get_tree().quit()

# ---- FPS / VSync ----
func obtener_limite_fps() -> int:
	return limite_fps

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

func obtener_vsync() -> bool:
	return vsync_activo

func cambiar_vsync(activo: bool) -> void:
	vsync_activo = activo
	_aplicar_vsync()
	_guardar_ajustes()
	ajustes_graficos_cambiados.emit()

func _aplicar_vsync() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync_activo else DisplayServer.VSYNC_DISABLED)

func obtener_mostrar_fps() -> bool:
	return mostrar_fps

func cambiar_mostrar_fps(activo: bool) -> void:
	mostrar_fps = activo
	_guardar_ajustes()
	mostrar_fps_cambiado.emit(activo)

# ---- Calidad ----
func obtener_sombras() -> bool:
	return sombras_activas
func cambiar_sombras(activo: bool) -> void:
	sombras_activas = activo
	_guardar_ajustes()
	ajustes_graficos_cambiados.emit()
func obtener_reflejos() -> bool:
	return reflejos_activos
func cambiar_reflejos(activo: bool) -> void:
	reflejos_activos = activo
	_guardar_ajustes()
	ajustes_graficos_cambiados.emit()

# ---- Stubs compatibles con UI existente ----
func obtener_resolucion_dinamica() -> bool:
	return false
func cambiar_resolucion_dinamica(_v: bool) -> void:
	pass
func obtener_nombre_aa() -> String:
	return "OFF"
func cambiar_aa_siguiente() -> void:
	pass
func obtener_nombre_resolucion() -> String:
	var s := DisplayServer.window_get_size()
	return str(s.x) + "x" + str(s.y)
func cambiar_resolucion_siguiente() -> void:
	pass
func obtener_nombre_modo_ventana() -> String:
	return "Ventana"
func cambiar_modo_ventana_siguiente() -> void:
	pass
