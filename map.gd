extends RefCounted
## Loads the supplied GoobLabs laboratory GLB as the playable environment.

const LAB_SCENE := preload("res://assets/goobslabsfinal.glb")

static func build(root: Node3D) -> void:
	var env := WorldEnvironment.new()
	env.name = "GoobLabsWorldEnvironment"
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.025, 0.032, 0.042)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.72, 0.76, 0.84)
	e.ambient_light_energy = 0.85
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	env.environment = e
	root.add_child(env)

	var fill := DirectionalLight3D.new()
	fill.name = "LaboratoryFillLight"
	fill.rotation_degrees = Vector3(-52, 28, 0)
	fill.light_energy = 0.35
	fill.shadow_enabled = false
	root.add_child(fill)

	var lab := LAB_SCENE.instantiate()
	lab.name = "GoobLabsFinalMap"
	root.add_child(lab)
	_add_static_collisions(lab)

static func _add_static_collisions(node: Node) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			var mesh_node := child as MeshInstance3D
			if mesh_node.mesh and _should_collide(mesh_node.name):
				mesh_node.create_trimesh_collision()
		_add_static_collisions(child)

static func _should_collide(node_name: String) -> bool:
	var name := node_name.to_lower()
	for ignored in ["glass", "light", "liquid", "details", "cable", "sign", "board", "pcstation", "helix", "railings"]:
		if ignored in name:
			return false
	for solid in ["floor", "walls", "wainscot", "pilaster", "pillar", "shell", "doorframe", "containmentcell", "specimentank", "mezzanine_slab", "mezzanine_stairs", "controlwall", "research", "table", "shelf", "machine", "pipe", "ventilation"]:
		if solid in name:
			return true
	return false
