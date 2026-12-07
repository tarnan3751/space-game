class_name ModelPreview
extends Node
## The cards' pictures: each building type's level 1 model, a building at another level asked for
## (building_key: the info panel's), and each unit type's model at a tier asked for (unit_key),
## rendered once into a texture and kept for the session (docs/reference/hud.md, **Cards**). A
## picture is named by its key: a building's type (its level 1), building_key(catalog, type, level), or
## unit_key(type, tier) for a unit's (the training, research and deploy cards).
##
## One SubViewport, with a world of its own, renders the models one at a time while the HUD lets
## it run (while a panel that shows pictures is open, and in the base's idle frames, so a panel
## finds them made). A model's parts and every array of its meshes are built off the main thread,
## one WorkerThreadPool task at a time (PictureJob: BuildingModels.parts_of or UnitModels.build,
## then BuildingModels.mesh_data, which read no cache, write none and make no resource or node);
## the frame that finds the task finished makes the meshes from the arrays (meshes_from), puts the
## model in front of the camera and has the viewport drawn once (UPDATE_ONCE), and the first frame
## after a draw has happened since (RenderingServer.frame_post_draw) reads it back into an
## ImageTexture, which emits `rendered`, takes the model out and starts the next task. A frame can pass
## undrawn (the window hidden or covered), and a draw can come within a frame, before the frame's own
## (RenderingServer.force_draw, as the harness's rendered runs make): so the read waits for a draw, the
## camera's and the model's transforms reach the renderer at once rather than with the frame's
## (force_update_transform), and the model read leaves the viewport at once rather than at the frame's
## end. Each picture is its own model's,
## framed, however the requests interleave and however the frames are drawn. Before it is read, the
## model's frame takes the sticker's edge, the HUD icons' (HudIcon): a paper keyline, an ink edge and a
## hard shadow round its silhouette, in two passes, each a 2D viewport drawn once on a frame of its own
## after the model's draw (picture_reach.gdshader, each texel's distance along its row to the model,
## then picture_edge.gdshader, the distance down its column and the edge), and that is what is read
## back; a picture costs nothing per frame after. A model is built
## for its picture alone, outside UnitModels' and BuildingModels' caches, and freed after the
## readback: the texture is all the picture keeps. A task still running when the HUD stops the
## preview finishes and is staged when it runs again; leaving the tree waits for it.
## The camera looks from the world's angle (IsoCamera) and the key light from main.gd's
## direction, with no ambient and no shadow; the materials are the world's, the ink's line
## widened to the same pixels on the texture as on the screen. Moving parts stand at time 0.
## Once every type is cached the viewport is freed and the node stops processing; a request()
## for more builds it again.

signal rendered(key: String, texture: Texture2D)

## The texture's side, in pixels.
const SIZE := 160
## Round the model's bounds, as a share of their larger side: room for the sticker's edge (EDGE_REACH).
const MARGIN := 0.075
## The sticker's edge round a picture, in the texture's pixels (picture_edge.gdshader): the paper
## keyline, the ink past it and the hard shadow's offset; how far they reach, at most.
const KEYLINE := 4.0
const EDGE_INK := 2.5
const EDGE_SHADOW := Vector2(3.0, 3.5)
const EDGE_SHADER: Shader = preload("res://src/game/picture_edge.gdshader")
const REACH_SHADER: Shader = preload("res://src/game/picture_reach.gdshader")
## The key light's rotation, as main.gd's.
const SUN_ROTATION := Vector3(-55.0, -30.0, 0.0)
## The world's ink line, in pixels at a 720 px viewport height (ink.gdshader's ink_px), which
## the preview's ink draws at its own height instead.
const INK_PX := 2.2
const CAMERA_DISTANCE := 50.0
## A unit picture's key starts with this, then the type and the tier (unit_key); a building's model
## other than its level 1's is its type, then the model's level and its tier, each after this mark
## (building_key).
const UNIT_PREFIX := "unit:"
const LEVEL_MARK := ":"

