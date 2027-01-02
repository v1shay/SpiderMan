extends RefCounted
# Upper sky, horizon, cloud shadow, lit edge, key light, ambient, key energy,
# ambient energy, night fraction, cloud cover, celestial altitude in degrees.
const KEYS=[
	["ef78ac","ffdbc3","b4689c","ffdfe9","ffb379","ffc7df",1.38,.62,.15,.57,9.],
	["5f9dd4","ffe195","c18672","fff1bc","ffbf63","ffe0ab",2.43,.59,.0,.37,16.],
	["4f92d4","fff6ea","869fc5","fff5ee","ffe0b2","d5e4ff",2.05,.74,.0,.58,29.],
	["0865cf","92dafa","6396db","f5ffff","ffebd3","c2dcff",2.16,.61,.0,.52,53.],
	["933445","ffab5c","c84c2d","ffda82","ff9133","ffc0a1",2.5,.56,.11,.61,11.],
	["78247f","ff85a9","852686","ffa4df","ff7a9b","deb1fc",1.25,.44,.55,.49,6.],
	["293892","929afa","242b99","96b7ff","90cfff","829eff",.62,.35,.89,.61,23.],
	["263248","575b70","12182c","687590","8cb7fa","7891c7",.36,.23,1.,1.,21.],
	["26384f","c7c1a5","252d40","90a3ac","ffdf98","b6c1ca",1.1,.41,.38,1.08,26.],
	["210f29","fb7841","4e2438","ff9c54","ff9b4c","b895aa",1.35,.34,.69,.39,17.],
	["081830","4277ae","091937","476fa3","86cfff","7cace7",.62,.36,.88,.42,19.],
	["04172e","147469","082b39","4e9496","57ffb5","60c5cc",.54,.32,.93,.32,20.],
	["36cde2","fff970","339789","fff998","ffe355","a2ffdf",2.28,.72,0.,.62,40.],
	["512250","ff5732","291c40","a54145","ff8156","978dc3",1.48,.44,.74,.73,14.],
	["2a0651","c44fe7","360a65","fa6bff","df88ff","b680f8",.98,.32,.91,.97,21.],
	["101010","afafaf","1c1c1c","989898","ffffff","d2d2d2",1.14,.22,.84,.85,16.]]
const NAMES=["Rosewater","Honey haze","Cloud sea","Cel blue","Molten orange","Watercolor dusk","Periwinkle moon","Blackout","Break in the rain","Ring of fire","Split comet","Northern veil","Acid daylight","Red ink","Voltage","Silver nitrate"]
const WEATHER=["Clear","Cloudy","Overcast","Rain","Thunder","Snow"]
const START=[0.,1.,2.,3.,4.,5.,6.,7.,2.7,4.,5.8,6.3,3.,4.75,6.,6.8]
var mat=ShaderMaterial.new()
var auto_rotate=true
var azimuth=0.
var spin_angle=0.
var phase=3.
var event=0
var style=0
var weather=0
var running=true
var speed=1.
var clock=0.
var altitude=100.
var exposure=.87
var orb=Vector3.FORWARD
var palette=[]
var night=0.
var flash=0.
var sea=0.
var wet=0.
var snow=0.
var clock_offset=0.
var world
var sun
var current=-1
var weather_state=PackedFloat32Array([0.,0.,0.,0.])
var cloud_seed
func setup(env,key):
	world=env
	sun=key
	for row in KEYS:
		var colors=[]
		for j in row.size():
			colors.append(Color(row[j]).srgb_to_linear() if j<6 else row[j])
		palette.append(colors)
	var im=Image.create_from_data(768,768,true,Image.FORMAT_L8,FileAccess.get_file_as_bytes("res://noise33.bin"))
	cloud_seed=ImageTexture.create_from_image(im)
	# A local sky uniform invalidates six radiance faces and their entire
	# specular mip chain. Keep the visible sky on the frame clock instead.
	if not motion_registered:
		RenderingServer.global_shader_parameter_add("atlas_motion",RenderingServer.GLOBAL_VAR_TYPE_VEC2,Vector2.ZERO)
		RenderingServer.global_shader_parameter_add("atlas_sun",RenderingServer.GLOBAL_VAR_TYPE_VEC3,Vector3.FORWARD)
		motion_registered=true
	mat.shader=load("res://atmos/ink.gdshader")
	mat.set_shader_parameter("paper",cloud_seed)
	
	world.sky=Sky.new()
	world.sky.process_mode=Sky.PROCESS_MODE_REALTIME
	world.sky.radiance_size=Sky.RADIANCE_SIZE_256
	world.sky.sky_material=mat
	world.background_mode=Environment.BG_SKY
	world.background_energy_multiplier=1.
	world.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_sky_contribution=0.
	world.tonemap_mode=Environment.TONE_MAPPER_ACES
	world.fog_enabled=true
	world.fog_sky_affect=.11
	sun.directional_shadow_max_distance=590.
	sun.shadow_normal_bias=1.3
	sun.light_angular_distance=.42
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		world.ssao_radius=2.5
		world.ssao_intensity=2.8
		world.ssr_max_steps=80
	world.adjustment_enabled=true
	set_preset(3)
