extends RefCounted
var blocks={}
var block:PackedByteArray
var offset=0
func seek(pos):
	block=blocks.get(pos,PackedByteArray())
	offset=0
func get_buffer(n:int)->PackedByteArray:
	offset+=n
	return block.slice(offset-n,offset)
