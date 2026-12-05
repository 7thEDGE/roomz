extends Node3D

# Aplica mejoras visuales en runtime (texturas, detalles, decoracion).

func _ready() -> void:
	_aplicar_texturas_pbr()
	_agregar_detalles_puerta()
	_agregar_decoracion_sala()
	_mejorar_bombillos()
	_agregar_telaranas_y_polvo()
	_agregar_suciedad_y_marcas()

func _aplicar_texturas_pbr() -> void:
	var mat_piso := _mat_pbr("res://assets/textures/Concrete034/Concrete034_1K-JPG_Color.jpg", "res://assets/textures/Concrete034/Concrete034_1K-JPG_NormalGL.jpg", "res://assets/textures/Concrete034/Concrete034_1K-JPG_Roughness.jpg", 2.5)
	var mat_pared := _mat_pbr("res://assets/textures/PaintedPlaster017/PaintedPlaster017_1K-JPG_Color.jpg", "res://assets/textures/PaintedPlaster017/PaintedPlaster017_1K-JPG_NormalGL.jpg", "res://assets/textures/PaintedPlaster017/PaintedPlaster017_1K-JPG_Roughness.jpg", 2.0)
	var mat_techo := _mat_pbr("res://assets/textures/PaintedPlaster017/PaintedPlaster017_1K-JPG_Color.jpg", "res://assets/textures/PaintedPlaster017/PaintedPlaster017_1K-JPG_NormalGL.jpg", "res://assets/textures/PaintedPlaster017/PaintedPlaster017_1K-JPG_Roughness.jpg", 1.8)
	var mat_madera := _mat_pbr("res://assets/textures/Wood049/Wood049_1K-JPG_Color.jpg", "res://assets/textures/Wood049/Wood049_1K-JPG_NormalGL.jpg", "res://assets/textures/Wood049/Wood049_1K-JPG_Roughness.jpg", 1.0)
	var mat_metal := _mat_pbr("res://assets/textures/Metal032/Metal032_1K-JPG_Color.jpg", "res://assets/textures/Metal032/Metal032_1K-JPG_NormalGL.jpg", "res://assets/textures/Metal032/Metal032_1K-JPG_Roughness.jpg", 1.0, true)

	_asignar_material_por_nombre("Suelo", mat_piso)
	_asignar_material_por_nombre("Techo", mat_techo)
	for n in get_children():
		if n is Node3D and String(n.name).begins_with("Pared_"):
			_aplicar_material_en_hijos_mesh(n, mat_pared)
	for nombre in ["MuroExterior_0", "MuroExterior_1", "MuroExterior_2", "SueloExterior", "TechoExterior"]:
		_asignar_material_por_nombre(nombre, mat_pared)
	_asignar_material("PuertaEntrada/MarcoIzq", mat_metal)
	_asignar_material("PuertaEntrada/MarcoDer", mat_metal)
	_asignar_material("PuertaEntrada/MarcoTop", mat_metal)
	_asignar_material("PuertaEntrada/Pivote/Hoja", mat_madera)
	_asignar_material("PuertaEntrada/Pivote/Hoja/Manija", mat_metal)

func _asignar_material(ruta: String, mat: Material) -> void:
	var n = get_node_or_null(ruta)
	if n is MeshInstance3D:
		(n as MeshInstance3D).material_override = mat

func _asignar_material_por_nombre(nombre: String, mat: Material) -> void:
	var n = get_node_or_null(nombre)
	if n == null:
		return
	_aplicar_material_en_hijos_mesh(n, mat)

func _aplicar_material_en_hijos_mesh(n: Node, mat: Material) -> void:
	if n is MeshInstance3D:
		(n as MeshInstance3D).material_override = mat
	for c in n.get_children():
		_aplicar_material_en_hijos_mesh(c, mat)

func _mat_pbr(color_path: String, normal_path: String, rough_path: String, uv_scale: float, metallic: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var col := _tex(color_path)
	var nor := _tex(normal_path)
	var rou := _tex(rough_path)
	if col:
		m.albedo_texture = col
	if nor:
		m.normal_enabled = true
		m.normal_texture = nor
	if rou:
		m.roughness_texture = rou
	m.roughness = 1.0
	m.metallic = 0.2 if metallic else 0.0
	m.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	m.uv1_triplanar = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

func _tex(path: String) -> Texture2D:
	var p := path
	if p.begins_with("res://"):
		if ResourceLoader.exists(p):
			var r = load(p)
			if r is Texture2D:
				return r
		p = ProjectSettings.globalize_path(p)
	if not FileAccess.file_exists(p):
		return null
	var img := Image.new()
	var err := img.load(p)
	if err != OK:
		return null
	return ImageTexture.create_from_image(img)

func _agregar_detalles_puerta() -> void:
	var marco := Node3D.new()
	marco.name = "MarcoEntradaExtra"
	add_child(marco)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.18, 0.14, 0.11, 1)
	mat.roughness = 0.9
	_crear_caja_col(marco, Vector3(-1.75, 1.7, 11.95), Vector3(0.25, 3.4, 0.25), mat)
	_crear_caja_col(marco, Vector3(1.75, 1.7, 11.95), Vector3(0.25, 3.4, 0.25), mat)
	_crear_caja_col(marco, Vector3(0, 3.35, 11.95), Vector3(3.75, 0.25, 0.25), mat)
	var lbl := Label3D.new()
	lbl.text = "SALA 0"
	lbl.position = Vector3(0, 3.7, 11.7)
	lbl.font_size = 42
	lbl.modulate = Color(0.7, 0.65, 0.58, 0.8)
	add_child(lbl)

func _agregar_decoracion_sala() -> void:
	# Decoracion de hogar (con colision). Sala grande.
	_crear_sofa(Vector3(-18, 0, -10), 20.0)
	_crear_sofa(Vector3(18, 0, -46), -25.0)
	_crear_mesa_hogar(Vector3(10, 0, -14), Vector3(1.8, 0.75, 1.0), 0.0)
	_crear_mesa_hogar(Vector3(-28, 0, -52), Vector3(1.6, 0.75, 0.9), 15.0)
	_crear_escritorio(Vector3(30, 0, -12), -90.0)
	_crear_escritorio(Vector3(-30, 0, -62), 90.0)
	_crear_silla_hogar(Vector3(12, 0, -18), -40.0)
	_crear_silla_hogar(Vector3(-10, 0, -5), 25.0)
	_crear_silla_hogar(Vector3(20, 0, 2), -15.0)
	_crear_silla_hogar(Vector3(-20, 0, -34), 70.0)
	_crear_silla_hogar(Vector3(26, 0, -66), 160.0)
	_crear_estante(Vector3(-40.8, 0, -24), 90.0)
	_crear_estante(Vector3(40.8, 0, -50), -90.0)
	_crear_tv(Vector3(-10, 0.75, -14.8), 0.0)
	_crear_tv(Vector3(30, 0.75, -58), 180.0)
	_crear_ropero(Vector3(38, 0, -6), -90.0)
	_crear_ropero(Vector3(-38, 0, -40), 90.0)
	_crear_cama(Vector3(-30, 0, -28), 90.0)
	_crear_cama(Vector3(24, 0, -68), 0.0)
	_crear_ropa_suelta(Vector3(-26, 0.02, -26), 15.0)
	_crear_ropa_suelta(Vector3(-24, 0.02, -30), -30.0)
	_crear_ropa_suelta(Vector3(22, 0.02, -66), 40.0)
	_crear_ropa_suelta(Vector3(6, 0.02, -58), -10.0)
	_crear_caja_hogar(Vector3(6, 0, -8), 0.0)
	_crear_caja_hogar(Vector3(-22, 0, -22), 35.0)
	_crear_caja_hogar(Vector3(2, 0, -62), 15.0)
	_crear_caja_hogar(Vector3(-36, 0, -46), -25.0)

	# Lamparas de piso (con luz)
	for p in [Vector3(-26, 0, -6), Vector3(26, 0, -28), Vector3(-8, 0, -28), Vector3(10, 0, -48)]:
		_crear_lampara_piso(p)

	# Vidrios rotos pequenos
	for g in [
		Vector3(-5, 0.01, -12), Vector3(7.8, 0.01, -24.2), Vector3(-16, 0.01, -2),
		Vector3(15, 0.01, -45), Vector3(28, 0.01, -60), Vector3(-32, 0.01, -66)
	]:
		_crear_vidrio_roto(g)

	_agregar_props_luz_y_pistas_visuales()
	_agregar_deposito_abandonado()

