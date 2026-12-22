extends Control
const HEAVY=preload("res://ui/BarlowCondensed-ExtraBold.ttf")
const FACE=preload("res://ui/BarlowCondensed-SemiBold.ttf")
const MONO=preload("res://ui/IBMPlexMono-Medium.ttf")
const PALE=Color("f2f2ec")
const SOFT=Color("b6c2bf")
const GOLD=Color("ffb341")
const INK=Color("101a1d")
const MINT=Color("7dffc6")
const RED=Color("ff6243")
var game
var buttons={}
var lens=ColorRect.new()
var w=1600.
var h=900.
var center=Vector2(800,450)
var p
func _ready():
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter=MOUSE_FILTER_IGNORE
    lens.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    lens.mouse_filter=MOUSE_FILTER_IGNORE
    lens.show_behind_parent=true
    lens.material=ShaderMaterial.new()
    lens.material.shader=preload("res://ui/lens.gdshader")
    lens.material.set_shader_parameter("desktop",game.desktop!=null)
    add_child(lens)
    p=game.player
func hover():
    var pt=get_local_mouse_position()
    for k in buttons:
        if buttons[k].has_point(pt):return k
    return ""
func word(at:Vector2,txt:String,sz:int,col:Color=PALE,font=FACE,align:int=0,shadow:bool=true):
    if align!=0:at.x-=font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*align*.5
    var pos=at.round()
    if shadow:draw_string(font,pos+Vector2(1,2),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color(.0,.018,.026,col.a*.68))
    draw_string(font,pos,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)
func line(a:Vector2,b:Vector2,col:Color,width=1.5):
    draw_line(a,b,col,width,true)
func rect(x,y,sx,sy,col):
    draw_rect(Rect2(x,y,sx,sy),col)
func diamond(a:Vector2,r:float,c:Color):
    draw_polyline(PackedVector2Array([a+Vector2(0,-r),a+Vector2(r,0),a+Vector2(0,r),a+Vector2(-r,0),a+Vector2(0,-r)]),c,2.5,true)
func _draw():
    if p==null:return
    w=size.x
    h=size.y
    center=size*.5
    buttons.clear()
    var live=game.state=="live"
    lens.material.set_shader_parameter("dim",0. if live else 1.)
    lens.material.set_shader_parameter("trauma",p.pain if live else 0.)
    lens.material.set_shader_parameter("low",clampf(1.-p.hp/68.,0.,1.) if live else 0.)
    lens.material.set_shader_parameter("quality",float(game.quality))
    if live:_live()
    else:_screen()
    if game.show_stats:
        word(Vector2(w*.5,h-21),"%d FPS     %s"%[Engine.get_frames_per_second(),game.quality_names[game.quality].to_upper()],16,PALE,MONO,1)
    mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if hover()!="" else Control.CURSOR_ARROW

func _symbol(at:Vector2,s:float,c:Color):
    for i in 3:
        var base=at+Vector2(i*s*.36,0)
        draw_colored_polygon(PackedVector2Array([base+Vector2(0,s*.69),base+Vector2(s*.32,0),base+Vector2(s*.57,0),base+Vector2(.25*s,s*.69)]),c)
