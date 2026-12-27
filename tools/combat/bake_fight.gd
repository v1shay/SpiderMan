extends SceneTree
## Bake Henry's rifle and melee takes onto his skeleton, and the rifle itself.
## Run in a scratch project that holds all.res (export_takes.gd run on the Mixamo
## FBX files, names prefixed mx_), henry.scn and rifle.glb:
##   godot --headless --path SCRATCH --script bake_fight.gd -- OUTPUT_FOLDER
const PARENT={"Hips":"","Spine":"Hips","Spine1":"Spine","Spine2":"Spine1","Neck":"Spine2","Head":"Neck",
"LeftShoulder":"Spine2","LeftArm":"LeftShoulder","LeftForeArm":"LeftArm","LeftHand":"LeftForeArm",
"RightShoulder":"Spine2","RightArm":"RightShoulder","RightForeArm":"RightArm","RightHand":"RightForeArm",
"LeftUpLeg":"Hips","LeftLeg":"LeftUpLeg","LeftFoot":"LeftLeg","RightUpLeg":"Hips","RightLeg":"RightUpLeg","RightFoot":"RightLeg"}
const MAP={"Hips":"Hips_16","Spine":"Spine_9","Spine2":"Chest_8","Neck":"Neck_7","Head":"Head_6",
"LeftArm":"ArmL_2","LeftForeArm":"ForeL_1","LeftHand":"HandL_0","RightArm":"ArmR_5","RightForeArm":"ForeR_4","RightHand":"HandR_3",
"LeftUpLeg":"ThighL_12","LeftLeg":"ShinL_11","LeftFoot":"FootL_10","RightUpLeg":"ThighR_15","RightLeg":"ShinR_14","RightFoot":"FootR_13"}
# name: [source, from frame, to frame, seconds, loop]
const TAKES={
"Raise":["Rifle_Down_To_Aim",0,20,.55,false],"Fire":["Firing_Rifle_4",0,8,.27,false],
"Kneel aim":["Fire_Rifle",0,1,1.,true],"Kneel fire":["Fire_Rifle",0,31,.8,false],
"Reload":["Reloading",0,110,2.9,false],"Watch":["Rifle_Idle",0,319,10.6,true],
"Patrol":["Rifle_Walk",0,39,1.3,true],"Advance":["Walk_With_Rifle",0,43,1.43,true],"Charge":["Rifle_Run",0,20,.67,true],
"Strafe left":["Strafe_Left",0,31,1.03,true],"Strafe right":["Strafe_Right",0,43,1.2,true],
"Rifle butt":["Rifle_Punch",10,56,1.35,false],"Haymaker":["Right_Hook",0,24,.95,false],"Jab":["Lead_Jab",2,22,.62,false],
"Elbow":["Elbow_Punch",8,34,.88,false],"Gut hook":["Hook",14,48,.98,false],"Front kick":["Kicking",20,52,1.,false],"Headbutt":["Headbutt",8,38,.9,false]}
func _initialize():call_deferred("run")
func run():
	var to:String=OS.get_cmdline_user_args()[0]
	var all:AnimationLibrary=load("res://all.res")
	var henry=load("res://henry.scn").instantiate();root.add_child(henry)
	var rig:Skeleton3D=henry.get_node("Turn/Skeleton3D");var body:MeshInstance3D=rig.get_node("Body")
	var hips=rig.find_bone("Hips_16");var rest=rig.get_bone_rest(hips).origin
	var arr=body.mesh.surface_get_arrays(0);var bi=arr[Mesh.ARRAY_BONES];var bw=arr[Mesh.ARRAY_WEIGHTS];var verts=arr[Mesh.ARRAY_VERTEX];var per=bi.size()/verts.size()
	var skin=body.skin;var binds=[];var joints=[]
	for b in skin.get_bind_count():
		var j=skin.get_bind_bone(b);joints.append(j if j>=0 else rig.find_bone(skin.get_bind_name(b)));binds.append(skin.get_bind_pose(b))
	var lib=AnimationLibrary.new();var s=Quaternion(Vector3.UP,PI)
	for n in TAKES:
		var t=TAKES[n];var a:Animation=all.get_animation("mx_"+t[0]);var c=Animation.new();c.length=t[3]
		if t[4]:c.loop_mode=Animation.LOOP_LINEAR
		var ids={};var find={}
		for l in MAP:
			ids[l]=c.add_track(Animation.TYPE_ROTATION_3D);c.track_set_path(ids[l],NodePath("Turn/Skeleton3D:"+MAP[l]))
		var hp=c.add_track(Animation.TYPE_POSITION_3D);c.track_set_path(hp,NodePath("Turn/Skeleton3D:Hips_16"))
		for q in a.get_track_count():
			if a.track_get_type(q)==Animation.TYPE_ROTATION_3D:find[str(a.track_get_path(q).get_subname(0))]=q
			else:find["@"]=q
		var steps=ceili(t[3]*30.);var deepest=0.
		for k in steps+1:
			var f=minf(lerpf(t[1],t[2],k/float(steps))/30.,a.length);var at=k*t[3]/steps;var D={};var G={}
			for l in PARENT:
				var q=a.rotation_track_interpolate(find[l],f)
				D[l]=q if PARENT[l]=="" else D[PARENT[l]]*q
			for l in PARENT:
				if not MAP.has(l):continue
				var j=rig.find_bone(MAP[l]);G[j]=(s.inverse()*D[l]*s)*rig.get_bone_global_rest(j).basis.orthonormalized().get_rotation_quaternion()
				var pj=rig.get_bone_parent(j);var pq=G.get(pj,rig.get_bone_global_rest(pj).basis.orthonormalized().get_rotation_quaternion())
				var turn=(pq.inverse()*G[j]).normalized()
				c.rotation_track_insert_key(ids[l],at,turn);rig.set_bone_pose_rotation(j,turn)
			# The controller moves the body, so only the height of the hips is kept.
			var place=rest+Vector3.UP*a.position_track_interpolate(find["@"],f).y*rest.y
			rig.set_bone_pose_position(hips,place);rig.force_update_all_bone_transforms()
			# Stand the lowest boot on the floor. His legs are not Mixamo's length.
			var X=[]
			for b in joints.size():X.append(rig.get_bone_global_pose(joints[b])*binds[b])
			var low=INF
			for v in range(0,verts.size(),3):
				var y=0.
				for z in per:
					var w=bw[v*per+z]
					if w>0.:y+=w*(X[bi[v*per+z]]*verts[v]).y
				low=minf(low,y)
			deepest=minf(deepest,low);c.position_track_insert_key(hp,at,place-Vector3.UP*low)
		lib.add_animation(n,c);print(n," floor error ",snappedf(deepest,.001))
	print("henry_takes ",ResourceSaver.save(lib,to+"/henry_takes.res",ResourceSaver.FLAG_COMPRESS))
	var hero=AnimationLibrary.new();var kip:Animation=all.get_animation("mx_Kip_Up").duplicate(true)
	for q in kip.get_track_count():
		if kip.track_get_type(q)!=Animation.TYPE_POSITION_3D:continue
		for k in kip.track_get_key_count(q):kip.track_set_key_value(q,k,Vector3.UP*kip.track_get_key_value(q,k).y)
	hero.add_animation("Kip_Up",kip);print("hero_takes ",ResourceSaver.save(hero,to+"/hero_takes.res",ResourceSaver.FLAG_COMPRESS))
	gun(to);quit()
