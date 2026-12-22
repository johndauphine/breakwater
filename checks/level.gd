extends SceneTree
func _initialize():
    call_deferred("start")
func start():
    var level=load("res://level/station.gd").new()
    root.add_child(level)
    level.build()
    var cam=Camera3D.new()
    root.add_child(cam)
    cam.near=.025
    cam.fov=68
    var gun=load("res://weapon/rifle.gd").new()
    cam.add_child(gun)
    var poses=[[Vector3(-2,1.61,26),Vector3(.95,2.,-11.)],[Vector3(-7,1.65,18.),Vector3(.45,2.,-10.)],[Vector3(1.,1.6,1.8),Vector3(4.,3.,-16.)],[Vector3(3.5,1.6,-12.),Vector3(1.,2.,20.)]]
    for j in poses.size():
        cam.global_position=poses[j][0]
        cam.look_at(poses[j][1])
        for i in 7:
            gun.pose(.05,0.,0.,0.,true,-1.,Vector2.ZERO)
            await RenderingServer.frame_post_draw
        print(j," / ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," primitives")
        root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../checks/view%d.png"%j))
    quit()
