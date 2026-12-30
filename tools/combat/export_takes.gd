extends SceneTree
# Convert every take to world-delta rotations on Mixamo joints. JSON for auditioning, .res for the game.
const PARENT={"Hips":"","Spine":"Hips","Spine1":"Spine","Spine2":"Spine1","Neck":"Spine2","Head":"Neck",
"LeftShoulder":"Spine2","LeftArm":"LeftShoulder","LeftForeArm":"LeftArm","LeftHand":"LeftForeArm",
"RightShoulder":"Spine2","RightArm":"RightShoulder","RightForeArm":"RightArm","RightHand":"RightForeArm",
"LeftUpLeg":"Hips","LeftLeg":"LeftUpLeg","LeftFoot":"LeftLeg","LeftToeBase":"LeftFoot",
"RightUpLeg":"Hips","RightLeg":"RightUpLeg","RightFoot":"RightLeg","RightToeBase":"RightFoot"}
const BIP={"Pelvis":"Hips","Spine":"Spine","Spine1":"Spine1","Spine2":"Spine2","Neck":"Neck","Head":"Head","L Clavicle":"LeftShoulder","L UpperArm":"LeftArm","L Forearm":"LeftForeArm","L Hand":"LeftHand","R Clavicle":"RightShoulder","R UpperArm":"RightArm","R Forearm":"RightForeArm","R Hand":"RightHand","L Thigh":"LeftUpLeg","L Calf":"LeftLeg","L Foot":"LeftFoot","L Toe0":"LeftToeBase","R Thigh":"RightUpLeg","R Calf":"RightLeg","R Foot":"RightFoot","R Toe0":"RightToeBase"}
const AIM={"LeftArm":["LeftForeArm",Vector3.RIGHT],"LeftForeArm":["LeftHand",Vector3.RIGHT],"RightArm":["RightForeArm",Vector3.LEFT],"RightForeArm":["RightHand",Vector3.LEFT],"LeftUpLeg":["LeftLeg",Vector3.DOWN],"LeftLeg":["LeftFoot",Vector3.DOWN],"RightUpLeg":["RightLeg",Vector3.DOWN],"RightLeg":["RightFoot",Vector3.DOWN]}
func label(n:String)->String:
	n=n.replace("mixamorig:","").replace("mixamorig_","").trim_prefix("mixamorig")
	var c=n.rfind("_")
	if c>0 and n.substr(c+1).is_valid_int():n=n.substr(0,c)
	n=n.replace("Bip001_","Bip001 ")
	if n.begins_with("Bip001"):
		n=n.trim_prefix("Bip001").strip_edges().replace("_"," ")
		return BIP.get(n,"")
	return n if PARENT.has(n) else ""
func _initialize():
	call_deferred('run')
func run():
	var lib=AnimationLibrary.new();var out={}
	export_glbs("/tmp/nyc-combat-lab/glb", lib, out)
	var f=FileAccess.open("clips.json",FileAccess.WRITE);f.store_string(JSON.stringify(out));f.close()
	print(ResourceSaver.save(lib,"res://all.res",ResourceSaver.FLAG_COMPRESS)," clips ",out.size())
	quit()

