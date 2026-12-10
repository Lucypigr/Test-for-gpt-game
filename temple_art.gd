extends RefCounted
const Art := preload("res://chapter_art.gd")
const HALL := preload("res://assets/ashbound/temple-hall.svg")
const TILES := preload("res://assets/ashbound/temple-tiles.svg")

static func sky(layer: Node2D) -> void:
	Art.sky(layer, HALL)

static func depth(layer: Node2D) -> void:
	Art.depth(layer, HALL)

static func columns(layer: Node2D) -> void:
	Art.columns(layer, HALL)

static func floor_art(layer: Node2D, rects: Array[Rect2], _width: int) -> void:
	Art.floor_art(layer, TILES, rects)
