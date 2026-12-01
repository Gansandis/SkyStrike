extends Node3D

enum { MENU, PLAY, PAUSED, OVER }

class Enemy:
    var n: Node3D
    var kind := 1
    var yaw := 0.0
    var pitch := 0.0
    var roll := 0.0
    var spd := 110.0
    var hp := 80.0
    var hp0 := 1.0
    var r := 12.0
    var tr := 1.0
    var ft := 1.0
    var cnt := 0
    var mt := 6.0

class Bullet:
    var n: MeshInstance3D
    var v := Vector3.ZERO
    var l := 1.4
    var own := true

class Missile:
    var n: Node3D
    var d := Vector3.FORWARD
    var tgt: Node3D = null
    var te = null
    var own := false
    var l := 9.0
    var sp := 270.0
    var tn := 1.0
    var pt := 0.0

class Part:
    var n: MeshInstance3D
    var m: StandardMaterial3D
    var l := 1.0
    var mx := 1.0
    var v := Vector3.ZERO
    var g := 0.0

var state := MENU
var sz := Vector2(1280, 720)
var s := 1.3
var cam: Camera3D
var sea: MeshInstance3D
var pj: Node3D
var pflame: Node3D
var hud: Control
var isl: Array = []
var enemies: Array = []
var bullets: Array = []
var missiles: Array = []
var parts: Array = []
var bmp: StandardMaterial3D
var bme: StandardMaterial3D
var mmat: StandardMaterial3D
var pmesh: SphereMesh
var hp := 100.0
var spd := 140.0
var thr := 0.6
var flares := 30
var msl := 8
var flare_t := 0.0
var score := 0
var wave := 1
var max_e := 1.0
var next_t := -1.0
var assist := true
var sx := 0.0
var sy := 0.0
var firing := false
var fcd := 0.0
var lock_c = null
var lock_t := 0.0
var hit_f := 0.0
var msg := ""
var msg_t := 0.0
var go_title := ""
var go_sub := ""
var ch := 0.0
var ce := 0.0
var lk_y := 0.0
var lk_p := 0.0
var lk_t := 0.0
var t_stick := -1
var t_gas := -1
var t_fire := -1
var t_cam := -1
var stick_v := Vector2.ZERO
var cam_dir := Vector3(0, 0, -1)
var vel_dir := Vector3(0, 0, -1)
var back_t := 0.0
var ch_v := 0.0
var ce_v := 0.0
var look_pt := Vector3.ZERO
var push_h := 0.0
var push_v := 0.0
var sm_x := 0.0
var sm_y := 0.0
var sens := 1
const SENS_MULT: Array = [0.7, 1.0, 1.3]
const SENS_NAMES: Array = ["ต่ำ", "กลาง", "สูง"]
const CLOUDS := 70
const SEA_SHADER = """
shader_type spatial;
uniform vec3 deep_col : source_color = vec3(0.04, 0.36, 0.60);
uniform vec3 shallow_col : source_color = vec3(0.12, 0.66, 0.88);
varying vec3 wpos;
void vertex() {
    wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
    float a = sin(wpos.x * 0.012 + TIME * 0.7) * 0.5 + 0.5;
    float b = sin(wpos.z * 0.017 - TIME * 0.5 + wpos.x * 0.006) * 0.5 + 0.5;
    float band = a * b;
    vec3 col = mix(deep_col, shallow_col, 0.3 + 0.7 * band);
    float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
    col = mix(col, vec3(0.7, 0.88, 1.0), fr * 0.55);
    float sp = pow(max(0.0, sin(wpos.x * 0.31 + TIME * 2.0) * sin(wpos.z * 0.29 - TIME * 1.6)), 20.0);
    ALBEDO = col;
    ROUGHNESS = 0.28;
    SPECULAR = 0.6;
    EMISSION = vec3(sp * 0.5);
}
"""
var sun_dir := Vector3(0.3, 0.6, 0.7)
var fx_t := 0.0
var g_vis := 0.0
var foam_mat: StandardMaterial3D
var wind: CPUParticles3D
var p_exh: CPUParticles3D
var p_trl: CPUParticles3D
var p_trr: CPUParticles3D
var p_smoke: CPUParticles3D
var p_fire: CPUParticles3D
var p_muz: CPUParticles3D
var p_elight: OmniLight3D
var p_strobe: Node3D
var cl_pos: Array = []
var cl_off: Array = []
var cl_under: Array = []
var cl_mm: MultiMesh
var cl_mm2: MultiMesh
var cl_tick := 0
var braking := false
var t_brake := -1
var pab: Node3D
const DIFF_NAMES: Array = ["ง่าย", "ปกติ", "ยาก"]
var menu_page := 0
var menu_t := 0.0
var diff := 1
var best := 0
var new_best := false
var ab_amt := 0.0

# ---------- helpers ----------
func mat(c: Color, unshaded := false) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = c
    m.roughness = 1.0
    if unshaded:
        m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    return m

func mi(mesh: Mesh, m: Material, pos := Vector3.ZERO) -> MeshInstance3D:
    var n := MeshInstance3D.new()
    n.mesh = mesh
    n.material_override = m
    n.position = pos
    return n

func cyl(top: float, bot: float, h: float, seg := 8) -> CylinderMesh:
    var c := CylinderMesh.new()
    c.top_radius = top
    c.bottom_radius = bot
    c.height = h
    c.radial_segments = seg
    c.rings = 1
    return c

func tri(a: Array) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in 3:
        st.add_vertex(Vector3(a[i * 3], a[i * 3 + 1], a[i * 3 + 2]))
    st.generate_normals()
    return st.commit()