# The Motion Studio baker uses the same skin bind transforms as the original
# hero banks, directly from the source models in combat-clips.
func export_glbs(folder: String, lib: AnimationLibrary, out: Dictionary, models := {}, include_cameras := false):
	for path in DirAccess.get_files_at(folder):
		if not models.is_empty() and not models.has(path): continue
		var pack={"spider-gwen-across-the-spider-verse.glb":"gwen","spider-man-homemade-suit-homecoming.glb":"homemade","spider-man-pavitr-prabhakar.glb":"pavitr","the-spot-across-the-spider-verse.glb":"spot"}[path]
		var g=GLTFDocument.new();var st=GLTFState.new()
		g.append_from_file(folder.path_join(path),st)
		var model=g.generate_scene(st);root.add_child(model)
		var rig:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
		var player:AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
		var base=model.global_transform.affine_inverse()*rig.global_transform
		var ids={}
		for i in rig.get_bone_count():
			var l=label(rig.get_bone_name(i))
			if l!="" and not ids.has(l):ids[l]=i
		var rest={}
		# The node rest is whatever pose the artist exported. The skin holds the bind pose.
		var bind={}
		for m in model.find_children("*","MeshInstance3D",true,false):
			if m.skin==null:continue
			for b in m.skin.get_bind_count():
				var j=m.skin.get_bind_bone(b)
				if j<0:j=rig.find_bone(m.skin.get_bind_name(b))
				if not bind.has(j):bind[j]=m.skin.get_bind_pose(b).affine_inverse()
		for l in ids:
			if not bind.has(ids[l]):print("   no bind ",l)
			rest[l]=base*bind.get(ids[l],rig.get_bone_global_rest(ids[l]))
		var hip=rest.Hips.origin.y-minf(rest.LeftFoot.origin.y,rest.RightFoot.origin.y)
		print(pack," bones ",ids.size()," missing ",PARENT.keys().filter(func(k):return not ids.has(k))," hip ",hip," rest ",rest.Hips.origin)
		for l in ["LeftArm","LeftForeArm","LeftUpLeg","LeftFoot"]:
			var nx={"LeftArm":"LeftForeArm","LeftForeArm":"LeftHand","LeftUpLeg":"LeftLeg","LeftFoot":"LeftToeBase"}[l]
			if ids.has(l) and ids.has(nx):print("   dir ",l," ",(rest[nx].origin-rest[l].origin).normalized())
		var fix={}
		for l in AIM:
			var dir=(rest[AIM[l][0]].origin-rest[l].origin).normalized()
			fix[l]=Quaternion(AIM[l][1],dir)
		for full in player.get_animation_list():
			var nm=full.trim_suffix("|Base Layer").split("|")[-1]
			for cut in ["_S03_","_S04_","sv_spot01_","Pavitr_"]:
				if cut in nm:nm=nm.split(cut)[-1]
			if nm=="collection" or (not include_cameras and (nm.ends_with("cam") or "cam0" in nm)):continue
			var src=player.get_animation(full)
			if src.length<.05:continue
			var n=maxi(2,roundi(src.length*30.)+1)
			var clip=Animation.new();clip.length=(n-1)/30.
			var tr={}
			for l in PARENT:
				tr[l]=clip.add_track(Animation.TYPE_ROTATION_3D);clip.track_set_path(tr[l],NodePath("Skeleton:"+l))
			var hp=clip.add_track(Animation.TYPE_POSITION_3D);clip.track_set_path(hp,NodePath("Skeleton:Hips"))
			var frames=[]
			player.play(full)
			for f in n:
				player.seek(minf(f/30.,src.length),true)
				var pos={};var D={}
				for l in PARENT:
					if ids.has(l):
						var x=base*rig.get_bone_global_pose(ids[l])
						pos[l]=(x.origin-Vector3(0,rest.Hips.origin.y-hip,0))/hip
						D[l]=(x.basis.orthonormalized()*rest[l].basis.orthonormalized().inverse()).get_rotation_quaternion()
						if fix.has(l):D[l]=D[l]*fix[l]
					else:D[l]=D[PARENT[l]]
					var q=D[l] if PARENT[l]=="" else D[PARENT[l]].inverse()*D[l]
					clip.rotation_track_insert_key(tr[l],f/30.,q.normalized())
				clip.position_track_insert_key(hp,f/30.,pos.Hips-Vector3.UP)
				var row={}
				for l in pos:row[l]=[snappedf(pos[l].x,.001),snappedf(pos[l].y,.001),snappedf(pos[l].z,.001)]
				frames.append(row)
			lib.add_animation(pack+"_"+nm.replace("-","_"),clip)
			out[pack+"_"+nm.replace("-","_")]=frames
		model.free()
