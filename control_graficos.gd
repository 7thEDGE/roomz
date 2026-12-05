extends Control

@onready var boton_graficos: Button = get_node_or_null("BotonCambiarGraficos")
var _boton_fps: Button = null
var _boton_vsync: Button = null
var _boton_limite_fps: Button = null
var _boton_dyn: Button = null
var _boton_res: Button = null
var _boton_ventana: Button = null
var _boton_aa: Button = null
var _boton_sombras: Button = null
var _boton_reflejos: Button = null

func _ready() -> void:
	if boton_graficos:
		boton_graficos.visible = false
	call_deferred("_organizar_tabs")
	if GestorGraficos.has_signal("mostrar_fps_cambiado"):
		GestorGraficos.mostrar_fps_cambiado.connect(func(_v): _refrescar_textos())
	if GestorGraficos.has_signal("ajustes_graficos_cambiados"):
		GestorGraficos.ajustes_graficos_cambiados.connect(_refrescar_textos)

var _accion_remapeando: String = ""
var _btn_remapeando: Button = null
var _filas_controles: Dictionary = {}

func _organizar_tabs() -> void:
	# Reorganiza el panel en pestañas: Gráficos / Sensibilidad / Controles / Sonido.
	var panel := get_parent() as Control # PanelGraficos
	if panel == null:
		_crear_botones_graficos(self)
		_crear_seccion_sonido(self)
		return
	# Evitar duplicar
	if panel.get_node_or_null("TabsAjustes") != null:
		return
	var tabs := TabContainer.new()
	tabs.name = "TabsAjustes"
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(tabs)

	var tab_g := VBoxContainer.new()
	tab_g.name = "Graficos"
	tab_g.add_theme_constant_override("separation", 8)
	tabs.add_child(tab_g)

	var tab_s := VBoxContainer.new()
	tab_s.name = "Sensibilidad"
	tab_s.add_theme_constant_override("separation", 8)
	tabs.add_child(tab_s)

	var tab_c := VBoxContainer.new()
	tab_c.name = "Controles"
	tab_c.add_theme_constant_override("separation", 6)
	tabs.add_child(tab_c)

	var tab_son := VBoxContainer.new()
	tab_son.name = "Sonido"
	tab_son.add_theme_constant_override("separation", 8)
	tabs.add_child(tab_son)

	# Mover AjusteSensibilidad existente a la pestaña Sensibilidad
	var ajuste = get_node_or_null("AjusteSensibilidad")
	if ajuste:
		self.remove_child(ajuste)
		tab_s.add_child(ajuste)
	else:
		# crear simple si no existe
		var info := Label.new()
		info.text = "Usa los controles de sensibilidad."
		tab_s.add_child(info)

	# Ocultar labels viejos del VBox original
	for n in get_children():
		if n is Label or n is HSeparator:
			n.visible = false

	_crear_botones_graficos(tab_g)
	_crear_seccion_controles(tab_c)
	_crear_seccion_sonido(tab_son)
	_refrescar_textos()

func _crear_botones_graficos(padre: Control) -> void:
	_boton_vsync = _crear_boton("BotonVSync", _on_vsync_pressed, padre)
	_boton_dyn = _crear_boton("BotonResDinamica", _on_dyn_pressed, padre)
	_boton_aa = _crear_boton("BotonAA", _on_aa_pressed, padre)
	_boton_res = _crear_boton("BotonResolucion", _on_res_pressed, padre)
	_boton_ventana = _crear_boton("BotonVentana", _on_ventana_pressed, padre)
	_boton_fps = _crear_boton("BotonMostrarFPS", _on_boton_fps_pressed, padre)
	_boton_limite_fps = _crear_boton("BotonLimiteFPS", _on_limite_fps_pressed, padre)
	_boton_sombras = _crear_boton("BotonSombras", _on_sombras_pressed, padre)
	_boton_reflejos = _crear_boton("BotonReflejos", _on_reflejos_pressed, padre)

func _crear_boton(nombre: String, cb: Callable, padre: Control) -> Button:
	var b := Button.new()
	b.name = nombre
	b.custom_minimum_size = Vector2(0, 36)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.pressed.connect(cb)
	padre.add_child(b)
	return b

