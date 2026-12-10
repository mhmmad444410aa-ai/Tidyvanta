extends RefCounted
# Selected upstream Tweens2D functions. See licenses/Tweens2D.txt.

func add_appear(tween:Tween, target, options:Dictionary = {}) -> Tween:
	options.merge({
		"default_scale": Vector2.ONE,
		"duration": 1.0
	})
	tween.tween_callback(func(): target.scale = Vector2.ZERO)
	tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	tween.tween_property(target, "scale", options.default_scale, options.duration)
	return tween
	
	

func add_pulse(tween:Tween, target, options:Dictionary = {}) -> Tween:
	options.merge({
		"amount": 1.3,
		"duration": 0.4
	})
	var default_scale:Vector2 = target.scale
	var up_scale:Vector2 = default_scale * options.amount
	
	var duration_up:float = options.duration * 0.5
	var duration_down:float = options.duration * 0.5

	tween.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	tween.tween_property(target, "scale", up_scale, duration_up)
	tween.tween_property(target, "scale", default_scale, duration_down)
	return tween
	
	
