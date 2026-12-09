extends RefCounted
# Manifest generated from the official CC0 archives before editor import.
var paths: Dictionary = {}
var scenes: Dictionary = {}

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
	var bounds := bounds_of(obj)
	if bounds.size.x < 0.00001 or bounds.size.z < 0.00001 or bounds.size.y < 0.00001:
		obj.free()
		return null
	var scale_factor := minf(minf(footprint.x/bounds.size.x,footprint.y/bounds.size.z),height/bounds.size.y)
	var pivot := Node3D.new()
	parent.add_child(pivot)
	pivot.scale = Vector3.ONE * scale_factor
	pivot.add_child(obj)
	obj.position -= Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
	return pivot