func make_jet(c1: Color, c2: Color, k: int) -> Node3D:
    var g := Node3D.new()
    var m := mat(c1)
    m.metallic = 0.2
    m.roughness = 0.45
    var d := mat(c2)
    d.cull_mode = BaseMaterial3D.CULL_DISABLED
    var b := mi(cyl(0.9, 0.7, 9.0), m)
    b.rotation_degrees.x = 90.0
    var nose := mi(cyl(0.0, 0.7, 4.0), m, Vector3(0, 0, -6.5))
    nose.rotation_degrees.x = -90.0
    var sp := SphereMesh.new()
    sp.radius = 0.7
    sp.height = 1.4
    var glass := mat(Color(0.62, 0.85, 1.0))
    glass.metallic = 0.6
    glass.roughness = 0.1
    var cp := mi(sp, glass, Vector3(0, 0.7, -2))
    cp.scale = Vector3(0.9, 0.8, 2.0)
    g.add_child(b)
    g.add_child(nose)
    g.add_child(cp)
    var wings: Array
    if k == 1:
        wings = [[-0.7, 0, -1.5, -9.5, 0, 4.5, -0.7, 0, 4.5], [0.7, 0, -1.5, 0.7, 0, 4.5, 9.5, 0, 4.5], [-0.6, 0, 3, -3.6, 0, 5.2, -0.6, 0, 5.2], [0.6, 0, 3, 0.6, 0, 5.2, 3.6, 0, 5.2]]
    elif k == 2:
        wings = [[-0.5, 0, -0.5, -4.6, 0, 2.2, -0.5, 0, 2.6], [0.5, 0, -0.5, 0.5, 0, 2.6, 4.6, 0, 2.2]]
    else:
        wings = [[-0.6, 0, -2.5, -7, 0, 3.5, -0.6, 0, 3.5], [0.6, 0, -2.5, 0.6, 0, 3.5, 7, 0, 3.5], [-0.6, 0, -4, -2.8, 0, -1.4, -0.6, 0, -1.4], [0.6, 0, -4, 0.6, 0, -1.4, 2.8, 0, -1.4]]
    for w in wings:
        g.add_child(mi(tri(w), d))
    var fins: Array = [0.0] if k == 2 else [-0.9, 0.9]
    var fh := 4.6 if k == 1 else 3.6
    for x in fins:
        g.add_child(mi(tri([0, 0.6, 2, 0, fh, 4.2, 0, 0.6, 4.2]), d, Vector3(x, 0, 0)))
    var fl := mi(cyl(0.0, 0.55, 3.0), mat(Color(1, 0.67, 0.2), true), Vector3(0, 0, 6.3))
    fl.rotation_degrees.x = 90.0
    g.add_child(fl)
    g.set_meta("fl", fl)
    if k == 0:
        var bx := BoxMesh.new()
        bx.size = Vector3(1.8, 0.12, 2.6)
        var ab := mi(bx, mat(Color(0.2, 0.28, 0.42)), Vector3(0, 0.95, 1.8))
        g.add_child(ab)
        g.set_meta("ab", ab)
    add_jet_fx(g, k)
    var sc := 1.35 if k == 1 else (0.85 if k == 2 else 1.0)
    g.scale = Vector3(sc, sc, sc)
    return g

func fwd(y: float, p: float) -> Vector3:
    return Vector3(-sin(y) * cos(p), sin(p), -cos(y) * cos(p))

func fwd_p() -> Vector3:
    return -pj.global_transform.basis.z

func hd() -> float:
    var f := fwd_p()
    return atan2(-f.x, -f.z)

func h_at(x: float, z: float) -> float:
    var h := 0.0
    for i in isl:
        var d := Vector2(x - i[0], z - i[1]).length()
        var r: float = i[2]
        if d < r:
            var v := 18.0
            if d < r * 0.45:
                v = 18.0 + float(i[3]) * (1.0 - d / (r * 0.45))
            h = maxf(h, v)
    return h

func enemy_total() -> float:
    var t := 0.0
    for e in enemies:
        t += maxf(0.0, e.hp)
    return t

func show_msg(t: String, dur: float) -> void:
    msg = t
    msg_t = dur

# layout (shared with the HUD)
func stick_c() -> Vector2:
    return Vector2(125.0 * s, sz.y - 125.0 * s)
func btn_fire() -> Vector2:
    return sz - Vector2(150, 100) * s
func btn_msl() -> Vector2:
    return sz - Vector2(275, 60) * s
func btn_flr() -> Vector2:
    return sz - Vector2(275, 165) * s
func btn_ast() -> Vector2:
    return sz - Vector2(150, 215) * s
func btn_brk() -> Vector2:
    return sz - Vector2(395, 110) * s
func gas_rect() -> Rect2:
    return Rect2(sz.x - 56.0 * s, sz.y - 250.0 * s, 40.0 * s, 210.0 * s)

# ---------- setup ----------
func _ready() -> void:
    randomize()
    load_prefs()
    var env := Environment.new()
    var skm := ProceduralSkyMaterial.new()
    skm.sky_top_color = Color(0.22, 0.48, 0.86)
    skm.sky_horizon_color = Color(0.66, 0.84, 0.97)
    skm.sky_curve = 0.18
    skm.ground_horizon_color = Color(0.66, 0.84, 0.97)
    skm.ground_bottom_color = Color(0.3, 0.55, 0.8)
    skm.sun_angle_max = 35.0
    skm.sun_curve = 0.12
    var sky := Sky.new()
    sky.sky_material = skm
    env.background_mode = Environment.BG_SKY
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.85, 0.92, 1.0)
    env.ambient_light_energy = 0.8
    env.fog_enabled = true
    env.fog_light_color = Color(0.66, 0.84, 0.97)
    env.fog_density = 0.0003
    env.adjustment_enabled = true
    env.adjustment_saturation = 1.12
    env.adjustment_contrast = 1.05
    var we := WorldEnvironment.new()
    we.environment = env
    add_child(we)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-55, -30, 0)
    sun.light_energy = 1.1
    add_child(sun)
    sun_dir = sun.global_transform.basis.z
    bmp = mat(Color(1, 0.89, 0.48), true)
    bme = mat(Color(1, 0.35, 0.29), true)
    mmat = mat(Color(1, 1, 1), true)
    pmesh = SphereMesh.new()
    pmesh.radius = 1.0
    pmesh.height = 2.0
    pmesh.radial_segments = 6
    pmesh.rings = 3
    var pl := PlaneMesh.new()
    pl.size = Vector2(40000, 40000)
    var sea_sh := Shader.new()
    sea_sh.code = SEA_SHADER
    var sea_m := ShaderMaterial.new()
    sea_m.shader = sea_sh
    sea = mi(pl, sea_m)
    add_child(sea)
    var lagoon_mat := mat(Color(0.35, 0.85, 0.95, 0.4), true)
    lagoon_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    foam_mat = mat(Color(1, 1, 1, 0.5), true)
    foam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    for i in 34:
        var r := randf_range(80.0, 310.0)
        var h := randf_range(50.0, 180.0)
        var a := randf() * TAU
        var dd := randf_range(500.0, 6000.0)
        var x := cos(a) * dd
        var z := sin(a) * dd
        var g := Node3D.new()
        g.position = Vector3(x, 0, z)
        g.add_child(mi(cyl(r * 1.05, r * 1.2, 6.0, 10), mat(Color(0.94, 0.82, 0.56)), Vector3(0, 3, 0)))
        g.add_child(mi(cyl(r * 0.7, r, 18.0, 9), mat(Color(0.3, 0.68, 0.31)), Vector3(0, 9, 0)))
        g.add_child(mi(cyl(0.0, r * 0.45, h, 7), mat(Color(0.48, 0.54, 0.42)), Vector3(0, 17.0 + h / 2.0, 0)))
        g.add_child(mi(cyl(r * 1.6, r * 1.6, 0.2, 18), lagoon_mat, Vector3(0, 1.2, 0)))
        var tor := TorusMesh.new()
        tor.inner_radius = r * 1.28
        tor.outer_radius = r * 1.5
        tor.rings = 24
        tor.ring_segments = 6
        var fo := mi(tor, foam_mat, Vector3(0, 1.5, 0))
        fo.scale = Vector3(1, 0.06, 1)
        g.add_child(fo)
        add_child(g)
        isl.append([x, z, r, h])
    build_clouds()
    build_trees()
    pj = make_jet(Color(0.5, 0.61, 0.77), Color(0.25, 0.33, 0.47), 0)
    add_child(pj)
    pflame = pj.get_meta("fl")
    pab = pj.get_meta("ab")
    p_exh = pj.get_meta("exh")
    p_smoke = pj.get_meta("smoke")
    p_trl = pj.get_meta("trl")
    p_trr = pj.get_meta("trr")
    p_fire = pj.get_meta("fire")
    p_muz = pj.get_meta("muz")
    p_elight = pj.get_meta("elight")
    p_strobe = pj.get_meta("strobe")
    wind = make_fx(Color(1, 1, 1, 0.18), Color(1, 1, 1, 0.0), 1.4, 2.2, 1.6, 32, 0.0, 180.0, Vector3(0, 1, 0))
    wind.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
    wind.emission_box_extents = Vector3(70, 35, 70)
    add_child(wind)
    cam = Camera3D.new()
    cam.far = 9000.0
    cam.near = 2.0
    cam.fov = 62.0
    add_child(cam)
    cam.make_current()
    var cl := CanvasLayer.new()
    add_child(cl)
    hud = (preload("res://hud.tscn").instantiate()) as Control
    hud.set("g", self)
    cl.add_child(hud)
    reset()

