extends Node
## The eight little pictures on "My pets", each drawn from the pet's own model
## in its own coat. One small stage holds them in four columns and two rows
## and is drawn only when a pet joins it or has changed, so a page that stays
## open costs nothing. One pet is built per frame: all at once would stop the
## game for a moment on a tablet. Freed with the page, pictures and all.

signal placed(kind: String)

const Preview := preload("res://scripts/ui/pet_preview.gd")
const COLUMNS := 4
const TALL := 1.02 # metres of the stage each pet gets, from top to bottom

var _view: SubViewport
var _cell := Vector2(280, 170) # pixels
var _models := {} # kind -> its model on the stage
var _looks := {} # kind -> the look it was drawn in
var _queue: Array[String] = []
var _right := Vector3.RIGHT
var _up := Vector3.UP


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)


## Draws the pets of `kinds` that are missing or have changed, the first
## first; `placed` says when each is there. `cell` is one picture's size.
func ask(kinds: Array[String], cell: Vector2, sharp: float) -> void:
	if _view == null:
		_cell = (cell * sharp).max(Vector2(32, 32)).round()
		_build()
	for kind in kinds:
		if _models.has(kind) and _looks.get(kind) == _look(kind):
			placed.emit(kind)
		elif not kind in _queue:
			_queue.append(kind)
	set_process(not _queue.is_empty())


## A kind still to meet shows its own shape, without a Christmas bow.
func _look(kind: String) -> Dictionary:
	return Pets.look(kind) if Pets.is_home(kind) else {}


## Leaves the rest for later, while another page is open.
func wait() -> void:
	set_process(false)


func texture() -> Texture2D:
	return _view.get_texture()


## The part of the texture that shows `kind`.
func region(kind: String) -> Rect2:
	var i := Pets.KINDS.find(kind)
	return Rect2(Vector2(i % COLUMNS, i / COLUMNS) * _cell, _cell)


func _build() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(_cell * Vector2(COLUMNS, 2))
	Preview.set_up(_view)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = TALL * 2.0
	camera.near = 0.1
	camera.far = 20.0
	_view.add_child(camera)
	camera.look_at_from_position(Vector3(0, 1.1, 5.0), Vector3.ZERO)
	_right = camera.global_basis.x
	_up = camera.global_basis.y


func _process(_delta: float) -> void:
	if _queue.is_empty():
		set_process(false)
		return
	var kind: String = _queue.pop_front()
	if _models.has(kind):
		(_models[kind] as Node3D).queue_free()
	var look := _look(kind)
	var model := Preview.pose(kind, look)
	var i := Pets.KINDS.find(kind)
	var wide := TALL * _cell.x / _cell.y
	model.position += _right * (i % COLUMNS - (COLUMNS - 1) * 0.5) * wide + _up * TALL * (0.5 - i / COLUMNS - 0.29)
	_view.add_child(model)
	_models[kind] = model
	_looks[kind] = look
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	placed.emit(kind)
