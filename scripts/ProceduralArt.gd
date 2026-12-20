extends Node

## ProceduralArt autoload: cached soft glow/particle textures and crisp cel-shaded
## vector drawing helpers matching the stylized top-down 2.5D arcade look.

var glow_tex: ImageTexture
var smoke_tex: ImageTexture
var spark_tex: ImageTexture
var headlight_tex: ImageTexture


func _ready() -> void:
	glow_tex = _make_radial_texture(64, Color(1, 1, 1, 1), 2.2)
	smoke_tex = _make_radial_texture(48, Color(0.95, 0.97, 1.0, 0.85), 1.5)
	spark_tex = _make_spark_texture(32, 12)
	headlight_tex = _make_headlight_texture(128, 84)


func _make_radial_texture(size: int, tint: Color, power: float) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var half := float(size) * 0.5
	for y in range(size):
		for x in range(size):
			var dx := (float(x) + 0.5 - half) / half
			var dy := (float(y) + 0.5 - half) / half
			var d := sqrt(dx * dx + dy * dy)
			var a := pow(clampf(1.0 - d, 0.0, 1.0), power)
			img.set_pixel(x, y, Color(tint.r, tint.g, tint.b, tint.a * a))
	return ImageTexture.create_from_image(img)


func _make_spark_texture(w: int, h: int) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var hw := float(w) * 0.5
	var hh := float(h) * 0.5
	for y in range(h):
		for x in range(w):
			var dx := (float(x) + 0.5 - hw) / hw
			var dy := (float(y) + 0.5 - hh) / hh
			var d := sqrt(dx * dx + dy * dy)
			var a := pow(clampf(1.0 - d, 0.0, 1.0), 1.6)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


func _make_headlight_texture(w: int, h: int) -> ImageTexture:
	# Cone pointing to +X from x=0 to x=w
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var hh := float(h) * 0.5
	for y in range(h):
		for x in range(w):
			var tx := float(x) / float(w)
			var half_spread := lerpf(0.16, 1.0, tx)
			var ny := absf((float(y) + 0.5 - hh) / hh)
			var edge := clampf(1.0 - (ny / maxf(0.01, half_spread)), 0.0, 1.0)
			var fade := pow(1.0 - tx, 1.45) * smoothstep(0.0, 0.12, tx)
			var a := pow(edge, 1.6) * fade * 0.65
			img.set_pixel(x, y, Color(1.0, 0.96, 0.78, a))
	return ImageTexture.create_from_image(img)


func draw_rounded_box(ci: CanvasItem, rect: Rect2, fill: Color, border: Color = Color(0.08, 0.09, 0.12, 1.0), border_w: float = 2.2) -> void:
	ci.draw_rect(rect, fill, true)
	if border_w > 0.0:
		ci.draw_rect(rect, border, false, border_w, true)


