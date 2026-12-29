extends "res://lab/drive.gd"
# Developer-only game difficulty picker, in a separate editor instance.
# No bonus stats, free currency, free weapons, preselected cards or pets.
var checked = false


func test_drive_tour():
	if not OS.has_feature("editor") or Platform.get_type_as_string()!="LOCAL" or OS.get_user_data_dir().get_file()!="BrotatoBallastLab":
		check(false,"editor lab only")
		finish()
		return
	DebugService.unlock_all_difficulties = true
	expedition(false)


func match_item(root, ident):
	if ident=="difficulty":
		for option in ItemService.difficulties:
			if option.value==5:
				print("DANGER picking ",option.my_id," value=",option.value)
				return .match_item(root,option.my_id)
		return null
	return .match_item(root,ident)


func drive_input(a):
	if not checked:
		checked=true
		DebugService.unlock_all_difficulties = false
		check(RunData.current_difficulty==5 and RunData.current_wave==1,"native danger 5 from wave one")
		print("DANGER start=",RunData.current_difficulty," hp=",a.pilot.max_stats.health," equipment=",a.gear)
	.drive_input(a)