func _agregar_deposito_abandonado() -> void:
	# Muchas mesas/escritorios
	var mesas := [
		Vector3(-34,0,-10), Vector3(-22,0,-14), Vector3(-6,0,-20), Vector3(16,0,-22), Vector3(30,0,-16),
		Vector3(-30,0,-44), Vector3(-14,0,-56), Vector3(8,0,-54), Vector3(24,0,-60), Vector3(34,0,-34),
		Vector3(-36,0,-68), Vector3(0,0,-40), Vector3(20,0,-36), Vector3(-10,0,-72)
	]
	for i in range(mesas.size()):
		var p = mesas[i]
		if i % 2 == 0:
			_crear_escritorio(p, float((i * 37) % 360))
		else:
			_crear_mesa_hogar(p, Vector3(1.4, 0.75, 0.9), float((i * 53) % 360))

	# Sillas desordenadas
	var sillas := [
		Vector3(-32,0,-8), Vector3(-24,0,-16), Vector3(-8,0,-18), Vector3(14,0,-24), Vector3(28,0,-14),
		Vector3(-28,0,-46), Vector3(-12,0,-54), Vector3(10,0,-56), Vector3(22,0,-58), Vector3(32,0,-36),
		Vector3(-34,0,-66), Vector3(2,0,-42), Vector3(18,0,-34), Vector3(-8,0,-70), Vector3(36,0,-52)
	]
	for i in range(sillas.size()):
		_crear_silla_hogar(sillas[i], float((i * 41) % 360))

	# Sabanas / telas tiradas
	var sabanas := [
		Vector3(-20,0.02,-8), Vector3(6,0.02,-16), Vector3(26,0.02,-26), Vector3(-16,0.02,-36),
		Vector3(12,0.02,-44), Vector3(-32,0.02,-56), Vector3(30,0.02,-64), Vector3(-4,0.02,-60),
		Vector3(18,0.02,-70), Vector3(-26,0.02,-72)
	]
	for i in range(sabanas.size()):
		_crear_sabana(sabanas[i], float((i * 29) % 360), Color(0.75 - 0.05*i, 0.74, 0.72, 1))

	# Estantes/cajas apiladas extra (deposito)
	for p in [Vector3(-38,0,-18), Vector3(38,0,-28), Vector3(-38,0,-58), Vector3(38,0,-68), Vector3(-20,0,-2), Vector3(20,0,-74)]:
		_crear_estante(p, 0.0 if p.x < 0 else 0.0)
	for p in [Vector3(-12,0,-28), Vector3(12,0,-28), Vector3(-24,0,-48), Vector3(24,0,-48), Vector3(0,0,-66), Vector3(-34,0,-34), Vector3(34,0,-56)]:
		_crear_caja_hogar(p, randf_range(0,360))

	# Colchones viejos
	for p in [Vector3(-6,0.08,-46), Vector3(16,0.08,-10), Vector3(-28,0.08,-24)]:
		_crear_colchon(p, randf_range(-20,20))

func _crear_sabana(pos: Vector3, rot_y: float, color: Color) -> void:
	var n := _crear_nodo_prop("Sabana", pos, rot_y)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.6, 0.03, 1.1)
	m.mesh = bm
	m.material_override = _mat_color(color, 1.0)
	n.add_child(m)
	var m2 := MeshInstance3D.new()
	var bm2 := BoxMesh.new()
	bm2.size = Vector3(0.7, 0.04, 0.6)
	m2.mesh = bm2
	m2.position = Vector3(0.3, 0.02, -0.1)
	m2.rotation_degrees = Vector3(0, 25, 0)
	m2.material_override = _mat_color(color.darkened(0.08), 1.0)
	n.add_child(m2)

func _crear_colchon(pos: Vector3, rot_y: float) -> void:
	var n := _crear_nodo_prop("Colchon", pos, rot_y)
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.4, 0.18, 2.1)
	base.mesh = bm
	base.material_override = _mat_color(Color(0.52, 0.5, 0.46, 1), 1.0)
	n.add_child(base)
	var col := StaticBody3D.new()
	var sh := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.4, 0.18, 2.1)
	sh.shape = bs
	col.add_child(sh)
	n.add_child(col)

func _agregar_props_luz_y_pistas_visuales() -> void:
	# TVs encendidas con estatica (algunas iluminan zonas clave)
	_crear_tv_estatica(Vector3(-26, 1.0, -18), 90.0, true)
	_crear_tv_estatica(Vector3(34, 1.0, -40), -90.0, false)
	_crear_tv_estatica(Vector3(-6, 1.0, -68), 0.0, true)

	# Telefonos en el piso
	for p in [Vector3(-12, 0.03, -20), Vector3(20, 0.03, -50), Vector3(-30, 0.03, -60), Vector3(6, 0.03, -34)]:
		_crear_telefono_suelo(p, randf_range(0, 360))

	# Papeles / notas sueltas (visuales, no todas pista)
	for p in [Vector3(4, 0.02, -10), Vector3(-18, 0.02, -44), Vector3(30, 0.02, -22), Vector3(-34, 0.02, -58)]:
		_crear_papel_suelo(p, randf_range(0, 360))

	# Interruptores en pared (visuales)
	_crear_interruptor(Vector3(-41.7, 1.3, -18), 90.0)
	_crear_interruptor(Vector3(41.7, 1.3, -44), -90.0)
	_crear_interruptor(Vector3(8, 1.3, -75.7), 0.0)

	# Mas bombillos/luces pequenas (sin hacerlo claro)
	for p in [Vector3(-14, 2.9, -32), Vector3(14, 2.9, -32), Vector3(0, 2.9, -56), Vector3(-28, 2.9, -70), Vector3(28, 2.9, -8)]:
		_crear_bombillo_techo_extra(p, randf() < 0.4) # algunos apuntan a puntos clave
	# Bombillos en techo (centro, lejos de bombillos de pared)
	for p in [Vector3(-8, 3.3, -20), Vector3(8, 3.3, -20), Vector3(0, 3.3, -40), Vector3(-18, 3.3, -48), Vector3(18, 3.3, -48), Vector3(0, 3.3, -68)]:
		_crear_bombillo_techo_extra(p, randf() < 0.35)

