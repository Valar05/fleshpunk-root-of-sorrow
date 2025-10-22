extends NavigationRegion3D

@export var bake_root: Node3D   # set this to the node that actually contains your proc geometry

func _ready() -> void:
	call_deferred("_rebake_runtime_nav")

func _rebake_runtime_nav() -> void:
	await get_tree().process_frame  # ensure your proc meshes/colliders are in the tree

	# 1) Make sure the region has its own NavigationMesh resource
	if navigation_mesh == null:
		navigation_mesh = NavigationMesh.new()
	var nm := navigation_mesh

	enabled = false  # disable while (re)building

	# 3) Collect source geometry from the subtree that contains your generated meshes
	var source := NavigationMeshSourceGeometryData3D.new()
	var root := bake_root if bake_root else self
	NavigationServer3D.parse_source_geometry_data(nm, source, root)

	# 4) Bake the navmesh from the parsed source geometry
	nm.clear()
	NavigationMeshGenerator.bake_from_source_geometry_data(nm, source)

	# 5) Re-assign and enable so the NavigationServer merges it into the map
	navigation_mesh = nm
	enabled = true

	await get_tree().process_frame  # give the server one frame to integrate
	print("Nav polys:", nm.get_polygon_count())