func reset() -> void:
    for e in enemies:
        e.n.queue_free()
    for b in bullets:
        b.n.queue_free()
    for m in missiles:
        m.n.queue_free()
    for p in parts:
        p.n.queue_free()
    enemies.clear()
    bullets.clear()
    missiles.clear()
    parts.clear()
    wave = 1
    score = 0
    hp = 100.0
    flares = 30
    msl = 8
    spd = 140.0
    thr = 0.6
    flare_t = 0.0
    next_t = -1.0
    braking = false
    t_brake = -1
    ab_amt = 0.0
    cam_dir = Vector3(0, 0, -1)
    vel_dir = Vector3(0, 0, -1)
    back_t = 0.0
    ch_v = 0.0
    ce_v = 0.0
    g_vis = 0.0
    sm_x = 0.0
    sm_y = 0.0
    look_pt = Vector3.ZERO
    push_h = 0.0
    push_v = 0.0
    pj.transform = Transform3D(Basis.IDENTITY, Vector3(0, 600, 0))
    pj.visible = true
    ch = 0.0
    ce = 0.0
    lk_y = 0.0
    lk_p = 0.0
    cam.global_position = Vector3(0, 606, 26)
    lock_c = null
    release_all()
    spawn_wave()

func spawn_wave() -> void:
    var n := 1 + wave + diff
    var h0 := hd()
    var a0 := atan2(-cos(h0), -sin(h0))
    var base := pj.global_position
    for i in n:
        var a := a0 + (i - (n - 1) / 2.0) * 0.5 + randf_range(-0.125, 0.125)
        var d := randf_range(2300.0, 2900.0)
        var k := 1 if randf() < 0.5 else 2
        var e := Enemy.new()
        e.kind = k
        if k == 1:
            e.n = make_jet(Color(0.48, 0.18, 0.18), Color(0.23, 0.1, 0.1), 1)
            e.r = 15.0
            e.tr = 0.6
            e.spd = randf_range(95.0, 110.0)
            e.hp = 120.0
        else:
            e.n = make_jet(Color(0.71, 0.4, 0.11), Color(0.35, 0.2, 0.08), 2)
            e.r = 11.0
            e.tr = 1.1
            e.spd = randf_range(130.0, 150.0)
            e.hp = 55.0
        e.n.position = Vector3(base.x + cos(a) * d, clampf(base.y + randf_range(-150.0, 150.0), 260.0, 1200.0), base.z + sin(a) * d)
        e.yaw = atan2(cos(a), sin(a)) + randf_range(-0.3, 0.3)
        e.hp *= [0.75, 1.0, 1.3][diff]
        e.hp0 = e.hp
        e.ft = randf_range(1.0, 3.0)
        e.mt = randf_range(5.0, 11.0)
        add_child(e.n)
        enemies.append(e)
    max_e = 0.0
    for e in enemies:
        max_e += e.hp
    show_msg("ด่าน %d" % wave, 2.5)

# ---------- effects ----------
func puff(pos: Vector3, col: Color, size: float, life: float, vel: Vector3, grow: float) -> void:
    if parts.size() > 300:
        return
    var p := Part.new()
    var m := mat(col, true)
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    p.m = m
    p.n = mi(pmesh, m)
    p.n.position = pos
    p.n.scale = Vector3.ONE * size
    add_child(p.n)
    p.l = life
    p.mx = life
    p.v = vel
    p.g = grow
    parts.append(p)

# generic CPU particle emitter (soft blobs, colour/size over lifetime)
func make_fx(col_a: Color, col_b: Color, size_a: float, size_b: float, life: float, amount: int, vel: float, spread: float, dir := Vector3(0, 0, 1), lc := false) -> CPUParticles3D:
    var p := CPUParticles3D.new()
    var sm := SphereMesh.new()
    sm.radius = 0.5
    sm.height = 1.0
    sm.radial_segments = 6
    sm.rings = 3
    var m := StandardMaterial3D.new()
    m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    m.vertex_color_use_as_albedo = true
    sm.material = m
    p.mesh = sm
    p.amount = amount
    p.lifetime = life
    p.local_coords = lc
    p.direction = dir
    p.spread = spread
    p.gravity = Vector3.ZERO
    p.initial_velocity_min = vel * 0.7
    p.initial_velocity_max = vel
    p.scale_amount_min = size_a
    p.scale_amount_max = size_a * 1.3
    var grad := Gradient.new()
    grad.set_color(0, col_a)
    grad.set_color(1, col_b)
    p.color_ramp = grad
    var curve := Curve.new()
    curve.max_value = maxf(1.0, size_b / size_a) * 1.05
    curve.add_point(Vector2(0.0, 1.0))
    curve.add_point(Vector2(1.0, size_b / size_a))
    p.scale_amount_curve = curve
    p.emitting = false
    return p

