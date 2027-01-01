extends Node

const Chapter := preload("res://campaign/chapter.gd")

@export var chapters: Array[PackedScene] = []

@onready var _ending: CanvasLayer = %Ending

var _chapter: Chapter
var _chapter_index: int = 0


func _ready() -> void:
	if chapters.is_empty():
		push_error("Campaign has no chapter scenes.")
		return
	_open_chapter(0)


func _open_chapter(index: int) -> void:
	var packed := chapters[index]
	if packed == null:
		push_error("Campaign chapter %d has no scene." % (index + 1))
		return
	var scene := packed.instantiate()
	var chapter := scene as Chapter
	if chapter == null:
		scene.free()
		push_error("Campaign chapter %d must use chapter.gd." % (index + 1))
		return

	_close_chapter()
	_chapter = chapter
	_chapter_index = index
	chapter.completed.connect(_on_chapter_completed, CONNECT_ONE_SHOT)
	add_child(chapter)


func _close_chapter() -> void:
	if _chapter != null:
		_chapter.queue_free()
		remove_child(_chapter)
		_chapter = null


func _on_chapter_completed() -> void:
	_advance.call_deferred()


func _advance() -> void:
	var next := _chapter_index + 1
	if next < chapters.size():
		_open_chapter(next)
	else:
		_close_chapter()
		_ending.show()
