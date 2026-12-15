class_name CoreRadialXY
extends RefCounted
## Radial XY core model: 764 fuel assemblies on a 31 x 31 grid at 6.00 in (15.24 cm) pitch.
## Sources: FSAR 4.3 (764 assemblies, 6.00 in pitch); equivalent diameter 187.1 in (FSAR 1.3, the
## value consistent with 764 assemblies at 6.00 in pitch).
## APPROXIMATION: the assembly positions are the 764 grid points nearest the centre. The FSAR
## loading map was not read, so the true core outline is not reproduced.
## Cross sections are the SYNTHETIC library (BWRSyntheticXS), not lattice-accurate.

const N_GRID: int = 31
const N_ASSEMBLIES: int = 764
const PITCH_CM: float = 6.0 * 2.54
const AXIAL_BUCKLING_CM2: float = 6.8e-5   # (pi / 381 cm)^2, from 150 in active height (FSAR 1.3)

var mask: PackedInt32Array = PackedInt32Array()   # 1 = fuel assembly, 0 = outside core


func _init() -> void:
	mask = _build_mask()


## Mask of the N_ASSEMBLIES grid points closest to the centre, index i * N_GRID + j.
func _build_mask() -> PackedInt32Array:
	var c: float = (N_GRID - 1) / 2.0
	var order: Array = []
	for i: int in range(N_GRID):
		for j: int in range(N_GRID):
			var dx: float = i - c
			var dy: float = j - c
			order.append([dx * dx + dy * dy, i * N_GRID + j])
	order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var out: PackedInt32Array = PackedInt32Array()
	out.resize(N_GRID * N_GRID)
	out.fill(0)
	for k: int in range(N_ASSEMBLIES):
		out[order[k][1]] = 1
	return out


func edges() -> PackedFloat64Array:
	var e: PackedFloat64Array = PackedFloat64Array()
	for i: int in range(N_GRID + 1):
		e.append(i * PITCH_CM)
	return e


## Two-material set: material 0 = fuel assembly (synthetic), material 1 = outside core (void).
func materials(alpha: float, t_fuel_k: float, rod_in: float, xe: float, sm: float, boron: float) -> Materials:
	var fuel: Materials = BWRSyntheticXS.materials_full(alpha, t_fuel_k, rod_in, xe, sm, boron)
	var m: Materials = Materials.new()
	m.n_mat = 2
	m.n_groups = 2
	m.D = PackedFloat64Array([fuel.D[0], fuel.D[1], 1.0, 1.0])
	# Void: a very large removal makes the flux vanish outside the core.
	m.removal = PackedFloat64Array([fuel.removal[0] + BWRSyntheticXS.D1 * AXIAL_BUCKLING_CM2,
		fuel.removal[1] + BWRSyntheticXS.D2 * AXIAL_BUCKLING_CM2, 1.0e4, 1.0e4])
	m.scatter = PackedFloat64Array([0.0, 0.0, fuel.scatter[2], 0.0, 0.0, 0.0, 0.0, 0.0])
	m.chi = PackedFloat64Array([1.0, 0.0, 0.0, 0.0])
	m.nusigf = PackedFloat64Array([fuel.nusigf[0], fuel.nusigf[1], 0.0, 0.0])
	m.velocity = fuel.velocity
	return m


func medium_map() -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	out.resize(mask.size())
	for k: int in range(mask.size()):
		out[k] = 0 if mask[k] == 1 else 1
	return out


## Solve for keff of the core in the given state. Returns SolverResult.
func solve(alpha: float, t_fuel_k: float, rod_in: float = 0.0, xe: float = 0.0,
		sm: float = 0.0, boron: float = 0.0) -> SolverResult:
	var zf: BoundaryCondition = BoundaryCondition.new(1.0, 0.0)
	var e: PackedFloat64Array = edges()
	var solver: KEigenSolver2D = KEigenSolver2D.new(
		materials(alpha, t_fuel_k, rod_in, xe, sm, boron), medium_map(), e, e,
		KEigenSolver2D.Coords.XY, [zf, zf] as Array[BoundaryCondition], [zf, zf] as Array[BoundaryCondition],
		1e-6, 3000, 200, false, true)
	if not solver.valid:
		push_error("CoreRadialXY: " + solver.error_message)
		return SolverResult.new()
	return solver.solve()