func _crear_tv_estatica(pos: Vector3, rot_y: float, ilumina_clave: bool) -> void:
	var n := _crear_nodo_prop("TVEstatica", pos, rot_y)
	var mat_tv := _mat_color(Color(0.08, 0.08, 0.09, 1), 0.5, 0.1)
	var cuerpo := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.0, 0.65, 0.16)
	cuerpo.mesh = bm
	cuerpo.material_override = mat_tv
	n.add_child(cuerpo)
	var pantalla := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.86, 0.5, 0.02)
	pantalla.mesh = sm
	pantalla.position = Vector3(0, 0, 0.085)
	var matp := StandardMaterial3D.new()
	matp.albedo_color = Color(0.6, 0.65, 0.7, 1)
	matp.emission_enabled = true
	matp.emission = Color(0.7, 0.75, 0.9, 1)
	matp.emission_energy_multiplier = 1.5 if ilumina_clave else 0.8
	pantalla.material_override = matp
	n.add_child(pantalla)
	var luz := OmniLight3D.new()
	luz.position = Vector3(0, 0, 0.35)
	luz.light_color = Color(0.7, 0.8, 1.0, 1)
	luz.light_energy = 0.6 if ilumina_clave else 0.25
	luz.omni_range = 5.5 if ilumina_clave else 3.5
	luz.shadow_enabled = false
	n.add_child(luz)

func _crear_telefono_suelo(pos: Vector3, rot_y: float) -> void:
	var n := _crear_nodo_prop("Telefono", pos, rot_y)
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.16, 0.03, 0.28)
	base.mesh = bm
	var mat := _mat_color(Color(0.08, 0.08, 0.09, 1), 0.4, 0.1)
	base.material_override = mat
	n.add_child(base)
	var pantalla := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.12, 0.01, 0.2)
	pantalla.mesh = sm
	pantalla.position = Vector3(0, 0.02, 0)
	var matp := StandardMaterial3D.new()
	matp.albedo_color = Color(0.1, 0.3, 0.4, 1)
	matp.emission_enabled = true
	matp.emission = Color(0.2, 0.8, 1.0, 1)
	matp.emission_energy_multiplier = 0.5
	pantalla.material_override = matp
	n.add_child(pantalla)

func _crear_papel_suelo(pos: Vector3, rot_y: float) -> void:
	var n := _crear_nodo_prop("Papel", pos, rot_y)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.28, 0.01, 0.2)
	m.mesh = bm
	m.material_override = _mat_color(Color(0.75, 0.72, 0.65, 1), 1.0)
	n.add_child(m)

func _crear_interruptor(pos: Vector3, rot_y: float) -> void:
	var n := _crear_nodo_prop("Interruptor", pos, rot_y)
	var placa := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.12, 0.18, 0.03)
	placa.mesh = bm
	placa.material_override = _mat_color(Color(0.8, 0.78, 0.72, 1), 0.7)
	n.add_child(placa)
	var boton := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(0.04, 0.06, 0.03)
	boton.mesh = bb
	boton.position = Vector3(0, 0, 0.02)
	boton.material_override = _mat_color(Color(0.9, 0.85, 0.7, 1), 0.5)
	n.add_child(boton)

func _crear_bombillo_techo_extra(pos: Vector3, clave: bool) -> void:
	var n := _crear_nodo_prop("BombilloExtra", pos, 0.0)
	var bulb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.08
	sm.height = 0.16
	bulb.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.95, 0.8, 1)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.9, 0.7, 1)
	mat.emission_energy_multiplier = 0.8
	bulb.material_override = mat
	n.add_child(bulb)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.86, 0.62, 1)
	luz.light_energy = 0.45 if clave else 0.22
	luz.omni_range = 7.0 if clave else 4.5
	luz.shadow_enabled = false
	n.add_child(luz)

func _crear_nodo_prop(nombre: String, pos: Vector3, rot_y: float = 0.0) -> Node3D:
	var n := Node3D.new()
	n.name = nombre
	n.position = pos
	n.rotation_degrees = Vector3(0, rot_y, 0)
	add_child(n)
	return n

