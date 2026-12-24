extends SceneTree

const Route := preload("res://world/pass.gd")
const Stage := preload("res://game/stage.gd")
const Run := preload("res://game/run.gd")

func _initialize() -> void:
	_shoot.call_deferred()

func _shoot() -> void:
	var stage := Stage.new()
	root.add_child(stage)
	var route := Route.new()
	stage.build(route)
	var sim := Run.new(route)
	for mark in [0.0, 6.0, 8.9, 14.3, 31.2, 50.0, 80.5, 125.0]:
		while sim.elapsed < mark and not sim.finished:
			sim.tick(1.0/120,0,0,0,false,true)
			if Engine.get_frames_drawn() > 0 and int(sim.elapsed*120) % 6 == 0:
				stage.pose(sim,0.05)
		stage.pose(sim,0.016)
		for i in 12:
			await RenderingServer.frame_post_draw
		var path := "/tmp/ud-stage-%03d.png" % int(mark)
		var image := root.get_texture().get_image()
		image.save_png(path)
		print(path, "  v=", int(sim.speed*3.6), "  gap=", sim.gap, "  brake=", sim.rival_brake)
	quit()
