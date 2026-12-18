class_name HeroBuilder
extends RefCounted
## Builds an original low-poly Punjabi-style character from primitives.
## style 0 = turban + beard + moustache, style 1 = hair + braid (no beard).


static func mat(c: Color, rough: float = 0.85) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = c
    m.roughness = rough
    return m


static func part(parent: Node3D, mesh: Mesh, c: Color, pos: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    mi.mesh = mesh
    mi.material_override = mat(c)
    mi.position = pos
    mi.scale = scl
    mi.rotation = rot
    parent.add_child(mi)
    return mi


static func sphere(r: float) -> SphereMesh:
    var s := SphereMesh.new()
    s.radius = r
    s.height = r * 2.0
    s.radial_segments = 16
    s.rings = 8
    return s


static func cyl(top: float, bottom: float, h: float) -> CylinderMesh:
    var c := CylinderMesh.new()
    c.top_radius = top
    c.bottom_radius = bottom
    c.height = h
    c.radial_segments = 12
    c.rings = 1
    return c


static func box(size: Vector3) -> BoxMesh:
    var b := BoxMesh.new()
    b.size = size
    return b


static func torus(inner: float, outer: float) -> TorusMesh:
    var t := TorusMesh.new()
    t.inner_radius = inner
    t.outer_radius = outer
    t.rings = 16
    t.ring_segments = 8
    return t


static func build(turban: Color, kurta: Color, pants: Color, skin: Color, style: int = 0) -> Dictionary:
    var root := Node3D.new()
    var dark := Color(0.08, 0.06, 0.05)

    var legs := []
    for side in [-1.0, 1.0]:
        var pivot := Node3D.new()
        pivot.position = Vector3(0.12 * side, 0.92, 0.0)
        root.add_child(pivot)
        part(pivot, cyl(0.1, 0.075, 0.9), pants, Vector3(0, -0.45, 0))
        part(pivot, box(Vector3(0.14, 0.09, 0.28)), Color(0.15, 0.1, 0.07), Vector3(0, -0.9, 0.05))
        legs.append(pivot)

    var torso := Node3D.new()
    torso.position = Vector3(0, 1.3, 0)
    root.add_child(torso)
    part(torso, cyl(0.22, 0.26, 0.75), kurta, Vector3.ZERO, Vector3(1, 1, 0.72))
    part(root, cyl(0.26, 0.3, 0.4), kurta, Vector3(0, 0.88, 0), Vector3(1, 1, 0.8))
    part(root, cyl(0.27, 0.27, 0.07), turban, Vector3(0, 1.0, 0), Vector3(1, 1, 0.78))

    var arms := []
    for side in [-1.0, 1.0]:
        var ap := Node3D.new()
        ap.position = Vector3(0.31 * side, 1.62, 0)
        root.add_child(ap)
        part(ap, cyl(0.07, 0.06, 0.55), kurta, Vector3(0, -0.28, 0))
        part(ap, sphere(0.065), skin, Vector3(0, -0.6, 0))
        arms.append(ap)

    part(root, cyl(0.07, 0.07, 0.12), skin, Vector3(0, 1.72, 0))
    var head := Node3D.new()
    head.position = Vector3(0, 1.88, 0)
    root.add_child(head)
    part(head, sphere(0.16), skin, Vector3.ZERO, Vector3(0.95, 1.1, 1.0))
    for side in [-1.0, 1.0]:
        part(head, sphere(0.03), Color.WHITE, Vector3(0.06 * side, 0.03, 0.14), Vector3(1, 0.8, 0.6))
        part(head, sphere(0.016), dark, Vector3(0.06 * side, 0.03, 0.163))
        part(head, box(Vector3(0.07, 0.014, 0.02)), dark, Vector3(0.06 * side, 0.085, 0.145))
    part(head, sphere(0.025), skin.darkened(0.08), Vector3(0, -0.015, 0.16))

    if style == 0:
        part(head, box(Vector3(0.15, 0.025, 0.03)), dark, Vector3(0, -0.06, 0.15))
        part(head, sphere(0.14), dark, Vector3(0, -0.115, 0.04), Vector3(1.0, 0.7, 0.85))
        part(head, sphere(0.19), turban, Vector3(0, 0.1, -0.005), Vector3(1.0, 0.9, 1.08))
        part(head, torus(0.165, 0.225), turban.darkened(0.15), Vector3(0, 0.07, 0), Vector3(1, 1, 1.08), Vector3(deg_to_rad(-12), 0, 0))
        part(head, torus(0.15, 0.21), turban.lightened(0.12), Vector3(0, 0.15, 0), Vector3(1, 1, 1.08), Vector3(deg_to_rad(10), 0, 0))
    else:
        part(head, sphere(0.17), dark, Vector3(0, 0.06, -0.03), Vector3(1.0, 1.0, 1.05))
        part(head, cyl(0.04, 0.03, 0.6), dark, Vector3(0, -0.25, -0.17))

    return {"root": root, "torso": torso, "head": head, "arm_l": arms[0], "arm_r": arms[1], "leg_l": legs[0], "leg_r": legs[1]}