func _crear_caja_col(padre: Node3D, pos: Vector3, tam: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, con_colision: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot
	mi.material_override = mat
	padre.add_child(mi)
	if con_colision:
		var sb := StaticBody3D.new()
		sb.position = pos
		sb.rotation_degrees = rot
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = tam
		col.shape = sh
		sb.add_child(col)
		padre.add_child(sb)
	return mi

func _mat_color(color: Color, rug: float = 0.85, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rug
	m.metallic = metal
	return m

func _crear_sofa(pos: Vector3, rot_y: float) -> void:
	var n := _crear_nodo_prop("Sofa", pos, rot_y)
	var tela := _mat_color(Color(0.28, 0.27, 0.30, 1), 0.95)
	var madera := _mat_color(Color(0.22, 0.16, 0.11, 1), 0.9)
	_crear_caja_col(n, Vector3(0, 0.25, 0), Vector3(2.2, 0.5, 0.9), tela)
	_crear_caja_col(n, Vector3(0, 0.7, -0.35), Vector3(2.2, 0.8, 0.2), tela)
	_crear_caja_col(n, Vector3(-1.0, 0.55, 0), Vector3(0.2, 0.6, 0.9), tela)
	_crear_caja_col(n, Vector3(1.0, 0.55, 0), Vector3(0.2, 0.6, 0.9), tela)
	_crear_caja_col(n, Vector3(0, 0.05, 0), Vector3(2.1, 0.1, 0.85), madera)

func _crear_mesa_hogar(pos: Vector3, tam: Vector3, rot_y: float) -> void:
	var n := _crear_nodo_prop("MesaHogar", pos, rot_y)
	var madera := _mat_color(Color(0.38, 0.25, 0.15, 1), 0.9)
	_crear_caja_col(n, Vector3(0, tam.y, 0), Vector3(tam.x, 0.08, tam.z), madera)
	for p in [Vector3(-tam.x*0.45, tam.y*0.5, -tam.z*0.42), Vector3(tam.x*0.45, tam.y*0.5, -tam.z*0.42), Vector3(-tam.x*0.45, tam.y*0.5, tam.z*0.42), Vector3(tam.x*0.45, tam.y*0.5, tam.z*0.42)]:
		_crear_caja_col(n, p, Vector3(0.08, tam.y, 0.08), madera)

func _crear_escritorio(pos: Vector3, rot_y: float) -> void:
	var n := _crear_nodo_prop("Escritorio", pos, rot_y)
	var madera := _mat_color(Color(0.34, 0.22, 0.14, 1), 0.9)
	var metal := _mat_color(Color(0.35, 0.35, 0.37, 1), 0.5, 0.3)
	_crear_caja_col(n, Vector3(0, 0.75, 0), Vector3(1.6, 0.08, 0.8), madera)
	_crear_caja_col(n, Vector3(-0.72, 0.38, 0), Vector3(0.08, 0.75, 0.75), madera)
	_crear_caja_col(n, Vector3(0.72, 0.38, 0), Vector3(0.08, 0.75, 0.75), madera)
	_crear_caja_col(n, Vector3(0, 0.38, -0.34), Vector3(1.4, 0.7, 0.06), madera)
	# cajonera
	_crear_caja_col(n, Vector3(0.45, 0.25, 0.0), Vector3(0.45, 0.45, 0.7), madera)
	_crear_caja_col(n, Vector3(0.45, 0.38, 0.36), Vector3(0.35, 0.03, 0.02), metal, Vector3.ZERO, false)
	_crear_caja_col(n, Vector3(0.45, 0.18, 0.36), Vector3(0.35, 0.03, 0.02), metal, Vector3.ZERO, false)

func _crear_silla_hogar(pos: Vector3, rot_y: float) -> void:
	var n := _crear_nodo_prop("SillaHogar", pos, rot_y)
	var mat := _mat_color(Color(0.30, 0.21, 0.14, 1), 0.92)
	_crear_caja_col(n, Vector3(0, 0.45, 0), Vector3(0.52, 0.07, 0.52), mat)
	_crear_caja_col(n, Vector3(0, 0.82, -0.22), Vector3(0.52, 0.7, 0.07), mat)
	for p in [Vector3(-0.2,0.22,-0.2), Vector3(0.2,0.22,-0.2), Vector3(-0.2,0.22,0.2), Vector3(0.2,0.22,0.2)]:
		_crear_caja_col(n, p, Vector3(0.06, 0.44, 0.06), mat)

func _crear_estante(pos: Vector3, rot_y: float) -> void:
	var n := _crear_nodo_prop("Estante", pos, rot_y)
	var madera := _mat_color(Color(0.32, 0.22, 0.14, 1), 0.9)
	_crear_caja_col(n, Vector3(0, 1.0, 0), Vector3(1.4, 2.0, 0.35), madera)
	# libros/cajas decorativas sin colision extra
	for i in range(4):
		_crear_caja_col(n, Vector3(-0.45 + i*0.3, 1.45, 0.05), Vector3(0.18, 0.28, 0.2), _mat_color(Color(0.25+0.1*i, 0.15, 0.12, 1), 0.9), Vector3.ZERO, false)
	for i in range(3):
		_crear_caja_col(n, Vector3(-0.3 + i*0.3, 0.85, 0.05), Vector3(0.2, 0.22, 0.2), _mat_color(Color(0.15, 0.2+0.1*i, 0.25, 1), 0.9), Vector3.ZERO, false)

func _crear_tv(pos: Vector3, rot_y: float) -> void:
	var n := _crear_nodo_prop("TV", pos, rot_y)
	var plastico := _mat_color(Color(0.08, 0.08, 0.09, 1), 0.4, 0.1)
	var pantalla := _mat_color(Color(0.05, 0.08, 0.12, 1), 0.15, 0.0)
	pantalla.emission_enabled = true
	pantalla.emission = Color(0.05, 0.1, 0.16, 1)
	pantalla.emission_energy_multiplier = 0.3
	_crear_caja_col(n, Vector3(0, 0.0, 0), Vector3(1.2, 0.7, 0.08), plastico)
	_crear_caja_col(n, Vector3(0, 0.0, 0.045), Vector3(1.05, 0.58, 0.02), pantalla, Vector3.ZERO, false)
	_crear_caja_col(n, Vector3(0, -0.45, 0), Vector3(0.15, 0.2, 0.12), plastico)
	_crear_caja_col(n, Vector3(0, -0.55, 0), Vector3(0.5, 0.04, 0.25), plastico)

func _crear_ropero(pos: Vector3, rot_y: float) -> void:
	var n := _crear_nodo_prop("Ropero", pos, rot_y)
	var madera := _mat_color(Color(0.33, 0.24, 0.16, 1), 0.92)
	var metal := _mat_color(Color(0.45, 0.42, 0.38, 1), 0.4, 0.4)
	_crear_caja_col(n, Vector3(0, 1.1, 0), Vector3(1.4, 2.2, 0.7), madera)
	_crear_caja_col(n, Vector3(-0.02, 1.1, 0.36), Vector3(0.62, 2.0, 0.02), _mat_color(Color(0.36, 0.26, 0.18, 1), 0.95), Vector3.ZERO, false)
	_crear_caja_col(n, Vector3(0.64, 1.1, 0.36), Vector3(0.62, 2.0, 0.02), _mat_color(Color(0.36, 0.26, 0.18, 1), 0.95), Vector3.ZERO, false)
	_crear_caja_col(n, Vector3(-0.08, 1.1, 0.38), Vector3(0.03, 0.2, 0.02), metal, Vector3.ZERO, false)
	_crear_caja_col(n, Vector3(0.08, 1.1, 0.38), Vector3(0.03, 0.2, 0.02), metal, Vector3.ZERO, false)

func _crear_cama(pos: Vector3, rot_y: float) -> void:
	var n := _crear_nodo_prop("Cama", pos, rot_y)
	var madera := _mat_color(Color(0.28, 0.2, 0.13, 1), 0.9)
	var tela := _mat_color(Color(0.55, 0.55, 0.58, 1), 0.95)
	var almohada := _mat_color(Color(0.82, 0.82, 0.8, 1), 0.95)
	_crear_caja_col(n, Vector3(0, 0.25, 0), Vector3(1.6, 0.3, 2.4), madera)
	_crear_caja_col(n, Vector3(0, 0.5, 0), Vector3(1.5, 0.2, 2.2), tela)
	_crear_caja_col(n, Vector3(0, 0.85, -1.0), Vector3(1.6, 0.9, 0.12), madera)
	_crear_caja_col(n, Vector3(0, 0.65, -0.8), Vector3(0.7, 0.12, 0.35), almohada, Vector3.ZERO, false)

func _crear_ropa_suelta(pos: Vector3, rot_y: float) -> void:
	var n := _crear_nodo_prop("Ropa", pos, rot_y)
	var colores = [Color(0.35,0.18,0.18,1), Color(0.18,0.24,0.35,1), Color(0.28,0.28,0.22,1)]
	for i in range(3):
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.45 - i*0.05, 0.02, 0.35 - i*0.03)
		mi.mesh = bm
		mi.position = Vector3(i*0.05, 0.01 + i*0.015, i*0.03)
		mi.rotation_degrees = Vector3(0, i * 25.0, 0)
		mi.material_override = _mat_color(colores[i % colores.size()], 1.0)
		n.add_child(mi)

func _crear_caja_hogar(pos: Vector3, rot_y: float) -> void:
	var n := _crear_nodo_prop("CajaHogar", pos, rot_y)
	var mat := _mat_color(Color(0.36, 0.25, 0.16, 1), 0.95)
	_crear_caja_col(n, Vector3(0, 0.25, 0), Vector3(0.8, 0.5, 0.8), mat)
	_crear_caja_col(n, Vector3(0.32, 0.52, 0.08), Vector3(0.7, 0.05, 0.5), mat, Vector3(0, 18, 20))

func _crear_lampara_piso(pos: Vector3) -> void:
	var n := _crear_nodo_prop("LamparaPiso", pos, 0.0)
	var mat_metal := _mat_color(Color(0.22, 0.22, 0.24, 1), 0.35, 0.7)
	_crear_caja_col(n, Vector3(0, 0.08, 0), Vector3(0.28, 0.16, 0.28), mat_metal)
	var poste := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.03
	cm.bottom_radius = 0.04
	cm.height = 1.2
	poste.mesh = cm
	poste.position = Vector3(0, 0.76, 0)
	poste.material_override = mat_metal
	n.add_child(poste)
	var col_poste := StaticBody3D.new()
	col_poste.position = Vector3(0, 0.76, 0)
	var csh := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.08
	cyl.height = 1.2
	csh.shape = cyl
	col_poste.add_child(csh)
	n.add_child(col_poste)
	var pant := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.12
	pm.bottom_radius = 0.24
	pm.height = 0.28
	pant.mesh = pm
	pant.position = Vector3(0, 1.45, 0)
	var mat_p := StandardMaterial3D.new()
	mat_p.albedo_color = Color(0.9, 0.84, 0.68, 1)
	mat_p.emission_enabled = true
	mat_p.emission = Color(1.0, 0.85, 0.55, 1)
	mat_p.emission_energy_multiplier = 0.2
	pant.material_override = mat_p
	n.add_child(pant)
	var luz := OmniLight3D.new()
	luz.position = Vector3(0, 1.4, 0)
	luz.light_color = Color(1.0, 0.82, 0.55, 1)
	luz.light_energy = 0.35
	luz.omni_range = 4.5
	luz.shadow_enabled = false
	n.add_child(luz)

func _crear_vidrio_roto(pos: Vector3) -> void:
	var n := _crear_nodo_prop("Vidrios", pos, randf_range(0, 360))
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.7, 0.85, 0.9, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.05
	mat.metallic = 0.1
	for i in range(4):
		var shard := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(randf_range(0.08, 0.22), 0.01, randf_range(0.02, 0.06))
		shard.mesh = bm
		shard.position = Vector3(randf_range(-0.18, 0.18), 0.0, randf_range(-0.18, 0.18))
		shard.rotation_degrees = Vector3(randf_range(-8, 8), randf_range(0, 180), randf_range(-8, 8))
		shard.material_override = mat
		n.add_child(shard)

func _mejorar_bombillos() -> void:
	# Ajusta bombillos: mejorar forma/modelo y orientar a la pared mas cercana sin moverlos de sitio.
	for n in get_children():
		if not (n is Node3D):
			continue
		var nd := n as Node3D
		if not String(nd.name).begins_with("Bombillo_"):
			continue
		var p := nd.position
		var dist_izq := absf(p.x - (-42.0))
		var dist_der := absf(p.x - 42.0)
		var dist_fondo := absf(p.z - (-76.0))
		var dist_frente := absf(p.z - 12.0)
		var min_dist := minf(dist_izq, minf(dist_der, minf(dist_fondo, dist_frente)))
		p.y = 2.8
		nd.position = p

		var amp := nd.get_node_or_null("Ampolleta") as MeshInstance3D
		if amp:
			var sm := SphereMesh.new()
			sm.radius = 0.1
			sm.height = 0.22
			amp.mesh = sm
			amp.position = Vector3(0, -0.08, 0)
		var socket := nd.get_node_or_null("Socket") as MeshInstance3D
		if socket:
			var bm := BoxMesh.new()
			bm.size = Vector3(0.14, 0.08, 0.14)
			socket.mesh = bm
			socket.position = Vector3(0, 0.04, 0)
		if nd.get_node_or_null("BrazoPared") == null:
			var brazo := MeshInstance3D.new()
			brazo.name = "BrazoPared"
			var cm := CylinderMesh.new()
			cm.top_radius = 0.02
			cm.bottom_radius = 0.02
			cm.height = 0.18
			brazo.mesh = cm
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.2, 0.2, 0.2, 1)
			mat.metallic = 0.6
			mat.roughness = 0.4
			brazo.material_override = mat
			nd.add_child(brazo)
		var brazo_n := nd.get_node_or_null("BrazoPared") as MeshInstance3D
		if brazo_n:
			if min_dist == dist_izq:
				brazo_n.rotation_degrees = Vector3(0, 0, 90)
				brazo_n.position = Vector3(-0.12, 0.04, 0)
			elif min_dist == dist_der:
				brazo_n.rotation_degrees = Vector3(0, 0, 90)
				brazo_n.position = Vector3(0.12, 0.04, 0)
			elif min_dist == dist_fondo:
				brazo_n.rotation_degrees = Vector3(90, 0, 0)
				brazo_n.position = Vector3(0, 0.04, -0.12)
			else:
				brazo_n.rotation_degrees = Vector3(90, 0, 0)
				brazo_n.position = Vector3(0, 0.04, 0.12)
		var luz := nd.get_node_or_null("Luz") as OmniLight3D
		if luz:
			luz.position = Vector3(0, -0.15, 0)
		# Modelo visual de antorcha montada (KayKit CC0) si existe
		if nd.get_node_or_null("ModeloTorch") == null:
			var ruta := "res://assets/models/kaykit/torch_mounted.gltf.glb"
			var inst := _cargar_modelo(ruta)
			if inst:
				inst.name = "ModeloTorch"
				inst.scale = Vector3(0.7, 0.7, 0.7)
				inst.position = Vector3(0, -0.55, 0)
				if min_dist == dist_izq:
					inst.rotation_degrees = Vector3(0, 90, 0)
				elif min_dist == dist_der:
					inst.rotation_degrees = Vector3(0, -90, 0)
				elif min_dist == dist_fondo:
					inst.rotation_degrees = Vector3(0, 0, 0)
				else:
					inst.rotation_degrees = Vector3(0, 180, 0)
				nd.add_child(inst)

