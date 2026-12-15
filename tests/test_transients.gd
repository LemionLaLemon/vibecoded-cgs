extends RefCounted
## FSAR Chapter 15 transient catalogue (sim/malfunctions/transient_catalog.gd): each section heading must exist.

const CHAPTERS: String = "/home/lemion/Nuclear_Docs/CGS_FSAR/chapters/"


func test_each_section_heading_exists_in_its_file(t: Object) -> void:
	for e: Dictionary in TransientCatalog.EVENTS:
		var path: String = CHAPTERS + e["file"]
		t.check(FileAccess.file_exists(path), "FSAR file for %s exists" % e["id"])
		if not FileAccess.file_exists(path):
			continue
		var text: String = FileAccess.get_file_as_string(path)
		t.check(text.contains("#### " + e["section"] + " "), "section %s heading present for %s" % [e["section"], e["id"]])


func test_plan_events_are_all_present(t: Object) -> void:
	for id: String in ["TT-BYPASS", "MSIV", "LOFW", "RPT", "CRD-DROP", "SBLOCA", "LBLOCA", "LOOP", "ATWS"]:
		t.check(not TransientCatalog.find(id).is_empty(), "plan event %s catalogued" % id)