var _catalog: Catalog
var _cache: Dictionary[String, Texture2D] = {}
## The types still to render, next first.
var _queue: PackedStringArray = PackedStringArray()
var _viewport: SubViewport
var _camera: Camera3D
var _ink: ShaderMaterial
## The model drawn this frame, read back next; null between models.
var _model: Node3D
var _model_type: String = ""
## Whether a frame has been drawn since the model was staged, so the viewport holds it.
var _model_drawn: bool = false
## The edge's two passes: a viewport drawing the distances along the rows, one drawing the edged
## picture; the key of the picture they are drawing ("" for none), the pass drawing (the first or the
## second), and whether a frame has been drawn since it was set to draw.
var _reach: SubViewport
var _edge: SubViewport
var _edge_key: String = ""
var _edge_pass: int = 0
var _edge_drawn: bool = false
## The build running off the main thread, null for none.
var _job: PictureJob


## One picture's model built on a WorkerThreadPool thread: what to build, given on the main thread
## (the catalog read there), and, once the task has finished, its mesh arrays and, for a unit, its
## body's extent in the camera's plane, which frames it. Only the task writes them, and the main
## thread reads them after wait_for_task_completion.
class PictureJob:
	var key: String
	## A unit's type and tier, or a building's type, level, tier and size ("" unit for a building).
	var unit: String = ""
	var type: String = ""
	var level: int = 1
	var tier: int = 0
	var size: int = 1
	## The camera's basis: its x and y span the plane a unit is framed in.
	var view: Basis
	var task: int = -1
	var data: BuildingModels.MeshData
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)

	func run() -> void:
		var p := UnitModels.build(unit, tier) if unit != "" else BuildingModels.parts_of(type, level, size, tier, false)
		data = BuildingModels.mesh_data(p)
		if unit == "":
			return
		# A unit is framed on its body's own vertices (every surface but the outlines'), as _stage
		# frames a building on its bounds.
		var surfaces: Array[Array] = [data.opaque, data.holo]
		for moving: BuildingModels.MovingData in data.moving:
			surfaces.append(moving.opaque)
			surfaces.append(moving.holo)
		for arrays: Array in surfaces:
			if arrays.is_empty():
				continue
			for point: Vector3 in (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				var on_view := Vector2(point.dot(view.x), point.dot(view.y))
				low = low.min(on_view)
				high = high.max(on_view)


func setup(catalog: Catalog, types: PackedStringArray) -> void:
	_catalog = catalog
	_queue = types.duplicate()


func _ready() -> void:
	# A script with _process is set processing when it enters the tree; it waits for run().
	set_process(false)
	RenderingServer.frame_post_draw.connect(_on_frame_drawn)


## A frame was drawn: the staged model, if any, is in the viewport now.
func _on_frame_drawn() -> void:
	if _model != null:
		_model_drawn = true
	if _edge_key != "":
		_edge_drawn = true


## The key of `unit`'s picture at `tier` (Parts.Tier).
static func unit_key(unit: String, tier: int) -> String:
	return "%s%s:%d" % [UNIT_PREFIX, unit, tier]


## The key of `type`'s picture at `level` (0, under construction, shows level 1's): keyed by the model
## the building shows there, its model's level (BuildingModels.shown_level) and its tier, so levels
## that show one model share one picture; its type alone when that is its level 1's model, which the
## build cards show.
static func building_key(catalog: Catalog, type: String, level: int) -> String:
	var at := maxi(level, 1)
	var shown := BuildingModels.shown_level(type, at)
	var tier := BuildingModels.tier_of(catalog, type, at)
	if shown == 1 and tier == BuildingModels.tier_of(catalog, type, 1):
		return type
	return "%s%s%d%s%d" % [type, LEVEL_MARK, shown, LEVEL_MARK, tier]


## The picture of `key` (a building type, a building_key or a unit_key), or null until it is rendered.
func texture_of(key: String) -> Texture2D:
	return _cache.get(key)


## Puts the keys not pictured or queued yet at the front of the queue, in their order; run() renders
## them.
func request(keys: PackedStringArray) -> void:
	var front := PackedStringArray()
	for key: String in keys:
		if not _cache.has(key) and not _queue.has(key) and key != _model_type and not front.has(key) \
				and (_job == null or key != _job.key):
			front.append(key)
	_queue = front + _queue


## Whether every type has its picture.
func is_done() -> bool:
	return _queue.is_empty() and _model == null and _job == null and _edge_key == ""


## Renders while `on`, one model at a time.
func run(on: bool) -> void:
	set_process(on and not is_done())


## Moves `types` to the front of the queue, in their order.
func prioritize(types: PackedStringArray) -> void:
	var rest := PackedStringArray()
	for type: String in _queue:
		if not types.has(type):
			rest.append(type)
	var front := PackedStringArray()
	for type: String in types:
		if _queue.has(type):
			front.append(type)
	_queue = front + rest


## The edge's passes, each once a frame has been drawn since it was set to draw: the first's handed to
## the second, the second's read back; the staged model, once drawn, handed to the first pass; a finished build staged, to be drawn; and the next build
## started. With nothing left, the viewports are freed and processing stops.
func _process(_delta: float) -> void:
	if _edge_key != "":
		# Not drawn yet: the edge viewport still holds the picture before it.
		if not _edge_drawn:
			return
		if _edge_pass == 1:
			_edge_pass = 2
			_edge_drawn = false
			_edge.render_target_update_mode = SubViewport.UPDATE_ONCE
			return
		_read_back()
	if _model != null:
		# Not drawn yet: the viewport still holds the model before it, or nothing.
		if not _model_drawn:
			return
		_bake()
		# The model's frame stays in the viewport until the edge pass has drawn it: nothing is staged.
		if _edge_key != "":
			return
	if _job != null and WorkerThreadPool.is_task_completed(_job.task):
		var job := _job
		_job = null
		WorkerThreadPool.wait_for_task_completion(job.task)
		if _viewport == null:
			_build_viewport()
		_stage(job)
	if _job == null and not _queue.is_empty():
		_start(_queue[0])
		_queue.remove_at(0)
	if is_done():
		if _viewport != null:
			_viewport.queue_free()
			_reach.queue_free()
			_edge.queue_free()
		_viewport = null
		_reach = null
		_edge = null
		_camera = null
		_ink = null
		set_process(false)


func _exit_tree() -> void:
	if _job != null:
		WorkerThreadPool.wait_for_task_completion(_job.task)
		_job = null


## Starts the build of `key`'s model (a building type, a building_key or a unit_key) on a worker
## thread.
func _start(key: String) -> void:
	var job := PictureJob.new()
	job.key = key
	job.view = _view()
	if key.begins_with(UNIT_PREFIX):
		var parts := key.trim_prefix(UNIT_PREFIX).split(":")
		job.unit = parts[0]
		job.tier = int(parts[1])
	else:
		var parts := key.split(LEVEL_MARK)
		job.type = parts[0]
		job.level = int(parts[1]) if parts.size() > 2 else 1
		job.tier = int(parts[2]) if parts.size() > 2 else BuildingModels.tier_of(_catalog, job.type, 1)
		job.size = _catalog.size_of(job.type)
	job.task = WorkerThreadPool.add_task(job.run, false, "Build a card's picture")
	_job = job


## The camera's basis: the world's angle (IsoCamera).
static func _view() -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(IsoCamera.PITCH_DEG), deg_to_rad(IsoCamera.YAW_DEG), 0.0))


