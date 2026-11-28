extends SceneTree
const B := preload("res://tools/balance.gd")
func _initialize():
	print(B.run())
	quit()