func set_preset(i):
	current=i
	phase=START[i]
	style=i-11 if i>=12 else 0
	event=i-7 if i>=8 and i<12 else 0
	weather=3 if i==8 else (4 if i==14 else 0)
	weather_state=PackedFloat32Array(weather_target())
	update(0.)
const WEATHER38=[[0.,0.,0.,0.],[.29,.14,.0,.0],[.61,.48,.0,.0],[.52,.63,1.,0.],[.76,.88,1.,0.],[.5,.71,.0,1.]]
func weather_target():return WEATHER38[weather]
func mix_keys(a,b,x):
	var arr=[]
	for k in a.size():arr.append(a[k].lerp(b[k],x) if k<6 else lerpf(a[k],b[k],x))
	return arr
var published38={}
static var motion_registered := false
var load_tier:=0.
var refresh_sky := true
var last_sky := -1.
func put(key,value):
	if not refresh_sky:return
	if published38.get(key)==value:return
	published38[key]=value
	mat.set_shader_parameter(key,value)
func update(dt):
	clock+=dt
	if running:phase=fposmod(phase+dt*speed/30.,8.)
	var target=weather_target()
	var blend38=1.-exp(-dt*2.)
	for k in 4:weather_state[k]=lerpf(weather_state[k],target[k],blend38) if dt>0. else target[k]
	var cloud=weather_state[0]
	var haze=weather_state[1]
	wet=weather_state[2]
	snow=weather_state[3]
	var a=int(phase)
	var b=(a+1)%8
	var t=smoothstep(0.,1.,phase-a)
	var values=mix_keys(palette[a],palette[b],t)
	var compass=[-77.,-53.,-21.,8.,63.,95.,139.,193.,283.]
	var angle=deg_to_rad(lerpf(compass[a],compass[a+1],phase-a))
	if auto_rotate:spin_angle=fposmod(spin_angle+dt*.003,TAU)
	angle+=azimuth+spin_angle
	RenderingServer.global_shader_parameter_set("atlas_motion",Vector2(clock+clock_offset,-(azimuth+spin_angle)))
	# Keep lighting changes and lightning immediate. Slowly moving clouds
	# need a new environment sample only after a fraction of a texel.
	var lightning=(weather==4 or style==3) and absf(fposmod(clock,11.3)-2.45)<1.
	refresh_sky=dt<=0. or clock-last_sky>=.72+load_tier*.36 or lightning or weather!=lighting_weather or absf(phase-lighting_phase)>.025
	if refresh_sky:last_sky=clock
	put("capture_rotation",-(azimuth+spin_angle))
	var elevation=values[10]
	var day_night=values[8]
	if style>0:values=mix_keys(values,palette[11+style],.79)
	if event>0:values=mix_keys(values,palette[event+7],.78)
	# Special looks retain their palette, but still cool and dim after sunset.
	var tinted=event>0 or style>0
	var shift=day_night-KEYS[int(START[7+event if event>0 else 11+style])][8] if tinted else 0.
	var brightness=clampf(pow(2.,-.85*shift),.68,1.23)
	night=clampf(values[8]+shift*.18,0.,1.)
	sea=clampf(1.-absf(phase-2.),0.,1.) if not tinted else 0.
	sea=smoothstep(.08,1.,sea)
	var rad=deg_to_rad(lerpf(elevation,values[10],.76))
	orb=Vector3(sin(angle)*cos(rad),sin(rad),-cos(angle)*cos(rad))
	var side=orb.cross(Vector3.UP).normalized()
	var thunder=weather==4 or style==3
	var beat=fposmod(clock,11.3)
	flash=(.78*exp(-pow(abs((beat-2.1)*5.),2.))+.32*exp(-pow(abs((beat-2.8)*7.),2.))) if thunder else 0.
	var muted=haze*(.24 if tinted else .65)
	var hi=values[0].lerp(Color(.06,.1,.18)*(1.-night*.83),muted)
	var lo=values[1].lerp(Color(.36,.45,.54)*(1.-night*.83),muted)
	var rim=values[3].lerp(Color(.37,.45,.6)*(1.-night*.8),muted)
	var light=values[4]
	var beams=float(event==1)
	var stars=night*(1.-haze*.74)
	var fire=float(event==2)
	var streak=float(event==3)
	var aurora=float(event==4)
	var ash=float(style==4)
	var electric=float(thunder)
	var ink=float(style==2)
	var cover=values[9]+cloud*(.16 if tinted else .75)
	put("high",hi*brightness)
	put("low",lo*brightness)
	put("shade",values[2]*brightness)
	put("pearl",rim*brightness)
	put("flame",light*(1.-haze*.74)*(.88-night*.6))
	RenderingServer.global_shader_parameter_set("atlas_sun",orb)
	put("capture_sun",orb)
	put("capture_side",side)
	put("capture_clock",clock+clock_offset)
	put("cover",cover)
	put("dark",night if event!=2 else 0.)
	put("stars",stars)
	put("beams",beams)
	put("ring",fire)
	put("comet",streak)
	put("aurora",aurora)
	put("electric",electric)
	put("flash",flash)
	put("ink",ink)
	put("ash",ash)
	put("cloudsea",sea)
	put("storm",maxf(haze*.85,night*.68*smoothstep(.88,1.,night)))
	put("print_strength",.18+ink*.34)
	sun.global_basis=Basis.looking_at(-orb,Vector3.UP)
	var skylight=lo.lerp(hi,.31).lerp(values[5],.44)
	var fill=skylight.linear_to_srgb().lerp(Color(.87,.89,.96),.36+night*.12)
	sun.light_color=light.lerp(rim,.16).linear_to_srgb().lerp(Color.WHITE,.22)
	sun.light_energy=clampf(values[6],.71,1.94)*brightness*(1.-haze*.51)+flash*.43
	sun.shadow_opacity=.86-.39*haze
	world.ambient_light_color=fill.lerp(Color(.62,.71,.89),night*.32)
	world.ambient_light_energy=(.61+values[7]*.23+.205*night)*sqrt(brightness)+flash*.09
	world.fog_light_color=(lo*.72+hi*.28).linear_to_srgb()
	world.fog_light_energy=(.54-.22*night)*brightness
	world.fog_density=(.00061+haze*.00115+sea*.00045*(1.-smoothstep(60.,170.,altitude)))*lerpf(1.,.004,smoothstep(530.,8200.,altitude))
	world.fog_height=85. if sea>.001 else 0.
	world.fog_height_density=0.
	world.adjustment_contrast=1.005+ink*.044+ash*.038
	world.adjustment_saturation=(1.-ash)*(.94+float(style==1)*.16)
	world.tonemap_exposure=exposure
	horizon=lo*brightness
	zenith=hi*brightness
	city_light=light.lerp(rim,.16)

