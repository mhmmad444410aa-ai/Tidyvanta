extends RefCounted
# Manifest generated from the official CC0 archives before editor import.
var paths: Dictionary = {}
var scenes: Dictionary = {}
var satin_materials: Dictionary = {}

func _init() -> void:
	if FileAccess.file_exists("res://data/model_manifest.json"):
		var f := FileAccess.open("res://data/model_manifest.json",FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			paths = parsed

func get_scene(kind: String) -> PackedScene:
	if scenes.has(kind):
		return scenes[kind]
	if not paths.has(kind):
		return null
	var path: String = paths[kind]
	if not ResourceLoader.exists(path,"PackedScene"):
		return null
	var scene := load(path) as PackedScene
	if scene != null:
		scenes[kind] = scene
	return scene

func bounds_of(node: Node, parent_transform: Transform3D = Transform3D.IDENTITY) -> AABB:
	var transform := parent_transform
	if node is Node3D:
		transform = parent_transform * (node as Node3D).transform
	var result := AABB()
	var found := false
	if node is MeshInstance3D:
		result = transform * (node as MeshInstance3D).get_aabb()
		found = result.size.length() > 0.0001
	for child in node.get_children():
		var child_box := bounds_of(child,transform)
		if child_box.size.length() <= 0.0001:
			continue
		result = result.merge(child_box) if found else child_box
		found = true
	return result

func attach(kind: String, parent: Node3D, footprint: Vector2, height: float = 1.0) -> Node3D:
	var scene := get_scene(kind)
	if scene == null:
		return null
	var obj := scene.instantiate() as Node3D
	if obj == null:
		return null
	var orient := Node3D.new()
	orient.add_child(obj)
	if kind in ["spoon","fork","knife","whisk"]:
		apply_satin_metal(obj)
	var bounds := bounds_of(orient)
	if bounds.size.x < 0.00001 or bounds.size.z < 0.00001 or bounds.size.y < 0.00001:
		orient.free()
		return null
	# Fit the long axis to the logical rectangular footprint, without stretching.
	if str(paths.get(kind,"")).contains("/external_curated/") and absf(footprint.x-footprint.y)>0.05:
		var normal_fit := minf(footprint.x/bounds.size.x,footprint.y/bounds.size.z)
		var turned_fit := minf(footprint.x/bounds.size.z,footprint.y/bounds.size.x)
		if turned_fit>normal_fit*1.10:
			orient.rotation.y = PI/2.0
			bounds = bounds_of(orient)
	var scale_factor := minf(minf(footprint.x/bounds.size.x,footprint.y/bounds.size.z),height/bounds.size.y)
	var pivot := Node3D.new()
	parent.add_child(pivot)
	pivot.scale = Vector3.ONE * scale_factor
	pivot.add_child(orient)
	orient.position -= Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
	return pivot

# The curated cutlery uses its own imported mesh materials. Keep them alive
# alongside the PackedScene, rather than allocating surface overrides per drag.
func apply_satin_metal(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh != null:
			for i in range(mesh_instance.mesh.get_surface_count()):
				var original := mesh_instance.mesh.surface_get_material(i)
				if original is StandardMaterial3D:
					var key := original.get_instance_id()
					if not satin_materials.has(key):
						original.metallic = 0.10
						original.roughness = 0.78
						original.metallic_specular = 0.12
						satin_materials[key] = original
	for child in node.get_children():
		apply_satin_metal(child)
