class_name HeldPages
extends Node3D
## The journal and the map as things in the player's hands: a book and a sheet of paper, held up in front
## of their eyes. The Journal runs it, and its camera looks from EYE.
## Each page is a real Control, drawn by a viewport of its own on to the paper, so it goes wherever the
## paper goes. The mouse is passed on to it (`pass_on`).
## Places are in the player figure's space: +Z ahead, +X to their left, feet at 0.

enum Item { JOURNAL, MAP }

const EYE := Vector3(0, 1.6, 0.17)
const HELD := Vector3(0, 1.28, 0.47)
## Where things go when they're put down, out of sight below.
const LOWERED := Vector3(0, 0.84, 0.2)
## A page in the world, in metres, and what its Control is laid out in.
const PAGE_PIXELS := Vector2(1160, 600)
const PAGE := Vector2(0.56, 0.56 * 600.0 / 1160.0)
## How much of the world is in view at the page, in metres: room round it for the hands and the words.
const IN_VIEW := Vector2(0.624, 0.351)
## Where the wrists go, from the middle of the page as the player sees it: the fists are on its edges.
const WRIST := Vector3(0.345, -0.115, 0.02)
const RAISE_SECONDS: float = 0.34
const TURN_SECONDS: float = 0.5
const COVER := Color(0.36, 0.2, 0.13)
const PAPER_EDGE := Color(0.84, 0.78, 0.64)

const PAGE_SHADER := "
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D page : source_color, filter_linear;
uniform float turned = 0.0;  // 0 = lying flat, 1 = turned right over its left edge
uniform float width = 0.56;
uniform vec3 light : source_color = vec3(1.0);  // what it's read by
varying float facing;
void vertex() {
	float along = UV.x * width;
	float from = turned * PI;
	float bend = sin(turned * PI) * 0.8 / width;  // the free edge, pulled by the hand, leads
	vec2 at = vec2(cos(from), sin(from)) * along;
	if (bend > 0.01) {
		at = vec2(sin(from + bend * along) - sin(from), cos(from) - cos(from + bend * along)) / bend;
	}
	VERTEX.x = at.x - width * 0.5;
	VERTEX.z += at.y;
	facing = abs(cos(from + bend * along));
}
void fragment() {
	vec3 colour = FRONT_FACING ? texture(page, UV).rgb : vec3(0.72, 0.65, 0.5);
	ALBEDO = colour * light * mix(0.72, 1.0, facing);
}
"

var player: Player

var _things: Array[Node3D] = [Node3D.new(), Node3D.new()]
var _raised: Array[float] = [0.0, 0.0]
var _wanted: int = -1  # the Item to hold up, or -1
var _faces: Array[MeshInstance3D] = []  # the paper of each, with a page on it
var _leaf: MeshInstance3D  # the journal's page while it's turning
var _viewports: Dictionary = {}  # Control -> SubViewport
var _map: Control
var _shown: Control  # the journal's page
var _next: Control  # the one it will be when the leaf has settled
var _turn: float = 1.0
var _turning_back: bool = false
var _mouse_was := Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for thing: Node3D in _things:
		add_child(thing)
		thing.visible = false
	_slab(_things[Item.JOURNAL], Vector3(PAGE.x + 0.022, PAGE.y + 0.022, 0.006), COVER, -0.016)
	_slab(_things[Item.JOURNAL], Vector3(PAGE.x + 0.004, PAGE.y + 0.004, 0.012), PAPER_EDGE, -0.0075)
	_slab(_things[Item.MAP], Vector3(PAGE.x, PAGE.y, 0.001), PAPER_EDGE, -0.0015)
	for thing: Node3D in _things:
		_faces.append(_paper(thing, 0.0))
	_leaf = _paper(_things[Item.JOURNAL], 0.0015)
	_leaf.visible = false


## Draw this page with a viewport of its own, to go on paper.
func add_page(page: Control, is_map: bool = false) -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(PAGE_PIXELS)
	viewport.size_2d_override = Vector2i(PAGE_PIXELS)
	viewport.size_2d_override_stretch = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(viewport)
	viewport.add_child(page)
	page.position = Vector2.ZERO
	page.size = PAGE_PIXELS
	page.visible = false
	_viewports[page] = viewport
	if is_map:
		_map = page
		_put_on(_faces[Item.MAP], page)


## The light the pages are read by (DayMath.page_light).
func set_light(light: Color) -> void:
	for paper: MeshInstance3D in [_faces[0], _faces[1], _leaf]:
		(paper.material_override as ShaderMaterial).set_shader_parameter(&"light", light)


## Hold this up, and put down whatever else was held; -1 for nothing.
func hold_up(item: int) -> void:
	_wanted = item


## Gone at once, however far down they'd got.
func put_away() -> void:
	_wanted = -1
	if _turn < 1.0:
		_settle_leaf()
	for item: int in _things.size():
		_raised[item] = 0.0
		_things[item].visible = false
	_draw_pages()
	player.let_go_of_pages()


func is_up(item: Item) -> bool:
	return _wanted == item and _raised[item] >= 0.999


## The journal's page. `by`: 1 turns the leaf over to it, -1 back to it, 0 = it's simply open there.
func show_page(page: Control, by: int = 0) -> void:
	if _turn < 1.0:
		_settle_leaf()
	if by == 0 or _shown == null or page == _shown:
		_shown = page
		_next = page
		_put_on(_faces[Item.JOURNAL], page)
		return
	_next = page
	_turn = 0.0
	_turning_back = by < 0
	_put_on(_leaf, page if _turning_back else _shown)
	_put_on(_faces[Item.JOURNAL], _shown if _turning_back else page)
	_bend_leaf()