func _cargar_modelo(ruta: String) -> Node3D:
	var res = null
	if ResourceLoader.exists(ruta):
		res = load(ruta)
		if res is PackedScene:
			return (res as PackedScene).instantiate() as Node3D
	# Fallback GLTF runtime
	var abs_path := ProjectSettings.globalize_path(ruta)
	if not FileAccess.file_exists(abs_path):
		return null
	var gltf := GLTFDocument.new()
	var state := GLTFState.new()
	var err := gltf.append_from_file(abs_path, state)
	if err != OK:
		return null
	var scene := gltf.generate_scene(state)
	return scene as Node3D

func _agregar_telaranas_y_polvo() -> void:
	var tex_tela := _crear_textura_telarania()
	var mat_tela := StandardMaterial3D.new()
	mat_tela.albedo_texture = tex_tela
	mat_tela.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_tela.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_tela.roughness = 1.0
	mat_tela.emission_enabled = true
	mat_tela.emission = Color(0.85, 0.85, 0.85, 1)
	mat_tela.emission_energy_multiplier = 0.12

	var telas := [
		{"pos": Vector3(-40.8, 3.3, -75.2), "rot": Vector3(0, 35, 0), "s": Vector2(3.2, 2.4)},
		{"pos": Vector3(40.8, 3.2, -75.2), "rot": Vector3(0, -35, 0), "s": Vector2(3.0, 2.2)},
		{"pos": Vector3(-40.8, 3.1, 11.0), "rot": Vector3(0, 45, 0), "s": Vector2(2.6, 2.0)},
		{"pos": Vector3(40.8, 3.2, 11.0), "rot": Vector3(0, -45, 0), "s": Vector2(2.6, 1.9)},
		{"pos": Vector3(-5.6, 3.4, 24.2), "rot": Vector3(0, 25, 0), "s": Vector2(2.0, 1.5)},
		{"pos": Vector3(5.6, 3.4, 24.2), "rot": Vector3(0, -25, 0), "s": Vector2(2.0, 1.5)},
		{"pos": Vector3(-40.8, 3.0, -40.0), "rot": Vector3(0, 90, 0), "s": Vector2(2.8, 1.8)},
		{"pos": Vector3(40.8, 3.0, -20.0), "rot": Vector3(0, -90, 0), "s": Vector2(2.8, 1.8)},
		{"pos": Vector3(-40.8, 2.8, -58.0), "rot": Vector3(0, 90, 0), "s": Vector2(2.4, 1.6)},
		{"pos": Vector3(40.8, 2.8, -50.0), "rot": Vector3(0, -90, 0), "s": Vector2(2.4, 1.6)},
		{"pos": Vector3(-6.0, 3.2, 14.0), "rot": Vector3(0, 45, 0), "s": Vector2(1.8, 1.3)},
		{"pos": Vector3(6.0, 3.2, 20.0), "rot": Vector3(0, -45, 0), "s": Vector2(1.8, 1.3)},
		{"pos": Vector3(-20.0, 3.4, -76.0), "rot": Vector3(0, 20, 0), "s": Vector2(2.2, 1.6)},
		{"pos": Vector3(18.0, 3.4, -76.0), "rot": Vector3(0, -20, 0), "s": Vector2(2.2, 1.6)},
	]
	for t in telas:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = t["s"]
		mi.mesh = q
		mi.position = t["pos"]
		mi.rotation_degrees = t["rot"]
		mi.material_override = mat_tela
		add_child(mi)

	# Niebla de polvo como partículas (antes eran quads estáticos).
	var niebla := GPUParticles3D.new()
	niebla.name = "NieblaPolvo"
	niebla.amount = 60
	niebla.lifetime = 16.0
	niebla.preprocess = 8.0
	niebla.emitting = true
	niebla.visibility_aabb = AABB(Vector3(-44, -1, -78), Vector3(88, 10, 104))
	var pmn := ParticleProcessMaterial.new()
	pmn.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmn.emission_box_extents = Vector3(36, 2.0, 44)
	pmn.direction = Vector3(0, 0.08, 0)
	pmn.spread = 40.0
	pmn.initial_velocity_min = 0.08
	pmn.initial_velocity_max = 0.28
	pmn.gravity = Vector3(0, 0.004, 0)
	pmn.scale_min = 4.0
	pmn.scale_max = 10.0
	pmn.turbulence_enabled = true
	pmn.turbulence_noise_strength = 0.4
	pmn.turbulence_noise_scale = 6.0
	var grad := Gradient.new()
	grad.set_color(0, Color(1,1,1,0))
	grad.set_color(1, Color(1,1,1,0))
	grad.add_point(0.25, Color(1,1,1,1))
	grad.add_point(0.7, Color(1,1,1,1))
	var grad_tex := GradientTexture1D.new()
	grad_tex.gradient = grad
	pmn.color_ramp = grad_tex
	niebla.process_material = pmn
	var qn := QuadMesh.new()
	qn.size = Vector2(1, 1)
	niebla.draw_pass_1 = qn
	var mat_niebla := StandardMaterial3D.new()
	mat_niebla.albedo_texture = _crear_textura_niebla()
	mat_niebla.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_niebla.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat_niebla.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_niebla.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_niebla.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat_niebla.vertex_color_use_as_albedo = true
	mat_niebla.albedo_color = Color(0.75, 0.72, 0.66, 0.05)
	niebla.material_override = mat_niebla
	add_child(niebla)

	var polvo := GPUParticles3D.new()
	polvo.name = "PolvoAmbiente"
	polvo.amount = 220
	polvo.lifetime = 8.0
	polvo.preprocess = 4.0
	polvo.emitting = true
	polvo.visibility_aabb = AABB(Vector3(-42, -1, -77), Vector3(84, 8, 92))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(28, 2.2, 30)
	pm.direction = Vector3(0, 0.1, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.02
	pm.initial_velocity_max = 0.08
	pm.gravity = Vector3(0, -0.01, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.35
	pm.turbulence_noise_scale = 4.0
	pm.scale_min = 0.03
	pm.scale_max = 0.1
	polvo.process_material = pm
	var pmesh := SphereMesh.new()
	pmesh.radius = 0.02
	pmesh.height = 0.04
	polvo.draw_pass_1 = pmesh
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.85, 0.82, 0.75, 0.22)
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.emission_enabled = true
	pmat.emission = Color(0.8, 0.78, 0.7, 1)
	pmat.emission_energy_multiplier = 0.1
	polvo.material_override = pmat
	add_child(polvo)

func _crear_textura_niebla() -> Texture2D:
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0,0,0,0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 555
	for y in range(size):
		for x in range(size):
			var d := Vector2(x,y).distance_to(Vector2(size*0.5, size*0.5)) / (size*0.5)
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a * rng.randf_range(0.35, 0.75)
			img.set_pixel(x, y, Color(1,1,1, a))
	return ImageTexture.create_from_image(img)

func _tex_decal_escritura() -> Texture2D:
	var size := 192
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0,0,0,0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	# Trazos caóticos tipo escritura ilegible.
	var y := rng.randf_range(20, 60)
	while y < size - 20:
		var x := rng.randf_range(8, 30)
		while x < size - 14:
			var tramo := rng.randf_range(3, 14)
			var fase := rng.randf_range(0, TAU)
			var amp := rng.randf_range(2, 9)
			for s in range(int(tramo)):
				var px := int(x + s)
				var py := int(y + sin(fase + s * 0.7) * amp * 0.2)
				if px >= 0 and px < size and py >= 0 and py < size:
					var c := img.get_pixel(px, py)
					c = Color(0.02, 0.02, 0.02, clampf(c.a + rng.randf_range(0.25, 0.6), 0.0, 0.75))
					img.set_pixel(px, py, c)
			x += tramo + rng.randf_range(2, 8)
		y += rng.randf_range(14, 26)
	return ImageTexture.create_from_image(img)

func _crear_textura_telarania() -> Texture2D:
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0,0,0,0))
	var center := Vector2(size*0.1, size*0.1)
	for i in range(18):
		var a := float(i) / 18.0 * PI * 0.5
		var dir := Vector2(cos(a), sin(a))
		for t in range(size):
			var p := center + dir * float(t)
			if p.x >= 0 and p.x < size and p.y >= 0 and p.y < size:
				var alpha := clampf(0.35 - float(t)/size * 0.35, 0.0, 0.35)
				var c := img.get_pixel(int(p.x), int(p.y))
				c.a = maxf(c.a, alpha)
				img.set_pixel(int(p.x), int(p.y), c)
	for r in range(10, size, 14):
		for i in range(80):
			var a := float(i) / 80.0 * PI * 0.5
			var p := center + Vector2(cos(a), sin(a)) * float(r)
			if p.x >= 0 and p.x < size and p.y >= 0 and p.y < size:
				var c := img.get_pixel(int(p.x), int(p.y))
				c.a = maxf(c.a, 0.18)
				img.set_pixel(int(p.x), int(p.y), c)
	return ImageTexture.create_from_image(img)


