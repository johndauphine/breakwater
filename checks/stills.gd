extends SceneTree
func _initialize():call_deferred("run")
func run():
    var g=load("res://main.tscn").instantiate()
    root.add_child(g)
    g.auto_test=true
    g.set_quality(2)
    g.deploy()
    g.hud.hide()
    var grading=g.hud.lens
    grading.reparent(g.hud.get_parent())
    grading.material.set_shader_parameter("dim",0.)
    grading.material.set_shader_parameter("quality",2.)
    var p=g.player
    for i in 31:await RenderingServer.frame_post_draw
    g.change("paused")
    grading.material.set_shader_parameter("dim",0.)
    var shots=[
        [Vector3(-1.96,1.61,26.4),Vector3(.95,2.,-11.)],
        [Vector3(-3.35,1.5,22.46),Vector3(-2.1,1.5,12.)],
        [Vector3(-4.55,1.47,16.78),Vector3(1.74,2.1,-10.)],
        [Vector3(-15.,1.67,22.2),Vector3(-6.,2.1,5.)],
        [Vector3(-1.3,1.57,2.38),Vector3(4.,5.,-16.)],
        [Vector3(1.,1.48,-10.34),Vector3(-4.9,2.7,14.)]]
    for i in shots.size():
        p.cam.global_position=shots[i][0]
        p.cam.look_at(shots[i][1])
        for j in 5:await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("res://../checks/final_%d.png"%i)
    quit()
