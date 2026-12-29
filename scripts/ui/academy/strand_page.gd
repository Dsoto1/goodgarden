extends "res://scripts/ui/academy/academy_page.gd"
## One strand of a subject ("Number"): its skills from the first steps on, and
## what this child's garden can say about each. args: subject, strand.

func build() -> void:
	var map := Registry.map() as Curriculum
	var learner: RefCounted = desk.learner()
	var reach := map.extent(args.subject)
	small(self, "In a suggested order. A child can start anywhere.")
	var box := list()
	for strand: Dictionary in reach.strands:
		if strand.id != args.strand:
			continue
		title = "%s: %s" % [Registry.subject_name(Curriculum.SHELVES.get(args.subject, "")), strand.label]
		for s: Dictionary in strand.skills:
			var under := tr(skill_words(learner, s.id)) if s.status == "existing" or learner.worked_on(s.id) else tr("No lesson in the game yet")
			var line := row(box, s.label, "%s  ·  %s" % [Registry.level_short(s.level), under], func() -> void: desk.go("skill", {"skill": s.id}))
			line.set_meta(&"skill", s.id)
			var part := line.get_child(0)
			var state := "yes" if learner.shown_alone(s.id) else "seedling" if learner.worked_on(s.id) or learner.has(s.id, "encountered") else ""
			# Keep the wording too. An open circle marks a skill still to try.
			var mark := Look.Stage.new(state, s.status == "existing")
			part.add_child(mark)
			part.move_child(mark, 0)
