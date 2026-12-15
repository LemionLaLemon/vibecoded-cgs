class_name CGSConstants
extends RefCounted
## Authoritative CGS design constants. Source: docs/cgs_design_data.md (FSAR Amendment 67).
## Only values verified against the FSAR are stored here. Anything not yet verified is
## deliberately absent — do not add numbers without a source.

# --- Plant ratings ---
const RATED_THERMAL_POWER_MWT: float = 3544.0      # FSAR 1.1, 4.3 (authorized max)
const ECCS_DESIGN_POWER_MWT: float = 3468.0        # FSAR 1.3 Table 1.3-2
const GENERATOR_RATING_MVA: float = 1230.0         # FSAR 8.2, 10.2
const GENERATOR_POWER_FACTOR: float = 0.975        # FSAR 10.2
const TURBINE_SPEED_RPM: int = 1800                # FSAR 10.2

# --- Core ---
const FUEL_ASSEMBLY_COUNT: int = 764               # FSAR 4.3
const CONTROL_ROD_COUNT: int = 185                 # FSAR 4.6
const FUEL_ASSEMBLY_PITCH_IN: float = 6.00         # FSAR 4.3
const RECIRC_LOOP_COUNT: int = 2                   # FSAR 1.2
const RATED_CORE_FLOW_MLBM_HR: float = 108.5       # FSAR 4.3

# --- Reactor vessel water level (inches, vessel datum 0.00 in.) ---
const LEVEL_L8_HIGH_TRIP_IN: float = 582.0         # FSAR 5.3
const LEVEL_L7_HIGH_ALARM_IN: float = 568.0        # FSAR 5.3
const LEVEL_NORMAL_IN: float = 563.55              # FSAR 5.3
const LEVEL_L4_FW_LOW_ALARM_IN: float = 559.0      # FSAR 5.3
const LEVEL_L3_LOW_SCRAM_IN: float = 540.5         # FSAR 5.3, 7.2 Table 7.2-1
const LEVEL_L2_LOW_IN: float = 477.5               # FSAR 5.3
const LEVEL_L1_TOP_ACTIVE_FUEL_IN: float = 398.5  # FSAR 5.3
const ACTIVE_FUEL_TOP_IN: float = 366.31          # FSAR 5.3
const ACTIVE_FUEL_BOTTOM_IN: float = 216.31       # FSAR 5.3
const RECIRC_OUTLET_NOZZLE_IN: float = 181.0      # FSAR 5.3
const RECIRC_INLET_NOZZLE_IN: float = 172.5       # FSAR 5.3
