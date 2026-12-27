extends SceneTree
# Offline only. Arguments: reference GLB, library destination, then native GLBs.
# Convert native joint deltas into the neutral frame used by VenomMotion.
const TAKES = {
 "Spiderman_":["walk","Run","Jump","RunJump","SuperRunJump","SuperVerticalJump","WireSwing","WireSwingJump","WebZip","DodgeLeft","DodgeBack","WallJumpOff","JumpAttackDesc","RunLand2"],
 "Biohazard_":["WebSwing3","WebDismount","WireSwingAttack1"]
}
func read_model(path):
 var doc=GLTFDocument.new()
 var state=GLTFState.new()
 state.handle_binary_image=0
 assert(doc.append_from_file(path,state)==OK)
 return doc.generate_scene(state,60.,false,false)

func _initialize():
 call_deferred("bake")

func bake():
 var args=OS.get_cmdline_user_args()
 var ref=read_model(args[0])
 var target=ref.find_children("*","Skeleton3D",true,false)[0]
 var bank=AnimationLibrary.new()
 for path in args.slice(2):
  var model=read_model(path)
  root.add_child(model)
  var rig=model.find_children("*","Skeleton3D",true,false)[0]
  var ap=model.find_children("*","AnimationPlayer",true,false)[0]
  ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
  var ids={}
  var axes={}
  var parents={}
  for j in target.get_bone_count():
   var key=str(target.get_bone_name(j)).trim_prefix("mixamorig_")
   var src=rig.find_bone("Spine1" if key=="Spine2" else key)
   if src<0 or key.contains("End"):continue
   ids[key]=src
   var parent=target.get_bone_parent(j)
   parents[key]=str(target.get_bone_name(parent)).trim_prefix("mixamorig_") if parent>=0 else ""
   for pair in [["Arm","ForeArm"],["ForeArm","Hand"],["UpLeg","Leg"],["Leg","Foot"]]:
    for side in ["Left","Right"]:
     if key==side+pair[0]:
      var child=target.find_bone(str(target.get_bone_name(j)).replace(key,side+pair[1]))
      axes[key]=[rig.find_bone(side+pair[1]),(target.get_bone_global_rest(child).origin-target.get_bone_global_rest(j).origin).normalized()]
  assert(axes.size()==8 and ids.has("Hips"))
  for prefix in TAKES:
   for suffix in TAKES[prefix]:
    var name=prefix+suffix
    if not ap.has_animation(name):continue
    var clip=Animation.new()
    clip.length=ap.get_animation(name).length
    for key in ids:
     clip.track_set_path(clip.add_track(Animation.TYPE_ROTATION_3D),NodePath("Skeleton:"+key))
    var pos=clip.add_track(Animation.TYPE_POSITION_3D)
    clip.track_set_path(pos,"Skeleton:Hips")
    var base=rig.get_bone_global_rest(ids.Hips).origin
    var origin=rig.find_bone("uberRoot")
    ap.stop()
    rig.reset_bone_poses()
    ap.play(name,0.)
    ap.advance(0.)
    var steps=ceili(clip.length*30.)
    for frame in steps+1:
     var time=clip.length*frame/steps
     ap.seek(time,true)
     var rotations={}
     for key in ids:
      var j=ids[key]
      var pose=rig.get_bone_global_pose(j)
      var q=pose.basis.orthonormalized().get_rotation_quaternion()*rig.get_bone_global_rest(j).basis.orthonormalized().get_rotation_quaternion().inverse()
      if axes.has(key):
       var dir=rig.get_bone_global_pose(axes[key][0]).origin-pose.origin
       q=Quaternion((q*axes[key][1]).normalized(),dir.normalized())*q
      rotations[key]=q.normalized()
     var t=0
     for key in ids:
      var rot=rotations.get(parents[key],Quaternion.IDENTITY).inverse()*rotations[key]
      assert(rot.is_finite())
      clip.rotation_track_insert_key(t,time,rot.normalized())
      t+=1
     var offset=(rig.get_bone_global_pose(ids.Hips).origin-rig.get_bone_global_pose(origin).origin-base)/base.y
     clip.position_track_insert_key(pos,time,Vector3(0,clampf(offset.y,-.55,.35),0))
    bank.add_animation(name,clip)
  model.free()
 ref.free()
 print(bank.get_animation_list())
 var count=0
 for a in TAKES.values():count+=a.size()
 if bank.get_animation_list().size()!=count:
  quit(1)
  return
 quit(ResourceSaver.save(bank,args[1],ResourceSaver.FLAG_COMPRESS))