# engine nozzle, intakes, exhaust flame, damage smoke; player also gets
# wing-tip contrails, fire, muzzle flash, nav lights and an engine glow light
func add_jet_fx(g: Node3D, k: int) -> void:
    var dm := mat(Color(0.12, 0.13, 0.15))
    var noz := mi(cyl(0.72, 0.62, 1.1, 10), dm, Vector3(0, 0, 5.1))
    noz.rotation_degrees.x = 90.0
    g.add_child(noz)
    for side in [-1.0, 1.0]:
        var bx := BoxMesh.new()
        bx.size = Vector3(0.55, 0.5, 2.2)
        g.add_child(mi(bx, dm, Vector3(side * 0.95, -0.15, -2.4)))
    var exh := make_fx(Color(1.0, 0.82, 0.45, 0.9), Color(1.0, 0.3, 0.05, 0.0), 1.0, 0.2, 0.3, 24, 28.0, 4.0, Vector3(0, 0, 1))
    exh.position = Vector3(0, 0, 6.0)
    exh.emitting = true
    g.add_child(exh)
    g.set_meta("exh", exh)
    var smk := make_fx(Color(0.2, 0.2, 0.2, 0.85), Color(0.08, 0.08, 0.08, 0.0), 1.2, 3.6, 1.8, 26, 2.5, 25.0, Vector3(0, 0.4, 1))
    smk.position = Vector3(0, 0.7, 2.0)
    g.add_child(smk)
    g.set_meta("smoke", smk)
    if k != 0:
        return
    for side in [-1.0, 1.0]:
        var trail := make_fx(Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.0), 0.7, 1.9, 1.7, 34, 0.4, 12.0, Vector3(0, 0, 1))
        trail.position = Vector3(side * 6.9, 0, 3.4)
        g.add_child(trail)
        g.set_meta("trl" if side < 0.0 else "trr", trail)
        var nav := SphereMesh.new()
        nav.radius = 0.22
        nav.height = 0.44
        var ncol := Color(1.0, 0.1, 0.1) if side < 0.0 else Color(0.1, 1.0, 0.2)
        g.add_child(mi(nav, mat(ncol, true), Vector3(side * 6.9, 0.1, 3.4)))
    var sph := SphereMesh.new()
    sph.radius = 0.25
    sph.height = 0.5
    var strobe := mi(sph, mat(Color(1, 1, 1), true), Vector3(0, 3.4, 4.0))
    g.add_child(strobe)
    g.set_meta("strobe", strobe)
    var fire := make_fx(Color(1.0, 0.7, 0.2, 1.0), Color(0.9, 0.2, 0.05, 0.0), 1.0, 0.3, 0.5, 20, 6.0, 30.0, Vector3(0, 0.3, 1))
    fire.position = Vector3(0, 0.6, 1.5)
    g.add_child(fire)
    g.set_meta("fire", fire)
    var muz := make_fx(Color(1.0, 0.95, 0.6, 1.0), Color(1.0, 0.5, 0.1, 0.0), 0.7, 0.2, 0.07, 8, 10.0, 20.0, Vector3(0, 0, -1), true)
    muz.position = Vector3(0, 0, -8.8)
    g.add_child(muz)
    g.set_meta("muz", muz)
    var el := OmniLight3D.new()
    el.light_color = Color(1.0, 0.6, 0.3)
    el.light_energy = 1.0
    el.omni_range = 28.0
    el.position = Vector3(0, 0, 7.5)
    g.add_child(el)
    g.set_meta("elight", el)

func boom(pos: Vector3, size: float) -> void:
    var root := Node3D.new()
    add_child(root)
    root.global_position = pos
    var fb := make_fx(Color(1.0, 0.92, 0.6, 1.0), Color(1.0, 0.3, 0.05, 0.0), size * 0.9, size * 3.0, 0.9, 26, size * 3.5, 180.0)
    fb.one_shot = true
    fb.explosiveness = 1.0
    root.add_child(fb)
    fb.emitting = true
    var sm := make_fx(Color(0.28, 0.28, 0.28, 0.85), Color(0.1, 0.1, 0.1, 0.0), size * 0.8, size * 3.6, 2.4, 20, size * 1.6, 180.0)
    sm.one_shot = true
    sm.explosiveness = 0.85
    root.add_child(sm)
    sm.emitting = true
    var sp := make_fx(Color(1.0, 0.95, 0.65, 1.0), Color(1.0, 0.4, 0.1, 0.0), size * 0.14, size * 0.05, 1.1, 34, size * 8.0, 180.0)
    sp.gravity = Vector3(0, -14, 0)
    sp.one_shot = true
    sp.explosiveness = 1.0
    root.add_child(sp)
    sp.emitting = true
    var l := OmniLight3D.new()
    l.light_color = Color(1.0, 0.72, 0.38)
    l.light_energy = 7.0
    l.omni_range = size * 16.0
    root.add_child(l)
    create_tween().tween_property(l, "light_energy", 0.0, 0.5)
    get_tree().create_timer(3.2).timeout.connect(root.queue_free)

func flare_fx() -> void:
    var root := Node3D.new()
    add_child(root)
    root.global_position = pj.global_position
    var fx := make_fx(Color(1.0, 0.97, 0.7, 1.0), Color(1.0, 0.55, 0.15, 0.0), 1.8, 0.5, 2.4, 16, 16.0, 180.0, Vector3(0, -1, 0))
    fx.gravity = Vector3(0, -7, 0)
    fx.one_shot = true
    fx.explosiveness = 0.9
    root.add_child(fx)
    fx.emitting = true
    get_tree().create_timer(3.0).timeout.connect(root.queue_free)

func end_missile_fx(m: Missile) -> void:
    var trail := m.n.get_node_or_null("trail") as CPUParticles3D
    if trail != null:
        trail.reparent(self)
        trail.emitting = false
        get_tree().create_timer(1.5).timeout.connect(trail.queue_free)

func build_clouds() -> void:
    var pm := SphereMesh.new()
    pm.radius = 1.0
    pm.height = 2.0
    pm.radial_segments = 8
    pm.rings = 4
    var top := mat(Color(1, 1, 1))
    top.emission_enabled = true
    top.emission = Color(0.2, 0.22, 0.25)
    var under := mat(Color(0.74, 0.8, 0.9))
    cl_mm = MultiMesh.new()
    cl_mm.transform_format = MultiMesh.TRANSFORM_3D
    cl_mm.mesh = pm
    cl_mm.instance_count = CLOUDS * 6
    cl_mm2 = MultiMesh.new()
    cl_mm2.transform_format = MultiMesh.TRANSFORM_3D
    cl_mm2.mesh = pm
    cl_mm2.instance_count = CLOUDS
    for c in CLOUDS:
        var size := randf_range(0.7, 1.5)
        cl_pos.append(Vector3(randf_range(-7000, 7000), randf_range(260, 1300), randf_range(-7000, 7000)))
        var offs: Array = []
        for k in 6:
            var o := Vector3((k - 2.5) * 38.0 * size + randf_range(-12.0, 12.0), randf_range(0.0, 22.0) * size, randf_range(-30.0, 30.0) * size)
            var sc := Vector3(randf_range(48.0, 85.0), randf_range(22.0, 36.0), randf_range(40.0, 66.0)) * size
            offs.append([o, sc])
        cl_off.append(offs)
        cl_under.append(Vector3(170.0 * size, 12.0 * size, 85.0 * size))
        place_cloud(c)
    var a := MultiMeshInstance3D.new()
    a.multimesh = cl_mm
    a.material_override = top
    add_child(a)
    var b := MultiMeshInstance3D.new()
    b.multimesh = cl_mm2
    b.material_override = under
    add_child(b)

func place_cloud(c: int) -> void:
    var ctr: Vector3 = cl_pos[c]
    var offs: Array = cl_off[c]
    for k in 6:
        var o: Vector3 = offs[k][0]
        var sc: Vector3 = offs[k][1]
        cl_mm.set_instance_transform(c * 6 + k, Transform3D(Basis.IDENTITY.scaled(sc), ctr + o))
    var u: Vector3 = cl_under[c]
    cl_mm2.set_instance_transform(c, Transform3D(Basis.IDENTITY.scaled(u), ctr + Vector3(0, -12, 0)))