## One mesh with vertex colours, muzzle toward -Z, origin at the pistol grip.
func gun(to):
	var g=GLTFDocument.new();var st=GLTFState.new();g.append_from_file(ProjectSettings.globalize_path("res://rifle.glb"),st);var m=g.generate_scene(st);root.add_child(m)
	var tool=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES);var box=AABB();var first=true;var parts=m.find_children("*","MeshInstance3D",true,false)
	for q in parts:
		var b=q.global_transform*q.get_aabb();box=b if first else box.merge(b);first=false
	var size=.88/box.size.x;var grip=Vector3(box.position.x+box.size.x*.29,box.end.y-box.size.y*.42,box.get_center().z)
	var turn=Transform3D(Basis(Vector3.UP,PI*.5).scaled(Vector3.ONE*size),Vector3.ZERO)*Transform3D(Basis.IDENTITY,-grip)
	for q in parts:
		var x=turn*q.global_transform
		for i in q.mesh.get_surface_count():
			var A=q.mesh.surface_get_arrays(i);var color=(q.get_active_material(i) as BaseMaterial3D).albedo_color;var V=A[Mesh.ARRAY_VERTEX];var N=A[Mesh.ARRAY_NORMAL];var I=A[Mesh.ARRAY_INDEX]
			for k in (I.size() if I else V.size()):
				var v=I[k] if I else k
				tool.set_color(color);tool.set_normal((x.basis*N[v]).normalized());tool.add_vertex(x*V[v])
	tool.index();var mesh=tool.commit();print("rifle ",mesh.get_aabb()," ",ResourceSaver.save(mesh,to+"/rifle.res",ResourceSaver.FLAG_COMPRESS))
