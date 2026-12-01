extends Control

const HC := Color(0.49, 1.0, 0.85)
const RC := Color(1.0, 0.29, 0.29)
const BC := Color(0.23, 0.63, 1.0)
const AC := Color(1.0, 0.78, 0.42)
const PC := Color(0.03, 0.12, 0.17, 0.6)

var g
var font: Font

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    if ResourceLoader.exists("res://fonts/NotoSansThai.ttf"):
        font = load("res://fonts/NotoSansThai.ttf")
    else:
        var f := SystemFont.new()
        f.font_names = PackedStringArray(["Noto Sans Thai", "Noto Sans Thai UI", "sans-serif"])
        font = f
    if font == null:
        font = ThemeDB.fallback_font

func txt(t: String, p: Vector2, size: int, col: Color) -> void:
    var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
    var q := Vector2(p.x - w * 0.5, p.y)
    draw_string(font, q + Vector2(1, 1), t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.7))
    draw_string(font, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func btn(c: Vector2, r: float, col: Color, on: bool) -> void:
    draw_circle(c, r, Color(col, 0.35) if on else PC)
    draw_arc(c, r, 0.0, TAU, 40, col, 2.0)

func rdot(pos: Vector3, c: Vector2, R: float, col: Color, sq: bool, s: float) -> void:
    var pp: Vector3 = g.pj.global_position
    var hy: float = g.hd()
    var dx := pos.x - pp.x
    var dz := pos.z - pp.z
    var x := (dx * cos(hy) + dz * -sin(hy)) / 3500.0 * R
    var y := -(dx * -sin(hy) + dz * -cos(hy)) / 3500.0 * R
    var v := Vector2(x, y)
    if v.length() > R * 0.94:
        v = v.normalized() * R * 0.94
    if sq:
        draw_rect(Rect2(c + v - Vector2(3, 3) * s, Vector2(6, 6) * s), col)
    else:
        draw_circle(c + v, 3.5 * s, col)

func draw_markers(s: float) -> void:
    var cam: Camera3D = g.cam
    var sz: Vector2 = g.sz
    var ctr := sz * 0.5
    for e in g.enemies:
        var wp: Vector3 = e.n.position
        var behind := cam.is_position_behind(wp)
        var sp := cam.unproject_position(wp)
        var lk: bool = (e == g.lock_c)
        var locked: bool = lk and g.lock_t > 0.8
        var col := AC if locked else RC
        var mg := 44.0 * s
        if behind or sp.x < mg or sp.x > sz.x - mg or sp.y < mg or sp.y > sz.y - mg:
            # off screen: arrow on the screen edge pointing toward the enemy
            var dir := sp - ctr
            if behind:
                dir = -dir
            if dir.length() < 1.0:
                dir = Vector2(0, 1)
            dir = dir.normalized()
            var kk := minf((sz.x * 0.5 - mg) / maxf(0.001, absf(dir.x)), (sz.y * 0.5 - mg) / maxf(0.001, absf(dir.y)))
            var apt := ctr + dir * kk
            var perp := Vector2(-dir.y, dir.x)
            draw_colored_polygon(PackedVector2Array([apt + dir * 14.0 * s, apt - dir * 6.0 * s + perp * 10.0 * s, apt - dir * 6.0 * s - perp * 10.0 * s]), col)
            txt("%d" % int(wp.distance_to(g.pj.global_position)), apt - dir * 24.0 * s, int(11.0 * s), col)
            continue
        var r := (16.0 if lk else 9.0) * s
        if lk:
            draw_rect(Rect2(sp - Vector2(r, r), Vector2(r, r) * 2.0), col, false, 2.0 * s)
        else:
            draw_polyline(PackedVector2Array([sp + Vector2(0, -r), sp + Vector2(r, 0), sp + Vector2(0, r), sp + Vector2(-r, 0), sp + Vector2(0, -r)]), col, 2.0 * s)
        var label: String = "%d ม." % int(wp.distance_to(g.pj.global_position))
        if lk:
            label = ("ล็อกเป้าแล้ว " if locked else "กำลังล็อก ") + label
        txt(label, sp + Vector2(0, r + 14.0 * s), int(12.0 * s), col)
    for m in g.missiles:
        if m.tgt == g.pj:
            var mp: Vector3 = m.n.global_position
            if not cam.is_position_behind(mp):
                var q := cam.unproject_position(mp)
                draw_rect(Rect2(q - Vector2(7, 7) * s, Vector2(14, 14) * s), Color(1, 0.88, 0), false, 2.0 * s)
    var ap: Vector3 = g.pj.global_position + g.fwd_p() * 500.0
    if g.pj.visible and not cam.is_position_behind(ap):
        var rp := cam.unproject_position(ap)
        draw_arc(rp, 10.0 * s, 0.0, TAU, 24, HC, 1.5 * s)
        draw_line(rp + Vector2(-16, 0) * s, rp + Vector2(-10, 0) * s, HC, 1.5 * s)
        draw_line(rp + Vector2(10, 0) * s, rp + Vector2(16, 0) * s, HC, 1.5 * s)

func txtl(t: String, p: Vector2, size: int, col: Color) -> void:
    draw_string(font, p + Vector2(2, 2), t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.6))
    draw_string(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func draw_btn(r: Rect2, label: String, primary: bool, s: float) -> void:
    var col := AC if primary else HC
    draw_rect(r, Color(col, 0.24 if primary else 0.12))
    draw_rect(r, col, false, 2.0)
    draw_rect(Rect2(r.position, Vector2(6.0 * s, r.size.y)), col)
    txt(label, r.position + Vector2(r.size.x * 0.5, r.size.y * 0.5 + 7.0 * s), int(20.0 * s), col)

func draw_menu(s: float, sz: Vector2) -> void:
    draw_rect(Rect2(0, 0, sz.x * 0.5, sz.y), Color(0.02, 0.09, 0.16, 0.5))
    draw_rect(Rect2(sz.x * 0.5, 0, sz.x * 0.06, sz.y), Color(0.02, 0.09, 0.16, 0.2))
    var x := sz.x * 0.07
    txtl("SKY", Vector2(x, sz.y * 0.17), int(60.0 * s), Color.WHITE)
    txtl("STRIKE", Vector2(x, sz.y * 0.17 + 60.0 * s), int(60.0 * s), AC)
    txtl("เกมไล่ล่าเครื่องบินรบ", Vector2(x, sz.y * 0.17 + 92.0 * s), int(17.0 * s), Color(0.75, 0.93, 0.88))
    if g.menu_page == 0:
        txtl("คะแนนสูงสุด %d" % g.best, Vector2(x, sz.y * 0.9), int(16.0 * s), AC)
    else:
        draw_rect(Rect2(sz.x * 0.05, sz.y * 0.3, sz.x * 0.9, sz.y * 0.5), Color(0.02, 0.09, 0.16, 0.78))
        var lines: Array = [
            "จอยซ้าย: ซ้าย/ขวา = เอียงปีกเข้าโค้ง  ขึ้น/ลง = เงย/ก้มหัว  ปล่อยจอย = เครื่องกลับมาบินตรงเอง",
            "ดึงเงยค้างไว้ = ตีลังกาวงกลม  เลี้ยวแรง/เงยแรง = ความเร็วลดลงเล็กน้อย",
            "แอร์เบรค (กดค้าง) = เครื่องลอยต่อไปตามทางเดิม แล้วใช้จอยหมุนตัวเครื่องเองได้อิสระ",
            "ยิง = กระบอกปืน  มิสไซล์ = ต้องล็อกเป้าก่อน (กรอบส้ม)  ฟลาร์ = หลอกขีปนาวุธที่พุ่งเข้าหา",
            "ทรงตัว = เปิด/ปิดการกลับมาตรงอัตโนมัติ  แถบขวาสุด = คันเร่ง",
            "เก็บศัตรูให้หมดเพื่อขึ้นด่านถัดไป ระวังอย่าชนผิวน้ำหรือเกาะ",
        ]
        for i in lines.size():
            txtl(lines[i], Vector2(sz.x * 0.08, sz.y * 0.37 + i * 28.0 * s), int(16.0 * s), Color(0.85, 0.97, 0.92))
    for b in g.menu_btns():
        var pr: bool = (b[2] == 1 or b[2] == 5 or b[2] == 7)
        draw_btn(b[0], b[1], pr, s)

func draw_sun(s: float, sz: Vector2) -> void:
    var cam: Camera3D = g.cam
    var sd: Vector3 = g.sun_dir
    var look: Vector3 = -cam.global_transform.basis.z
    var d := look.dot(sd)
    if d < 0.35:
        return
    var inten := clampf((d - 0.35) / 0.65, 0.0, 1.0)
    var sp := cam.unproject_position(cam.global_position + sd * 3000.0)
    var ctr := sz * 0.5
    for i in 6:
        draw_circle(sp, (14.0 + i * 16.0) * s * (0.6 + inten), Color(1.0, 0.95, 0.75, 0.06 * inten))
    for j in 4:
        draw_circle(sp.lerp(ctr, 0.5 + j * 0.45), (10.0 + j * 7.0) * s, Color(1.0, 0.9, 0.7, 0.05 * inten))

func _draw() -> void:
    if g == null or font == null:
        return
    var s: float = g.s
    var sz: Vector2 = g.sz
    var cx := sz.x * 0.5
    draw_sun(s, sz)
    if g.state == 0:
        draw_menu(s, sz)
        return
    if g.hit_f > 0.0:
        draw_rect(Rect2(Vector2.ZERO, sz), Color(1, 0, 0, g.hit_f * 0.3))
    # health bars (blue = you, red = enemy team)
    var bw := minf(sz.x * 0.26, 260.0 * s)
    var bh := 12.0 * s
    var by := 14.0 * s
    var lr := Rect2(cx - bw - 4.0 * s, by, bw, bh)
    var rr := Rect2(cx + 4.0 * s, by, bw, bh)
    draw_rect(lr, PC)
    draw_rect(rr, PC)
    draw_rect(Rect2(lr.position, Vector2(bw * clampf(g.hp / 100.0, 0.0, 1.0), bh)), BC)
    var ef: float = clampf(g.enemy_total() / g.max_e, 0.0, 1.0)
    draw_rect(Rect2(Vector2(rr.position.x + bw * (1.0 - ef), by), Vector2(bw * ef, bh)), RC)
    draw_rect(lr, Color.WHITE, false, 1.5 * s)
    draw_rect(rr, Color.WHITE, false, 1.5 * s)
    if g.msg != "":
        txt(g.msg, Vector2(cx, 56.0 * s), int(17.0 * s), RC if g.msg_t < 0.3 else AC)
    txt("%d กม./ชม.   ความสูง %d ม.   คะแนน %d" % [int(g.spd * 4.0), int(g.pj.global_position.y), g.score], Vector2(cx, sz.y - 22.0 * s), int(14.0 * s), AC)
    # pause + radar
    var pc := Vector2(40, 40) * s
    draw_circle(pc, 30.0 * s, PC)
    draw_arc(pc, 30.0 * s, 0.0, TAU, 32, HC, 2.0)
    draw_rect(Rect2(pc + Vector2(-8, -10) * s, Vector2(5, 20) * s), HC)
    draw_rect(Rect2(pc + Vector2(3, -10) * s, Vector2(5, 20) * s), HC)
    var rc := Vector2(92.0 * s, 150.0 * s)
    var R := 64.0 * s
    draw_circle(rc, R, PC)
    draw_arc(rc, R, 0.0, TAU, 48, HC, 2.0)
    draw_arc(rc, R * 0.5, 0.0, TAU, 32, Color(HC, 0.4), 1.0)
    draw_line(rc + Vector2(0, -R), rc + Vector2(0, R), Color(HC, 0.4), 1.0)
    draw_line(rc + Vector2(-R, 0), rc + Vector2(R, 0), Color(HC, 0.4), 1.0)
    for e in g.enemies:
        rdot(e.n.position, rc, R, RC, false, s)
    for m in g.missiles:
        if m.tgt == g.pj:
            rdot(m.n.global_position, rc, R, Color(1, 0.88, 0), true, s)
    draw_colored_polygon(PackedVector2Array([rc + Vector2(0, -6) * s, rc + Vector2(4, 5) * s, rc + Vector2(-4, 5) * s]), BC)
    # controls
    var sc: Vector2 = g.stick_c()
    draw_circle(sc, 80.0 * s, Color(HC, 0.08))
    draw_arc(sc, 80.0 * s, 0.0, TAU, 48, HC, 2.0)
    draw_circle(sc + g.stick_v * 80.0 * s, 30.0 * s, Color(HC, 0.35))
    draw_arc(sc + g.stick_v * 80.0 * s, 30.0 * s, 0.0, TAU, 32, HC, 2.0)
    var bf: Vector2 = g.btn_fire()
    btn(bf, 66.0 * s, AC, g.firing)
    txt("ยิง", bf + Vector2(0, 8.0 * s), int(22.0 * s), AC)
    var bm: Vector2 = g.btn_msl()
    btn(bm, 44.0 * s, HC, false)
    txt("มิสไซล์", bm + Vector2(0, -2.0 * s), int(12.0 * s), HC)
    txt(str(g.msl), bm + Vector2(0, 18.0 * s), int(16.0 * s), HC)
    var bl: Vector2 = g.btn_flr()
    btn(bl, 44.0 * s, HC, g.flare_t > 0.0)
    txt("ฟลาร์", bl + Vector2(0, -2.0 * s), int(12.0 * s), HC)
    txt(str(g.flares), bl + Vector2(0, 18.0 * s), int(16.0 * s), HC)
    var ba: Vector2 = g.btn_ast()
    btn(ba, 34.0 * s, HC if g.assist else Color(0.6, 0.6, 0.6), g.assist)
    txt("ทรงตัว", ba + Vector2(0, 5.0 * s), int(11.0 * s), HC if g.assist else Color(0.7, 0.7, 0.7))
    var bk: Vector2 = g.btn_brk()
    btn(bk, 52.0 * s, RC, g.braking)
    txt("แอร์เบรค", bk + Vector2(0, -2.0 * s), int(15.0 * s), RC)
    txt("กดค้าง+จอย", bk + Vector2(0, 16.0 * s), int(11.0 * s), RC)
    var gr: Rect2 = g.gas_rect()
    draw_rect(gr, PC)
    var gh: float = gr.size.y * g.thr
    draw_rect(Rect2(gr.position.x, gr.end.y - gh, gr.size.x, gh), Color(0.55, 0.8, 0.3))
    draw_rect(gr, HC, false, 2.0)
    txt("คันเร่ง", Vector2(gr.position.x + gr.size.x * 0.5, gr.position.y - 8.0 * s), int(11.0 * s), HC)
    # pause / game over panel, otherwise target markers
    if g.state != 1:
        draw_rect(Rect2(Vector2.ZERO, sz), Color(0.02, 0.09, 0.16, 0.78))
        var title: String = g.go_title
        txt(title, Vector2(cx, sz.y * 0.26), int(48.0 * s), Color.WHITE)
        txt(g.go_sub, Vector2(cx, sz.y * 0.36), int(20.0 * s), Color(0.75, 0.93, 0.88))
        if g.state == 3 and g.new_best:
            txt("สถิติใหม่!", Vector2(cx, sz.y * 0.44), int(22.0 * s), AC)
        else:
            txt("คะแนนสูงสุด %d" % g.best, Vector2(cx, sz.y * 0.44), int(18.0 * s), AC)
        for b in g.menu_btns():
            var pr: bool = (b[2] == 5 or b[2] == 7)
            draw_btn(b[0], b[1], pr, s)
    else:
        draw_markers(s)