func draw_player_vehicle(ci: CanvasItem, vdata: Dictionary, steer_angle: float, nitro_active: bool) -> void:
	# Vehicle faces +X (front is +half_x, rear is -half_x)
	var sz: Vector2 = vdata.get("size", Vector2(60, 32))
	var hx := sz.x * 0.5
	var hy := sz.y * 0.5
	var body_col: Color = vdata.get("body_color", Color("#ffb703"))
	var accent_col: Color = vdata.get("accent_color", Color("#1b1f2a"))
	var stripe_col: Color = vdata.get("stripe_color", Color("#fb8500"))
	var style: String = vdata.get("style", "supercar")
	var ink := Color(0.07, 0.08, 0.11, 1.0)

	# 1. Soft ground shadow (offset down-right for 2.5D depth)
	var shadow_rect := Rect2(-hx + 5.0, -hy + 6.0, sz.x, sz.y)
	ci.draw_rect(shadow_rect, Color(0.0, 0.0, 0.0, 0.36), true)

	# 2. Tires (4 wheels, wider for monster truck / treads for tank)
	if style == "tank":
		draw_rounded_box(ci, Rect2(-hx - 2, -hy - 3, sz.x + 4, 10), Color("#1e2229"), ink, 2.0)
		draw_rounded_box(ci, Rect2(-hx - 2, hy - 7, sz.x + 4, 10), Color("#1e2229"), ink, 2.0)
		for i in range(-3, 4):
			var tx := float(i) * 9.5
			ci.draw_line(Vector2(tx, -hy - 2), Vector2(tx, -hy + 6), Color("#373d47"), 1.6)
			ci.draw_line(Vector2(tx, hy - 6), Vector2(tx, hy + 2), Color("#373d47"), 1.6)
	else:
		var wheel_len := 15.0 if style == "monster" else 12.0
		var wheel_w := 9.0 if style == "monster" else 5.5
		var wx_front := hx - 12.0
		var wx_rear := -hx + 11.0
		var wy := hy - (1.0 if style == "monster" else 2.5)
		# Rear wheels
		ci.draw_rect(Rect2(wx_rear - wheel_len * 0.5, -wy - wheel_w * 0.5, wheel_len, wheel_w), Color("#14171c"), true)
		ci.draw_rect(Rect2(wx_rear - wheel_len * 0.5, wy - wheel_w * 0.5, wheel_len, wheel_w), Color("#14171c"), true)
		# Front wheels (rotated slightly by steer_angle)
		for side in [-1.0, 1.0]:
			ci.draw_set_transform(Vector2(wx_front, side * wy), clampf(steer_angle * 0.45, -0.45, 0.45), Vector2.ONE)
			ci.draw_rect(Rect2(-wheel_len * 0.5, -wheel_w * 0.5, wheel_len, wheel_w), Color("#14171c"), true)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 3. Main Chassis by style
	match style:
		"supercar":
			var pts := PackedVector2Array([
				Vector2(-hx, -hy + 3),
				Vector2(hx - 10, -hy + 1),
				Vector2(hx, -hy + 7),
				Vector2(hx, hy - 7),
				Vector2(hx - 10, hy - 1),
				Vector2(-hx, hy - 3),
			])
			ci.draw_colored_polygon(pts, body_col)
			# Center aero vents & racing stripe
			ci.draw_rect(Rect2(-hx + 3, -5.5, 16, 11), accent_col, true)
			ci.draw_rect(Rect2(hx - 18, -4.0, 12, 8), stripe_col, true)
			# Glossy cabin windshield
			var cabin := PackedVector2Array([
				Vector2(-10, -hy + 6),
				Vector2(14, -hy + 7.5),
				Vector2(10, hy - 7.5),
				Vector2(-10, hy - 6),
			])
			ci.draw_colored_polygon(cabin, Color("#182230"))
			# Specular roof highlight
			ci.draw_rect(Rect2(-7, -hy + 8.5, 13, sz.y - 17), body_col.lightened(0.18), true)
			ci.draw_line(Vector2(6, -hy + 9), Vector2(11, -hy + 13), Color(0.75, 0.92, 1.0, 0.65), 2.0, true)
			# Rear wing
			draw_rounded_box(ci, Rect2(-hx - 1, -hy + 2, 5.5, sz.y - 4), accent_col, ink, 1.8)
			ci.draw_polyline(pts + PackedVector2Array([pts[0]]), ink, 2.4, true)

		"f1":
			# Open-wheel F1 nose + sidepods + front/rear wings
			draw_rounded_box(ci, Rect2(hx - 7, -hy, 7, sz.y), accent_col, ink, 1.8) # Front wing
			draw_rounded_box(ci, Rect2(-hx, -hy + 1, 7, sz.y - 2), accent_col, ink, 1.8) # Rear wing
			var body_pts := PackedVector2Array([
				Vector2(-hx + 5, -hy + 6),
				Vector2(4, -hy + 4),
				Vector2(hx - 4, -5),
				Vector2(hx - 4, 5),
				Vector2(4, hy - 4),
				Vector2(-hx + 5, hy - 6),
			])
			ci.draw_colored_polygon(body_pts, body_col)
			ci.draw_polyline(body_pts + PackedVector2Array([body_pts[0]]), ink, 2.2, true)
			# Cockpit + helmet
			ci.draw_rect(Rect2(-12, -5.5, 16, 11), Color("#151922"), true)
			ci.draw_circle(Vector2(-3, 0), 4.6, Color("#ffbe0b"))
			ci.draw_arc(Vector2(-3, 0), 4.6, 0.0, TAU, 16, ink, 1.5, true)

		"monster":
			var body_rect := Rect2(-hx + 4, -hy + 6, sz.x - 8, sz.y - 12)
			draw_rounded_box(ci, body_rect, body_col, ink, 2.5)
			# Hood stripes
			ci.draw_rect(Rect2(6, -5, hx - 12, 3.5), accent_col, true)
			ci.draw_rect(Rect2(6, 1.5, hx - 12, 3.5), accent_col, true)
			# Pickup cab & rollbar
			draw_rounded_box(ci, Rect2(-10, -hy + 9, 20, sz.y - 18), body_col.lightened(0.12), ink, 2.0)
			ci.draw_rect(Rect2(4, -hy + 10.5, 6, sz.y - 21), Color("#1a2533"), true)
			# Truck bed
			ci.draw_rect(Rect2(-hx + 7, -hy + 9, 14, sz.y - 18), Color("#1f242d"), true)

		"tank":
			# Armored hull
			draw_rounded_box(ci, Rect2(-hx + 2, -hy + 4, sz.x - 4, sz.y - 8), body_col, ink, 2.6)
			ci.draw_rect(Rect2(-hx + 6, -hy + 8, 12, sz.y - 16), accent_col, true)
			# Turret + cannon barrel pointing forward
			draw_rounded_box(ci, Rect2(2, -3.5, hx + 12, 7.0), accent_col, ink, 2.0)
			ci.draw_circle(Vector2(-2, 0), 13.0, body_col.lightened(0.1))
			ci.draw_arc(Vector2(-2, 0), 13.0, 0.0, TAU, 20, ink, 2.4, true)
			ci.draw_circle(Vector2(-4, -3), 4.5, stripe_col)

		"muscle":
			draw_rounded_box(ci, Rect2(-hx, -hy + 1, sz.x, sz.y - 2), body_col, ink, 2.4)
			# Twin racing stripes
			ci.draw_rect(Rect2(-hx + 2, -5.5, sz.x - 4, 3.5), accent_col, true)
			ci.draw_rect(Rect2(-hx + 2, 2.0, sz.x - 4, 3.5), accent_col, true)
			# Supercharger blower on hood
			draw_rounded_box(ci, Rect2(12, -5.5, 11, 11), Color("#c0cad6"), ink, 1.6)
			# Cabin
			draw_rounded_box(ci, Rect2(-15, -hy + 5, 24, sz.y - 10), Color("#182230"), ink, 1.8)
			ci.draw_rect(Rect2(-11, -hy + 7, 14, sz.y - 14), body_col.lightened(0.1), true)

		_: # coupe
			var pts := PackedVector2Array([
				Vector2(-hx, -hy + 3),
				Vector2(hx - 7, -hy + 1),
				Vector2(hx, -hy + 6),
				Vector2(hx, hy - 6),
				Vector2(hx - 7, hy - 1),
				Vector2(-hx, hy - 3),
			])
			ci.draw_colored_polygon(pts, body_col)
			ci.draw_rect(Rect2(-hx + 2, -3.5, sz.x - 6, 7.0), stripe_col, true)
			draw_rounded_box(ci, Rect2(-12, -hy + 5.5, 23, sz.y - 11), Color("#182230"), ink, 1.6)
			ci.draw_rect(Rect2(-9, -hy + 7.5, 13, sz.y - 15), body_col.lightened(0.15), true)
			ci.draw_polyline(pts + PackedVector2Array([pts[0]]), ink, 2.3, true)

	# 4. Headlights & Taillights
	ci.draw_rect(Rect2(hx - 3, -hy + 4, 3.5, 5.5), Color("#fff7cc"), true)
	ci.draw_rect(Rect2(hx - 3, hy - 9.5, 3.5, 5.5), Color("#fff7cc"), true)
	var tail_col := Color("#00f5ff") if nitro_active else Color("#ff3b4e")
	ci.draw_rect(Rect2(-hx - 0.5, -hy + 4, 3.0, 5.5), tail_col, true)
	ci.draw_rect(Rect2(-hx - 0.5, hy - 9.5, 3.0, 5.5), tail_col, true)


