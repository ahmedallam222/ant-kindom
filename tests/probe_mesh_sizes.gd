extends SceneTree
const ModelLib = preload('res://src/ModelLib.gd')
func _init() -> void:
	for id in ['mossy_rock','pinecone','fallen_leaf','acorn','twig_arch','grass_bermuda_01','wood_sorrel_01','mushroom_cluster','clover_quaternius','crown_cap_prop']:
		var m: Mesh = ModelLib.mesh_of(id)
		if m == null:
			print('MISS ', id); continue
		var aabb := m.get_aabb()
		print('SIZE ', id, ' size=', aabb.size, ' tris=', ModelLib.triangle_count(ModelLib.instantiate(id)), ' mat=', m.surface_get_material(0) != null)
	quit()
