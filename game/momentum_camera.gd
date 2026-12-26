extends RefCounted
## One continuous follow rig. Angles are relative to the player's aim, never
## fed back into locomotion. Frame offsets are fractions of viewport height.
const UP := Vector3.UP
const TORSO := 1.0
const DEFAULT_FRAME := Vector3(.066, .105, 4.25)
enum Profile { INSOMNIAC, AMAZING, FREEFALL, FPV, ACROBATIC, FLIGHT, VERSE, DIRECTOR }
const Icons = preload("res://camera_icons.gd")
const NAMES := ["Insomniac", "Amazing SpiderMan", "Freefall", "FPV Drone", "Web of Shadows", "Superman", "Spider-Verse", "Dev's Choice"]
# Percentages except framing (viewport height points) and lens (degrees).
const TUNING := [
	["Distance",75,135,100], ["Shoulder offset",-12,12,0], ["Lens offset",-12,12,0],
	["Acceleration lag",0,180,100], ["Banking",0,160,100], ["Vertical tracking",0,150,100],
	["Swing orbit",0,150,100], ["Look ahead",0,160,100], ["Cinematic intensity",0,150,100],
	["Recovery speed",60,160,100]]
var profile := Profile.INSOMNIAC
var adjustments := {}
var _response := 1.
var _turn_memory := 0.
var _side_memory := 1.

func choose_profile(index:int) -> void:
	profile = (index as Profile) if index>=0 and index<NAMES.size() else Profile.INSOMNIAC

func tune(index:int, value:int) -> void:
	if index<0 or index>=TUNING.size():return
	if value==TUNING[index][3]:
		if adjustments.has(profile):
			adjustments[profile].erase(index)
			if adjustments[profile].is_empty():adjustments.erase(profile)
		return
	if not adjustments.has(profile):adjustments[profile]={}
	adjustments[profile][index]=clampi(value,TUNING[index][1],TUNING[index][2])

func setting(index:int)->float:
	if adjustments.has(profile) and adjustments[profile].has(index):
		return adjustments[profile][index]
	return TUNING[index][3]

var print_lens := false
var motion := 1.
var speed_blur := 0.
var _blur_rate := 0.
var ground_range := INF
var _avoid := 0.
var _hold_mix := 0.
var _angles := Vector3(-.16, 0., 0.)
var _angular_rate := Vector3.ZERO
var _frame := DEFAULT_FRAME
var _frame_rate := Vector3.ZERO
var _sweep:=0.
var _swell := 0.
var _chase := Vector3.ZERO
var _rise_frame := 0.
var _history := Vector3.ZERO
var _last_input := Vector2.ZERO
var _manual := Vector2.ZERO
var _reach := 1.
var _impulse := 0.
var _compression := 0.
var _tethered := false
var _boosting := false
var _grounded := false
var _starting := true
var _carry := 0.
var _carry_view := Basis.IDENTITY
var _carry_arm := Vector3.ZERO

func reset() -> void:
	_turn_memory=0.
	_side_memory=1.
	_response=1.
	speed_blur = 0.
	_sweep=0.
	_swell = 0.
	_chase = Vector3.ZERO
	_rise_frame = 0.
	_blur_rate = 0.
	ground_range = INF
	_avoid = 0.
	_hold_mix = 0.
	_angles = Vector3(-.16, 0., 0.)
	_angular_rate = Vector3.ZERO
	_frame = DEFAULT_FRAME
	_frame_rate = Vector3.ZERO
	_history = Vector3.ZERO
	_manual = Vector2.ZERO
	_reach = 1.
	_impulse = 0.
	_compression = 0.
	_tethered = false
	_boosting = false
	_grounded = false
	_starting = true
	_carry = 0.