## Where the camera looks from, in the world.
func view(figure: Transform3D) -> Transform3D:
	return figure * Transform3D(_toward_eye(), EYE)


## Degrees up and down, so that the whole page is in view in any shape of window.
func view_fov() -> float:
	var window := Vector2(get_window().size)
	var half := maxf(IN_VIEW.y * 0.5, IN_VIEW.x * 0.5 * window.y / window.x)
	return rad_to_deg(2.0 * atan(half / EYE.distance_to(HELD)))


## Hand the player's input on to the page that's up, with the mouse where it is on the paper.
func pass_on(event: InputEvent, camera: Camera3D) -> void:
	var viewport: SubViewport = _viewports[_map if _wanted == Item.MAP else _shown]
	var mouse := event as InputEventMouse
	if mouse != null:
		var paper := _things[_wanted].global_transform
		var hit: Variant = Plane(paper.basis.z.normalized(), paper.origin).intersects_ray(
				camera.project_ray_origin(mouse.position), camera.project_ray_normal(mouse.position))
		if hit == null:
			return
		var at: Vector3 = paper.affine_inverse() * (hit as Vector3)
		mouse = mouse.duplicate() as InputEventMouse
		mouse.position = Vector2(at.x / PAGE.x + 0.5, 0.5 - at.y / PAGE.y) * PAGE_PIXELS
		mouse.global_position = mouse.position
		if mouse is InputEventMouseMotion:
			(mouse as InputEventMouseMotion).relative = mouse.position - _mouse_was
		_mouse_was = mouse.position
		event = mouse
	viewport.push_input(event, true)


# --- Moving them ------------------------------------------------------------------------

func _process(delta: float) -> void:
	var held := -1
	for item: int in _things.size():
		var other := 1 - item
		var up := item == _wanted and _raised[other] < 0.3  # one goes down before the other comes up
		_raised[item] = move_toward(_raised[item], 1.0 if up else 0.0, delta / RAISE_SECONDS)
		_things[item].visible = _raised[item] > 0.0
		if _raised[item] > 0.0 and (held < 0 or _raised[item] > _raised[held]):
			held = item
	if _turn < 1.0:
		_turn = minf(_turn + delta / TURN_SECONDS, 1.0)
		if _turn >= 1.0:
			_settle_leaf()
		else:
			_bend_leaf()
	_draw_pages()
	if held < 0:
		if _wanted < 0:
			player.let_go_of_pages()
		return
	var figure := player.figure_transform()
	for item: int in _things.size():
		_things[item].global_transform = figure * _place(item)
	var place := _place(held)
	var right := place * WRIST
	if _turn < 1.0:
		# The hand goes over with the leaf, and comes back for the next.
		var swing := sin(minf(_turn / 0.6, 1.0) * PI)
		right = place * (WRIST + Vector3(-0.07, 0.0, 0.05) * swing)
	player.hold_pages(place * (WRIST * Vector3(-1, 1, 1)), right)


func _toward_eye() -> Basis:
	var out := (EYE - HELD).normalized()
	return Basis(Vector3.LEFT, out.cross(Vector3.LEFT), out)


func _place(item: int) -> Transform3D:
	var up := smoothstep(0.0, 1.0, _raised[item])
	return Transform3D(Basis(Vector3.RIGHT, (1.0 - up) * 0.5) * _toward_eye(), LOWERED.lerp(HELD, up))


func _bend_leaf() -> void:
	var over := smoothstep(0.0, 1.0, _turn)
	_leaf.visible = true
	(_leaf.material_override as ShaderMaterial).set_shader_parameter(&"turned", 1.0 - over if _turning_back else over)


func _settle_leaf() -> void:
	_turn = 1.0
	_leaf.visible = false
	_shown = _next
	_put_on(_faces[Item.JOURNAL], _shown)


# --- The paper --------------------------------------------------------------------------

## Only what can be seen is drawn, and at the size it is on the screen, so it stays sharp.
func _draw_pages() -> void:
	var across := PAGE.x / (2.0 * tan(deg_to_rad(view_fov()) * 0.5) * EYE.distance_to(HELD)) * get_window().size.y
	var pixels := Vector2i((PAGE_PIXELS * across / PAGE_PIXELS.x).round()).max(Vector2i(64, 64))
	for page: Control in _viewports:
		var shown: bool = _raised[Item.MAP] > 0.0 if page == _map else _raised[Item.JOURNAL] > 0.0 and (page == _shown or page == _next)
		var viewport: SubViewport = _viewports[page]
		if shown and viewport.size != pixels:
			viewport.size = pixels
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if shown else SubViewport.UPDATE_DISABLED
		if page.visible != shown:
			page.visible = shown
			if shown:
				page.grab_focus()  # so the stick and D-pad move and zoom the map


func _put_on(paper: MeshInstance3D, page: Control) -> void:
	(paper.material_override as ShaderMaterial).set_shader_parameter(&"page", (_viewports[page] as SubViewport).get_texture())


func _paper(thing: Node3D, height: float) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = PAGE
	mesh.subdivide_width = 30
	var shader := Shader.new()
	shader.code = PAGE_SHADER
	var paint := ShaderMaterial.new()
	paint.shader = shader
	paint.set_shader_parameter(&"width", PAGE.x)
	var paper := MeshInstance3D.new()
	paper.mesh = mesh
	paper.material_override = paint
	paper.position.z = height
	paper.extra_cull_margin = PAGE.x
	paper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	thing.add_child(paper)
	return paper


func _slab(thing: Node3D, size: Vector3, colour: Color, at: float) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var paint := StandardMaterial3D.new()
	paint.albedo_color = colour
	var slab := MeshInstance3D.new()
	slab.mesh = mesh
	slab.material_override = paint
	slab.position.z = at
	thing.add_child(slab)