func draw_police_vehicle(ci: CanvasItem, style: String, siren_phase: float, damage_ratio: float) -> void:
	var pdata: Dictionary = VehicleData.POLICE_TYPES.get(style, VehicleData.POLICE_TYPES["patrol"])
	var sz: Vector2 = pdata["size"]
	var hx := sz.x * 0.5
	var hy := sz.y * 0.5
	var ink := Color(0.07, 0.08, 0.11, 1.0)

	# Ground shadow
	ci.draw_rect(Rect2(-hx + 5, -hy + 6, sz.x, sz.y), Color(0, 0, 0, 0.35), true)

	# Wheels
	for wx in [-hx + 10.0, hx - 11.0]:
		ci.draw_rect(Rect2(wx - 5.5, -hy - 2.0, 11.0, 4.5), Color("#12151a"), true)
		ci.draw_rect(Rect2(wx - 5.5, hy - 2.5, 11.0, 4.5), Color("#12151a"), true)

	match style:
		"swat":
			# Dark armored SWAT van
			draw_rounded_box(ci, Rect2(-hx, -hy, sz.x, sz.y), Color("#253147"), ink, 2.5)
			ci.draw_rect(Rect2(-hx + 4, -hy + 4, sz.x - 16, sz.y - 8), Color("#31405c"), true)
			# Heavy front ram bar
			draw_rounded_box(ci, Rect2(hx - 2, -hy + 3, 5, sz.y - 6), Color("#141923"), ink, 1.5)
			# Windshield
			ci.draw_rect(Rect2(hx - 14, -hy + 5, 8, sz.y - 10), Color("#121b28"), true)
			# Roof hatch
			draw_rounded_box(ci, Rect2(-12, -8, 16, 16), Color("#1c2638"), ink, 1.6)

		"military":
			# Tactical military pursuit jeep
			draw_rounded_box(ci, Rect2(-hx, -hy, sz.x, sz.y), Color("#4f5d44"), ink, 2.4)
			ci.draw_rect(Rect2(-hx + 6, -hy + 4, sz.x - 12, sz.y - 8), Color("#607052"), true)
			# Roll cage & windshield
			ci.draw_rect(Rect2(6, -hy + 5, 7, sz.y - 10), Color("#18212b"), true)
			draw_rounded_box(ci, Rect2(-14, -hy + 5, 18, sz.y - 10), Color("#384430"), ink, 1.8)
			# Front bullbar
			draw_rounded_box(ci, Rect2(hx - 2, -hy + 4, 4, sz.y - 8), Color("#1a1e24"), ink, 1.4)

		"interceptor":
			# Sleek dark-navy & white high-speed pursuit coupe
			var pts := PackedVector2Array([
				Vector2(-hx, -hy + 2),
				Vector2(hx - 8, -hy + 1),
				Vector2(hx, -hy + 6),
				Vector2(hx, hy - 6),
				Vector2(hx - 8, hy - 1),
				Vector2(-hx, hy - 2),
			])
			ci.draw_colored_polygon(pts, Color("#1b2a4a"))
			ci.draw_rect(Rect2(-14, -hy + 2, 26, sz.y - 4), Color("#eef4ff"), true)
			ci.draw_rect(Rect2(-11, -hy + 5, 22, sz.y - 10), Color("#172233"), true)
			ci.draw_rect(Rect2(-7, -hy + 7, 12, sz.y - 14), Color("#eef4ff"), true)
			ci.draw_polyline(pts + PackedVector2Array([pts[0]]), ink, 2.3, true)

		_: # patrol
			# Classic black/navy & white police cruiser
			draw_rounded_box(ci, Rect2(-hx, -hy + 1, sz.x, sz.y - 2), Color("#1d2b44"), ink, 2.3)
			# White hood, trunk, and roof center
			ci.draw_rect(Rect2(-13, -hy + 2, 26, sz.y - 4), Color("#f1f5fb"), true)
			# Windshield & rear glass
			ci.draw_rect(Rect2(-12, -hy + 4.5, 24, sz.y - 9), Color("#162234"), true)
			ci.draw_rect(Rect2(-7, -hy + 6.5, 13, sz.y - 13), Color("#f5f8fc"), true)
			# Push bumper
			ci.draw_rect(Rect2(hx - 1, -hy + 5, 3.5, sz.y - 10), Color("#12161f"), true)

	# Damage cracks/scorch overlay
	if damage_ratio > 0.35:
		var a := clampf((damage_ratio - 0.35) * 1.1, 0.0, 0.65)
		ci.draw_rect(Rect2(-hx + 4, -hy + 4, sz.x - 8, sz.y - 8), Color(0.12, 0.1, 0.08, a), true)

	# Flashing red/blue siren lightbar on roof
	var flash_red := sin(siren_phase * 14.0) >= 0.0
	var red_col := Color("#ff2a3c") if flash_red else Color("#6e1420")
	var blue_col := Color("#2ea3ff") if not flash_red else Color("#143b6e")
	var bar_x := -1.0 if style != "swat" else 6.0
	draw_rounded_box(ci, Rect2(bar_x - 3, -9, 6, 18), Color("#141923"), ink, 1.4)
	ci.draw_rect(Rect2(bar_x - 2, -8, 4, 7.5), red_col, true)
	ci.draw_rect(Rect2(bar_x - 2, 0.5, 4, 7.5), blue_col, true)

	# Headlights
	ci.draw_rect(Rect2(hx - 2.5, -hy + 4, 3, 5), Color("#fff5cc"), true)
	ci.draw_rect(Rect2(hx - 2.5, hy - 9, 3, 5), Color("#fff5cc"), true)


