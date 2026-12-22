extends SceneTree
var game
func _initialize():call_deferred("run")
func grab(file:String,n:int=3):
    for i in n:await RenderingServer.frame_post_draw
    print(file," ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," draw ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," tri ",Performance.get_monitor(Performance.TIME_FPS)," fps")
    root.get_texture().get_image().save_png("res://../checks/"+file+".png")
func run():
    game=preload("res://main.tscn").instantiate()
    root.add_child(game)
    game.auto_test=true
    await grab("menu",6)
    game.deploy()
    var p=game.player
    await grab("play",9)
    p._click=true
    await grab("fire",1)
    await grab("fight",26)
    var aim_event=InputEventMouseButton.new()
    aim_event.button_index=MOUSE_BUTTON_RIGHT
    aim_event.pressed=true
    Input.parse_input_event(aim_event)
    await grab("sight",11)
    aim_event.pressed=false
    Input.parse_input_event(aim_event)
    for j in 9:await RenderingServer.frame_post_draw
    game.change("paused")
    await grab("pause")
    game.change("live")
    p.global_position=Vector3(-6.,.033,16.9)
    p.rotation.y=-.3
    p.pitch=.038
    await grab("street",6)
    p.global_position=Vector3(-.8,.033,-.15)
    p.rotation.y=-.32
    p.pitch=.118
    p.hp=100.
    await grab("near",5)
    quit()
