class_name VehicleData
extends RefCounted

## Definitions for the 6 unlockable player vehicles and 4 police unit archetypes.

const PLAYER_VEHICLES: Array[Dictionary] = [
	{
		"id": "street_coupe",
		"name": "Street Coupe",
		"price": 0,
		"desc": "Nimble rear-wheel street racer. Balanced drift & handling.",
		"perk": "Agile Starter",
		"crushes_barriers": false,
		"speed_stat": 62,
		"drift_stat": 72,
		"armor_stat": 50,
		"max_speed": 590.0,
		"nitro_speed": 830.0,
		"accel": 680.0,
		"turn_rate": 3.55,
		"drift_grip": 2.35,
		"normal_grip": 7.6,
		"max_hp": 100.0,
		"mass": 1.0,
		"size": Vector2(56, 30),
		"body_color": Color("#2ec4b6"),
		"accent_color": Color("#cbf3f0"),
		"stripe_color": Color("#132a3e"),
		"style": "coupe"
	},
	{
		"id": "yellow_supercar",
		"name": "Yellow Drift Supercar",
		"price": 2500,
		"desc": "Iconic mid-engine drift machine built to shred intersections.",
		"perk": "Pro Drift Bonus +20%",
		"crushes_barriers": false,
		"drift_bonus": 1.2,
		"speed_stat": 86,
		"drift_stat": 94,
		"armor_stat": 58,
		"max_speed": 670.0,
		"nitro_speed": 940.0,
		"accel": 820.0,
		"turn_rate": 3.85,
		"drift_grip": 2.05,
		"normal_grip": 8.0,
		"max_hp": 115.0,
		"mass": 1.15,
		"size": Vector2(62, 32),
		"body_color": Color("#ffb703"),
		"accent_color": Color("#1b1f2a"),
		"stripe_color": Color("#fb8500"),
		"style": "supercar"
	},
	{
		"id": "muscle_charger",
		"name": "Muscle Charger",
		"price": 5000,
		"desc": "Heavy V8 torque that shrugs off patrol rams and holds wide drifts.",
		"perk": "Heavy Ram Impact",
		"crushes_barriers": false,
		"ram_damage_mult": 1.45,
		"speed_stat": 78,
		"drift_stat": 84,
		"armor_stat": 78,
		"max_speed": 640.0,
		"nitro_speed": 900.0,
		"accel": 760.0,
		"turn_rate": 3.45,
		"drift_grip": 1.95,
		"normal_grip": 7.2,
		"max_hp": 150.0,
		"mass": 1.55,
		"size": Vector2(64, 33),
		"body_color": Color("#e63946"),
		"accent_color": Color("#f1faee"),
		"stripe_color": Color("#1d1e26"),
		"style": "muscle"
	},
	{
		"id": "monster_truck",
		"name": "Monster Truck",
		"price": 10000,
		"desc": "Towering off-road beast that smashes right through concrete barriers!",
		"perk": "CRUSHES BARRIERS",
		"crushes_barriers": true,
		"ram_damage_mult": 1.85,
		"speed_stat": 74,
		"drift_stat": 70,
		"armor_stat": 90,
		"max_speed": 615.0,
		"nitro_speed": 875.0,
		"accel": 720.0,
		"turn_rate": 3.25,
		"drift_grip": 2.4,
		"normal_grip": 7.4,
		"max_hp": 195.0,
		"mass": 2.3,
		"size": Vector2(68, 42),
		"body_color": Color("#8338ec"),
		"accent_color": Color("#ffbe0b"),
		"stripe_color": Color("#3a0ca3"),
		"style": "monster"
	},
	{
		"id": "f1_racer",
		"name": "F1 Racer",
		"price": 18000,
		"desc": "Blistering open-wheel track weapon with razor-sharp cornering.",
		"perk": "Max Speed & Nitro",
		"crushes_barriers": false,
		"drift_bonus": 1.35,
		"speed_stat": 100,
		"drift_stat": 96,
		"armor_stat": 54,
		"max_speed": 745.0,
		"nitro_speed": 1050.0,
		"accel": 980.0,
		"turn_rate": 4.25,
		"drift_grip": 2.25,
		"normal_grip": 9.2,
		"max_hp": 110.0,
		"mass": 0.95,
		"size": Vector2(66, 30),
		"body_color": Color("#ff0054"),
		"accent_color": Color("#ffffff"),
		"stripe_color": Color("#111319"),
		"style": "f1"
	},
	{
		"id": "armored_tank",
		"name": "Armored Tank",
		"price": 30000,
		"desc": "Unstoppable tactical juggernaut. Crushes barriers and sends cops flying.",
		"perk": "CRUSHES EVERYTHING",
		"crushes_barriers": true,
		"ram_damage_mult": 2.6,
		"speed_stat": 68,
		"drift_stat": 66,
		"armor_stat": 100,
		"max_speed": 595.0,
		"nitro_speed": 850.0,
		"accel": 690.0,
		"turn_rate": 3.1,
		"drift_grip": 2.6,
		"normal_grip": 8.0,
		"max_hp": 280.0,
		"mass": 3.2,
		"size": Vector2(72, 42),
		"body_color": Color("#4a6b4e"),
		"accent_color": Color("#2d3e2f"),
		"stripe_color": Color("#95a889"),
		"style": "tank"
	}
]

const POLICE_TYPES: Dictionary = {
	"patrol": {
		"name": "Patrol Car",
		"max_speed": 575.0,
		"accel": 620.0,
		"turn_rate": 3.6,
		"hp": 55.0,
		"mass": 1.0,
		"wreck_cash": 250,
		"size": Vector2(58, 30),
		"style": "patrol"
	},
	"interceptor": {
		"name": "Interceptor",
		"max_speed": 675.0,
		"accel": 780.0,
		"turn_rate": 4.2,
		"hp": 68.0,
		"mass": 1.1,
		"wreck_cash": 450,
		"size": Vector2(60, 30),
		"style": "interceptor"
	},
	"swat": {
		"name": "SWAT Van",
		"max_speed": 545.0,
		"accel": 520.0,
		"turn_rate": 2.75,
		"hp": 130.0,
		"mass": 2.1,
		"wreck_cash": 700,
		"size": Vector2(70, 36),
		"style": "swat"
	},
	"military": {
		"name": "Military Jeep",
		"max_speed": 635.0,
		"accel": 700.0,
		"turn_rate": 3.7,
		"hp": 110.0,
		"mass": 1.65,
		"wreck_cash": 900,
		"size": Vector2(64, 34),
		"style": "military"
	}
}


static func get_vehicle(vehicle_id: String) -> Dictionary:
	for v in PLAYER_VEHICLES:
		if v["id"] == vehicle_id:
			return v
	return PLAYER_VEHICLES[0]


static func get_vehicle_index(vehicle_id: String) -> int:
	for i in range(PLAYER_VEHICLES.size()):
		if PLAYER_VEHICLES[i]["id"] == vehicle_id:
			return i
	return 0