# clouds drift with the wind; a quarter of them are moved each frame
func update_clouds(dt: float) -> void:
    cl_tick = (cl_tick + 1) % 4
    var pp := pj.global_position
    for c in range(cl_tick, CLOUDS, 4):
        var ctr: Vector3 = cl_pos[c]
        ctr += Vector3(9.0, 0.0, 3.0) * dt * 4.0
        if ctr.x - pp.x > 7500.0:
            ctr.x -= 15000.0
        elif ctr.x - pp.x < -7500.0:
            ctr.x += 15000.0
        if ctr.z - pp.z > 7500.0:
            ctr.z -= 15000.0
        elif ctr.z - pp.z < -7500.0:
            ctr.z += 15000.0
        cl_pos[c] = ctr
        place_cloud(c)

func build_trees() -> void:
    var pts: Array = []
    for i in isl:
        var cx: float = i[0]
        var cz: float = i[1]
        var r: float = i[2]
        for k in int(r / 22.0):
            var a := randf() * TAU
            var rad := r * randf_range(0.52, 0.66)
            pts.append([Vector3(cx + cos(a) * rad, 18.0, cz + sin(a) * rad), randf_range(0.8, 1.5)])
    var tm := MultiMesh.new()
    tm.transform_format = MultiMesh.TRANSFORM_3D
    tm.mesh = cyl(0.8, 1.1, 6.0, 5)
    tm.instance_count = pts.size()
    var fm := MultiMesh.new()
    fm.transform_format = MultiMesh.TRANSFORM_3D
    fm.mesh = cyl(0.0, 4.6, 13.0, 6)
    fm.instance_count = pts.size()
    for j in pts.size():
        var pos: Vector3 = pts[j][0]
        var sc: float = pts[j][1]
        var bs := Basis.IDENTITY.scaled(Vector3(sc, sc, sc))
        tm.set_instance_transform(j, Transform3D(bs, pos + Vector3(0, 3.0 * sc, 0)))
        fm.set_instance_transform(j, Transform3D(bs, pos + Vector3(0, 12.5 * sc, 0)))
    var ti := MultiMeshInstance3D.new()
    ti.multimesh = tm
    ti.material_override = mat(Color(0.4, 0.27, 0.16))
    add_child(ti)
    var fi := MultiMeshInstance3D.new()
    fi.multimesh = fm
    fi.material_override = mat(Color(0.14, 0.44, 0.2))
    add_child(fi)

# per-frame effect control
func update_fx(dt: float) -> void:
    fx_t += dt
    var vis := pj.visible
    p_exh.emitting = vis
    p_exh.speed_scale = 0.8 + thr * 0.8
    p_elight.visible = vis
    p_elight.light_energy = 0.4 + thr * 1.4
    var heavy := vis and state == PLAY and (g_vis > 0.55 or braking) and spd > 90.0
    p_trl.emitting = heavy
    p_trr.emitting = heavy
    p_smoke.emitting = vis and hp < 45.0
    p_fire.emitting = vis and hp < 22.0
    p_muz.emitting = vis and firing and state == PLAY
    p_strobe.visible = fmod(fx_t, 1.6) < 0.1
    for e in enemies:
        var sm: CPUParticles3D = e.n.get_meta("smoke")
        sm.emitting = e.hp < e.hp0 * 0.45
    wind.global_position = pj.global_position + vel_dir * 70.0
    wind.emitting = state == PLAY
    if foam_mat != null:
        var c := foam_mat.albedo_color
        c.a = 0.5 + sin(fx_t * 1.4) * 0.15
        foam_mat.albedo_color = c
    update_clouds(dt)

func update_parts(dt: float) -> void:
    for i in range(parts.size() - 1, -1, -1):
        var p: Part = parts[i]
        p.l -= dt
        p.n.position += p.v * dt
        p.n.scale += Vector3.ONE * p.g * dt
        var c := p.m.albedo_color
        c.a = maxf(0.0, p.l / p.mx) * 0.9
        p.m.albedo_color = c
        if p.l <= 0.0:
            p.n.queue_free()
            parts.remove_at(i)

func shoot(pos: Vector3, dir: Vector3, own: bool, speed: float) -> void:
    var b := Bullet.new()
    var bm := BoxMesh.new()
    bm.size = Vector3(0.3, 0.3, 6.0)
    b.n = mi(bm, bmp if own else bme)
    add_child(b.n)
    b.n.position = pos
    var up := Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT
    b.n.look_at(pos + dir, up)
    b.v = dir * speed
    b.own = own
    bullets.append(b)

func fire_missile(pos: Vector3, dir: Vector3, tgt: Node3D, own: bool, te) -> void:
    var m := Missile.new()
    var bm := BoxMesh.new()
    bm.size = Vector3(0.5, 0.5, 4.0)
    m.n = mi(bm, mmat)
    add_child(m.n)
    m.n.global_position = pos
    m.d = dir
    m.tgt = tgt
    m.te = te
    m.own = own
    m.sp = 330.0 if own else 270.0
    m.tn = 1.7 if own else 1.0
    var trail := make_fx(Color(1.0, 0.92, 0.7, 0.85), Color(0.9, 0.9, 0.9, 0.0), 1.0, 3.2, 1.2, 44, 0.5, 180.0, Vector3(0, 0, 1))
    trail.name = "trail"
    trail.position = Vector3(0, 0, 2.2)
    m.n.add_child(trail)
    trail.emitting = true
    var ml := OmniLight3D.new()
    ml.light_color = Color(1.0, 0.65, 0.3)
    ml.light_energy = 1.4
    ml.omni_range = 45.0
    m.n.add_child(ml)
    missiles.append(m)

func do_msl() -> void:
    if state != PLAY or msl <= 0:
        return
    if lock_c != null and lock_t > 0.8 and enemies.has(lock_c):
        msl -= 1
        fire_missile(pj.global_position + fwd_p() * 8.0, fwd_p(), lock_c.n, true, lock_c)
    else:
        show_msg("ยังไม่ล็อกเป้า", 0.9)

func do_flare() -> void:
    if state != PLAY or flares <= 0:
        return
    flares -= 1
    flare_t = 2.5
    flare_fx()

func dmg(n: float) -> void:
    hp -= n
    hit_f = 1.0
    if hp <= 0.0 and state == PLAY:
        end_game("เครื่องถูกยิงตก")

func end_game(t: String) -> void:
    state = OVER
    boom(pj.global_position, 14.0)
    pj.visible = false
    go_title = t
    new_best = score > best
    if new_best:
        best = score
        save_prefs()
    go_sub = "คะแนน %d ถึงด่าน %d" % [score, wave]
    release_all()