func _build_viewport() -> void:
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(SIZE, SIZE)
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.near = 0.1
	_camera.far = CAMERA_DISTANCE * 2.0
	_camera.environment = environment
	_camera.basis = _view()
	_viewport.add_child(_camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = SUN_ROTATION
	sun.light_color = MaterialKit.SUN
	_viewport.add_child(sun)
	# ink.gdshader draws ink_px pixels at a 720 px height, a share of the view's height; this
	# viewport is SIZE high, so the same share would be under a pixel.
	_ink = MaterialKit.ink().duplicate() as ShaderMaterial
	_ink.set_shader_parameter("ink_px", INK_PX * 720.0 / SIZE)
	var reach := ShaderMaterial.new()
	reach.shader = REACH_SHADER
	reach.set_shader_parameter("picture", _viewport.get_texture())
	_reach = _pass(reach)
	var edge := ShaderMaterial.new()
	edge.shader = EDGE_SHADER
	edge.set_shader_parameter("keyline", KEYLINE)
	edge.set_shader_parameter("ink", EDGE_INK)
	edge.set_shader_parameter("shadow", EDGE_SHADOW)
	edge.set_shader_parameter("ink_color", Hud.INK)
	edge.set_shader_parameter("paper_color", Hud.PAPER)
	edge.set_shader_parameter("picture", _viewport.get_texture())
	edge.set_shader_parameter("across", _reach.get_texture())
	_edge = _pass(edge)


## A 2D viewport SIZE square, transparent, drawn only when told, showing the model's frame through
## `material`: one of the edge's passes.
func _pass(material: ShaderMaterial) -> SubViewport:
	var view := SubViewport.new()
	view.size = Vector2i(SIZE, SIZE)
	view.transparent_bg = true
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(view)
	var frame := TextureRect.new()
	frame.texture = _viewport.get_texture()
	frame.size = Vector2(SIZE, SIZE)
	frame.material = material
	view.add_child(frame)
	return view


## Puts the model `job` built in front of the camera, its meshes made from its arrays, framed,
## to be drawn this frame.
func _stage(job: PictureJob) -> void:
	_model_type = job.key
	_model = BuildingModels.assemble(BuildingModels.meshes_from(job.data))
	if job.unit == "":
		_model.scale = Vector3.ONE * BuildingModels.scale_of(job.type, job.size)
	var bounds := AABB()
	var first := true
	for child: Node in _model.find_children("*", "MeshInstance3D", true, false):
		var instance: MeshInstance3D = child
		if instance.has_meta(BuildingModels.OUTLINE_META):
			instance.material_override = _ink
		var parent := instance.get_parent() as Node3D
		if parent.has_meta(BuildingModels.MOVE_META):
			var motion: Motion = parent.get_meta(BuildingModels.MOVE_META)
			parent.transform = motion.transform_at(0.0, parent.position)
		var box := _model.transform * (parent.transform if parent != _model else Transform3D.IDENTITY) * instance.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	_viewport.add_child(_model)
	# A headless run draws nothing, and reads nothing back.
	_model_drawn = DisplayServer.get_name() == "headless"
	# The bounds' corners in the camera's plane: the camera frames their extent. A unit, slender
	# and round where a building is a block, would sit small in its bounds' corners, so it is
	# framed on its body's own vertices instead (the task's extent) and fills the picture as a
	# building does.
	var view := _camera.basis
	var low := job.low
	var high := job.high
	if job.unit == "":
		for i: int in 8:
			var corner := bounds.get_endpoint(i)
			var on_view := Vector2(corner.dot(view.x), corner.dot(view.y))
			low = low.min(on_view)
			high = high.max(on_view)
	var extent := high - low
	_camera.size = maxf(extent.x, extent.y) * (1.0 + 2.0 * MARGIN)
	var centre := (low + high) / 2.0
	_camera.position = view.x * centre.x + view.y * centre.y + view.z * CAMERA_DISTANCE
	# A node's transform reaches the renderer with the frame's transforms, after every _process: a draw
	# made within this frame would frame the model as the last one was and leave its moved parts where
	# they were made. The camera's and the model's are handed over now.
	_camera.force_update_transform()
	_model.force_update_transform()
	for node: Node in _model.find_children("*", "Node3D", true, false):
		(node as Node3D).force_update_transform()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


## The staged model, drawn since it was staged, taken out, and its frame handed to the edge's first pass, to
## be drawn this frame. A headless run draws nothing, so it has no frame to edge: the type is done,
## unpictured.
func _bake() -> void:
	# Out of the viewport's world now, not at the frame's end: a draw made within this frame would
	# draw it beside the next model staged.
	_viewport.remove_child(_model)
	_model.queue_free()
	_model = null
	var key := _model_type
	_model_type = ""
	if DisplayServer.get_name() == "headless":
		return
	_edge_key = key
	_edge_pass = 1
	_edge_drawn = false
	_reach.render_target_update_mode = SubViewport.UPDATE_ONCE


## The edged picture, drawn since the edge pass was set to draw, into the cache.
func _read_back() -> void:
	var key := _edge_key
	_edge_key = ""
	var texture := ImageTexture.create_from_image(_edge.get_texture().get_image())
	_cache[key] = texture
	rendered.emit(key, texture)
