extends RefCounted
const Family := preload("res://scripts/family.gd")
const TreeView := preload("res://scripts/ui/family_tree_view.gd")
const Oak := preload("res://scripts/world/family_oak.gd")
const Post := preload("res://scripts/ui/family_post.gd")


static func run(suite: Node) -> void:
	layouts(suite)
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
	await views(suite)
	for key in saved:
		Settings.set_value(key, saved[key])


static func _p(id: String, role: String, of := "", remembered := false) -> Dictionary:
	return {"id": id, "name": "Name " + id, "role": role, "of": of, "story": "", "remembered": remembered, "origin": ""}


## Every person sits inside the picture, no two overlap on a line, and
## older generations are higher up.
static func _tidy(suite: Node, rows: Array, width: float, text: float, what: String) -> Dictionary:
	var m := TreeView.metrics(text)
	var l := TreeView.arrange(rows, width, m)
	var ok: bool = l.at.size() == rows.size() + 1
	var apart := true
	for line: Array in l.lines:
		for k in line.size():
			var x: float = l.at[line[k]].x
			ok = ok and x - m.slot / 2.0 >= -0.5 and x + m.slot / 2.0 <= width + 0.5
			if k > 0:
				apart = apart and x - l.at[line[k - 1]].x >= m.slot - 0.5
	suite.check(ok, what + ": everyone is placed inside the picture")
	suite.check(apart, what + ": no two people overlap")
	var rising := true
	for p in rows:
		var by_id := {}
		for q in rows:
			by_id[q.id] = q
		var a := TreeView.anchor_of(p, by_id)
		if l.gen[p.id] > l.gen[a]:
			rising = rising and l.at[p.id].y < l.at[a].y
	suite.check(rising, what + ": older generations sit higher in the crown")
	var roomy := true
	for i in range(1, l.lines.size()):
		var low: float = l.at[l.lines[i - 1][0]].y - (14.0 if l.lines[i - 1][0] == "" else 0.0)
		roomy = roomy and low - l.at[l.lines[i][0]].y >= m.line - 0.5
	suite.check(roomy, what + ": each line has room for two lines of name")
	return l


static func layouts(suite: Node) -> void:
	var gens := TreeView.generations([_p("m", "Parent"), _p("g", "Grandparent", "m"), _p("gg", "Great-grandparent", "g"),
		_p("u", "Uncle"), _p("s", "Sibling"), _p("c", "Cousin", "u"), _p("x", "Other relative", "missing")])
	suite.check(gens.m == 1 and gens.g == 3 and gens.gg == 6 and gens.u == 1 and gens.s == 0 and gens.c == 1 and gens.x == 0,
		"generations follow the role and the person it hangs from (%s)" % gens)
	for text: float in [1.0, 1.6]:
		var m := TreeView.metrics(text)
		suite.check(m.disc >= 56 and m.button.x >= 56 and m.button.y >= 56, "every person is a big tap target at text %.1f" % text)
		var only := TreeView.arrange([], 760, m)
		suite.check(only.lines == [[""]] and is_equal_approx(only.at[""].x, 380.0), "only the child: the child stands in the middle")
		var four := [_p("mum", "Parent"), _p("dad", "Parent"), _p("g1", "Parent", "mum"), _p("g2", "Parent", "mum"),
			_p("g3", "Parent", "dad"), _p("g4", "Parent", "dad")]
		var l := _tidy(suite, four, 760, text, "two parents, four grandparents at %.1f" % text)
		suite.check(l.at.mum.x < l.at[""].x and l.at.dad.x > l.at[""].x, "one parent each side of the trunk")
		suite.check(maxf(l.at.g1.x, l.at.g2.x) < minf(l.at.g3.x, l.at.g4.x), "each parent's family stays on their side")
		var big: Array = [_p("mum", "Parent"), _p("dad", "Parent")]
		for i in 4:
			big.append(_p("s%d" % i, "Sibling"))
			big.append(_p("gm%d" % i, "Parent", "mum" if i < 2 else "dad", i == 1))
			big.append(_p("a%d" % i, "Aunt" if i % 2 else "Uncle"))
			big.append(_p("c%d" % i, "Cousin"))
			big.append(_p("gg%d" % i, "Grandparent", "mum" if i < 2 else "dad", true))
			big.append(_p("k%d" % i, "Other relative", "s%d" % i))
		big.append(_p("n1", "Sibling", "s0"))
		big.append(_p("n2", "Cousin", "s1"))
		big.append(_p("n3", "Other relative", "gm0"))
		big.append(_p("n4", "Guardian"))
		suite.check(big.size() == 30, "a big family of thirty")
		var bl := _tidy(suite, big, 760, text, "a big family at %.1f" % text)
		suite.check(bl.lines.size() > 4, "a crowded generation wraps onto more lines")
		suite.check(bl.at.s0.y > bl.at.mum.y and bl.at.n1.y > bl.at.mum.y, "siblings and people hung from them stay low by the trunk")
		var clear := true
		for line: Array in bl.lines:
			if not "" in line:
				for id: String in line:
					if bl.gen[id] == 0:
						clear = clear and absf(bl.at[id].x - 380.0) >= m.slot / 2.0
		suite.check(clear, "a crowded low branch leaves the trunk clear")
		var chain: Array = [_p("c0", "Great-grandparent")]
		for i in range(1, 8):
			chain.append(_p("c%d" % i, "Great-grandparent", "c%d" % (i - 1)))
		var cl := _tidy(suite, chain, 760, text, "a deep chain at %.1f" % text)
		suite.check(cl.height > cl.lines.size() * 100, "a deep chain makes a tall tree that scrolls")
		_tidy(suite, big, 420, text, "a big family on a narrow screen at %.1f" % text)
	var narrow := TreeView.spread([10.0, 10.0, 10.0], [1.0, 1.0, 1.0], 100.0, 50.0, 400.0)
	suite.check(narrow == [50.0, 150.0, 250.0], "people pushed against the edge slide inward (%s)" % [narrow])
	suite.eq(TreeView.relation(_p("a", "Grandparent"), ""), "My grandparent", "a relative of the child")
	suite.eq(TreeView.relation(_p("a", "Parent", "b"), "Papa"), "Parent of Papa", "a relative of a relative")


