extends GutTest
## The scanned materials (ShipScans): every finish that names a set finds its three
## maps, and a material it paints over takes them, at the scan's real size.


func test_every_scan_finds_its_maps() -> void:
	for finish: int in ShipScans.SCANS:
		var set_name: String = ShipScans.SCANS[finish][0]
		for kind: String in ShipScans.MAPS:
			var path := ShipScans.PATH % [set_name, set_name, kind]
			assert_true(ResourceLoader.exists(path), "%s is there" % path)


func test_a_finish_with_a_scan_is_painted_over() -> void:
	var material := ShaderMaterial.new()
	material.shader = ShipArt.SHADER
	ShipScans.lay(material, ShipMesh.Finish.DECK)
	assert_eq(material.get_shader_parameter("scan_strength"), 1.0)
	assert_eq(material.get_shader_parameter("scan_size"), ShipScans.SCANS[ShipMesh.Finish.DECK][1])
	assert_true(material.get_shader_parameter("scan_turn"), "a deck's grain runs fore and aft")
	for kind: String in ShipScans.MAPS:
		assert_true(material.get_shader_parameter("scan_" + kind) is Texture2D, kind)


func test_a_finish_without_one_is_left_plain() -> void:
	var material := ShaderMaterial.new()
	material.shader = ShipArt.SHADER
	ShipScans.lay(material, ShipMesh.Finish.PLAIN)
	assert_eq(material.get_shader_parameter("scan_strength"), null)
