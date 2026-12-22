extends SceneTree
## Convert the offline forge output into native Godot resources.
const IN = "res://weapon/.work/"
const OUT = "res://weapon/"

func _initialize() -> void:
	for name in DirAccess.get_files_at(IN):
		if name.ends_with(".mesh"):
			var source := FileAccess.open(IN + name, FileAccess.READ)
			var count := source.get_32()
			var index_count := source.get_32()
			var data := []
			data.resize(Mesh.ARRAY_MAX)
			data[Mesh.ARRAY_VERTEX] = source.get_buffer(12 * count).to_vector3_array()
			data[Mesh.ARRAY_NORMAL] = source.get_buffer(12 * count).to_vector3_array()
			data[Mesh.ARRAY_COLOR] = source.get_buffer(16 * count).to_color_array()
			data[Mesh.ARRAY_TEX_UV] = source.get_buffer(8 * count).to_vector2_array()
			data[Mesh.ARRAY_TEX_UV2] = source.get_buffer(8 * count).to_vector2_array()
			data[Mesh.ARRAY_INDEX] = source.get_buffer(4 * index_count).to_int32_array()
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
			assert(ResourceSaver.save(mesh, OUT + name.get_basename() + ".res", ResourceSaver.FLAG_COMPRESS) == OK)
		elif name.ends_with(".png"):
			var img := Image.load_from_file(IN + name)
			img.generate_mipmaps()
			var texture := ImageTexture.create_from_image(img)
			assert(ResourceSaver.save(texture, OUT + name.get_basename() + ".res", ResourceSaver.FLAG_COMPRESS) == OK)
	quit()

