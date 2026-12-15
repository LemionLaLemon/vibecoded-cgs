class_name BoundaryCondition
extends RefCounted
## Robin BC on one edge: A * phi + B * dphi/dn = 0 (outward normal).
## Zero flux: A=1, B=0. Marshak vacuum: A=0.25, B=D/2. Reflective: A=0, B=1.

var A: float
var B: float


func _init(a: float = 0.0, b: float = 1.0) -> void:
	A = a
	B = b
