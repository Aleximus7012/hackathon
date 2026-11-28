extends Node3D

# Collision for the large flat ground plus invisible level borders and tree trunks.
const MAP_CENTER_Z: float = -77.0
const MAP_HALF_WIDTH: float = 147.0
const MAP_HALF_DEPTH: float = 80.5
const BORDER_HEIGHT: float = 4.0

func _ready() -> void:
	_add_box_body("GroundCollision", Vector3(0.0, -0.35, MAP_CENTER_Z), Vector3(294.0, 0.7, 161.0))
	_add_box_body("WestBorder", Vector3(-MAP_HALF_WIDTH, 1.6, MAP_CENTER_Z), Vector3(1.0, BORDER_HEIGHT, 163.0))
	_add_box_body("EastBorder", Vector3(MAP_HALF_WIDTH, 1.6, MAP_CENTER_Z), Vector3(1.0, BORDER_HEIGHT, 163.0))
	_add_box_body("NorthBorder", Vector3(0.0, 1.6, 3.0), Vector3(295.0, BORDER_HEIGHT, 1.0))
	_add_box_body("SouthBorder", Vector3(0.0, 1.6, -157.0), Vector3(295.0, BORDER_HEIGHT, 1.0))
	_add_tree_trunk_collisions($Test3)

func _add_box_body(body_name: String, body_position: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = body_name
	body.position = body_position
	add_child(body)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)

func _add_tree_trunk_collisions(node: Node) -> void:
	for child in node.get_children():
		if child is MeshInstance3D and String(child.name).begins_with("Tree_1FIX"):
			var tree := child as MeshInstance3D
			var local_base: Vector3 = to_local(tree.global_position)
			var body := StaticBody3D.new()
			body.name = "TreeTrunk_" + String(tree.name)
			body.position = local_base + Vector3(0.0, 1.35, 0.0)
			add_child(body)
			var collision := CollisionShape3D.new()
			var shape := CylinderShape3D.new()
			shape.radius = 0.42
			shape.height = 2.7
			collision.shape = shape
			body.add_child(collision)
		if child.get_child_count() > 0:
			_add_tree_trunk_collisions(child)
