extends SceneTree
func _init():
	var w := Node3D.new(); root.add_child(w); root.size = Vector2i(1900, 1100)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = 1; e.environment.background_color = Color(.35,.35,.32); e.environment.ambient_light_source = 2; e.environment.ambient_light_color = Color.WHITE; e.environment.ambient_light_energy = .6; w.add_child(e)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-.9,.5,0); l.light_energy=.9; w.add_child(l)
	var c := Camera3D.new(); w.add_child(c); c.position = Vector3(12.5, 9.5, 17.5); c.look_at_from_position(c.position, Vector3(12.5,0,5.2)); c.fov = 52
	var i := 0
	for f in DirAccess.get_files_at("res://assets/modelli"):
		if f.ends_with(".glb"):
			var n: Node3D = load("res://assets/modelli/" + f).instantiate(); w.add_child(n); n.position = Vector3((i % 11) * 2.5, 0, (i / 11) * 2.9)
			var t := Label3D.new(); t.text = f.get_basename(); t.position = n.position + Vector3(0,.05,1.15); t.rotation.x=-1.0; t.font_size=48; w.add_child(t); i += 1
	for k in 12: await process_frame
	root.get_texture().get_image().save_jpg("/home/claude/work/vetrina.jpg"); quit()