# ---------- game loop ----------
func _process(dt: float) -> void:
    dt = minf(dt, 0.05)
    sz = get_viewport().get_visible_rect().size
    s = sz.y / 540.0
    if state == PLAY:
        step(dt)
    update_parts(dt)
    ab_amt = move_toward(ab_amt, 1.0 if braking else 0.0, dt * 4.0)
    pab.rotation_degrees.x = -50.0 * ab_amt
    update_fx(dt)
    sea.position = Vector3(pj.position.x, 0, pj.position.z)
    if state == MENU:
        update_menu_cam(dt)
    elif pj.visible:
        update_cam(dt)
    hit_f = maxf(0.0, hit_f - dt * 2.5)
    msg_t -= dt
    if msg_t <= 0.0:
        msg = ""
    hud.position = Vector2.ZERO
    hud.size = sz
    hud.queue_redraw()

func update_menu_cam(dt: float) -> void:
    # title screen: the camera slowly orbits the jet, which sits on the right
    menu_t += dt
    var a := menu_t * 0.22 + 0.6
    var c := pj.global_position
    pj.rotation = Vector3(0.0, 0.0, sin(menu_t * 0.6) * 0.15)
    cam.global_position = c + Vector3(cos(a) * 34.0, 6.0 + sin(menu_t * 0.5) * 2.0, sin(a) * 34.0)
    cam.look_at(c, Vector3.UP)
    var rt := cam.global_transform.basis.x
    cam.look_at(c - rt * 9.0 + Vector3(0, 1, 0), Vector3.UP)

# critically damped spring (smooth-damp): returns Vector2(new value, new velocity)
func sdamp(cur: float, goal: float, vel: float, st: float, dt: float) -> Vector2:
    var om := 2.0 / maxf(0.0001, st)
    var x := om * dt
    var k := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
    var chg := cur - goal
    var tmp := (vel + om * chg) * dt
    return Vector2(goal + (chg + tmp) * k, (vel - om * tmp) * k)

# the enemy the camera tries to keep in frame: the locked one, else the nearest
func cam_focus():
    if lock_c != null and enemies.has(lock_c):
        return lock_c
    var best = null
    var bd := 2600.0
    for e in enemies:
        var d := pj.global_position.distance_to(e.n.position)
        if d < bd:
            bd = d
            best = e
    return best

func update_cam(dt: float) -> void:
    # chase camera: level horizon, constant distance (no zoom). Heading and
    # elevation follow the flight path through critically damped springs, the
    # view is nudged toward the focus enemy, and a feedback term keeps that
    # enemy inside the frame.
    var tgt_ch := ch
    var hv := Vector2(vel_dir.x, vel_dir.z)
    if hv.length() > 0.35:
        var pdif := wrapf(atan2(-vel_dir.x, -vel_dir.z) - ch, -PI, PI)
        if absf(pdif) > 1.9:
            back_t += dt
        else:
            back_t = 0.0
        if absf(pdif) <= 1.9 or back_t > 2.5:
            tgt_ch = ch + pdif
    var tgt_ce := clampf(asin(clampf(vel_dir.y, -1.0, 1.0)) * 0.5, -0.45, 0.6)
    var look_off := Vector3.ZERO
    var focus = cam_focus()
    if focus != null:
        var tv: Vector3 = focus.n.position - pj.global_position
        var dist := maxf(tv.length(), 1.0)
        var dd := wrapf(atan2(-tv.x, -tv.z) - tgt_ch, -PI, PI)
        var wgt := clampf(1.0 - absf(dd) / 2.2, 0.0, 1.0)
        tgt_ch += clampf(dd, -0.9, 0.9) * 0.55 * wgt
        tgt_ce += clampf(asin(clampf(tv.y / dist, -1.0, 1.0)) - tgt_ce, -0.35, 0.35) * 0.4 * wgt
        look_off = tv / dist * minf(dist * 0.05, 12.0) * wgt
    tgt_ch += clampf(push_h * 5.0, -0.9, 0.9)
    tgt_ce += clampf(push_v * 4.0, -0.5, 0.5)
    var r1 := sdamp(ch, ch + wrapf(tgt_ch - ch, -PI, PI), ch_v, 0.32, dt)
    ch = wrapf(r1.x, -PI, PI)
    ch_v = r1.y
    var r2 := sdamp(ce, clampf(tgt_ce, -0.6, 0.7), ce_v, 0.45, dt)
    ce = clampf(r2.x, -0.6, 0.7)
    ce_v = r2.y
    look_pt = look_pt.lerp(look_off, 1.0 - exp(-4.0 * dt))
    var cd := fwd(ch, ce)
    cam.global_position = pj.global_position - cd * 28.0 + Vector3(0, 5, 0)
    if cam.global_position.y < 4.0:
        cam.global_position.y = 4.0
    cam.look_at(pj.global_position + look_pt, Vector3.UP)
    push_h = 0.0
    push_v = 0.0
    if focus != null and not cam.is_position_behind(focus.n.position):
        var sp := cam.unproject_position(focus.n.position)
        var nx := sp.x / maxf(1.0, sz.x)
        var ny := sp.y / maxf(1.0, sz.y)
        push_h = maxf(0.0, 0.15 - nx) - maxf(0.0, nx - 0.85)
        push_v = maxf(0.0, 0.12 - ny) - maxf(0.0, ny - 0.88)

