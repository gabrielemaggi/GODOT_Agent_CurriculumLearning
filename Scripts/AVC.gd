extends VehicleBody3D
class_name AVC

@export_group("Vehicle settings")
@export var veh_name : String
@export var is_current_veh : bool = false
@export var veh_mesh : MeshInstance3D
@export var front_light : Node3D
@export var rare_lights : Node3D
@export var decal_markers : Array = [Decal]

@export_subgroup("Sounds settings")
@export var engine_pitch_modifier : float = 50
@export var engine_sound : AudioStreamPlayer3D
@export var tyre_sound : AudioStreamPlayer3D

@export_subgroup("Colour settings")
@export var allow_color_change : bool = true
@export var material_id : int = 1
@export_color_no_alpha var veh_color : Color = "#ffffff"

@export_group("Transmission settings")
enum transmission {automatic, manual}
@export var gearbox_transmission : transmission
@export var shifter : bool = false
@export var gear_ratio : Array = [0.0, 7.0, 6.0, 5.8, 5.5, 4.0]
@export var differential : Array = [0.0, 33.0, 25.0, 24.0, 22.0, 20.0]
@export_range(0, 2) var reverse_ratio : float = 1.5
@export var ratio_limiter : Array = [400, 600, 720, 1000]
@export var manual_ratio_limiter : Array = [150 , 400, 550, 720]
@export_range(0, 2000) var max_rpm : float = 220
@export var rpm_wheel : VehicleWheel3D

@export_group("Vehicle Energy settings")
@export var use_energy : bool = true
@export var max_energy : float = 150.0
@export var energy_consumption_rate : float = 0.01
@export_range(1, 10) var drain_penalty : int = 6

@export_group("Wheels settings")
@export_range(0,3) var wheel_grip : float = 3.0
@export_range(0,3) var wet_grip : float = 2.0
@export var wheels : Array [VehicleWheel3D]
@export var all_wheels : Array [VehicleWheel3D]

@export_group("Input Settings")
@export var acceleration_axis: String = "ui_up"
@export var brake_axis: String = "ui_down"
@export var steering_axis: String = "ui_left"
@export var hand_brake_action: String = "ui_action_2"
@export var reset_action: String = "ui_action_3"

@onready var ai_controller_3d: Node3D = $AIController3D
@onready var ray_cast_sensor_3d: RayCastSensor3D = $RayCastSensor3D
var spawn_point : Node3D


var veh_speed : float
const speed_modifier : float = 2.8
var gear : int = 0
var can_reset : bool = true
var energy : float

var rays = []
var ray_length = Constants.RAY_LENGTH

var checkpoints = []
var n_checkpoints = 0

var ticks = 0
var tot_ticks = 0
var current_world
var max_progression = 0.0

# --- Variabili che controllano le azioni: 
var movement := 0.0 
var acceleration := 0.0 

func _ready() -> void:
	if allow_color_change and veh_mesh.get_surface_override_material(material_id):
		veh_mesh.get_surface_override_material(material_id).albedo_color = veh_color

	energy = max_energy
	for x in all_wheels: 
		x.wheel_friction_slip = wheel_grip
	
	ai_controller_3d.init(self)
	rays = ray_cast_sensor_3d.rays

func reset():
	respawn_vehicle_at_spawn_point()
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	ticks = 0
	max_progression = 0
	reset_checkpoint()

