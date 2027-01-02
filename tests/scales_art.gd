extends RefCounted
## Weigh the actual goods at the smallest board scale, with the two
## sizes of scoop. The moving dish must stay under the child's taps.
const Fingers := preload("res://tests/finger_pages.gd")
const GOODS := {
	"market_scales": "scale_weight", "feast_flour": "scale_weight",
	"farm_jam_sugar": "plum_basket", "mill_flour": "pebble",
	"winter_porridge": "porridge", "abbey_candles": "candle_pot",
	"lake_fish_cakes": "salmon", "coast_weigh": "cargo", "harvest_flour": "loaf_round",
}


static func run(suite: Node) -> void:
	var window := suite.get_tree().root as Window
	var before := window.size
	window.size = Vector2i(1024, 768)
	await suite.frames()
	for id: String in GOODS:
		for cfg: Dictionary in Content.get_activity(id).steps_at("older"):
			if cfg.primitive == "balance_scale":
				_weigh(suite, id, cfg)
	window.size = before
	await suite.frames()


static func _tap(step: ActivityStep, point: Vector2) -> void:
	var at := step.get_global_transform_with_canvas() * point
	Fingers._touch(step, 0, at)
	Fingers._touch(step, 0, at, false)


static func _weigh(suite: Node, id: String, cfg: Dictionary) -> void:
	var step: ActivityStep = suite._make_step("balance_scale", cfg, {"activity_id": id})
	step.scale = Vector2(.55, .55)
	step.snap_tolerance = Settings.get_value("snap_tolerance") / step.scale.x
	step._process(.1)
	var painted: bool = step._art.subject == GOODS[id] and PieceArt.sprite(step._art.subject) != null
	for p: DragPiece in step.pieces:
		painted = painted and PieceArt.sprite(p.data.painting) != null
	suite.check(painted, "%s pictures its own goods and scoops" % id)
	for weight in [2, 1]:
		for p: DragPiece in step.pieces:
			if int(p.get_meta("weight")) == weight and step.load_weight() + weight <= step._weight:
				_tap(step, p.center())
				_tap(step, step._art.right.position)
				step._process(.1)
	var at_dish: bool = step._art.right.position.is_equal_approx(step.pan.center())
	var level := is_equal_approx(step._art.left.position.y, step.pan.center().y)
	suite.check(step.is_done and step.load_weight() == step._weight and at_dish and level, "%s balances on the moving dish" % id)
	step.free()