func _agregar_suciedad_y_marcas() -> void:
	var tex_sangre := _tex_decal_sangre()
	var tex_mancha := _tex_decal_mancha()
	var tex_rayas := _tex_decal_rayas()
	var tex_dibujo := _tex_decal_dibujo()
	var tex_crack := _tex_decal_grieta()
	var tex_sucio := _tex_decal_sucio_piso()
	var tex_rasgon := _tex_decal_rasgadura()
	var tex_escritura := _tex_decal_escritura()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1337

	# Paredes laterales de la sala (más sucio, sangre, grietas, rasgaduras).
	for i in range(54):
		var z := rng.randf_range(-74.0, 10.0)
		var y := rng.randf_range(0.4, 3.4)
		var lado := -1.0 if i % 2 == 0 else 1.0
		var x := 41.35 * lado
		var rot := Vector3(0, 90 * -lado, rng.randf_range(-10, 10))
		_colocar_decal(Vector3(x, y, z), rot, Vector2(rng.randf_range(0.8,2.4), rng.randf_range(0.4,1.7)), tex_mancha, rng.randf_range(0.5,0.85))
		if i % 2 == 0:
			_colocar_decal(Vector3(x, rng.randf_range(0.3,2.4), rng.randf_range(-72,9)), rot, Vector2(rng.randf_range(0.4,1.2), rng.randf_range(0.4,1.6)), tex_sangre, rng.randf_range(0.55,0.85))
		if i % 3 == 0:
			_colocar_decal(Vector3(x, rng.randf_range(0.7,3.0), rng.randf_range(-72,9)), rot, Vector2(rng.randf_range(0.8,2.1), rng.randf_range(0.5,1.5)), tex_rayas, rng.randf_range(0.4,0.7))
		if i % 4 == 0:
			_colocar_decal(Vector3(x, rng.randf_range(0.9,2.8), rng.randf_range(-72,9)), rot, Vector2(rng.randf_range(0.5,1.4), rng.randf_range(0.5,1.4)), tex_dibujo, rng.randf_range(0.4,0.65))
		if i % 5 == 0:
			_colocar_decal(Vector3(x, rng.randf_range(0.5,3.2), rng.randf_range(-72,9)), rot, Vector2(rng.randf_range(0.7,1.8), rng.randf_range(0.7,1.8)), tex_crack, rng.randf_range(0.45,0.7))
		if i % 6 == 0:
			_colocar_decal(Vector3(x, rng.randf_range(1.0,2.6), rng.randf_range(-72,9)), rot, Vector2(rng.randf_range(0.5,1.3), rng.randf_range(0.4,1.1)), tex_rasgon, rng.randf_range(0.5,0.75))

	# Pared fondo y frente.
	for i in range(34):
		var x := rng.randf_range(-38.0, 38.0)
		var y := rng.randf_range(0.4, 3.4)
		var z := -75.3 if i % 2 == 0 else 24.3
		var rot := Vector3(0, 0 if z < 0 else 180, rng.randf_range(-8,8))
		_colocar_decal(Vector3(x, y, z), rot, Vector2(rng.randf_range(0.7,2.0), rng.randf_range(0.4,1.5)), tex_mancha, rng.randf_range(0.5,0.8))
		if i % 2 == 0:
			_colocar_decal(Vector3(x, rng.randf_range(0.3,1.8), z), rot, Vector2(rng.randf_range(0.4,1.1), rng.randf_range(0.4,1.4)), tex_sangre, rng.randf_range(0.55,0.85))
		if i % 3 == 0:
			_colocar_decal(Vector3(x, rng.randf_range(1.0,2.8), z), rot, Vector2(rng.randf_range(0.7,1.6), rng.randf_range(0.5,1.2)), tex_dibujo, rng.randf_range(0.4,0.6))
		if i % 4 == 0:
			_colocar_decal(Vector3(x, rng.randf_range(0.5,3.0), z), rot, Vector2(rng.randf_range(0.7,1.8), rng.randf_range(0.7,1.8)), tex_crack, rng.randf_range(0.45,0.7))

	# Paredes del lobby / pasillo de entrada.
	for i in range(16):
		var z := rng.randf_range(12.5, 24.0)
		var y := rng.randf_range(0.4, 3.2)
		var lado := -1.0 if i % 2 == 0 else 1.0
		var x := 6.35 * lado
		var rot := Vector3(0, 90 * -lado, rng.randf_range(-8,8))
		_colocar_decal(Vector3(x, y, z), rot, Vector2(rng.randf_range(0.6,1.8), rng.randf_range(0.4,1.2)), tex_mancha, rng.randf_range(0.45,0.7))
		if i % 2 == 0:
			_colocar_decal(Vector3(x, rng.randf_range(0.4,2.4), rng.randf_range(13,23)), rot, Vector2(rng.randf_range(0.5,1.4), rng.randf_range(0.5,1.5)), tex_rayas, rng.randf_range(0.35,0.6))
		if i % 3 == 0:
			_colocar_decal(Vector3(x, rng.randf_range(0.8,2.6), rng.randf_range(13,23)), rot, Vector2(rng.randf_range(0.4,1.0), rng.randf_range(0.4,1.1)), tex_sangre, rng.randf_range(0.45,0.7))

	# Escrituras ilegibles gigantes en las paredes laterales y del fondo.
	for i in range(14):
		var z := rng.randf_range(-70.0, 8.0)
		var lado := -1.0 if i % 2 == 0 else 1.0
		var x := 41.2 * lado
		var rot := Vector3(0, 90 * -lado, rng.randf_range(-6, 6))
		_colocar_decal(Vector3(x, rng.randf_range(0.8, 2.8), z), rot, Vector2(rng.randf_range(3.0, 6.0), rng.randf_range(2.0, 4.0)), tex_escritura, rng.randf_range(0.3, 0.5))
	for i in range(6):
		var x2 := rng.randf_range(-30.0, 30.0)
		var z2 := -75.2 if i % 2 == 0 else 24.2
		var rot2 := Vector3(0, 0 if z2 < 0 else 180, rng.randf_range(-5, 5))
		_colocar_decal(Vector3(x2, rng.randf_range(1.0, 2.8), z2), rot2, Vector2(rng.randf_range(3.0, 5.5), rng.randf_range(2.0, 3.5)), tex_escritura, rng.randf_range(0.28, 0.45))

	# Piso sucio / cuarteado.
	for i in range(52):
		var pos := Vector3(rng.randf_range(-36,36), 0.02, rng.randf_range(-72, 8))
		_colocar_decal(pos, Vector3(-90, rng.randf_range(0,360), 0), Vector2(rng.randf_range(1.4,3.6), rng.randf_range(1.4,3.6)), tex_sucio, rng.randf_range(0.35,0.6))
		if i % 2 == 0:
			var pos2 := Vector3(rng.randf_range(-36,36), 0.021, rng.randf_range(-72, 8))
			_colocar_decal(pos2, Vector3(-90, rng.randf_range(0,360), 0), Vector2(rng.randf_range(1.0,2.6), rng.randf_range(0.3,0.8)), tex_crack, rng.randf_range(0.5,0.75))
		if i % 5 == 0:
			var pos3 := Vector3(rng.randf_range(-36,36), 0.022, rng.randf_range(-72, 8))
			_colocar_decal(pos3, Vector3(-90, rng.randf_range(0,360), 0), Vector2(rng.randf_range(0.6,1.6), rng.randf_range(0.6,1.6)), tex_rasgon, rng.randf_range(0.4,0.6))

	# Sangre en piso.
	for i in range(22):
		var pos := Vector3(rng.randf_range(-30,30), 0.023, rng.randf_range(-68, 4))
		_colocar_decal(pos, Vector3(-90, rng.randf_range(0,360), 0), Vector2(rng.randf_range(0.5,1.3), rng.randf_range(0.6,1.8)), tex_sangre, rng.randf_range(0.45,0.7))

