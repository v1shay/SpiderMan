extends SceneTree
# Bake Henry: metre scale, facing +Z, small textures, native clips. Borrowed takes are
# world-delta rotations (all.res / moves.res), so absent joints are folded into the next one.
const PARENT={"Hips":"","Spine":"Hips","Spine1":"Spine","Spine2":"Spine1","Neck":"Spine2","Head":"Neck",
"LeftShoulder":"Spine2","LeftArm":"LeftShoulder","LeftForeArm":"LeftArm","LeftHand":"LeftForeArm",
"RightShoulder":"Spine2","RightArm":"RightShoulder","RightForeArm":"RightArm","RightHand":"RightForeArm",
"LeftUpLeg":"Hips","LeftLeg":"LeftUpLeg","LeftFoot":"LeftLeg","RightUpLeg":"Hips","RightLeg":"RightUpLeg","RightFoot":"RightLeg"}
const MAP={"Hips":"Hips_16","Spine":"Spine_9","Spine2":"Chest_8","Neck":"Neck_7","Head":"Head_6",
"LeftArm":"ArmL_2","LeftForeArm":"ForeL_1","LeftHand":"HandL_0","RightArm":"ArmR_5","RightForeArm":"ForeR_4","RightHand":"HandR_3",
"LeftUpLeg":"ThighL_12","LeftLeg":"ShinL_11","LeftFoot":"FootL_10","RightUpLeg":"ThighR_15","RightLeg":"ShinR_14","RightFoot":"FootR_13"}
# name: [source, from frame, to frame, seconds, loop]
const OWN={"Guard":["rifle_idle",0,-1,2.13,true],"Run":["rifle_run_forward",0,-1,.6,true],"Back":["rifle_run_backward",0,-1,.6,true],
"Rise":["pistol_kneel_to_stand",0,-1,.75,false],"Headshot":["rifle_death_from_front_headshot",8,72,1.35,false],"Kneel":["rifle_idle_crouching",0,-1,2.13,true]}
const LENT={"Flinch 1":["spot_hit",1,19,.46,false],"Flinch 2":["gwen_hit",1,20,.46,false],"Stagger":["homemade_hit",1,17,.66,false],
"Fall":["homemade_die",2,41,1.12,false],"Stun":["spot_stun",0,40,1.33,true]}
const TALL=1.82
func _initialize():call_deferred("run")
func run():
	var g=GLTFDocument.new();var st=GLTFState.new();g.append_from_file("/tmp/nyc-combat-lab/henry.glb",st);var src=g.generate_scene(st);root.add_child(src)
	var rig:Skeleton3D=src.find_children("*","Skeleton3D",true,false)[0];var mi:MeshInstance3D=src.find_children("*","MeshInstance3D",true,false)[0]
	var ap:AnimationPlayer=src.find_children("*","AnimationPlayer",true,false)[0]
	# Everything below works in the rig's own space, turned to face +Z.
	var tall=0.
	for v in mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:tall=maxf(tall,v.y)
	var gx=rig.global_transform;var spin=Basis(Vector3.UP,PI)
	print("mesh tall ",tall," rig scale ",gx.basis.get_scale())
	var out=Node3D.new();out.name="Henry"
	var arm=Node3D.new();arm.name="Turn";out.add_child(arm);arm.owner=out
	var r2:Skeleton3D=Skeleton3D.new();r2.name="Skeleton3D"
	for i in rig.get_bone_count():
		r2.add_bone(rig.get_bone_name(i))
	for i in rig.get_bone_count():
		r2.set_bone_parent(i,rig.get_bone_parent(i));r2.set_bone_rest(i,rig.get_bone_rest(i))
	r2.reset_bone_poses();arm.add_child(r2);r2.owner=out;root.add_child(out)
	var head=rig.get_bone_global_rest(rig.find_bone("Head_6")).origin.y
	print("head rest ",head," hips ",rig.get_bone_global_rest(rig.find_bone("Hips_16")).origin.y)
	# Skinned height is in the bind space. The head joint sits near 88.5% of a body this shape.
	var top=0.;var skin=mi.skin;var arr=mi.mesh.surface_get_arrays(0);var bi=arr[Mesh.ARRAY_BONES];var bw=arr[Mesh.ARRAY_WEIGHTS];var per=bi.size()/arr[Mesh.ARRAY_VERTEX].size()
	var low=INF
	for v in arr[Mesh.ARRAY_VERTEX].size():
		var p=Vector3.ZERO
		for k in per:
			var w=bw[v*per+k]
			if w>0.:
				var b=bi[v*per+k];var j=skin.get_bind_bone(b)
				if j<0:j=rig.find_bone(skin.get_bind_name(b))
				p+=w*(rig.get_bone_global_rest(j)*skin.get_bind_pose(b)*arr[Mesh.ARRAY_VERTEX][v])
		top=maxf(top,p.y);low=minf(low,p.y)
	print("skinned y ",low,"..",top)
	arm.transform=Transform3D(spin.scaled(Vector3.ONE*TALL/(top-low)),Vector3.ZERO)
	var m2=MeshInstance3D.new();m2.name="Body";m2.mesh=mi.mesh.duplicate(true) if mi.mesh is ArrayMesh else mi.mesh;m2.skin=mi.skin
	var old=mi.get_active_material(0);var mat=StandardMaterial3D.new();mat.roughness=.8
	tex(old.albedo_texture,1024,.88,"res://henry_color.webp");tex(old.normal_texture,512,.92,"res://henry_normal.webp")
	m2.mesh.surface_set_material(0,mat);r2.add_child(m2);m2.owner=out;m2.skeleton=NodePath("..")
	var lib=AnimationLibrary.new()
	var hipsrest=rig.get_bone_rest(rig.find_bone("Hips_16")).origin
	for n in OWN:
		var t=OWN[n];var a:Animation=ap.get_animation(t[0]);var end=a.length if t[2]<0 else t[2]/30.;var c=blank(t)
		for i in rig.get_bone_count():
			var tr=c.add_track(Animation.TYPE_ROTATION_3D);c.track_set_path(tr,NodePath("Turn/Skeleton3D:"+rig.get_bone_name(i)))
		var hp=c.add_track(Animation.TYPE_POSITION_3D);c.track_set_path(hp,NodePath("Turn/Skeleton3D:Hips_16"))
		ap.play(t[0]);var steps=ceili(t[3]*30.);var first=Vector3.ZERO
		for k in steps+1:
			ap.seek(minf(lerpf(t[1]/30.,end,k/float(steps)),a.length-.0001),true)
			for i in rig.get_bone_count():c.rotation_track_insert_key(i,k*t[3]/steps,rig.get_bone_pose_rotation(i).normalized())
			var at=rig.get_bone_pose_position(rig.find_bone("Hips_16"));
			c.position_track_insert_key(hp,k*t[3]/steps,Vector3(hipsrest.x,at.y,hipsrest.z))
		lib.add_animation(n,c)
	var all=load("res://all.res")
	for n in LENT:
		var t=LENT[n];var a:Animation=all.get_animation(t[0]);var c=blank(t);var steps=ceili(t[3]*30.);var ids={}
		for l in MAP:
			ids[l]=c.add_track(Animation.TYPE_ROTATION_3D);c.track_set_path(ids[l],NodePath("Turn/Skeleton3D:"+MAP[l]))
		var hp=c.add_track(Animation.TYPE_POSITION_3D);c.track_set_path(hp,NodePath("Turn/Skeleton3D:Hips_16"))
		var find={}
		for q in a.get_track_count():
			if a.track_get_type(q)==Animation.TYPE_ROTATION_3D:find[str(a.track_get_path(q).get_subname(0))]=q
			else:find["@"]=q
		for k in steps+1:
			var f=lerpf(t[1],t[2],k/float(steps))/30.;var D={};var G={}
			for l in PARENT:
				var q=a.rotation_track_interpolate(find[l],f) if find.has(l) else Quaternion.IDENTITY
				D[l]=q if PARENT[l]=="" else D[PARENT[l]]*q
			# Rig space is spun half a turn from the takes' +Z-forward space.
			var s=Quaternion(Vector3.UP,PI)
			for l in PARENT:
				if not MAP.has(l):continue
				var j=rig.find_bone(MAP[l]);G[j]=(s.inverse()*D[l]*s)*rig.get_bone_global_rest(j).basis.orthonormalized().get_rotation_quaternion()
				var pj=rig.get_bone_parent(j);var pq=G.get(pj,rig.get_bone_global_rest(pj).basis.orthonormalized().get_rotation_quaternion())
				c.rotation_track_insert_key(ids[l],k*t[3]/steps,(pq.inverse()*G[j]).normalized())
			var off=a.position_track_interpolate(find["@"],f)
			c.position_track_insert_key(hp,k*t[3]/steps,hipsrest+Vector3.UP*off.y*hipsrest.y)
		lib.add_animation(n,c)
	var verts=arr[Mesh.ARRAY_VERTEX];var binds=[];var bj=[]
	for b in skin.get_bind_count():
		var j=skin.get_bind_bone(b);bj.append(j if j>=0 else rig.find_bone(skin.get_bind_name(b)));binds.append(skin.get_bind_pose(b))
	for n in ["Fall","Headshot","Kneel","Rise","Flinch 1","Flinch 2"]:
		var c=lib.get_animation(n);var hp=-1
		for q in c.get_track_count():
			if c.track_get_type(q)==Animation.TYPE_POSITION_3D:hp=q
		var worst=0.
		for k in c.track_get_key_count(hp):
			var tm=c.track_get_key_time(hp,k);r2.reset_bone_poses()
			for q in c.get_track_count():
				var j=r2.find_bone(c.track_get_path(q).get_subname(0))
				if q==hp:r2.set_bone_pose_position(j,c.position_track_interpolate(q,tm))
				else:r2.set_bone_pose_rotation(j,c.rotation_track_interpolate(q,tm))
			r2.force_update_all_bone_transforms()
			var X=[]
			for b in bj.size():X.append(r2.get_bone_global_pose(bj[b])*binds[b])
			var y=INF
			for v in range(0,verts.size(),3):
				var p=0.
				for z in per:
					var wt=bw[v*per+z]
					if wt>0.:p+=wt*(X[bi[v*per+z]]*verts[v]).y
				y=minf(y,p)
			worst=minf(worst,y)
			if y<-.015:c.track_set_key_value(hp,k,c.track_get_key_value(hp,k)+Vector3.UP*(-.015-y))
		print(n," deepest ",worst)
	r2.reset_bone_poses();root.remove_child(out)
	var player=AnimationPlayer.new();player.name="Actor";out.add_child(player);player.owner=out;player.add_animation_library("",lib)
	var p=PackedScene.new();print("pack ",p.pack(out));print("save ",ResourceSaver.save(p,"res://henry.scn",ResourceSaver.FLAG_COMPRESS)," ",FileAccess.get_file_as_bytes("res://henry.scn").size())
	quit()
func blank(t):
	var c=Animation.new();c.length=t[3]
	if t[4]:c.loop_mode=Animation.LOOP_LINEAR
	return c
func tex(t,px,q,to):
	var im:Image=t.get_image()
	if im.is_compressed():im.decompress()
	im.clear_mipmaps();im.convert(Image.FORMAT_RGB8);im.resize(px,px,Image.INTERPOLATE_LANCZOS)
	print(to," ",im.save_webp(to,true,q))
