extends RefCounted
# Groups cover the full swept paths of their vehicles or walkers. Motion and distance tests are vertex work.
var paints=ShaderMaterial.new()
var shells=[]
var last_time=-1.
func setup():
	paints.shader=preload("res://life/boulevard.gdshader")
	for walker in [false,true]:
		var v=PackedVector3Array()
		var idx=PackedInt32Array()
		var tiers=[[.84,.01,.91,.0],[1.,.48,1.,.0],[.78,.98,.55,.04]] if not walker else [[.74,.02,.55,.0],[.96,.55,.88,.0],[1.,.82,1.,.0],[.44,.86,.62,.0],[.39,1.,.58,.0]]
		for row in tiers:
			var k=v.size()
			for xz in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
				v.append(Vector3(xz.x*row[0],row[1],xz.y*row[2]+row[3]))
			if k>0:
				for j in 4:
					var a=k+j
					var b=k+(j+1)%4
					idx.append_array(PackedInt32Array([a-4,b-4,b,a-4,b,a]))
		var u=v.size()-4
		idx.append_array(PackedInt32Array([u,u+1,u+2,u,u+2,u+3]))
		var arrays=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=v
		arrays[Mesh.ARRAY_INDEX]=idx
		var m=ArrayMesh.new()
		# At a distance the intermediate rings project to less than a
		# pixel or two. Keep the same moving footprint, top and paint.
		var coarse:=PackedInt32Array()
		for j in 4:
			var k:=(j+1)%4
			coarse.append_array(PackedInt32Array([j,k,u+k,j,u+k,u+j]))
		coarse.append_array(PackedInt32Array([u,u+1,u+2,u,u+2,u+3]))
		var levels:={}
		levels[.48 if walker else .52]=coarse
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],levels)
		shells.append(m)

func mount(raw:PackedByteArray,row,saving:bool):
	if shells.is_empty():
		setup()
		if saving:paints.set_shader_parameter("near_limits",Vector3(68.,78.,78.))
	var root=Node3D.new()
	var offset=4
	for record in range(0,int(row.length),8):
		var i=int(row[record])
		var n=int(row[record+1])
		var batch=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_custom_data=true
		batch.mesh=shells[i]
		batch.instance_count=n
		batch.buffer=raw.slice(offset,offset+n*64).to_float32_array()
		offset+=n*64
		var node=MultiMeshInstance3D.new()
		node.multimesh=batch
		node.lod_bias=.5
		node.material_override=paints
		var j=record+2
		node.custom_aabb=AABB(Vector3(row[j],row[j+1],row[j+2]),Vector3(row[j+3],row[j+4],row[j+5]))
		# The shader collapses every vertex beyond 1040 m. Reject the
		# entire batch only when even the near edge is outside that range.
		var radius=node.custom_aabb.size.length()*.5
		node.visibility_range_end=1040.+radius
		# The same shader also collapses the distant copies inside the
		# detailed traffic zone. Include the full swept box in both tests.
		node.visibility_range_begin=maxf(0.,(58. if saving else (91. if i==1 else 155.))-radius)
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
	return root

func update(t,sky):
	if shells.is_empty() or last_time==t:return
	last_time=t
	paints.set_shader_parameter("city_clock",t)
	paints.set_shader_parameter("night_weight",sky.night)
	paints.set_shader_parameter("sky_tint",Vector3(sky.horizon.r,sky.horizon.g,sky.horizon.b))
	paints.set_shader_parameter("conditions",Vector2(sky.wet,sky.snow))