func _colocar_decal(pos: Vector3, rot_deg: Vector3, size: Vector2, tex: Texture2D, alpha: float) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.position = pos
	mi.rotation_degrees = rot_deg
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1,1,1,alpha)
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	add_child(mi)

func _tex_decal_sangre() -> Texture2D:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(0,0,0,0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 101
	for i in range(9):
		var c := Vector2(rng.randf_range(30, 98), rng.randf_range(25, 100))
		var r := rng.randf_range(8, 24)
		for y in range(128):
			for x in range(128):
				var d := Vector2(x,y).distance_to(c)
				if d < r:
					var a := (1.0 - d / r) * rng.randf_range(0.25, 0.55)
					var col := img.get_pixel(x,y)
					col = Color(0.28, 0.02, 0.02, clampf(col.a + a, 0.0, 0.8))
					img.set_pixel(x,y,col)
	for i in range(4):
		var x0 := int(rng.randf_range(35, 95))
		var y0 := int(rng.randf_range(50, 75))
		var leny := int(rng.randf_range(10, 40))
		for y in range(y0, min(127, y0+leny)):
			for x in range(max(0,x0-2), min(127,x0+3)):
				var col := img.get_pixel(x,y)
				col.a = clampf(col.a + 0.12, 0.0, 0.7)
				col.r = 0.25; col.g = 0.02; col.b = 0.02
				img.set_pixel(x,y,col)
	return ImageTexture.create_from_image(img)

func _tex_decal_rasgadura() -> Texture2D:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(0,0,0,0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for i in range(7):
		var x := rng.randf_range(20, 108)
		var y := rng.randf_range(20, 108)
		var largo := rng.randf_range(18, 55)
		var ang := rng.randf_range(-0.7, 0.7)
		for s in range(int(largo)):
			var px := int(x + cos(ang) * s)
			var py := int(y + sin(ang) * s)
			if px >= 0 and px < 128 and py >= 0 and py < 128:
				var col := img.get_pixel(px, py)
				col = Color(0.05, 0.04, 0.035, clampf(col.a + rng.randf_range(0.15, 0.4), 0.0, 0.6))
				img.set_pixel(px, py, col)
		if rng.randf() < 0.6:
			var px2 := int(x + cos(ang) * largo * 0.5)
			var py2 := int(y + sin(ang) * largo * 0.5)
			for k in range(int(rng.randf_range(4, 12))):
				var rx := px2 + int(rng.randf_range(-6, 6))
				var ry := py2 + int(rng.randf_range(-6, 6))
				if rx >= 0 and rx < 128 and ry >= 0 and ry < 128:
					var c2 := img.get_pixel(rx, ry)
					img.set_pixel(rx, ry, Color(0.06, 0.05, 0.04, clampf(c2.a + 0.2, 0.0, 0.55)))
	return ImageTexture.create_from_image(img)

func _tex_decal_mancha() -> Texture2D:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(0,0,0,0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 202
	for i in range(12):
		var c := Vector2(rng.randf_range(20,108), rng.randf_range(20,108))
		var r := rng.randf_range(10, 34)
		for y in range(128):
			for x in range(128):
				var d := Vector2(x,y).distance_to(c)
				if d < r:
					var a := (1.0 - d/r) * rng.randf_range(0.08, 0.22)
					var col := img.get_pixel(x,y)
					var g := rng.randf_range(0.08,0.18)
					col = Color(g, g*0.85, g*0.7, clampf(col.a + a, 0.0, 0.5))
					img.set_pixel(x,y,col)
	return ImageTexture.create_from_image(img)

func _tex_decal_rayas() -> Texture2D:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(0,0,0,0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 303
	for i in range(18):
		var x := int(rng.randf_range(10,118))
		var y0 := int(rng.randf_range(10,110))
		var y1 := int(clampf(y0 + rng.randf_range(-35,35), 10, 118))
		var steps := maxi(abs(y1-y0), 1)
		for s in range(steps):
			var t := float(s)/float(steps)
			var yy := int(lerpf(y0,y1,t))
			var xx := x + int(rng.randf_range(-1,2))
			if xx>=0 and xx<128 and yy>=0 and yy<128:
				var p := img.get_pixel(xx,yy)
				p.a = maxf(p.a, rng.randf_range(0.15,0.35))
				p.r = 0.05; p.g = 0.05; p.b = 0.05
				img.set_pixel(xx,yy,p)
	return ImageTexture.create_from_image(img)

func _tex_decal_dibujo() -> Texture2D:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(0,0,0,0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var c := Vector2(rng.randf_range(45,80), rng.randf_range(45,80))
	var r := rng.randf_range(18, 30)
	for i in range(220):
		var a := float(i)/220.0 * TAU
		var rr := r + rng.randf_range(-3,3)
		var p := c + Vector2(cos(a), sin(a)) * rr
		var x := int(p.x); var y := int(p.y)
		if x>=0 and x<128 and y>=0 and y<128:
			img.set_pixel(x,y, Color(0.08,0.06,0.06,0.4))
	for i in range(60):
		var t := float(i)/60.0
		var p1 := Vector2(lerpf(45,60,t), lerpf(55,70,t)) + Vector2(rng.randf_range(-1,1), rng.randf_range(-1,1))
		var p2 := Vector2(lerpf(75,60,t), lerpf(55,70,t)) + Vector2(rng.randf_range(-1,1), rng.randf_range(-1,1))
		for p in [p1,p2]:
			var x := int(p.x); var y := int(p.y)
			if x>=0 and x<128 and y>=0 and y<128:
				img.set_pixel(x,y, Color(0.1,0.05,0.05,0.35))
	return ImageTexture.create_from_image(img)

func _tex_decal_grieta() -> Texture2D:
	var img := Image.create(256, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0,0,0,0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 505
	var x := 5
	var y := int(rng.randf_range(20,44))
	while x < 250:
		var nx := x + int(rng.randf_range(8,20))
		var ny := clampi(y + int(rng.randf_range(-8,8)), 8, 56)
		var steps := maxi(nx-x,1)
		for s in range(steps):
			var t := float(s)/float(steps)
			var xx := int(lerpf(x,nx,t))
			var yy := int(lerpf(y,ny,t))
			for w in range(-1,2):
				var yyy := clampi(yy+w,0,63)
				var col := img.get_pixel(xx,yyy)
				col.a = maxf(col.a, 0.35 if w==0 else 0.15)
				col.r = 0.03; col.g = 0.03; col.b = 0.03
				img.set_pixel(xx,yyy,col)
		if rng.randf() < 0.25:
			var bx := nx
			var by := ny
			for k in range(int(rng.randf_range(4,12))):
				bx += int(rng.randf_range(3,8))
				by += int(rng.randf_range(-8,8))
				if bx<0 or bx>=256 or by<0 or by>=64:
					break
				img.set_pixel(bx,by, Color(0.03,0.03,0.03,0.25))
		x = nx; y = ny
	return ImageTexture.create_from_image(img)

func _tex_decal_sucio_piso() -> Texture2D:
	var img := Image.create(128,128,false, Image.FORMAT_RGBA8)
	img.fill(Color(0,0,0,0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 606
	for i in range(10):
		var c := Vector2(rng.randf_range(20,108), rng.randf_range(20,108))
		var r := rng.randf_range(15,45)
		for y in range(128):
			for x in range(128):
				var d := Vector2(x,y).distance_to(c)
				if d < r:
					var a := (1.0 - d/r) * rng.randf_range(0.05,0.16)
					var col := img.get_pixel(x,y)
					col = Color(0.05,0.05,0.05, clampf(col.a+a,0.0,0.35))
					img.set_pixel(x,y,col)
	return ImageTexture.create_from_image(img)