# Closed-form critically damped springs. Keeping the rate across state changes
# lets a release flow into another catch without restarting an easing curve.
func _track(angles: Vector3, frame: Vector3, dt: float) -> void:
	# A line can catch in the middle of a vertical dive. Limit the torque
	# on automatic pitch only. Manual look is applied after this spring.
	angles.x = clampf(angles.x, _angles.x - .24, _angles.x + .24)
	var w := 15.*_response
	var decay := exp(-w * dt)
	var error := _angles - angles
	var drift := (_angular_rate + error * w) * dt
	_angles = angles + (error + drift) * decay
	_angular_rate = (_angular_rate - drift * w) * decay
	w = 18.*_response
	decay = exp(-w * dt)
	error = _frame - frame
	drift = (_frame_rate + error * w) * dt
	_frame = frame + (error + drift) * decay
	_frame_rate = (_frame_rate - drift * w) * decay

func _read_aim(yaw: float, pitch: float, dt: float) -> void:
	var input := Vector2(yaw, pitch)
	if not _starting:
		var turn := absf(angle_difference(_last_input.x, yaw))
		var tilt := absf(pitch - _last_input.y)
		_manual.x = maxf(_manual.x - dt * 1.45, smoothstep(.0003, .006, turn))
		_manual.y = maxf(_manual.y - dt * 1.45, smoothstep(.0003, .006, tilt))
	_last_input = input

func _accents(body, speed: float, tethered: bool, dt: float) -> void:
	# Separate the brief change in follow distance from sustained lens speed.
	_impulse *= exp(-6.8 * dt)
	_compression *= exp(-9. * dt)
	var boosting: bool = body.sling.releasing() or body.web_moves.springing() or body.web_moves.zipping()
	if boosting and not _boosting:
		_impulse = 2.75 if body.sling.releasing() else 1.55
	if _tethered and not tethered and body._air_from_swing:
		_impulse = maxf(_impulse, lerpf(.55, 1.65, smoothstep(10., 62., speed)))
	if body.grounded and not _grounded:
		_compression = smoothstep(8., 45., -_history.y)
	_boosting = boosting
	_tethered = tethered
	_grounded = body.grounded

# Integrate speed independently of heading. A sharp change in direction
# should move the vanishing point without cancelling accumulated momentum.
func _update_shutter(speed: float, dt: float) -> void:
	var target := smoothstep(13., 61., speed)
	var w := 8.2 if target > speed_blur else 6.8
	var error := speed_blur - target
	var drift := (_blur_rate + error * w) * dt
	var decay := exp(-w * dt)
	speed_blur = clampf(target + (error + drift) * decay, 0., 1.)
	_blur_rate = (_blur_rate - drift * w) * decay