var deck
var deck_mat=ShaderMaterial.new()
var drops
var drop_mat=ShaderMaterial.new()
var surface_weather=Vector2.INF
var lamp_pool=[]
var lamp_check=0.
var last_lamp_pos=Vector3.INF
var horizon=Color.WHITE
var zenith=Color.WHITE
var city_light=Color.WHITE
func install(city):
	setup(city.runtime.world,city.runtime.sun)
	deck=MeshInstance3D.new()
	deck.mesh=PlaneMesh.new()
	deck.mesh.size=Vector2(16000,16000)
	deck_mat.shader=preload("res://atmos/deck.gdshader")
	deck_mat.set_shader_parameter("paper",cloud_seed)
	deck.material_override=deck_mat
	deck.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	city.add_child(deck)
	drops=MultiMeshInstance3D.new()
	drop_mat.shader=preload("res://atmos/precipitation.gdshader")
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=QuadMesh.new()
	mm.instance_count=6000
	var rng=RandomNumberGenerator.new()
	rng.seed=429
	for i in mm.instance_count:
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(rng.randf()*42.,rng.randf()*28.,rng.randf()*42.)))
	drops.multimesh=mm
	drops.custom_aabb=AABB(Vector3(-25,-18,-25),Vector3(50,36,50))
	drops.material_override=drop_mat
	drops.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	city.add_child(drops)
	for i in 6:
		var l=OmniLight3D.new()
		l.light_color=Color("ffd596")
		l.omni_range=10.5
		l.omni_attenuation=1.3
		l.visible=false
		city.add_child(l)
		lamp_pool.append(l)
	apply(city,city.camera,0.)
