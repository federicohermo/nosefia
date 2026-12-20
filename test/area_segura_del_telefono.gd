## Lo que comparten los casos del área segura: la de un iPhone con isla en las dos orientaciones,
## y qué controles y textos de una pantalla quedan fuera de ella, la cruzan o la dejan
## descentrada.
##
## Se mide lo que el jugador lee o toca: botones, barras, campos y textos con algo escrito. Lo que
## un contenedor recorta se mide recortado, porque no se ve.
extends RefCounted

const TAMANOS: Array[Vector2i] = [Vector2i(390, 844), Vector2i(844, 390)]
## Cuánto puede correrse del centro del área el bloque de contenido, como parte de su alto.
const DESCENTRADO_ADMITIDO := 0.1


static func simular() -> void:
	AreaSegura.simular(
		PartidaDePrueba.ZONA_DEL_IPHONE_VERTICAL, PartidaDePrueba.ZONA_DEL_IPHONE_APAISADA
	)


static func area(tamano: Vector2i) -> Rect2:
	return AreaSegura.en(Vector2(tamano))


static func vista(suite: Node, tamano: Vector2i) -> SubViewport:
	var nueva := SubViewport.new()
	nueva.size = tamano
	suite.add_child(nueva)
	return nueva


## Los controles y textos visibles de `raiz` que asoman fuera del área segura de `tamano`.
static func fuera_del_area(raiz: Node, tamano: Vector2i) -> Array[String]:
	var segura := area(tamano).grow(0.5)
	var fallas: Array[String] = []
	for control: Control in leidos_y_tocados(raiz):
		var caja := lo_visible(control)
		if not segura.encloses(caja):
			fallas.append("%s %s: %s fuera de %s" % [tamano, _nombre(control), caja, segura])
	return fallas


## Las líneas del marco que cruzan un botón. El botón que una solapa lleva adentro no la cruza: la
## solapa lo envuelve y no se dibuja debajo.
static func marco_cruzado(raiz: Node, tamano: Vector2i) -> Array[String]:
	var fallas: Array[String] = []
	var lineas := raiz.find_children("*", "CabeceraConSolapa", true, false)
	for linea: CabeceraConSolapa in lineas:
		if not linea.is_visible_in_tree():
			continue
		for control: Control in leidos_y_tocados(raiz):
			if control is BaseButton and control != linea.contenido:
				var comun := linea.get_global_rect().intersection(lo_visible(control))
				if comun.get_area() > 1.0:
					fallas.append("%s %s cruza %s" % [tamano, linea.name, _nombre(control)])
	return fallas


## Cuánto se corre del centro del área segura el bloque de lo que se lee y se toca, y de
## `tambien`, como parte de su alto. Cero es centrado; un bloque que llena el alto también da
## cerca de cero.
static func descentrado(raiz: Node, tamano: Vector2i, tambien: Array[Control] = []) -> float:
	var segura := area(tamano)
	var bloque := Rect2()
	for control: Control in leidos_y_tocados(raiz) + tambien:
		var caja := lo_visible(control)
		bloque = bloque.merge(caja) if bloque.has_area() else caja
	var arriba := bloque.position.y - segura.position.y
	var abajo := segura.end.y - bloque.end.y
	return absf(arriba - abajo) / segura.size.y


static func leidos_y_tocados(raiz: Node) -> Array[Control]:
	var controles: Array[Control] = []
	var candidatos := raiz.find_children("*", "Control", true, false)
	if raiz is Control:
		candidatos.append(raiz)
	for control: Control in candidatos:
		if control.is_visible_in_tree() and _se_lee_o_se_toca(control):
			if lo_visible(control).has_area():
				controles.append(control)
	return controles


## El rectángulo de `control` en la pantalla, recortado por los contenedores que recortan.
static func lo_visible(control: Control) -> Rect2:
	var caja := control.get_global_rect()
	var padre := control.get_parent()
	while padre != null:
		if padre is Control and (padre as Control).clip_contents:
			caja = caja.intersection((padre as Control).get_global_rect())
		padre = padre.get_parent()
	return caja


static func _se_lee_o_se_toca(control: Control) -> bool:
	if control is BaseButton or control is Range or control is LineEdit:
		return true
	if control is Label:
		return not (control as Label).text.strip_edges().is_empty()
	if control is RichTextLabel:
		return not (control as RichTextLabel).get_parsed_text().strip_edges().is_empty()
	return false


static func _nombre(control: Control) -> String:
	var texto := ""
	if control is Label:
		texto = (control as Label).text
	elif control is Button:
		texto = (control as Button).text
	return "%s «%s»" % [control.name, texto.left(24)]