func draw_cash_stack(ci: CanvasItem, pulse: float) -> void:
	var s := 1.0 + 0.08 * sin(pulse * 5.0)
	ci.draw_set_transform(Vector2.ZERO, -0.25, Vector2(s, s))
	# Soft green glow behind
	if glow_tex:
		ci.draw_texture_rect(glow_tex, Rect2(-26, -26, 52, 52), false, Color(0.2, 1.0, 0.45, 0.55))
	# Shadow
	ci.draw_rect(Rect2(-13, -7, 28, 17), Color(0, 0, 0, 0.35), true)
	# Stack thickness
	draw_rounded_box(ci, Rect2(-14, -6, 28, 15), Color("#1b8a42"), Color("#0a2915"), 1.8)
	# Top bill
	draw_rounded_box(ci, Rect2(-14, -9, 28, 15), Color("#46e06f"), Color("#0a2915"), 1.8)
	# Paper band
	ci.draw_rect(Rect2(-4, -9, 8, 15), Color("#e9ffdb"), true)
	ci.draw_rect(Rect2(-4, -9, 8, 15), Color("#0a2915"), false, 1.2)
	# Center green oval
	ci.draw_circle(Vector2(0, -1.5), 3.2, Color("#1b8a42"))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func draw_repair_wrench(ci: CanvasItem, pulse: float) -> void:
	var s := 1.0 + 0.1 * sin(pulse * 6.0)
	ci.draw_set_transform(Vector2.ZERO, sin(pulse * 2.5) * 0.15, Vector2(s, s))
	if glow_tex:
		ci.draw_texture_rect(glow_tex, Rect2(-30, -30, 60, 60), false, Color(0.15, 0.72, 1.0, 0.65))
	# Blue glowing badge circle
	ci.draw_circle(Vector2(2, 3), 15.0, Color(0, 0, 0, 0.35))
	ci.draw_circle(Vector2.ZERO, 15.0, Color("#1d84ff"))
	ci.draw_arc(Vector2.ZERO, 15.0, 0.0, TAU, 24, Color("#e0f4ff"), 2.4, true)
	# Crisp white wrench silhouette
	ci.draw_line(Vector2(-6, 6), Vector2(5, -5), Color("#ffffff"), 4.5, true)
	ci.draw_circle(Vector2(6, -6), 5.0, Color("#ffffff"))
	ci.draw_circle(Vector2(8, -8), 2.8, Color("#1d84ff"))
	ci.draw_circle(Vector2(-6.5, 6.5), 3.0, Color("#ffffff"))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func draw_barrier(ci: CanvasItem, length: float, width: float, damaged: bool) -> void:
	var hl := length * 0.5
	var hw := width * 0.5
	var ink := Color(0.08, 0.09, 0.12, 1.0)
	# Shadow
	ci.draw_rect(Rect2(-hl + 4, -hw + 5, length, width), Color(0, 0, 0, 0.35), true)
	# Concrete base
	var base_col := Color("#8c949e") if not damaged else Color("#6e737a")
	draw_rounded_box(ci, Rect2(-hl, -hw, length, width), base_col, ink, 2.0)
	# Top beveled ridge
	ci.draw_rect(Rect2(-hl + 3, -hw + 3, length - 6, width * 0.45), Color("#c2cad4"), true)
	# Yellow & black hazard end caps
	ci.draw_rect(Rect2(-hl + 2, -hw + 2, 10, width - 4), Color("#ffb703"), true)
	ci.draw_rect(Rect2(hl - 12, -hw + 2, 10, width - 4), Color("#ffb703"), true)
	ci.draw_line(Vector2(-hl + 5, -hw + 2), Vector2(-hl + 9, hw - 2), ink, 2.0)
	ci.draw_line(Vector2(hl - 9, -hw + 2), Vector2(hl - 5, hw - 2), ink, 2.0)


func draw_star(ci: CanvasItem, center: Vector2, outer_r: float, inner_r: float, fill: Color, border: Color, border_w: float = 2.0) -> void:
	var pts := PackedVector2Array()
	for i in range(10):
		var angle := -PI * 0.5 + float(i) * (PI / 5.0)
		var r := outer_r if (i % 2 == 0) else inner_r
		pts.append(center + Vector2(cos(angle), sin(angle)) * r)
	ci.draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	ci.draw_polyline(pts, border, border_w, true)