func step(dt: float) -> void:
    var ix := sx
    var iy := sy
    braking = (t_brake != -1) or Input.is_key_pressed(KEY_B)
    if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
        ix += 1.0
    if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
        ix -= 1.0
    if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
        iy += 1.0
    if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
        iy -= 1.0
    ix = clampf(ix, -1.0, 1.0)
    iy = clampf(iy, -1.0, 1.0)
    if Input.is_key_pressed(KEY_E):
        thr = minf(1.0, thr + dt * 0.6)
    if Input.is_key_pressed(KEY_Q):
        thr = maxf(0.0, thr - dt * 0.6)
    # fighter-jet flight model
    #   normal:        left/right = bank (a banked plane turns), up/down = elevator
    #   air brake held: the flight path stays put and the stick spins the plane freely
    if absf(ix) < 0.08:
        ix = 0.0
    if absf(iy) < 0.08:
        iy = 0.0
    var lx := ix != 0.0
    var live := lx or iy != 0.0
    # soft response curve around the centre, then a short ramp, so a flick of
    # the thumb never snaps the plane around
    ix = ix * (0.35 + 0.65 * absf(ix))
    iy = iy * (0.35 + 0.65 * absf(iy))
    sm_x += (ix - sm_x) * minf(1.0, 7.0 * dt)
    sm_y += (iy - sm_y) * minf(1.0, 7.0 * dt)
    ix = sm_x
    iy = sm_y
    var sk: float = SENS_MULT[sens]
    var f0 := fwd_p()
    var bs := pj.global_transform.basis
    var th := atan2(-bs.x.y, bs.y.y)
    var g_load := 0.0
    if braking:
        pj.rotate_object_local(Vector3.RIGHT, iy * 2.2 * sk * dt)
        pj.global_rotate(f0, ix * 3.0 * sk * dt)
    else:
        var auth := clampf(0.8 + (spd - 60.0) / 400.0, 0.8, 1.0)
        pj.rotate_object_local(Vector3.RIGHT, iy * 1.9 * sk * auth * dt)
        if spd < 70.0 and f0.y > 0.1:
            pj.rotate_object_local(Vector3.RIGHT, -(70.0 - spd) / 70.0 * 1.2 * dt)
        g_load = absf(iy) + minf(1.0, absf(sin(th)))
        if assist and not live:
            var up_s := 1.0 if bs.y.y >= 0.0 else -1.0
            pj.rotate_object_local(Vector3.RIGHT, -clampf(f0.y * 1.2, -0.9, 0.9) * up_s * dt)
        if absf(f0.y) < 0.95:
            var roll_rate := 0.0
            if lx:
                if absf(th) < 1.8:
                    roll_rate = clampf((ix * 1.1 - th) * 4.5, -3.0 * sk, 3.0 * sk)
                else:
                    roll_rate = ix * 2.6 * sk
            elif assist:
                roll_rate = clampf(wrapf(0.0 - th, -PI, PI) * 2.2, -2.0, 2.0)
            pj.global_rotate(f0, roll_rate * dt)
            if absf(th) < 1.4:
                pj.global_rotate(Vector3.UP, -clampf(0.65 * tan(th), -1.6, 1.6) * sk * auth * dt)
                pj.rotate_object_local(Vector3.RIGHT, -absf(sin(th)) * 0.1 * dt)
    g_vis = lerpf(g_vis, g_load, minf(1.0, 3.0 * dt))
    pj.transform = pj.transform.orthonormalized()
    var f := fwd_p()
    # the flight path follows the nose; with the air brake it hardly does
    var follow := 0.35 if braking else 6.0
    if vel_dir.dot(f) > -0.98:
        vel_dir = vel_dir.slerp(f, minf(1.0, follow * dt)).normalized()
    if braking:
        vel_dir.y -= 0.2 * dt
        vel_dir = vel_dir.normalized()
    var tgt_spd := 70.0 + thr * 150.0
    if braking:
        tgt_spd = 68.0
    spd = clampf(spd + ((tgt_spd - spd) * (1.6 if braking else 1.2) - vel_dir.y * 35.0 - g_load * 22.0) * dt, 60.0, 260.0)
    pj.global_position += vel_dir * spd * dt
    var pp := pj.global_position
    if Vector2(pp.x, pp.z).length() > 6200.0:
        pj.global_rotate(Vector3.UP, clampf(wrapf(atan2(pp.x, pp.z) - hd(), -PI, PI), -dt, dt))
    if pp.y > 2200.0:
        pj.global_position.y = 2200.0
    flare_t = maxf(0.0, flare_t - dt)
    pflame.scale = Vector3(1, 0.5 + thr * 1.2, 1)
    if pp.y < 5.0 or pp.y < h_at(pp.x, pp.z) + 4.0:
        end_game("ชนพื้น")
        return
    # lock-on
    var best = null
    var bc := 0.95
    for e in enemies:
        var dv: Vector3 = e.n.position - pp
        var l := dv.length()
        var c := dv.dot(f) / l
        if c > bc and l < 1800.0:
            bc = c
            best = e
    if best != null and best == lock_c:
        lock_t += dt
    else:
        lock_c = best
        lock_t = 0.0
    # gun
    fcd -= dt
    if (firing or Input.is_key_pressed(KEY_SPACE)) and fcd <= 0.0:
        fcd = 0.08
        var dd := f
        dd.x += randf_range(-0.006, 0.006)
        dd.y += randf_range(-0.006, 0.006)
        shoot(pp + f * 9.0, dd.normalized(), true, 850.0)
    # enemies
    var warn := false
    for e in enemies:
        var ep: Vector3 = e.n.position
        var d: Vector3 = pp - ep
        var l := d.length()
        var ty := atan2(-d.x, -d.z)
        var tp := clampf(asin(clampf(d.y / l, -1.0, 1.0)), -0.6, 0.6)
        if l < 160.0:
            ty += 1.6
            tp = 0.3
        if ep.y < 220.0:
            tp = 0.5
        if ep.y > 1500.0:
            tp = -0.3
        var dy := wrapf(ty - e.yaw, -PI, PI)
        e.yaw += clampf(dy, -e.tr * dt, e.tr * dt)
        e.pitch += clampf(tp - e.pitch, -0.5 * dt, 0.5 * dt)
        e.roll += (clampf(dy, -1.0, 1.0) - e.roll) * minf(1.0, 3.0 * dt)
        var ef := fwd(e.yaw, e.pitch)
        e.n.position = ep + ef * e.spd * dt
        e.n.rotation = Vector3(e.pitch, e.yaw, e.roll)
        e.ft -= dt
        if l < 700.0 and absf(dy) < 0.12 and e.ft <= 0.0:
            e.cnt += 1
            e.ft = 0.12 if e.cnt % 8 != 0 else 2.5
            var sd := d.normalized()
            sd.x += randf_range(-0.02, 0.02)
            sd.y += randf_range(-0.02, 0.02)
            shoot(e.n.position + ef * 8.0, sd.normalized(), false, 520.0)
        e.mt -= dt
        if l > 400.0 and l < 1500.0 and absf(dy) < 0.2 and e.mt <= 0.0:
            e.mt = randf_range(9.0, 14.0)
            fire_missile(e.n.position, ef, pj, false, null)
    # bullets
    for i in range(bullets.size() - 1, -1, -1):
        var b: Bullet = bullets[i]
        b.n.position += b.v * dt
        b.l -= dt
        var kill := b.l <= 0.0
        var bp := b.n.position
        if b.own:
            for e in enemies:
                if bp.distance_to(e.n.position) < e.r:
                    e.hp -= 7.0
                    kill = true
                    puff(bp, Color(1, 0.82, 0.38), 2.0, 0.3, Vector3.ZERO, 0.0)
                    break
        elif bp.distance_to(pp) < 11.0:
            dmg([2.0, 3.0, 4.5][diff])
            kill = true
        if kill:
            b.n.queue_free()
            bullets.remove_at(i)
    # missiles
    for i in range(missiles.size() - 1, -1, -1):
        var m: Missile = missiles[i]
        m.l -= dt
        if m.tgt == pj and flare_t > 0.0:
            m.tgt = null
        if m.tgt == pj:
            warn = true
        if m.tgt != null:
            var want := (m.tgt.global_position - m.n.global_position).normalized()
            m.d = m.d.lerp(want, minf(1.0, m.tn * dt)).normalized()
        m.n.global_position += m.d * m.sp * dt
        var mp := m.n.global_position
        var mup := Vector3.UP if absf(m.d.y) < 0.99 else Vector3.RIGHT
        m.n.look_at(mp + m.d, mup)
        var kill := m.l <= 0.0 or mp.y < 2.0
        if m.tgt == pj and mp.distance_to(pp) < 14.0:
            dmg(35.0)
            kill = true
            boom(mp, 6.0)
        elif m.own and m.te != null and enemies.has(m.te) and mp.distance_to(m.te.n.position) < m.te.r + 3.0:
            m.te.hp -= 60.0
            kill = true
            boom(mp, 6.0)
        if kill:
            end_missile_fx(m)
            m.n.queue_free()
            missiles.remove_at(i)
    # deaths and next wave
    for i in range(enemies.size() - 1, -1, -1):
        var e: Enemy = enemies[i]
        if e.hp <= 0.0:
            boom(e.n.position, 10.0)
            for m in missiles:
                if m.te == e:
                    m.tgt = null
            if lock_c == e:
                lock_c = null
            e.n.queue_free()
            enemies.remove_at(i)
            score += 100
            if enemies.is_empty():
                wave += 1
                hp = minf(100.0, hp + 25.0)
                msl = mini(8, msl + 3)
                next_t = 2.5
    if next_t > 0.0:
        next_t -= dt
        if next_t <= 0.0:
            spawn_wave()
    # warnings
    if warn:
        show_msg("ขีปนาวุธพุ่งเข้าหา! กดฟลาร์", 0.2)
    elif spd < 70.0 and f.y > 0.15:
        show_msg("ความเร็วต่ำ! ลดมุมเงย", 0.2)
    elif pp.y < 140.0 and f.y < 0.1:
        show_msg("ดึงขึ้น! ระดับต่ำเกินไป", 0.2)
    elif Vector2(pp.x, pp.z).length() > 6000.0:
        show_msg("กลับเข้าพื้นที่ปฏิบัติการ", 0.2)