static func _id(nickname: String) -> String:
	for p in Family.tree():
		if p.name == nickname:
			return p.id
	return ""


static func views(suite: Node) -> void:
	var text: float = Settings.get_value("text_scale")
	Settings.set_value("family_tree", [])
	Family.share_tree(false)
	# The great oak: plain until the tree is shown in this garden.
	var stage := Node3D.new()
	suite.add_child(stage)
	var oak: Node3D = Oak.new()
	stage.add_child(oak)
	suite.check(oak.hanging().lanterns == 0 and not oak.look.is_available(), "the oak is just an oak while the tree is hidden")
	suite.check(Family.store_person("", "Ada", "Parent", "", "", false), "a pretend parent")
	var ada: String = Family.tree()[0].id
	suite.check(Family.store_person("", "Bea", "Parent", ada, "", true), "a pretend remembered grandparent")
	suite.check(Family.store_person("", "Cy", "Sibling", "", "", false), "a pretend sibling")
	suite.check(oak.hanging().lanterns == 0 and oak.decor.get_child_count() == 0, "a tree in another garden hangs nothing here")
	Family.share_tree(true)
	suite.eq(oak.hanging(), {"lanterns": 2, "blossoms": 1}, "a lantern for each person and a blossom for the remembered")
	suite.check(oak.look.is_available(), "Look at our family tree is offered by the oak")
	var meshes: Array = oak.decor.find_children("*", "MeshInstance3D", true, false).filter(func(mi: MeshInstance3D) -> bool: return mi.mesh != null)
	suite.check(meshes.size() >= 1 and meshes.size() <= 2, "the hangings are one or two meshes (%d)" % meshes.size())
	var words := ""
	for c in oak.find_children("*", "Label3D", true, false):
		words += (c as Label3D).text
	suite.check(words.is_empty(), "no names in the world")
	stage.queue_free()
	# The album's picture tree, at the largest text size.
	for size: float in [1.0, 1.6]:
		Settings.set_value("text_scale", size)
		var view: Control = TreeView.new(Family.tree())
		view.size = Vector2(760, 10)
		suite.add_child(view)
		var b: Button = view.medallion(ada)
		suite.check(b != null and b.size.x >= 56 and b.size.y >= 56, "each person is a big round button at %.1f" % size)
		suite.check(str(b.get_meta(&"spoken")) == "Ada. My parent", "a name and relation to hear (%s)" % b.get_meta(&"spoken"))
		var bea: Button = view.medallion(_id("Bea"))
		suite.check(str(bea.get_meta(&"spoken")).ends_with("Parent of Ada. In loving memory"), "a remembered grandparent")
		var cy: Button = view.medallion(_id("Cy"))
		suite.check(view.first() == cy, "focus starts at the foot of the tree")
		suite.check(not cy.focus_neighbor_top.is_empty() and view.get_node(cy.focus_neighbor_top) == b, "up moves into the crown")
		suite.check(view.get_node(b.focus_neighbor_top) == bea and view.get_node(bea.focus_neighbor_bottom) == b, "up and down between generations")
		suite.check(view.custom_minimum_size.y > 300, "the picture is tall enough for the tree")
		view.queue_free()
	Settings.set_value("text_scale", text)
	# The oak opens the album straight on the tree.
	var post: Control = Post.new()
	suite.add_child(post)
	post.show_tree()
	await suite.get_tree().process_frame
	suite.check(post.find_children("*", "", true, false).any(func(n: Node) -> bool: return n.get_script() == TreeView), "the oak opens the picture tree")
	var tree_view: Control = post.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.get_script() == TreeView)[0]
	tree_view.chosen.emit(Family.tree().filter(func(p: Dictionary) -> bool: return p.name == "Bea")[0])
	await suite.get_tree().process_frame
	suite.check(post.find_children("*", "", true, false).all(func(n: Node) -> bool: return n.get_script() != TreeView or n.is_queued_for_deletion()), "a tap opens that person's page")
	post.close()
	Family.share_tree(false)
	Settings.set_value("family_tree", [])
