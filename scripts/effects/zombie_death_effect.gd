extends Node3D
## Visual effect that plays when a zombie dies
## Self-destructs after playing

const LIFETIME = 2.0  # How long the effect lasts

var time_alive: float = 0.0


func _ready() -> void:
	# Create particle effect
	var particles = GPUParticles3D.new()

	# Configure particle settings
	particles.emitting = true
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = 30
	particles.lifetime = 1.5

	# Create particle material
	var process_material = ParticleProcessMaterial.new()

	# Emission
	process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process_material.emission_sphere_radius = 0.3

	# Direction (burst outward and upward)
	process_material.direction = Vector3(0, 1, 0)
	process_material.spread = 90.0
	process_material.initial_velocity_min = 2.0
	process_material.initial_velocity_max = 4.0

	# Gravity
	process_material.gravity = Vector3(0, -9.8, 0)

	# Color (greenish for zombie)
	process_material.color = Color(0.3, 0.7, 0.3, 1)

	# Scale (particles get smaller over time)
	process_material.scale_min = 0.1
	process_material.scale_max = 0.2

	particles.process_material = process_material

	# Create visual mesh for particles (small spheres)
	var mesh = SphereMesh.new()
	mesh.radius = 0.1
	mesh.height = 0.2
	particles.draw_pass_1 = mesh

	add_child(particles)


func _process(delta: float) -> void:
	time_alive += delta

	# Self-destruct after lifetime expires
	if time_alive >= LIFETIME:
		queue_free()