func _crear_seccion_controles(padre: Control) -> void:
	var info := Label.new()
	info.text = "Haz clic en Cambiar y presiona una tecla/botón."
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	padre.add_child(info)
	var acciones := ["interactuar","accion_principal","reparar_terminal","correr","agacharse","alternar_camara","esconderse","adelante","atras","izquierda","derecha"]
	for accion in acciones:
		var fila := HBoxContainer.new()
		fila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		padre.add_child(fila)
		var lbl := Label.new()
		lbl.text = GestorAjustes.NOMBRES_ACCIONES.get(accion, accion)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		fila.add_child(lbl)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(160, 30)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.text = GestorAjustes.obtener_nombre_evento(accion)
		btn.pressed.connect(func(): _iniciar_remapeo(accion, btn))
		fila.add_child(btn)
		_filas_controles[accion] = btn
	var reset := Button.new()
	reset.text = "Restablecer controles"
	reset.custom_minimum_size = Vector2(0, 34)
	reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset.alignment = HORIZONTAL_ALIGNMENT_CENTER
	reset.pressed.connect(func():
		GestorAjustes.restablecer_controles()
		_refrescar_controles()
	)
	padre.add_child(reset)
	if GestorAjustes.has_signal("controles_cambiados"):
		GestorAjustes.controles_cambiados.connect(_refrescar_controles)

func _iniciar_remapeo(accion: String, btn: Button) -> void:
	_accion_remapeando = accion
	_btn_remapeando = btn
	btn.text = "Presiona tecla/botón..."

func _refrescar_controles() -> void:
	for accion in _filas_controles.keys():
		var btn: Button = _filas_controles[accion]
		if is_instance_valid(btn):
			btn.text = GestorAjustes.obtener_nombre_evento(accion)

func _input(event: InputEvent) -> void:
	if _accion_remapeando == "":
		return
	var valido := false
	if event is InputEventKey and event.pressed and not event.echo:
		valido = true
	elif event is InputEventMouseButton and event.pressed:
		valido = true
	elif event is InputEventJoypadButton and event.pressed:
		valido = true
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5:
		valido = true
	if not valido:
		return
	GestorAjustes.remapear_accion(_accion_remapeando, event)
	_accion_remapeando = ""
	_btn_remapeando = null
	_refrescar_controles()
	accept_event()

func _crear_seccion_sonido(padre: Control) -> void:
	var lblm := Label.new()
	lblm.text = "Música: %d%%" % int((GestorAjustes.volumen_musica if typeof(GestorAjustes) != TYPE_NIL else 0.8) * 100)
	lblm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lblm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	padre.add_child(lblm)
	var sm := HSlider.new()
	sm.min_value = 0.0
	sm.max_value = 1.0
	sm.step = 0.05
	sm.value = GestorAjustes.volumen_musica if typeof(GestorAjustes) != TYPE_NIL else 0.8
	sm.custom_minimum_size = Vector2(220, 0)
	sm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sm.value_changed.connect(func(v):
		lblm.text = "Música: %d%%" % int(v * 100)
		if typeof(GestorAjustes)!=TYPE_NIL and GestorAjustes.has_method("establecer_volumen_musica"):
			GestorAjustes.establecer_volumen_musica(v)
	)
	padre.add_child(sm)

	var lbls := Label.new()
	lbls.text = "Sonidos: %d%%" % int((GestorAjustes.volumen_sfx if typeof(GestorAjustes) != TYPE_NIL else 0.8) * 100)
	lbls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	padre.add_child(lbls)
	var ss := HSlider.new()
	ss.min_value = 0.0
	ss.max_value = 1.0
	ss.step = 0.05
	ss.value = GestorAjustes.volumen_sfx if typeof(GestorAjustes) != TYPE_NIL else 0.8
	ss.custom_minimum_size = Vector2(220, 0)
	ss.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ss.value_changed.connect(func(v):
		lbls.text = "Sonidos: %d%%" % int(v * 100)
		if typeof(GestorAjustes)!=TYPE_NIL and GestorAjustes.has_method("establecer_volumen_sfx"):
			GestorAjustes.establecer_volumen_sfx(v)
	)
	padre.add_child(ss)

