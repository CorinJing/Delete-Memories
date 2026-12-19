extends SceneTree
func _initialize():
	var f=FileAccess.open("res://build/Godot-LICENSE.txt",FileAccess.WRITE)
	f.store_string(Engine.get_license_text()+"\n")
	var licenses=Engine.get_license_info()
	for item in Engine.get_copyright_info():
		f.store_line(item.name)
		for part in item.parts:
			for line in part.copyright:f.store_line("Copyright "+line)
			f.store_line(part.license)
	for id in licenses:f.store_string("\n"+id+"\n"+licenses[id]+"\n")
	quit()
