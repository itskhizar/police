extends Node

## Persistent save data manager using user://save_data.json (IndexedDB on Web).

signal cash_changed(new_cash: int)
signal vehicle_unlocked(vehicle_id: String)
signal selected_vehicle_changed(vehicle_id: String)

const SAVE_PATH := "user://save_data.json"

var cash: int = 0
var unlocked_vehicles: Array[String] = ["street_coupe"]
var selected_vehicle: String = "street_coupe"
var trial_vehicle: String = "" # Active for 1 run via Rewarded Ad
var best_time: float = 0.0
var best_distance: float = 0.0
var best_wrecks: int = 0
var total_runs: int = 0
var muted: bool = false


func _ready() -> void:
	load_data()


func load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		save_data()
		return

	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var text := f.get_as_text()
	f.close()

	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return

	cash = int(parsed.get("cash", 0))
	var raw_unlocked = parsed.get("unlocked_vehicles", ["street_coupe"])
	unlocked_vehicles.clear()
	if typeof(raw_unlocked) == TYPE_ARRAY:
		for item in raw_unlocked:
			unlocked_vehicles.append(str(item))
	if not unlocked_vehicles.has("street_coupe"):
		unlocked_vehicles.append("street_coupe")

	selected_vehicle = str(parsed.get("selected_vehicle", "street_coupe"))
	if not unlocked_vehicles.has(selected_vehicle):
		selected_vehicle = "street_coupe"

	best_time = float(parsed.get("best_time", 0.0))
	best_distance = float(parsed.get("best_distance", 0.0))
	best_wrecks = int(parsed.get("best_wrecks", 0))
	total_runs = int(parsed.get("total_runs", 0))
	muted = bool(parsed.get("muted", false))


func save_data() -> void:
	var data := {
		"cash": cash,
		"unlocked_vehicles": unlocked_vehicles,
		"selected_vehicle": selected_vehicle,
		"best_time": best_time,
		"best_distance": best_distance,
		"best_wrecks": best_wrecks,
		"total_runs": total_runs,
		"muted": muted,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))
		f.close()


func add_cash(amount: int) -> void:
	if amount <= 0:
		return
	cash += amount
	save_data()
	cash_changed.emit(cash)


func is_unlocked(vehicle_id: String) -> bool:
	return unlocked_vehicles.has(vehicle_id)


func unlock_vehicle(vehicle_id: String) -> bool:
	if is_unlocked(vehicle_id):
		return true
	var v := VehicleData.get_vehicle(vehicle_id)
	var price := int(v["price"])
	if cash < price:
		return false
	cash -= price
	unlocked_vehicles.append(vehicle_id)
	selected_vehicle = vehicle_id
	save_data()
	cash_changed.emit(cash)
	vehicle_unlocked.emit(vehicle_id)
	selected_vehicle_changed.emit(vehicle_id)
	return true


func select_vehicle(vehicle_id: String) -> void:
	if not is_unlocked(vehicle_id):
		return
	selected_vehicle = vehicle_id
	save_data()
	selected_vehicle_changed.emit(vehicle_id)


func get_active_vehicle_id() -> String:
	if trial_vehicle != "":
		return trial_vehicle
	return selected_vehicle


func set_trial_vehicle(vehicle_id: String) -> void:
	trial_vehicle = vehicle_id


func consume_trial_vehicle() -> void:
	trial_vehicle = ""


func get_next_trial_candidate() -> String:
	# Prefer Yellow Drift Supercar if locked, otherwise highest locked car, else yellow_supercar
	if not is_unlocked("yellow_supercar"):
		return "yellow_supercar"
	for v in VehicleData.PLAYER_VEHICLES:
		if not is_unlocked(v["id"]):
			return v["id"]
	return "f1_racer"


func record_run(time_survived: float, distance: float, wrecks: int) -> void:
	total_runs += 1
	best_time = maxf(best_time, time_survived)
	best_distance = maxf(best_distance, distance)
	best_wrecks = maxi(best_wrecks, wrecks)
	save_data()


func set_muted(value: bool) -> void:
	muted = value
	save_data()
