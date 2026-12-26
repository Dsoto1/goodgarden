extends "res://scripts/ui/academy/academy_page.gd"
## One strand of a subject ("Number"): its skills from the first steps on, and
## what this child's garden can say about each. args: subject, strand.

func build() -> void:
	var map := Registry.map() as Curriculum
	var learner: RefCounted = desk.learner()
	var reach := map.extent(args.subject)
	icon = "tree"
	words(self, "From the first steps on. The order is advice: nothing here is closed, and a child may begin anywhere.", "SmallLabel")
	for strand: Dictionary in reach.strands:
		if strand.id != args.strand:
			continue
		title = "%s: %s" % [Registry.subject_name(Curriculum.SHELVES.get(args.subject, "")), strand.label]
		for s: Dictionary in strand.skills:
			var under: String = learner.words(s.id) if s.status == "existing" or learner.worked_on(s.id) else tr("The garden has nothing for this yet. You can plan something of your own.")
			row(self, s.label, "%s  ·  %s" % [Registry.level_short(s.level), under], skill_icon(learner, s.id), func() -> void: desk.go("skill", {"skill": s.id})).set_meta(&"skill", s.id)