func follow(body, at: Vector3, v: Vector3, dt: float) -> void:
	var eye: Camera3D = body.camera
	var center := at + UP * TORSO
	var yaw: float = body.yaw
	var pitch: float = body.pitch
	_read_aim(yaw, pitch, dt)
	_update_shutter(0. if body.preview_mode else body.velocity.length(), dt)
	if body.wall_run.active and not body.preview_mode:
		_hold_mix = 0.
		# Latch exactly to the incoming shot, including its lens and bank.
		var wall: Basis = body.wall_run.camera_view()
		var pivot := at + UP * 1.21
		eye.global_basis = wall
		eye.global_position = body.camera_clearance(pivot, pivot + body.wall_run.camera_offset(wall))
		_hold(eye, center, yaw, pitch)
		_history = v
		_tethered = false
		return
	if _starting and body.is_in_opening_fall():
		_hold(eye, center, yaw, pitch)
	if _starting:_history=body.velocity
	_starting = false
	var tethered: bool = not body.anchor.is_empty() and not body.preview_mode
	var forward := Vector3(-sin(yaw), 0., -cos(yaw))
	var right := forward.cross(UP)
	var plane := v.slide(UP)
	var pace := plane.length()
	var speed := v.length()
	var rush := smoothstep(9., 74., speed)
	var travel := smoothstep(4., 23., speed)
	var floor_range := ground_range
	var seated: float = body.sling.camera_mix
	var load: float = body.charge_jump.camera_load
	var rise: float = body.charge_jump.camera_rise
	var gap: float = body.thread_gap.camera_mix
	var opening := 0.
	var close := 0.
	if body.is_in_opening_fall():
		var t: float = body._airtime
		close = 1. - smoothstep(.04, .74, t)
		opening = smoothstep(.1, .95, t) * (1. - smoothstep(1.5, 3.4, t))
	_accents(body, speed, tethered, dt)
	var auto := motion * (1. - gap) * (1. - seated)
	var steer := auto * (1. - _manual.x)
	var tilt := auto * (1. - _manual.y) * (1. - smoothstep(.20, .63, absf(pitch)))
	# Predict a short distance down the path. Keep a forward bias through
	# reversals so looking back never causes an automatic 180 degree spin.
	var lateral := plane.dot(right)
	var lead := atan2(lateral * .14, 4.8 + maxf(0., plane.dot(forward)) * .14)
	var past := _history.slide(UP)
	var change:Vector3 = (body.velocity-_history).limit_length(15.)
	var brake := absf(speed-_history.length()) > 35.
	if brake:
		change = Vector3.ZERO
		_chase = Vector3.ZERO
	var lag := -change*.051
	_chase = _chase.lerp(lag,1.-exp(-dt*7.))
	var accel := change.dot(v.normalized())
	_swell = lerpf(_swell,clampf(accel/10.,-1.,1.),1.-exp(-dt*4.5))
	var float_top := (1.-smoothstep(1.,11.,absf(v.y)))*smoothstep(4.,17.,floor_range)*travel if body._air_from_swing and not tethered and not body.grounded else 0.
	_rise_frame = lerpf(_rise_frame,float_top,1.-exp(-dt*5.))
	var turn := -past.cross(plane).y / maxf(130., pace * past.length())
	_history = _history.lerp(body.velocity, 1. - exp(-5.5 * dt))
	var rope := 0.
	var arc := 0.
	if tethered:
		var line: Vector3 = body.anchor.point - center
		rope = line.normalized().dot(right) * (.34 + .66 * body._line_load)
		arc = clampf(body.swing_angle, -1.2, 1.2)
	var curve := clampf(turn * 2.15 + rope * .28 + change.dot(right)*.052, -1., 1.) * travel
	var orbit := (-.48 * tanh(lead * 1.8) - .083 * curve) * steer
	var bank := -.115 * curve * steer - .065 * opening * steer
	# Keep the horizon on a normal downswing, lift early through the bottom
	# and show the landing zone on a dive. Ease out before impact.
	var slope := v.y / maxf(14., speed)
	var climbing := smoothstep(.0, .92, slope)
	var falling := smoothstep(.04, .94, -slope)
	var plunge := smoothstep(14., 58., -v.y)
	if body.descent == body.Descent.DIVE:
		plunge = maxf(plunge, smoothstep(5., 30., -v.y))
	var room := smoothstep(1.5, maxf(8., -v.y * .57), floor_range)
	# A roof edge can alternate between a near hit and open sky every tick.
	# Keep one composition for the whole hold. Physical clearance stays live in
	# _place. If traversal interrupts K immediately, ease the lens back out.
	var focus: float = body.flair.hold_focus() * motion
	_hold_mix = maxf(focus, _hold_mix - 6. * dt) if motion > 0. else 0.
	room = lerpf(room, 1., _hold_mix)
	var lift := .34 * climbing - falling * (.19 + .53 * plunge) * lerpf(.16, 1., room)
	if tethered:
		lift = .38 * climbing + .16 * smoothstep(-.18, .5, arc) - .14 * falling
	lift += .24 * body.web_moves.zip_camera_lift() - .20 * opening
	var elevation := lerpf(-.16, -.078, travel * motion) + tilt * lift
	elevation = lerpf(elevation, -.072, seated)
	elevation = lerpf(elevation, -.04, gap)
	elevation += .075 * load - .052 * _compression * motion
	var side := .066 * (1. - travel * motion) * (1. - seated) * (1. - gap)
	side += steer * (.098 * tanh(lateral / 16.) + .047 * curve + .088 * opening)
	var height := lerpf(.105, .074, travel * motion)
	height += tilt * (.06 * falling - .087 * climbing + .048 * opening)
	if tethered:
		height += tilt * (.047 - .084 * smoothstep(-.24, .76, arc))
	height = lerpf(height, .011, seated)
	height = lerpf(height, .04, gap)
	height -= .06 * load + .045 * _compression * motion
	var boom := 4.25 + .43 * travel * motion
	boom -= .62 * rush * motion
	if tethered:
		boom -= motion * (.24 + .38 * smoothstep(-.6, .5, arc))
	boom += motion * (_impulse + .92 * rise - .53 * _compression)
	boom -= .65 * load + .56 * close
	boom = lerpf(boom, 3.28 - .43 * body.sling.power, seated)
	var free_frame := 1.-smoothstep(0.,.15,_hold_mix)
	var low := free_frame*travel*(1.-smoothstep(.6,6.,floor_range))*auto
	elevation += tilt*(.075*low - .064*_rise_frame*free_frame)
	height -= .048*low
	side -= .046 * curve * steer
	boom += auto*free_frame*(.81*_rise_frame+.52*_swell-.38*low)
	var lens := 62. + motion * (4. * travel + 15. * rush + opening * 2.) + auto*free_frame*(3.9*_swell+2.2*_rise_frame)
	lens -= motion * (seated * (4. + 5. * body.sling.power) + 4. * load)
	lens = lerpf(lens, 50., close)
	# Keep the diver legible when looking down a vertical street.
	if body.descent == body.Descent.DIVE:
		var framing := smoothstep(.0,.36,body._dive_age)*motion
		elevation = lerpf(elevation,pitch-clampf(1.02+pitch*.32,1.04,1.46),framing*room*tilt)
		var approach := smoothstep(.4,2.8,body._dive_age)
		boom = lerpf(boom,3.32-.64*approach,framing)
		height = lerpf(height,.056,framing)
		lens = lerpf(lens,67.+rush*7.,framing)
	# Move to the open shoulder through the trough, then carry that side
	# into the release. Manual look always has priority over the orbit.
	var pass_side:=0.
	var dip:=0.
	if tethered:
		dip=smoothstep(.05,.37,body.rope_time)*travel*(1.-smoothstep(.22,1.02,absf(arc)))
		pass_side=(1. if body.hero.web_left else -1.)*dip
	_sweep=lerpf(_sweep,pass_side,1.-exp(-dt*(6. if tethered else 3.8)))
	var skim:float=body.flow.skim
	var sails:float=smoothstep(0.,1.,body.flow.wings.amount)
	var vault:=smoothstep(.02,.25,body.dash_age)*(1.-smoothstep(.36,.88,body.dash_age)) if body.dash_age<1. else 0.
	var free_look:=auto*free_frame
	orbit+=_sweep*(.31+.24*skim)*steer*free_frame
	side+=_sweep*.092*steer*free_frame
	bank=clampf(bank+_sweep*.068*steer,-.119,.119)
	elevation+=tilt*free_frame*(.125*dip-.14*skim)
	boom+=free_look*(-1.02*dip+.8*skim+.73*vault)
	lens+=free_look*(7.*dip+6.*vault-7.*skim)
	if sails>0.:
		var glide_turn:float=body.flow.wings.bank
		var flight_speed:=smoothstep(55.,134.,speed)
		var surge:float=body.flow.wings.surge
		var gather:float=sin(PI*smoothstep(0.,.31,body.flow.wings.launch)) if body.flow.wings.active else 0.
		var inversion:=sin(PI*float(body.flow.wings.entry_phase()))
		boom+=.52*inversion*free_look
		# Retain a little horizon roll under manual steering without rotating the aim.
		var horizon:=free_look*(1.-.56*_manual.x)
		var angle:=atan2(v.y,maxf(8.,pace))
		# Manual pitch is already applied in _project. Keep a view of the
		# upper back as the diver pitches forward, even during mouse motion.
		var descent_aim:float=maxf(0.,-body.flow.wings.pitch_pose)
		var glide_view:float=-.29+.18*angle-.19*descent_aim
		elevation=lerpf(elevation,glide_view,auto*sails*(1.-smoothstep(.8,1.22,pitch)))
		orbit-=glide_turn*.26*steer*sails
		bank=lerpf(bank,-glide_turn*.16,horizon*sails)
		side=lerpf(side,glide_turn*.109,steer*sails)
		height=lerpf(height,.097,tilt*sails)
		boom=lerpf(boom,2.95+.39*flight_speed+.54*sin(PI*body.flow.wings.spin_time)+.35*body.flow.wings.thermal,free_look*sails)
		lens=lerpf(lens,66.+17.*flight_speed+2.*descent_aim,free_look*sails)
		# Compress on the tuck, then widen as the arms load. Keep mouse aim intact.
		var beat:=free_look*(.82*surge-.58*gather)
		boom+=.53*beat+.36*inversion*free_look
		lens+=8.*beat+5.*body.flow.draft_weight()*free_look
		height-=.046*surge*tilt
		elevation+=.077*surge*tilt
	# Compose on top of the shared trajectory before the hold, collision and
	# manual-look passes. Special traversal shots retain their original framing.
	_response=1.
	if not body.preview_mode:
		var mix_in:=free_look*(1.-close)
		var angle_weight:=mix_in*(1.-_manual.x)
		var pitch_weight:=mix_in*(1.-_manual.y)*(1.-smoothstep(.25,.89,absf(pitch)))
		var turn_load:=lerpf(curve,float(body.flow.wings.bank),sails)
		_turn_memory=lerpf(_turn_memory,turn_load,1.-exp(-dt*4.2))
		if tethered:_side_memory=1. if body.hero.web_left else -1.
		var crest:=_rise_frame+.48*climbing
		var release:=minf(1.,_impulse)
		var velocity_level:=smoothstep(12.,115.,speed)
		var diving:=plunge*room*falling
		var lift_off:=smoothstep(.08,.52,body._airtime)*(1.-smoothstep(.60,1.32,body._airtime)) if not tethered and not body.grounded else 0.
		var stunt:=maxf(float(body.flair.move>=0),sails*sin(PI*body.flow.wings.spin_time))
		var streak:=clampf(_swell*2.8+.64*release+sails*body.flow.wings.surge,-1.,1.)
		var framing:=Vector3(side,height,boom)
		var angles:=Vector3(elevation,orbit,bank)
		var base_lens:=lens
		var energy:=setting(8)*.01
		var lag_gain:=setting(3)*.01
		var tempo:=1.
		match profile:
			Profile.INSOMNIAC:
				# Open the skyline at the crest. Anticipate the trough, then let
				# the rider accelerate away for a moment on release.
				boom=4.02+.55*travel+.75*crest-.96*dip-.48*low+.87*release*lag_gain-.74*sails+.60*sails*body.flow.wings.surge*lag_gain
				var follow_turn:float=_turn_memory*maxf(sails,smoothstep(.4,6.,absf(lateral))) if not tethered else _turn_memory
				side=side*.46+.034*follow_turn
				height+=.036*falling-.033*climbing
				elevation+=.095*dip-.085*diving
				orbit=orbit*.70-.134*follow_turn
				bank=clampf(bank*.61-.035*follow_turn,-.114,.114)
				lens+=1.8*travel+2.8*streak*lag_gain
			Profile.AMAZING:
				# A stable shoulder avoids swapping sides on every web.
				boom=2.66-.48*dip-.29*velocity_level+.33*stunt+.24*release*lag_gain
				side=.162-.054*sails+.044*_sweep
				height=.079+.042*falling-.082*climbing
				elevation+=.14*climbing+.085*dip-.093*diving
				orbit=.46*orbit+.17*_sweep-.09*_turn_memory
				bank=-.127*turn_load+.042*_sweep
				lens=57.+13.*rush+5.*velocity_level+4.*streak*lag_gain
				tempo=1.18
			Profile.FREEFALL:
				var drop:=smoothstep(5.,48.,-v.y)*room
				boom=4.32+1.45*lift_off+1.3*crest-1.72*drop+.76*release*lag_gain
				elevation+=.32*climbing+.21*lift_off-.45*drop
				orbit=.54*orbit+_side_memory*(.31*lift_off+.22*drop+.22*stunt)
				height=.075-.13*climbing+.082*drop
				side=.084*_side_memory*drop
				bank=.095*_side_memory*lift_off-.085*turn_load
				lens=60.+12.*rush+9.*drop-6.*_rise_frame
				tempo=.78
			Profile.FPV:
				# Cut into curves with a rolling horizon and delayed chase.
				boom=3.48-.72*travel-.45*low+1.04*streak*lag_gain
				elevation=-.065+.44*slope-.15*diving+.065*low
				orbit=-.47*tanh(lead*1.7)-.28*turn_load+.17*_turn_memory
				bank=-.38*turn_load-.09*_turn_memory
				height=.068-.048*low
				side=.075*(turn_load-_turn_memory)
				lens=72.+16.*rush+5.*velocity_level+4.*streak*lag_gain
				tempo=1.32
			Profile.ACROBATIC:
				boom=5.2+.84*stunt+.58*crest-.42*dip
				elevation=.65*elevation+.045*dip
				orbit=.58*orbit+.67*_sweep+.34*_side_memory*stunt
				bank=-.061*turn_load
				height=.046+.057*falling
				side=-.075*_sweep+.042*turn_load
				lens=58.+11.*rush+.8*streak*lag_gain
				tempo=.92
			Profile.FLIGHT:
				# Low central pursuit, looking down the length of the wings.
				var boost:=maxf(release,float(body.flow.wings.surge))
				boom=3.78-.73*travel-.55*sails+1.52*boost*lag_gain+.43*stunt
				height=.036+.053*diving
				elevation=lerpf(elevation,.028+.52*slope-.15*diving,.56+.44*sails)
				orbit=.43*orbit-.11*_turn_memory
				bank=-.24*_turn_memory
				side=.034*turn_load
				lens=64.+12.*rush+10.*velocity_level+6.*boost*lag_gain
			Profile.VERSE:
				# Use the web side for a comic panel diagonal. Compress the
				# lens at the crest and pull wide on acceleration.
				var diagonal:=.74*_sweep-.63*_turn_memory+.46*_side_memory*lift_off
				boom=5.01+1.78*crest-1.35*dip+1.18*release*lag_gain
				side=.154*diagonal
				height=.082+.072*falling-.128*climbing
				elevation+=.21*climbing-.25*diving
				orbit=.68*orbit+.42*diagonal
				bank=.32*diagonal
				lens=63.+14.*rush-12.*crest+8.*dip+6.*streak*lag_gain
				tempo=.88
			Profile.DIRECTOR:
				# Weights overlap so low passes, a catch and a subsequent
				# launch can share a shot without a discrete camera cut.
				var chase:=maxf(sails,low)
				var shoulder:=(1.-chase)*(1.-diving)*(1.-climbing)*(1.-_rise_frame)
				boom=4.24-1.42*shoulder-.89*chase+.88*stunt+1.24*crest-.95*diving+release*lag_gain
				side=.132*shoulder+.067*_sweep-.056*stunt*_side_memory
				height=.076+.052*falling-.082*climbing-.046*low
				orbit=.66*orbit+.37*_sweep+.34*stunt*_side_memory-.15*chase*turn_load
				elevation+=.17*climbing-.32*diving+.13*chase+.12*dip
				bank=lerpf(.72*bank,-.31*turn_load,chase)
				lens=60.+14.*rush+10.*chase+6.*dip+6.*streak*lag_gain-5.*_rise_frame
				tempo=1.+.24*chase-.18*diving
		# The profile changes the automatic shot only. Do not delay input.
		var gain:=mix_in*energy
		_response=lerpf(1.,tempo*setting(9)*.01,mix_in)
		boom=clampf(lerpf(framing.z,boom,gain)*lerpf(1.,setting(0)*.01,mix_in),2.02,9.)
		height=clampf(lerpf(framing.y,height,gain),-.135,.175)
		side=clampf(lerpf(framing.x,side,gain)+.01*setting(1)*mix_in,-.215,.215)
		lens=clampf(lerpf(base_lens,lens,gain)+setting(2)*mix_in,47.,98.)
		elevation=lerpf(angles.x,elevation,energy*pitch_weight)
		elevation=lerpf(elevation,-.12, pitch_weight*(1.-setting(5)*.01))
		orbit=lerpf(angles.y,orbit,energy*angle_weight)
		orbit+=angle_weight*(.33*_sweep*(setting(6)*.01-1.)-.42*tanh(lead*1.8)*(setting(7)*.01-1.))
		orbit=clampf(orbit,-.95,.95)
		bank=clampf(lerpf(angles.z,bank,gain*(1.-.62*_manual.x))*lerpf(1.,setting(4)*.01,mix_in),-.56,.56)
	# Compose around the interpolated torso. The animated hips and last
	# frame's wall-corrected view must never drive the next camera target.
	if _hold_mix > 0.:
		lens = lerpf(lens,64.,_hold_mix)
		var scale_y := 2. * tan(deg_to_rad(clampf(64.+body.lens_offset,38.,110.)*.5))
		var distance := maxf(3.12,3.55/scale_y)
		side = lerpf(side,-.09/(distance*scale_y),_hold_mix)
		height = lerpf(height,.045/(distance*scale_y),_hold_mix)
		boom = lerpf(boom,distance,_hold_mix)
	if body.preview_mode:
		elevation = -.085
		orbit = 0.
		bank = 0.
		side = 0.
		height = .09
		boom = 4.85
		lens = 62.
	if not body.preview_mode:
		# Decouple the boom from acceleration while keeping the collision pivot on the torso.
		var inertia:=setting(3)*.01
		side -= _chase.dot(right)*.07*steer*inertia
		height -= _chase.y*.047*tilt*inertia
		boom -= _chase.dot(forward)*.56*auto*inertia
	_track(Vector3(elevation, orbit, bank), Vector3(side, height, boom), dt)
	_project(body, eye, center, yaw, pitch, lens, dt)

