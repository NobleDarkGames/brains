extends RigidBody3D
## Zombie arm with ragdoll physics
## Provides floppy, physics-based arm movement

@export var damping_factor := 0.8  # Reduces excessive swinging
@export var angular_damping_factor := 2.0  # Reduces spinning


func _ready():
	# Set physics properties for realistic floppy behavior
	linear_damp = damping_factor
	angular_damp = angular_damping_factor

	# Arms should be lighter than main body
	mass = 1.0

	# Don't sleep too quickly (keeps arms responsive)
	can_sleep = true

	# Collision with environment but not with parent zombie
	collision_layer = 1  # Default layer
	collision_mask = 1   # Collide with world


func _integrate_forces(state: PhysicsDirectBodyState3D):
	# Optional: Add slight resistance to extreme rotations
	# This prevents arms from spinning wildly
	if state.angular_velocity.length() > 10.0:
		state.angular_velocity *= 0.9