func _refrescar_textos() -> void:
	if _boton_vsync:
		var v: bool = bool(GestorGraficos.obtener_vsync()) if GestorGraficos.has_method("obtener_vsync") else true
		_boton_vsync.text = "VSync: ON" if v else "VSync: OFF"
	if _boton_dyn:
		var d: bool = bool(GestorGraficos.obtener_resolucion_dinamica()) if GestorGraficos.has_method("obtener_resolucion_dinamica") else true
		_boton_dyn.text = "Resolución dinámica: ON" if d else "Resolución dinámica: OFF"
	if _boton_aa:
		var aa: String = str(GestorGraficos.obtener_nombre_aa()) if GestorGraficos.has_method("obtener_nombre_aa") else "OFF"
		_boton_aa.text = "Anti-aliasing: " + aa
	if _boton_res:
		var r: String = str(GestorGraficos.obtener_nombre_resolucion()) if GestorGraficos.has_method("obtener_nombre_resolucion") else "1600x900"
		_boton_res.text = "Resolución: " + r
	if _boton_ventana:
		var w: String = str(GestorGraficos.obtener_nombre_modo_ventana()) if GestorGraficos.has_method("obtener_nombre_modo_ventana") else "Ventana"
		_boton_ventana.text = "Pantalla: " + w
	if _boton_fps:
		var f: bool = bool(GestorGraficos.obtener_mostrar_fps()) if GestorGraficos.has_method("obtener_mostrar_fps") else false
		_boton_fps.text = "Mostrar FPS: ON" if f else "Mostrar FPS: OFF"
	if _boton_limite_fps:
		var n: String = str(GestorGraficos.obtener_nombre_limite_fps()) if GestorGraficos.has_method("obtener_nombre_limite_fps") else "240 FPS"
		_boton_limite_fps.text = "Límite FPS/Hz: " + n
	if _boton_sombras:
		var s: bool = bool(GestorGraficos.obtener_sombras()) if GestorGraficos.has_method("obtener_sombras") else true
		_boton_sombras.text = "Sombras: ON" if s else "Sombras: OFF"
	if _boton_reflejos:
		var rf: bool = bool(GestorGraficos.obtener_reflejos()) if GestorGraficos.has_method("obtener_reflejos") else true
		_boton_reflejos.text = "Reflejos: ON" if rf else "Reflejos: OFF"

func _on_vsync_pressed() -> void:
	if GestorGraficos.has_method("cambiar_vsync"):
		GestorGraficos.cambiar_vsync(not GestorGraficos.obtener_vsync())
	_refrescar_textos()

func _on_dyn_pressed() -> void:
	if GestorGraficos.has_method("cambiar_resolucion_dinamica"):
		GestorGraficos.cambiar_resolucion_dinamica(not GestorGraficos.obtener_resolucion_dinamica())
	_refrescar_textos()

func _on_res_pressed() -> void:
	if GestorGraficos.has_method("cambiar_resolucion_siguiente"):
		GestorGraficos.cambiar_resolucion_siguiente()
	_refrescar_textos()

func _on_aa_pressed() -> void:
	if GestorGraficos.has_method("cambiar_aa_siguiente"):
		GestorGraficos.cambiar_aa_siguiente()
	_refrescar_textos()

func _on_ventana_pressed() -> void:
	if GestorGraficos.has_method("cambiar_modo_ventana_siguiente"):
		GestorGraficos.cambiar_modo_ventana_siguiente()
	_refrescar_textos()

func _on_boton_fps_pressed() -> void:
	if GestorGraficos.has_method("cambiar_mostrar_fps"):
		GestorGraficos.cambiar_mostrar_fps(not GestorGraficos.obtener_mostrar_fps())
	_refrescar_textos()

func _on_limite_fps_pressed() -> void:
	if GestorGraficos.has_method("ciclar_limite_fps"):
		GestorGraficos.ciclar_limite_fps()
	_refrescar_textos()

func _on_sombras_pressed() -> void:
	if GestorGraficos.has_method("cambiar_sombras"):
		GestorGraficos.cambiar_sombras(not GestorGraficos.obtener_sombras())
	_refrescar_textos()

func _on_reflejos_pressed() -> void:
	if GestorGraficos.has_method("cambiar_reflejos"):
		GestorGraficos.cambiar_reflejos(not GestorGraficos.obtener_reflejos())
	_refrescar_textos()

# Compatibilidad con conexiones viejas de escena
func _on_boton_cambiar_graficos_pressed() -> void:
	pass

func actualizar_texto_boton() -> void:
	if boton_graficos:
		boton_graficos.visible = false