func _project(body, eye: Camera3D, center: Vector3, yaw: float, pitch: float, lens: float, dt: float) -> void:
	var flare := 6. * motion * smoothstep(14.,46.,-body.velocity.y) if print_lens and body.phase == "Nosedive" else 0.
	if body.dash_age < 1.25:
		flare += motion * 3. * smoothstep(.06,.32,body.dash_age) * (1.-smoothstep(.68,1.25,body.dash_age))
	var goal := clampf(lens + flare + body.lens_offset, 38., 110.)
	eye.fov = lerpf(eye.fov, goal, 1. - exp(-dt * (10. if goal > eye.fov else 6.)))
	var view := Basis.from_euler(Vector3(clampf(_angles.x - pitch, -1.49, 1.36), yaw + _angles.y, _angles.z))
	# Project the desired composition back through the current lens. Shrinking
	# the arm against geometry now preserves composition instead of losing it.
	var half_height := tan(deg_to_rad(eye.fov * .5))
	var arm := view * Vector3(_frame.x * 2. * half_height, _frame.y * 2. * half_height, 1.) * _frame.z
	if _carry > 0.:
		_carry = maxf(0., _carry - dt * 3.6)
		var weight := smoothstep(0., 1., _carry)
		var base := Basis.from_euler(Vector3(-pitch, yaw, 0.))
		view = view.slerp(base * _carry_view, weight)
		arm = arm.lerp(base * _carry_arm, weight)
	_place(body, eye, center, view, arm, dt)