var light_candidates39:=[]
var weather_bind38:=Vector2.INF
var targets38:Array=[]
var lighting_elapsed:=0.
var lighting_weather:=-1
var lighting_phase:=-1.
func apply(city,camera,dt):
	var pos=camera.global_position
	altitude=pos.y
	# The visible clouds, rain and camera stay frame synchronous. Batch
	# expensive palette interpolation and shared material writes together.
	lighting_elapsed+=dt
	var relight=dt<=0. or lighting_elapsed>=.032+load_tier*.03 or weather!=lighting_weather or phase!=lighting_phase or weather==4 or style==3
	if relight:
		update(lighting_elapsed if dt>0. else 0.)
		lighting_elapsed=0.
		lighting_weather=weather
		lighting_phase=phase
	else:
		var motion=Vector2(clock+clock_offset+lighting_elapsed,-(azimuth+spin_angle))
		RenderingServer.global_shader_parameter_set("atlas_motion",motion)
		city.clay.set_shader_parameter("cloud_motion",motion)
	var r=city.runtime
	var lamp=smoothstep(.16,.82,night)
	if surface_weather!=Vector2(wet,snow):
		surface_weather=Vector2(wet,snow)
		for m in r.crossing_mats:
			m.set_shader_parameter("surface_weather",surface_weather)
		r.ground.set_shader_parameter("surface_weather",surface_weather)
		r.lawns.set_shader_parameter("surface_weather",surface_weather)
		r.player.thread_gap.gardens.canopy_material.set_shader_parameter("snow",snow)
	if relight and r.traffic.fleet:
		r.traffic.fleet.distant.set_shader_parameter("surface_weather",surface_weather)
		for paint in [r.traffic.fleet._shader,r.traffic.fleet.opaque]:
			paint.set_shader_parameter("surface_weather",surface_weather)
			paint.set_shader_parameter("night",night)
			paint.set_shader_parameter("horizon",Vector3(horizon.r,horizon.g,horizon.b))
			paint.set_shader_parameter("zenith",Vector3(zenith.r,zenith.g,zenith.b))
	var glow=lamp*.88+.12*haze_factor()
	lamp_check-=dt
	if lamp_check<=0. or pos.distance_squared_to(last_lamp_pos)>81. or dt==0.:
		lamp_check=.27
		last_lamp_pos=pos
		var lights=light_candidates39
		lights.clear()
		if glow>.03 and pos.y<56.:
			for group in r.art.nearby_lamps(pos):
				for point in group:
					var d=pos.distance_squared_to(point)
					if d>=3600.:continue
					var slot39:=lights.size()
					while slot39>0 and lights[slot39-1][0]>d:slot39-=1
					if slot39<lamp_pool.size():
						lights.insert(slot39,[d,point])
						if lights.size()>lamp_pool.size():lights.pop_back()
		for i in lamp_pool.size():
			var bulb=lamp_pool[i]
			bulb.visible=i<lights.size()
			if bulb.visible:
				bulb.global_position=lights[i][1]
				bulb.omni_range=13.
				bulb.light_energy=glow*3.4*(1.-smoothstep(1764.,3600.,lights[i][0]))
	var sky38=Vector3(zenith.r,zenith.g,zenith.b)
	var horizon38=Vector3(horizon.r,horizon.g,horizon.b)
	var tint38=Vector3(city_light.r,city_light.g,city_light.b)
	if targets38.size()!=r.materials.size()+3 or targets38[0]!=city.clay:
		targets38=[city.clay,city.skim_material,r.lawns]+r.materials
		weather_bind38=Vector2.INF
	for target in targets38 if relight else []:
		if not target:continue
		target.set_shader_parameter("horizon",horizon38)
		target.set_shader_parameter("zenith",sky38)
		target.set_shader_parameter("key_dir",orb)
		target.set_shader_parameter("key_tint",tint38)
		target.set_shader_parameter("night",night)
		if target==city.clay:
			target.set_shader_parameter("weather_mix",Vector2(wet,snow))
			target.set_shader_parameter("cloud_atlas",cloud_seed)
			target.set_shader_parameter("cloud_motion",Vector2(clock+clock_offset,-(azimuth+spin_angle)))
	if weather_bind38!=Vector2(wet,snow):
		weather_bind38=Vector2(wet,snow)
		for i in r.materials.size():
			var m=r.materials[i]
			m.set_shader_parameter("snow",snow)
			m.set_shader_parameter("wet",clampf(wet+.18*snow,0.,1.) if i==0 else clampf(.09+.84*wet+.23*snow,0.,1.))
	deck.visible=sea>.001 and altitude<2500.
	if deck.visible:
		deck.position=Vector3(pos.x,91.,pos.z)
		deck_mat.set_shader_parameter("strength",sea*(1.-smoothstep(1200.,2500.,altitude)))
		deck_mat.set_shader_parameter("clock",clock+lighting_elapsed)
		deck_mat.set_shader_parameter("tint",Vector3(horizon.r,horizon.g,horizon.b))
	drops.visible=maxf(wet,snow)>.01
	if drops.visible:
		drops.position=pos
		drop_mat.set_shader_parameter("clock",clock+lighting_elapsed)
		drop_mat.set_shader_parameter("amount",maxf(wet,snow))
		drop_mat.set_shader_parameter("frost",snow)
		drop_mat.set_shader_parameter("tint",Vector3(.6,.82,1.)*(1.-night*.51+snow*.66))
func haze_factor():
	return weather_state[1]
