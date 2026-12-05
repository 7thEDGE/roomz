extends Node

const RUTA_CONFIG := "user://ajustes_graficos.cfg"

func _ready() -> void:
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

func es_modo_compatible() -> bool:
	# En Godot 4 el driver activo se consulta así (vulkan/d3d12/opengl3...).
	var driver := RenderingServer.get_current_rendering_driver_name().to_lower()
	return "opengl" in driver or "gl" == driver

func cambiar_modo_grafico(usar_compatible: bool) -> void:
	# Guardar la preferencia en el disco del usuario
	var config := ConfigFile.new()
	config.set_value("graficos", "modo_compatible", usar_compatible)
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