# ---------- input ----------
func release_all() -> void:
    t_stick = -1
    t_gas = -1
    t_fire = -1
    t_cam = -1
    t_brake = -1
    braking = false
    firing = false
    sx = 0.0
    sy = 0.0
    stick_v = Vector2.ZERO

func tap_overlay() -> void:
    if state == MENU or state == OVER:
        start_game()
    elif state == PAUSED:
        state = PLAY
        release_all()

func start_game() -> void:
    reset()
    state = PLAY

func load_prefs() -> void:
    var cf := ConfigFile.new()
    if cf.load("user://sky_strike.cfg") == OK:
        best = int(cf.get_value("s", "best", 0))
        diff = clampi(int(cf.get_value("s", "diff", 1)), 0, 2)
        sens = clampi(int(cf.get_value("s", "sens", 1)), 0, 2)

func save_prefs() -> void:
    var cf := ConfigFile.new()
    cf.set_value("s", "best", best)
    cf.set_value("s", "diff", diff)
    cf.set_value("s", "sens", sens)
    cf.save("user://sky_strike.cfg")

# menu / pause / game-over buttons: [rect, label, action]
func menu_btns() -> Array:
    var out: Array = []
    var w := 300.0 * s
    var h := 54.0 * s
    var gap := 14.0 * s
    if state == MENU and menu_page == 0:
        var x := sz.x * 0.07
        var y0 := sz.y * 0.36
        out.append([Rect2(x, y0, w, h), "เริ่มเกม", 1])
        out.append([Rect2(x, y0 + (h + gap), w, h), "ความยาก: " + str(DIFF_NAMES[diff]), 2])
        out.append([Rect2(x, y0 + (h + gap) * 2.0, w, h), "ความไวจอย: " + str(SENS_NAMES[sens]), 8])
        out.append([Rect2(x, y0 + (h + gap) * 3.0, w, h), "วิธีเล่น", 3])
    elif state == MENU:
        out.append([Rect2(sz.x * 0.5 - w * 0.5, sz.y * 0.84, w, h), "กลับ", 4])
    else:
        var x2 := sz.x * 0.5 - w * 0.5
        var y1 := sz.y * 0.56
        out.append([Rect2(x2, y1, w, h), "บินต่อ" if state == PAUSED else "เล่นอีกครั้ง", 5 if state == PAUSED else 7])
        out.append([Rect2(x2, y1 + h + gap, w, h), "กลับเมนูหลัก", 6])
    return out

func menu_act(a: int) -> void:
    if a == 1 or a == 7:
        start_game()
    elif a == 2:
        diff = (diff + 1) % 3
        save_prefs()
    elif a == 3:
        menu_page = 1
    elif a == 8:
        sens = (sens + 1) % 3
        save_prefs()
    elif a == 4:
        menu_page = 0
    elif a == 5:
        state = PLAY
        release_all()
    elif a == 6:
        reset()
        state = MENU
        menu_page = 0

func pause_game() -> void:
    if state != PLAY:
        return
    state = PAUSED
    go_title = "หยุดชั่วคราว"
    go_sub = "คะแนน %d" % score
    release_all()

func set_stick(p: Vector2) -> void:
    var v := (p - stick_c()) / (80.0 * s)
    if v.length() > 1.0:
        v = v.normalized()
    stick_v = v
    sx = v.x
    sy = -v.y

func set_gas(p: Vector2) -> void:
    var gr := gas_rect()
    thr = clampf(1.0 - (p.y - gr.position.y) / gr.size.y, 0.0, 1.0)

func touch_down(i: int, p: Vector2) -> void:
    if state != PLAY:
        for b in menu_btns():
            if b[0].has_point(p):
                menu_act(b[2])
                break
        return
    if (p - Vector2(40, 40) * s).length() < 36.0 * s:
        pause_game()
        return
    if (p - btn_fire()).length() < 76.0 * s:
        t_fire = i
        firing = true
    elif (p - btn_msl()).length() < 50.0 * s:
        do_msl()
    elif (p - btn_flr()).length() < 50.0 * s:
        do_flare()
    elif (p - btn_ast()).length() < 40.0 * s:
        assist = not assist
    elif (p - btn_brk()).length() < 62.0 * s:
        t_brake = i
    elif gas_rect().grow(18.0 * s).has_point(p):
        t_gas = i
        set_gas(p)
    elif p.x < sz.x * 0.4 and p.y > sz.y * 0.3 and t_stick == -1:
        t_stick = i
        set_stick(p)

func touch_move(i: int, p: Vector2, rel: Vector2) -> void:
    if i == t_stick:
        set_stick(p)
    elif i == t_gas:
        set_gas(p)

func touch_up(i: int) -> void:
    if i == t_stick:
        t_stick = -1
        stick_v = Vector2.ZERO
        sx = 0.0
        sy = 0.0
    elif i == t_gas:
        t_gas = -1
    elif i == t_fire:
        t_fire = -1
        firing = false
    elif i == t_brake:
        t_brake = -1

func _input(ev: InputEvent) -> void:
    if ev is InputEventScreenTouch:
        if ev.pressed:
            touch_down(ev.index, ev.position)
        else:
            touch_up(ev.index)
    elif ev is InputEventScreenDrag:
        touch_move(ev.index, ev.position, ev.relative)
    elif ev is InputEventKey and ev.pressed and not ev.echo:
        if state != PLAY:
            if ev.keycode == KEY_ENTER or ev.keycode == KEY_SPACE:
                tap_overlay()
        elif ev.keycode == KEY_M:
            do_msl()
        elif ev.keycode == KEY_F:
            do_flare()
        elif ev.keycode == KEY_P:
            pause_game()
