class_name BusLogic
extends RefCounted
## Class 1E 4.16 kV bus undervoltage and transfer logic (plan Phase 3 electrical). FSAR 8.3.
##
## FSAR 8.3 values used:
##   * Primary undervoltage: voltage loss maintained for 3.5 s trips the normal/startup source breaker,
##     sheds load and transfers (Divisions 1 and 2).
##   * Second-level (degraded voltage): sustained bus undervoltage about 89.4 % of nominal for about 8 s.
##   * Division 3 primary undervoltage: 2 s timer.
## Assumed: nominal bus voltage 4160 V (FSAR 8.3 4.16 kV class). Load sequencing timings are not modelled.

const NOMINAL_V: float = 4160.0
const PRIMARY_UV_LOSS_S: float = 3.5
const SECOND_LEVEL_FRACTION: float = 0.894
const SECOND_LEVEL_S: float = 8.0
const DIV3_UV_S: float = 2.0


enum Action { NONE, TRANSFER_TO_BACKUP, DG_START_AND_SHED, DIV3_TRANSFER }


## Action for a Division 1/2 bus given voltage (V) and the time (s) it has been below its threshold.
static func div12_action(voltage_v: float, t_low_s: float, t_degraded_s: float) -> int:
	if voltage_v <= 0.0 and t_low_s >= PRIMARY_UV_LOSS_S:
		return Action.TRANSFER_TO_BACKUP
	if voltage_v / NOMINAL_V < SECOND_LEVEL_FRACTION and t_degraded_s >= SECOND_LEVEL_S:
		return Action.DG_START_AND_SHED
	return Action.NONE


static func div3_action(voltage_v: float, t_low_s: float) -> int:
	if voltage_v <= 0.0 and t_low_s >= DIV3_UV_S:
		return Action.DIV3_TRANSFER
	return Action.NONE