func _physics_process(delta: float) -> void:
	# print(ai_controller_3d.reward)
	ai_controller_3d.delta = delta
	
	var map_obs = maps_observations()
	tot_ticks += 1
	ticks += 1
	ai_controller_3d.reward += Constants.TICK_REWARD
	progression_reward(map_obs.player_progress_percent)
	if ticks % 50 == 0:
		ai_controller_3d.reward += computed_raysensor_reward()
	
	if tot_ticks == Constants.CHANGE_MAP:
		ai_controller_3d.change_map()
		tot_ticks = 0
		ai_controller_3d.reset()
		
	var speed
	var rpm
	var rpm_calclated
	acceleration = 0.0
	
	if is_current_veh:
		var velocity_xz = Vector3(linear_velocity.x, 0, linear_velocity.z)
		speed = velocity_xz.length()

		#if ai_controller_3d.heuristic == "human":
		#	movement = Input.get_axis("Right", "Left")
		#	acceleration = Input.get_axis("Brake", "Acceleration")
		#else:
		ai_controller_3d.check_reset_condition()
		movement = ai_controller_3d.move_action
		acceleration = ai_controller_3d.accel_action
		
		steering = lerp(steering, movement * 0.4, 4 * delta)
		veh_speed = speed * speed_modifier
		
		rpm = rpm_wheel.get_rpm()
		rpm_calclated = clamp(rpm, -max_rpm * gear_ratio[gear], max_rpm * gear_ratio[gear])
		
		if energy > 0.0 and use_energy:
			if acceleration != 0.0:
				energy -= energy_consumption_rate
		
		if acceleration <= -0.11 and rpm_calclated >= 0.00:
			brake = 2.0
		else: 
			brake = 0.0
				
		if acceleration <= -0.11:
			rare_lights.show()
		else: 
			rare_lights.hide()
		
		if Input.is_action_pressed("Hand Brake"):
			brake = 3.0
			engine_force = 0.0
			for x in wheels:
				x.wheel_friction_slip = wheel_grip - wet_grip
		else:
			for x in all_wheels:
				x.wheel_friction_slip = wheel_grip
		
		match gearbox_transmission:
			transmission.automatic:
				if acceleration <= -0.00 and gear >= -1.0:
					if rpm_calclated < -100.0:
						brake = 10.0
				
				if rpm_calclated == clamp(rpm_calclated, 0.0, 200.0):
					gear = 1
				elif rpm_calclated == clamp(rpm_calclated,  200.0,  ratio_limiter[0]):
					gear = 2
				elif rpm_calclated == clamp(rpm_calclated,  ratio_limiter[0] + 1.0, ratio_limiter[1]):
					gear = 3
				elif rpm_calclated == clamp(rpm_calclated, ratio_limiter[1] + 1.0, ratio_limiter[2]):
					gear = 4
				elif rpm_calclated == clamp(rpm_calclated, ratio_limiter[2] + 1, ratio_limiter[3]): 
					gear = 5
				elif rpm_calclated == clamp(rpm_calclated, -100.0, -0.11):
					gear = -1
					
			transmission.manual:
				if gear == 0 and acceleration != 0:
					engine_sound.pitch_scale = abs(acceleration)
					
				match shifter:
					false:
						if Input.is_action_just_pressed("shift_up"):
							if !gear == 5:
								gear = gear + 1
								brake = 10.0
								await get_tree().create_timer(10.0).timeout
							
						elif Input.is_action_just_pressed("shift_down"):
							if !gear == -1:
								gear = gear - 1
								brake = 10.0
								await get_tree().create_timer(10.0).timeout
								
					true:
						if Input.is_action_just_pressed("Gear 1"):
							gear = 1
							brake = 10.0
							await get_tree().create_timer(10.0).timeout
						if Input.is_action_just_pressed("Gear 2"):
							gear = 2
							brake = 10.0
							await get_tree().create_timer(10.0).timeout
						if Input.is_action_just_pressed("Gear 3"):
							gear = 3
							brake = 10.0
							await get_tree().create_timer(10.0).timeout
						if Input.is_action_just_pressed("Gear 4"):
							gear = 4
							brake = 10.0
							await get_tree().create_timer(10.0).timeout
						if Input.is_action_just_pressed("Gear 5"):
							gear = 5
							brake = 10.0
							await get_tree().create_timer(10.0).timeout
						if Input.is_action_just_pressed("Gear Reverse"):
							gear = -1
							brake = 10.0
							await get_tree().create_timer(10.0).timeout
							
				match gear:
					-1:
						if rpm_calclated <= -100:
							brake = 5
						else: 
							brake = 0.0
						if rpm_calclated >= 0.1 and acceleration >= 0.00:
							brake = 10
					0:
						if rpm_calclated >= manual_ratio_limiter[0]:
							brake = 5
						else: 
							brake = 0.0
						if rpm_calclated <= 0.00 and acceleration <= -0.11:
							brake = 10
					1:
						if rpm_calclated >= manual_ratio_limiter[0]:
							brake = 5
						else: 
							brake = 0.0
						if rpm_calclated <= 0.00 and acceleration <= -0.11:
							brake = 10
					2:
						if rpm_calclated >= manual_ratio_limiter[1]:
							brake = 3
						else: 
							brake = 0.0
						if rpm_calclated <= 0.00 and acceleration <= -0.11:
							brake = 10
					3:
						if rpm_calclated >= manual_ratio_limiter[2]:
							brake = 2.5
						else: 
							brake = 0.0
						if rpm_calclated <= 0.00 and acceleration <= -0.11:
							brake = 10
					4:
						if rpm_calclated >= manual_ratio_limiter[3]:
							brake = 2.5
						else: 
							brake = 0.0
						if rpm_calclated <= 0.00 and acceleration <= -0.11:
							brake = 10
					5:
						if rpm_calclated <= 0.00 and acceleration <= -0.11:
							brake = 10
						
		_apply_torque()
		lights_switch()
		reset_vehicle()

