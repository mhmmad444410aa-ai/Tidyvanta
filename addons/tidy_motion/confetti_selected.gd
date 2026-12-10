extends RefCounted
# Adapted from JuiceeConfettiEffect._apply (MIT); same one-shot CPUParticles2D
# approach with bounded count, warm colors, no editor framework or global state.
func burst(parent: Node2D) -> CPUParticles2D:
	var colors := PackedColorArray([Color("ffe0a0"),Color("efb44c"),Color("a2c4a2"),Color("fff5d9")])
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0,0.33,0.67,1.0])
	ramp.colors = colors
	var p := CPUParticles2D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 28
	p.lifetime = 0.85
	p.initial_velocity_min = 95.0
	p.initial_velocity_max = 285.0
	p.spread = 125.0
	p.direction = Vector2.UP
	p.gravity = Vector2(0,250)
	p.scale_amount_min = 3.0
	p.scale_amount_max = 6.0
	p.angular_velocity_min = -220.0
	p.angular_velocity_max = 220.0
	p.color_ramp = ramp
	parent.add_child(p)
	p.finished.connect(p.queue_free)
	p.emitting = true
	return p
