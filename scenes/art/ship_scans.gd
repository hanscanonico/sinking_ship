class_name ShipScans
extends RefCounted
## The scanned materials the ship's finishes are painted over (ship.gdshaderinc's scan_*,
## #874): Poly Haven's CC0 scans, packed into assets/textures by `make textures`
## (tools/fetch_textures.py) and recorded in assets/LICENSES.md. The paint's colour stays
## the palette's; a scan lends it grain, wear, grime, relief and roughness.

## Per finish: its set in assets/textures, the metres a tile of it spans — the scan's own,
## so it lies at real size — and whether it is turned a quarter, so a wood's grain runs
## fore and aft on a deck and along a hold's boards. A finish not here has none.
const SCANS := {
	ShipMesh.Finish.DECK: ["grain", 1.83, true],
	ShipMesh.Finish.ROUGH: ["grain", 1.83, true],
	ShipMesh.Finish.CABIN: ["matchboard", 1.8, false],
	ShipMesh.Finish.HULL: ["paint", 1.0, false],
	ShipMesh.Finish.HOUSE: ["paint", 1.0, false],
	ShipMesh.Finish.FUNNEL: ["paint", 1.0, false],
	ShipMesh.Finish.PLATE: ["paint", 1.0, false],
}
const MAPS: Array[String] = ["detail", "normal", "orm"]
const PATH := "res://assets/textures/%s/%s_%s.jpg"


## Paints [param material] (ship.gdshaderinc) over with the scan [param finish] is laid in,
## if any.
static func lay(material: ShaderMaterial, finish: int) -> void:
	if not SCANS.has(finish):
		return
	var scan: Array = SCANS[finish]
	var set_name: String = scan[0]
	for kind: String in MAPS:
		material.set_shader_parameter("scan_" + kind, load(PATH % [set_name, set_name, kind]))
	material.set_shader_parameter("scan_size", scan[1])
	material.set_shader_parameter("scan_turn", scan[2])
	material.set_shader_parameter("scan_strength", 1.0)