func respawn_vehicle_at_spawn_point() -> void:
	if spawn_point:
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		
		var spawn_position = spawn_point.global_transform.origin
		var random_offset = Vector3(randf_range(-Constants.RAND_OFFSET_SPAWN, Constants.RAND_OFFSET_SPAWN), 0.0, randf_range(-Constants.RAND_OFFSET_SPAWN, Constants.RAND_OFFSET_SPAWN))
		global_transform.origin = spawn_position + random_offset
		global_transform.basis = spawn_point.global_transform.basis
	else:
		push_warning("SpawnPoint not set for vehicle %s! Cannot respawn." % veh_name)
	#if spawn_point:
	#	linear_velocity = Vector3.ZERO
	#	angular_velocity = Vector3.ZERO
	#	global_transform.origin = spawn_point.global_transform.origin
	#	
	#else:
	#	push_warning("SpawnPoint not set for vehicle %s! Cannot respawn." % veh_name)
		
func get_observation() -> Dictionary:
	return calculate_raycasts()

func calculate_raycasts() -> Dictionary:
	var result = {"Tipo": [], "Distanze": []}
	for ray in rays:
		ray.set_enabled(true)
		ray.force_raycast_update()
		
		var distance = _get_raycast_distance(ray)
		var ray_type = _get_raycast_type(ray)
		
		if str(ray_type) == "Target":
			result["Tipo"].append(1)
		elif str(ray_type) == "Checkpoint":
			result["Tipo"].append(0.5)
		elif str(ray_type) == "":
			result["Tipo"].append(0)
		else:
			result["Tipo"].append(-1)
			
		result["Distanze"].append(distance)	
		ray.set_enabled(false)
	return result

func _get_raycast_distance(ray : RayCast3D) -> float:
	if !ray.is_colliding():
		return 0.0
	var distance = (global_transform.origin - ray.get_collision_point()).length()
	distance = clamp(distance, 0.0, ray_length)
	return (ray_length - distance) / ray_length

func _get_raycast_type(ray: RayCast3D):
	var coll = ""
	if ray.is_colliding():
		coll = ray.get_collider().get("name")
		if coll == "Checkpoint":
			if ray.get_collider().get_id() in checkpoints:
				return ""
	return coll

func maps_observations():
	return current_world.map_informations(self.global_position)
	
func progression_reward(current_progression):
	var cp_int = int(current_progression)
	if cp_int % 5 == 0:
		if max_progression < cp_int:
			ai_controller_3d.reward += Constants.PROGRESS_DOPA
	max_progression = max(max_progression, cp_int)
	
func computed_raysensor_reward():
	var o = get_observation()
	var reward = 0.0
	var tipo = o["Tipo"]
	var distanze = o["Distanze"]
	
	for i in range(tipo.size()):
		var t = tipo[i]
		var d = distanze[i]
		
		if t == 0:
			continue 
		elif t == -1:
			if d > Constants.WALL_DIST_PUNISHMENT:
				reward += Constants.WALL_SEE_REW
	return reward
	
func passed_goal():
	# Se la macchina non passa tutti i checkpoints non può passare il traguardo
	if n_checkpoints == len(checkpoints):
		ai_controller_3d.reward += Constants.REWARD_TARGET
		ai_controller_3d.has_suceed()
		ai_controller_3d.reset_w_done()
		respawn_vehicle_at_spawn_point()
		reset_checkpoint()
	else:
		respawn_vehicle_at_spawn_point()
		print("Non hai ancora passato tutti i checkpoint sulla mappa")
		
		
func passed_checkpoint(id):
	if not (id in checkpoints):
		ai_controller_3d.reward += Constants.REWARD_CHK
		checkpoints.append(id)
		
func reset_checkpoint():
	checkpoints = []
	
func hit_obstacle() -> void:
	ai_controller_3d.reward += Constants.REWARD_HIT_OBS

func _apply_torque() -> void:
	var torque : float = 0.0
	if acceleration >= 0:
		if energy <= 0.0:
			torque = acceleration * (gear_ratio[gear] / drain_penalty * differential[gear])
		else: 
			torque = acceleration * (gear_ratio[gear] * differential[gear])
		engine_force = torque
	elif acceleration == -1:
		torque = acceleration * (reverse_ratio * 50)
		engine_force = torque

func lights_switch() -> void:
	if Input.is_action_just_pressed("lights"):
		if front_light.visible == true:
			front_light.hide()
		else: 
			front_light.show()

func reset_vehicle() -> void:
	if Input.is_action_pressed("Reset") and can_reset and is_current_veh:
		can_reset = !can_reset
		if energy > 5.0 and use_energy:
			energy -= 5.0
		var Y_rot = global_rotation.y
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		global_translate(Vector3(0, 1, 0))
		rotation = Vector3(0, Y_rot, 0)
		await get_tree().create_timer(10).timeout
		can_reset = !can_reset 

func play_tyre_sound() -> void:
	pass