func _hold(eye: Camera3D, center: Vector3, yaw: float, pitch: float) -> void:
	var inverse := Basis.from_euler(Vector3(-pitch, yaw, 0.)).transposed()
	_carry_view = inverse * eye.global_basis
	_carry_arm = inverse * (eye.global_position - center)
	_carry = 1.
	_reach = 1.

func _place(body, eye: Camera3D, center: Vector3, view: Basis, arm: Vector3, dt: float) -> void:
	# Protect low sweeping shots from the street and restore the boom
	# gradually when an obstruction passes. Only cast once on a clear path.
	var low := -.48 - ground_range
	if arm.y < low:
		var up := arm
		up.y = low
		view = Basis(Quaternion(arm.normalized(), up.normalized())) * view
		arm = up
	var safe: Vector3 = body.camera_clearance(center, center + arm)
	var clearance := center.distance_to(safe)
	var preferred := clampf(clearance / arm.length(), .45, 1.)
	var blocked := 1. - smoothstep(.72, 2.25, clearance)
	# Start arcing up at first contact, before a car reaches the lens.
	if clearance < arm.length() - .1 and arm.y > 0.:
		blocked = maxf(blocked, .46)
	_avoid = lerpf(_avoid, blocked, 1. - exp(-dt * 5.))
	# Arc over low obstructions without jumping straight to a top-down
	# shot. The second sweep is only needed when the boom is obstructed.
	var raise := _avoid * (1. - smoothstep(.45, .91, arm.normalized().y))
	if raise > .005:
		var up := arm.normalized().slerp(UP, raise * .4) * arm.length()
		view = Basis(Quaternion(arm.normalized(), up.normalized())) * view
		arm = up
		safe = body.camera_clearance(center, center + arm)
		clearance = center.distance_to(safe)
	# A long sweep can graze a passing vehicle halfway down the arm.
	# Only the lens needs the full radius. Keep a clear shot if the
	# torso and head are both visible and the end of the boom is safe.
	if clearance < arm.length() - 1. and arm.y > .0:
		var end := center + arm
		if body.street.hit(center, end).is_empty() and body.street.hit(center + UP * .68, end).is_empty():
			var lens: Vector3 = body.camera_clearance(end - arm.normalized() * .9, end)
			if lens.distance_squared_to(end) < .0001:
				clearance = arm.length()
	var available := clearance / maxf(.01, arm.length())
	# Use the first graze as advance warning. Dolly in while there is
	# still room, but always obey the actual obstruction on this frame.
	if preferred < _reach:
		_reach = move_toward(_reach, preferred, 2.6 * dt)
	else:
		_reach = lerpf(_reach, preferred, 1. - exp(-7. * dt))
	_reach = minf(available, _reach)
	eye.global_position = center + arm * _reach
	if body.thread_gap.active and not body.preview_mode and body.thread_gap.age < body.thread_gap.route.span:
		var entry: Vector3 = body.thread_gap.route.front + UP
		var sight := (entry - eye.global_position).normalized()
		if absf(sight.y) < .995:
			view = view.slerp(Basis.looking_at(sight), .43 * body.thread_gap.camera_mix * smoothstep(3., 15., entry.distance_to(center)))
	eye.global_basis = view
