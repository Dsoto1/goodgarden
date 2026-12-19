extends RefCounted
const Family := preload("res://scripts/family.gd")


static func run(suite: Node) -> void:
	var saved: Dictionary = {}
	for key in ["family_links", "family_tree", "tree_readers"]:
		saved[key] = Settings.device_value(key)
		Settings.set_value(key, Settings.DEFAULTS[key].duplicate())
	suite.check(not Family.has_links() and not Family.can_read(), "a garden shares nothing by default")
	Family.share_tree(true)
	suite.check(Family.can_read(), "the parent opts in to the tree")
	var id := Family.me()
	var pair_key := Family.pair(id, "2-robin")
	Settings.set_value("family_links", {pair_key: "fresh"})
	suite.check(Family.has_links() and Family.link(Family.pair("2-robin", id)) == "fresh", "one parental connection enables both directions")
	WorldState.set_fact("family.branch", "replacement")
	suite.check(not Family.can_read() and not Family.has_links(), "replacement gardens never inherit family access")
	WorldState.clear_fact("family.branch")
	var value := {"token": "fresh", "gift": "kite", "note": "heart", "day": 3.0, "older": true}
	suite.check(Family.card(value, "fresh").gift == "kite", "preset gifts survive a JSON round trip")
	suite.check(Family.card(value, "new").is_empty() and Family.card(value, "").is_empty(), "old gifts stay hidden after disconnect and reconnect")
	value.note = "say something else"
	suite.check(Family.card(value, "fresh").is_empty(), "free text is never a child note")
	suite.check(Family.words("heart", true, false).length() < Family.words("heart", true, true).length(), "short notes for early readers")
	suite.check(Family.words("heart", false, true) != Family.words("heart", true, true), "older readers still hear a younger sender's voice")
	suite.check(Family.store_person("", "Papa", "Parent", "", "", false), "add a relative without creating a garden")
	var papa: String = Family.tree()[0].id
	suite.check(Family.store_person("", "Rose", "Parent", papa, "She grew tomatoes.", true, "Tuscany"), "add a remembered grandparent")
	var rose: String = Family.tree()[1].id
	suite.check(not Family.store_person(papa, "Papa", "Parent", rose, "", false), "cannot make a loop")
	suite.check(not Family.remove_person(papa), "cannot orphan a relative")
	suite.check(Family.store_person(papa, "Dad", "Parent", "", "", false) and Family.tree()[1].of == papa and Family.tree()[1].origin == "Tuscany", "renaming preserves connections and memories")
	suite.check(Family.remove_person(rose) and Family.remove_person(papa) and Family.tree().is_empty(), "parents can remove a branch leaf first")
	for key in saved:
		Settings.set_value(key, saved[key])
