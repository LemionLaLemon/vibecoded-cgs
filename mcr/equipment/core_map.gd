class_name CoreMap
extends RefCounted
## Control rod coordinates for the 185-rod BWR/5-251 core: x = 02..58 and y = 03..59 in steps of 4
## (15 x 15 lattice) less a 10-rod triangle at each corner. Checked against the P603 rod select
## buttons in photo 2026-05-01-08-34-28-786 (column 02: 02-19..02-43; column 06: 06-15..06-47).

const N: int = 15


## Lattice indices (i = column from west, j = row from south) of all rods, row-major from the top.
static func rods() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for j: int in range(N - 1, -1, -1):
		for i: int in range(N):
			if _keep(i, j):
				out.append(Vector2i(i, j))
	return out


static func _keep(i: int, j: int) -> bool:
	var a: int = mini(i, N - 1 - i)
	var b: int = mini(j, N - 1 - j)
	return a + b >= 4


static func label(ij: Vector2i) -> String:
	return "%02d-%02d" % [2 + 4 * ij.x, 3 + 4 * ij.y]