func _screen():
    var x=round(w*.065)
    var y=round(h*.358)
    var menu=game.state=="menu"
    if not menu:rect(0,0,w,h,Color(.008,.025,.036,.34))
    _symbol(Vector2(x,62),34.,GOLD)
    word(Vector2(x+61,82),"NORTH ATLANTIC   /   63° 27′ N   19° 08′ W",16,PALE,MONO)
    var titles={"menu":"BREAKWATER","paused":"PAUSED","lost":"MISSION FAILED","won":"EXTRACTED"}
    var caption={"menu":"OPERATION    01","paused":"OPERATION   /   BREAKWATER","lost":"SIGNAL LOST","won":"MISSION COMPLETE"}
    var accent=MINT if game.state=="won" else (RED if game.state=="lost" else GOLD)
    rect(x,y-102,32,3,accent)
    word(Vector2(x+46,y-95),caption[game.state],19,accent,MONO)
    var title_size=138 if menu else 113
    word(Vector2(x-4,y+31),titles[game.state],title_size,PALE,HEAVY,0,false)
    if menu or game.state=="paused":
        word(Vector2(x,y+87),"Clear the pier. Steal the radar data. Reach the extraction point.",29)
        word(Vector2(x,y+122),"VX-4 CARBINE    /    5.56 MM    /    RED DOT",16,SOFT,MONO)
    else:
        word(Vector2(x,y+87),"%04d POINTS      %d KILLS      %d HEADSHOTS      %d%% ACCURACY"%[game.score,game.kills,game.headshots,roundi(100.*game.hits/maxi(1,game.rounds))],24)
        word(Vector2(x,y+126),"TIME   %02d:%02d      /      %s"%[int(p.elapsed)/60,int(p.elapsed)%60,["RECRUIT","REGULAR","VETERAN"][game.difficulty]],18,SOFT,MONO)
    var ry=y+175
    var main=Rect2(x,ry,345,72)
    buttons.deploy=main
    var hot=main.has_point(get_local_mouse_position())
    draw_rect(main,PALE if hot else GOLD)
    var title="DEPLOY" if menu else ("RESUME" if game.state=="paused" else "PLAY AGAIN")
    word(Vector2(x+25,ry+47),title,33,INK,HEAVY,0,false)
    word(Vector2(x+314,ry+43),"ENTER",16,INK,MONO,2,false)
    if not menu:_option("menu",Rect2(x+371,ry,208,72),"RETURN TO TITLE","",true)
    var row_y=h-214
    if menu:_option("difficulty",Rect2(x,row_y,211,66),"DIFFICULTY",["Recruit","Regular","Veteran"][game.difficulty])
    _option("graphics",Rect2(x+(223 if menu else 0),row_y,204,66),"GRAPHICS",game.quality_names[game.quality])
    _option("sensitivity",Rect2(x+(439 if menu else 216),row_y,212,66),"MOUSE SPEED","%d  /  8"%(1+roundi((p.sensitivity-.0008)/.0005)))
    _option("volume",Rect2(x+(663 if menu else 440),row_y,150,66),"SOUND","Off" if game.muted else "On")
    var fs=DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN,DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
    if game.native_windows:
        _option("quit",Rect2(w-x-114,47.,114.,54.),"QUIT","",true)
    _option("full",Rect2(w-x-177-(125 if game.native_windows else 0),47.,177.,54.),"WINDOWED" if fs else "FULLSCREEN","",true)
    rect(x,h-106,w-2*x,1,Color(1,1,1,.32))
    var items=[["WASD","Move"],["SHIFT","Sprint"],["C","Slide / Crouch"],["SPACE","Jump"],["LMB","Fire"],["RMB","Aim"],["R","Reload"],["G","Frag"],["E","Interact"],["P","Pause"]]
    var dx=x
    for item in items:
        var width=MONO.get_string_size(item[0],HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+18
        var offset=Vector2(dx,h-60)
        draw_rect(Rect2(dx,h-81,width,30),Color(1.,1.,1.,.16))
        word(offset+Vector2(9,0),item[0],16,PALE,MONO)
        word(offset+Vector2(width+9,1),item[1],20,PALE)
        dx+=width+FACE.get_string_size(item[1],HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+37

func _option(id:String,r:Rect2,k:String,v:String,plain=false):
    buttons[id]=r
    var hot=r.has_point(get_local_mouse_position())
    draw_rect(r,Color(.036,.059,.068,.91) if not hot else Color(.13,.17,.18,.96))
    rect(r.position.x,r.position.y,r.size.x,2,GOLD if hot else Color(1.,1.,1.,.3))
    if plain:
        word(r.get_center()+Vector2(0,7),k,21,PALE,FACE,1)
    else:
        word(r.position+Vector2(14,21),k,14,SOFT,MONO)
        word(r.position+Vector2(14,52),v,26,PALE)
        word(r.end-Vector2(14,15),">",18,GOLD,MONO,2)

func _live():
    var x=round(w*.037)
    var row=h-55
    var remaining=5-game.kills
    var objective=["CLEAR THE PIER","DOWNLOAD THE DATA","EXTRACT"][game.phase]
    var sub=["%d  HOSTILE%s LEFT"%[maxi(0,remaining),"" if remaining==1 else "S"],"RELAY   07","GREEN FLARE"][game.phase]
    var accent=MINT if game.phase==2 else GOLD
    rect(x,49,4,54,accent)
    word(Vector2(x+19,71),objective,29,PALE,HEAVY)
    word(Vector2(x+19,99),sub,16,accent,MONO)
    var compass=fposmod(-rad_to_deg(p.rotation.y),360.)
    for j in range(-8,9):
        var degree=floori(compass/5.)*5+j*5
        var dx=(degree-compass)*5.1
        var alpha=clampf(1.45-abs(dx)*.0068,0.,1.)
        var pos=Vector2(w*.5+dx,42)
        line(pos,pos+Vector2(0,10 if degree%15==0 else 5),Color(.01,.03,.04,alpha*.45),3.)
        line(pos,pos+Vector2(0,10 if degree%15==0 else 5),Color(1.,1.,1.,alpha*.94))
        if degree%15==0 and abs(dx)>44.:
            var d=posmod(degree,360)
            var t=str(d) if d%45 else ["N","NE","E","SE","S","SW","W","NW"][d/45]
            word(pos+Vector2(0,31),t,14,Color(1,1,1,alpha),MONO,1)
    rect(w*.5-2,34,4,15,GOLD)
    word(Vector2(w*.5,75),"%03d"%posmod(roundi(compass),360),20,PALE,MONO,1)
    word(Vector2(w-x,71),"%02d:%02d"%[int(p.elapsed)/60,int(p.elapsed)%60],21,PALE,MONO,2)
    word(Vector2(w-x,97),"%04d PTS"%game.score,16,SOFT,MONO,2)
    if p.hp<99.9 or p.elapsed<7.:
        word(Vector2(x+34,row-10),str(ceili(p.hp)),33,PALE,HEAVY)
        rect(x,row-26,21,7,PALE)
        rect(x+7,row-33,7,21,PALE)
        for i in 5:
            rect(x+i*43,row,39,5,Color(.04,.05,.07,.7))
            rect(x+i*43,row,39*clampf(p.hp/20.-i,0.,1.),5,PALE if p.hp>36 else RED)
    for i in 2:
        var fg=PALE if game.ordnance.stock>i else Color(.41,.42,.43,.78)
        var pt=Vector2(w-x-259+i*27,row-20)
        draw_circle(pt,9,INK)
        draw_circle(pt,7.6,fg)
        rect(pt.x-3,pt.y-12,6,5,fg)
        line(pt+Vector2(-3,-12),pt+Vector2(7,-12),fg,2)
        line(pt+Vector2(7,-12),pt+Vector2(10,-4),fg,2)
    word(Vector2(w-x-244,row-43),"[ G ]",14,PALE,MONO,1)
    word(Vector2(w-x,row-68),"VX-4     /     AUTO",17,PALE,MONO,2)
    word(Vector2(w-x-91,row-7),"%02d"%p.ammo,64,PALE if p.ammo>8 else GOLD,HEAVY,2)
    rect(w-x-75,row-43,2,35,SOFT)
    word(Vector2(w-x,row-10),"%03d"%p.reserve,32,SOFT,FACE,2)
    for i in 30:rect(w-x-209+i*7,row+4,5,6,PALE if i<p.ammo else Color(.16,.18,.18,.78))
    if p.aim<.9 and p.sprint<.75 and p.reload_progress<0.:
        var r=8.+p.shot_heat*14.+p.velocity.length()*1.2
        for d in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
            line(center+d*(r-1.2),center+d*(r+8.25),Color(.008,.013,.023,.85*(1.-p.aim)),4.3)
            line(center+d*r,center+d*(r+7.),Color(1.,1.,1.,1.-p.aim),1.8)
        draw_circle(center,2.7,Color(.017,.02,.03,.7))
        draw_circle(center,1.65,PALE)
    if game.hit_timer>0.:
        for j in 4:
            var d=Vector2.RIGHT.rotated(PI*.25+j*PI*.5)
            line(center+d*8.,center+d*20.,RED if game.hit_fatal else PALE,2.8)
    if game.score_timer>0.:
        word(center+Vector2(78,-27.+game.score_timer*13.),game.score_note,19,GOLD,MONO)
    if p.last_hit<1.37:
        var ang=game.hurt_dir-PI/2
        draw_arc(center,152,ang-.32,ang+.32,20,Color(1.,.126,.02,(1.-p.last_hit/1.37)*.9),6,true)
    if OS.has_feature("web") and not game.mouse_armed and game.active_time>1.0:
        word(Vector2(center.x,h-106),"CLICK THE GAME TO CAPTURE THE MOUSE",16,PALE,MONO,1)
    if p.reload_progress>=0.:
        word(center+Vector2(0,113),"RELOADING",16,PALE,MONO,1)
        rect(center.x-68,center.y+124,136,3,INK)
        rect(center.x-68,center.y+124,136*p.reload_progress,3,GOLD)
    elif p.ammo<=7 and p.aim<.7:
        word(center+Vector2(0,113),"[ R ]  RELOAD" if p.reserve>0 else "NO RESERVE",17,GOLD,MONO,1)
    if game.banner_time>0.:
        word(Vector2(center.x,141),game.banner,25,accent,HEAVY,1)
    if game.phase==1:
        _marker(game.RELAY+Vector3.UP*.94,GOLD)
        if p.global_position.distance_to(game.RELAY)<2.58:
            word(center+Vector2(0,171),"HOLD   [ E ]    DOWNLOAD",23,GOLD,MONO,1)
            rect(center.x-138,center.y+186,276,5,INK)
            rect(center.x-138,center.y+186,276*game.uplink,5,GOLD)
    elif game.phase==2:_marker(game.EXIT+Vector3.UP*1.73,MINT)
    elif remaining<=2 and p.elapsed>20.:
        for g in game.guards:
            if not g.dead:_marker(g.global_position+Vector3.UP*2.38,RED)
func _marker(pos:Vector3,c:Color):
    var uv=p.cam.unproject_position(pos)
    if p.cam.is_position_behind(pos):
        var rel=p.cam.to_local(pos)
        uv=Vector2(w+100 if rel.x>0 else -100,h*.5)
    uv=uv.clamp(Vector2(54,128),size-Vector2(54,174))
    diamond(uv,14,Color(.04,.05,.06,.8))
    diamond(uv,12,c)
    draw_circle(uv,3.,c)
    word(uv+Vector2(0,37),"%d m"%roundi(p.cam.global_position.distance_to(pos)),16,c,MONO,1)

