extends RefCounted

# One decision per detachment. Tags describe the trajectory, not a playlist.
# Source, normalized start/end, seconds at cruising speed, compatible trajectories.
const ROUTES = {
 "wire":["WireSwingJump",0.,.53,.76,"level rise"],
 "double":["Spiderman_WireSwingJump",0.,.53,.76,"level rise"],
 "spin":["V_SwingAttack",0.,.98,.73,"bank drive"],
 "side":["D_Defcon_SwingAttack",0.,.53,.68,"bank"],
 "drive":["V_SuperSwingAttack",.02,.86,.75,"drive"],
 "drop":["P_Spiderman_SwingSuperAttack",0.,.94,.74,"down"],
 "reverse":["H_Biohazard_WebDismount",.02,.68,.71,"bank rise"],
 "over":["M_power_10",.03,.88,.78,"rise"],
 "charge":["DI_release_0_charge",0.,.98,.74,"rise drive"],
 "flip":["DI_release_0_flipfront",0.,.94,.71,"rise roll"],
 "frog":["DI_release_0_frog",0.,.94,.63,"level tight"],
 "leap":["DI_release_0_leap",0.,.98,.65,"level drive"],
 "leg":["DI_release_0_legout",0.,1.,.72,"drive bank"],
 "screw":["DI_release_corkscrew",0.,.96,.78,"bank roll"],
 "back":["DI_release_flipback_3",0.,1.,.77,"rise"],
 "front":["DI_release_flipfront",0.,.96,.81,"rise roll"],
 "jump":["DI_release_jump",0.,.94,.65,"level rise"],
 "layout":["DI_release_layout_down",0.,1.,.78,"down"],
 "glide":["DI_release_layout_down_2",0.,1.,.73,"down drive"],
 "pike":["DI_release_layout_down_3",0.,1.,.72,"down tight"],
 "legspin":["DI_release_legspin",0.,1.,.72,"bank drive"],
 "spin_down":["DI_release_spin_down",0.,1.,.79,"down bank"],
 "spiral":["DI_release_spin_down_2",0.,1.,.85,"down roll"],
 "evade":["DodgeLeft",.08,.58,.61,"bank tight"],
 "sidewinder":["@side_flip",0.,1.,.65,"bank"],
 "twist":["@corkscrew",0.,1.,.69,"bank roll"],
 "slip":["@aerial_evade",0.,1.,.62,"bank tight"],
 "hurricane":["@hurricane_kick",0.,1.,.74,"bank drive"],
 "scissors":["@scissor_kick",0.,1.,.64,"drive"],
 "kick":["SuperWireAttack",.17,.74,.71,"drive bank"],
 "tuck":["DodgeBack",.07,.55,.61,"tight rise"],
 "open":["JumpAttackDesc",.04,.66,.64,"level down"],
 "turn":["Spiderman_JumpAttackDesc",.02,.69,.70,"roll down"],
 "roll":["Biohazard_WireSwingAttack1",.01,.58,.73,"roll bank"],
 "unwind":["D_Defcon_SuperSwingAttack",.51,.73,.4,"unwind"],
}
var rng := RandomNumberGenerator.new()
var history: Array[String] = []
var due := {}
var release := []
var mirror := false
var zip_alt := false
var point_alt := false
var draw_alt := false
var dive_fast := false
var dive_native := true
var air_jump := []
var landing_pending := false
var social_cooldown := 0.
var dive_count := 0

func reset():
 history.clear()
 due.clear()
 release=[]
 landing_pending=false
 social_cooldown=0.

func choose(family:String, speed:float, rise:float, steer:float, height:float, boosted:bool, diving:bool, progress:float, room:float, held:float, left:bool) -> String:
 release=[]
 var banked := family in ["inside","wide","sweep"]
 var turning := absf(steer)>.17 or banked
 var down := rise < -3. or diving
 var rising := rise>3. or (boosted and rise>0.)
 var fast := speed>21.
 var tight := family in ["coil","vault","tuck","heel","fold"] or height<12.
 var tags := {}
 if turning:tags.bank=1.7 if absf(steer)>.36 else 1.26
 if down:tags.down=1.58
 elif rising:tags.rise=1.22
 if not turning and not down and rise<10.:tags.level=1.12
 if fast and not down:tags.drive=1.06 if not turning else .68
 if tight:tags.tight=1.23
 if family in ["roll","twirl","coil"] or (rise>6. and fast):tags.roll=1.09
 if family=="twirl":tags.unwind=1.85
 var scores := {}
 var best := -INF
 var winner := "recover"
 for id in ROUTES:
  var r:Array=ROUTES[id]
  var seconds:float=r[3]*lerpf(1.06,.89,smoothstep(14.,51.,speed))
  if seconds>room or height<4. or (held<.17 and progress<-.4 and seconds>.67):continue
  var base:=0.
  for tag in r[4].split(" "):base=maxf(base,tags.get(tag,0.))
  if base==0.:continue
  if id=="wire" or id=="double":
   if (id=="double")!=(family=="double"):continue
   if family in ["","double"] and not turning:base+=2.02
  if id in ["spin_down","spiral","glide","pike"] and not down:continue
  if id in ["kick","scissors","hurricane","drop"] and speed<14.:continue
  if id in ["twist","screw","roll","spin","legspin","spiral"] and family=="twirl":continue
  if id=="roll" and family=="roll":continue
  # Continue the direction of the loaded body when several exits fit.
  if family in ["inside","coil"] and id in ["slip","screw","side"]:base+=.35
  if family in ["wide","sweep"] and id in ["sidewinder","leg","hurricane"]:base+=.35
  if family in ["long","reach","pull"] and id in ["charge","leap","open"]:base+=.38
  if family in ["fold","tuck","vault"] and id in ["frog","jump","flip"]:base+=.31
  if family in ["unfold","heel"] and id in ["drop","layout","kick"]:base+=.38
  if id=="drop" and diving:base+=.6
  if id=="charge" and boosted:base+=.36
  if id in ["sidewinder","slip","evade","twist","screw"] and turning:base+=.32
  if id=="over" and family in ["vault","pull"]:base+=.47
  if id=="drive" and family=="heel":base+=.42
  if id=="back" and rise<6.:continue
  var age:=history.find(id)
  var penalty:=0.
  if age>=0:
   penalty=(1.06 if id in ["wire","double"] else 3.)/(1.+age*.48)
  var score:float=base+due.get(id,0.)-penalty+rng.randf_range(-.30,.30)
  scores[id]=seconds
  if score>best:
   best=score
   winner=id
 if winner=="recover":return winner
 for id in scores:
  if id!=winner:due[id]=minf(1.6,due.get(id,0.)+.105)
 due.erase(winner)
 history.erase(winner)
 history.push_front(winner)
 if history.size()>7:history.pop_back()
 var r:Array=ROUTES[winner]
 mirror=steer<0. if turning and absf(steer)>.12 and "bank" in r[4] else left
 release=[r[0],r[1],r[2],scores[winner]]
 return winner
var start_phase := 0.
