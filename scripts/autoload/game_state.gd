extends Node

const Run := preload("res://scripts/game/pendulum_run.gd")
var run: Run
var shake_enabled := true

func begin_run() -> Run:
	run = Run.new(get_tree())
	return run
