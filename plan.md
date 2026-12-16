# Columbia Generating Station (CGS) — 3D Control Room Simulator Master Plan

**Target**: 100% accurate singleplayer Godot 4 (`4.7.2`) 3D Main Control Room simulator of **Columbia Generating Station (GE BWR/5-251, Mark II Containment)** with a GDScript port of [`bwhewe-13/NeutronDiffusion`](https://github.com/bwhewe-13/NeutronDiffusion) coupled to full BWR/5 plant thermal-hydraulics, electrical, and safety systems.

## Fidelity Decision (2026-12-16, user-approved)
- **Core neutronics**: 2-D structured FVM (XY and RZ), ported from ndiffusion. No 3-D grid.
- **Plant thermal-hydraulics**: 1-D axial boiling channel (drift-flux) + lumped RPV/containment.
- **Safety, ECCS, electrical**: logic-level, using FSAR setpoints, sequences, timers, and flow curves.
- **Validation targets**: FSAR Ch. 15 peak values and FSAR Ch. 10 heat balance. FSAR analysis codes (TRACG, ODYN, SAFER, RELAP, PANACEA, GESTR-LOCA) are not reproduced.
- **Known limit**: group constants are not in the FSAR. Cross sections are parameterized from the available data.

---

## Phase 0: Repository, Project Skeleton & Ground-Truth Data Extraction
- [x] Initialize git repository in `/home/lemion/Documents/egs/`, configure `.gitignore` (excluding `references/` and `.godot/`), set `origin` to `https://github.com/LemionLaLemon/vibecoded-cgs.git`
- [x] Author `agents.md` and `plan.md` (no `README.md`)
- [x] Create Godot 4.7.2 `project.godot` and directory skeleton (`sim/`, `mcr/`, `ui/`, `assets/`, `tests/`, `docs/`)
- [x] Create headless test runner (`tests/run_tests.gd`) and verify `godot --headless` execution
- **Correction (2026-12-16)**: FSAR licensed rating is **3544 MWt**; the plan's earlier 3,486 MWt is the historical pre-uprate basis (`5.1`). Phase 6 has been updated to 3544 MWt. `SRM-LCRM-600A..D` and `SM-85` as a bus are not supported by the FSAR (see `docs/cgs_design_data.md`).
- [~] Extract authoritative CGS design parameters from `/home/lemion/Nuclear_Docs/CGS_FSAR/` (Ch. 1, 4, 5, 6, 7, 8, 10, 15) into `docs/cgs_design_data.md` and `sim/data/cgs_constants.gd`:
  - Rated thermal/electrical power, core geometry (764 GNF2 10×10 bundles, 185 cruciform control rods, 12.0 in pitch, active fuel height), vessel pressure/levels (L1–L8), recirculation loops & 20 jet pumps
  - RPS / PCIS / ECCS trip & actuation setpoints (Ch. 7.2, 7.3)
  - Electrical bus topology (`SM-7`, `SM-8`, `SM-85`, `DG-1`/`DG-2`/`DG-3`, DC buses) (Ch. 8.2, 8.3)
  - Turbine-generator, feedwater, condensate, and circulating water ratings (Ch. 10)
- [x] Catalog `/home/lemion/Documents/egs/references/` into `docs/reference_index.md` (all 40 images, subagent-catalogued; tags are medium/low confidence and need closer photos to verify)

---

## Phase 1: GDScript Port of `ndiffusion` (`sim/neutronics/`)
Port [`bwhewe-13/NeutronDiffusion`](https://github.com/bwhewe-13/NeutronDiffusion) (C++17 multigroup finite-volume neutron diffusion) cleanly into strictly typed GDScript (`PackedFloat64Array` / `PackedInt32Array`).

- [x] Audit upstream `ndiffusion` C++17 headers/sources (`types.hpp`, `solver_detail.hpp`, `solver_1d.*`, `solver_2d.*`, `docs/theory/`) — MIT, Ben Whewell; attribution kept in file headers
- [x] Port core data structures (`sim/neutronics/`) — `Materials` ✅ (`materials.gd`), `BoundaryCondition` ✅, `SolverResult` ✅, `KineticsData` ✅ (`kinetics_data.gd`):
  - `Materials` (`n_mat`, `n_groups`, `D`, `removal`, `scatter`, `chi`, `nusigf`, `vel`, `chi_d`)
  - `BoundaryCondition` (Robin BC: `A * phi + B * J = 0` covering vacuum, reflective, albedo)
  - `KineticsData` (6 delayed neutron precursor groups: `beta_i`, `lambda_i`, `chi_d`)
  - `SolverResult` (`keff`, `flux`, `precursors`, `iterations`, `residual`, `converged`)
- [x] Port 1-D finite-volume multigroup solver: `KEigenSolver1D` ✅ (`keigen_solver_1d.gd`), `FixedSourceSolver1D` ✅ (`fixed_source_solver_1d.gd`), `TimeDependentSolver1D` ✅ (`time_dependent_solver_1d.gd`, theta-weighted, delayed precursors, Aitken acceleration). Shared: `discretization_1d.gd`, `delayed_neutron_kinetics.gd`, `fission_accelerator.gd`, `tridiagonal_solver.gd`.
  - Slab, Cylinder, and Sphere geometries
  - Matrix-free Gauss-Seidel group sweep + Thomas tridiagonal inner solve
  - `KEigenSolver1D`, `FixedSourceSolver1D`, `TimeDependentSolver1D` (theta-weighted / Crank-Nicolson + delayed precursors + time-dependent external source for SRM startup)
- [x] Port 2-D structured XY / RZ finite-volume multigroup solver: `Structured2DOperator` ✅ (shared stencil + CG), `KEigenSolver2D` ✅, `FixedSourceSolver2D` ✅, `TimeDependentSolver2D` ✅ (theta-weighted, delayed, Aitken). All match the compiled upstream to 1e-7:
  - Matrix-free Gauss-Seidel group sweep + Jacobi-preconditioned Conjugate Gradient (PCG) inner solve
  - `KEigenSolver2D`, `FixedSourceSolver2D`, `TimeDependentSolver2D`
- [~] Build BWR/5 coupled 3-D core neutronics model (`sim/neutronics/bwr_core_neutronics.gd`). Progress: synthetic calibrated 2-group library ✅ (`bwr_synthetic_xs.gd`, §15.0 Doppler/void), rod/Xe/Sm/B terms ✅ (assumed), radial 764-assembly XY core ✅ (`core_radial_xy.gd`, approximate layout), nominal criticality ✅ (rod 0.1001 with assumed Xe 0.5, Sm 0.3). Not started: moderator temperature, axial model, real rod pattern, LPRM/SRM/IRM response, lattice-accurate XS (no library found).
  - 2-group cross-section parameterization as a function of local void fraction $\alpha$, fuel temperature $T_f$ (Doppler), moderator temperature $T_m$, control rod insertion notch (`00`–`48`), Xenon-135, Samarium-149, and soluble boron (SLC)
  - Coupled 2-D radial XY core map (764-bundle / 185-control-cell layout) + 1-D axial boiling-channel synthesis (or direct 3-D structured FVM extension of `ndiffusion`'s PCG solver if frame budget permits — benchmark in Godot 4.7.2!)
  - Local power distribution feeding 43 LPRM strings (4 axial levels A/B/C/D = 172 detectors), 4 SRMs, 8 IRMs, and APRMs
- [~] Verify against `ndiffusion` analytical & published benchmarks (open: TWIGL transient, IAEA stepped PWR, runtime budget) in `tests/test_neutronics.gd`:
  - Bare U-235 1-group sphere: **plan's `keff = 1.00000 ± 1e-5` is met at 40 cells** (analytic keff = 1 by construction; O(h²) error 3.0e-5 @20, 7.4e-6 @40). Resolved: compiled upstream `ndiffusion_driver` (scratch build) computes 1.00002959 for this case; the port gives 1.00002956 (matches to 3e-8). The driver's printed "Reference" column (1.00001244) is stale copy-paste from the slab case.
  - Upstream cross-check: all 10 driver cases (1-group slab/cylinder/sphere, 1 and 2 materials; 2-group no-scatter, downscatter, 2-material, subcritical) match the computed upstream keff to ≤3e-8 (`tests/test_neutronics.gd`).
  - 2-group 1-D/2-D benchmarks: Ringhals-4 1-D slab ✅ (keff 1.0037 ± 5e-4), TWIGL 2-D steady keff ✅ (0.9133 ± 1e-3, `tests/test_benchmarks.gd`). TWIGL transient ⬜. IAEA stepped PWR ⬜ (needs an unstructured-mesh solver, not in the current plan).
  - Performance benchmark: confirm real-time step budget (< 8 ms/tick) in headless Godot

---

## Phase 2: CGS BWR/5 Thermal-Hydraulics, Core Internals & CRD (`sim/thermal_hydraulics/`, `sim/control/`)
- [~] **Fuel & Clad Thermal Model** (radial conduction ✅ with legacy dims; decay heat and MCPR ⬜): Radial UO2 pellet → gap → Zircaloy-2 clad heat conduction, decay heat (ANS-5.1 11-group or 6-group fission product decay heat), LHGR / MCPR / APLHGR thermal limits
- [~] **Axial Two-Phase Boiling Channel** (drift-flux ✅; C0 gap to FSAR void recorded): Subcooled & bulk boiling, drift-flux void fraction correlation, core pressure drop, natural circulation vs. forced recirculation flow
- [~] **Reactor Pressure Vessel (RPV)** (lumped level and pressure ✅; steam dome, separators, transmitters ⬜):
  - Saturated steam dome & downcomer mass/energy balance
  - Vessel pressure, saturation temperature, narrow-range / wide-range / fuel-zone / upset water level transmitters (corrected for vessel pressure & reference leg temperature)
  - Steam separators & dryers (carryover/carryunder)
  - Main Steam Lines (4 lines), inboard/outboard MSIVs, 18 Main Steam SRVs (spring safety, relief, LLS, ADS)
- [~] **Reactor Recirculation System (RRC)** (core flow and jet pump model ✅; ASD, trips ⬜):
  - 2 external loops (`RRC-P-1A`, `RRC-P-1B`), 20 internal jet pumps, Adjustable Speed Drives (ASD) / flow control, pump trip & runback logic, BWR Power-to-Flow operating map (MELLLA+ / stability exclusion region)
- [~] **Control Rod Drive (CRD) & Reactivity Control** (scram travel ✅, table pairing open; RWM ⬜):
  - 185 cruciform rods, notches `00` (Full In) to `48` (Full Out), CRD hydraulic supply pumps, cooling water, drive water pressure, scram accumulators (`< 7 s` full insertion), Rod Worth Minimizer (RWM) / banked position withdrawal sequence (BPWS), single-rod & gang movement, rod drift & stuck-rod fault states
- [~] **Neutron Monitoring System (NMS)** (APRM thermal trip, startup fast trip, turbine bypass, 2-of-4 voting ✅; LPRM downscale/upscale and APRM averaging with rod block ✅, IRM trip groups ✅, SRM high-high with shorting links ✅ (`sim/safety/nms_monitors.gd`); not yet wired into the plant kernel; OPRM ⬜; IRM/SRM trip setpoints are TS values, assumed):
  - 4 SRMs (`SRM-LCRM-600A..D` cps, `SRM-LI-601A..D` period), 8 IRMs (ranges 1–10), 43 LPRM strings, APRMs (with thermal power calibration & flow-biased trip), OPRM oscillation detection

---

## Phase 3: Balance of Plant, Electrical & Engineered Safety Features (`sim/`)
- [~] **Steam & Power Conversion (FSAR Ch. 10)** (generator and pump basics ✅):
  - Main Turbine (1800 rpm, HP + 3 LP, stop/control/combined intermediate valves), EHC pressure & load regulator, Turbine Bypass Valves (steam dump to condenser)
  - Main Condenser (vacuum, hotwell level, SJAE/offgas), Circulating Water (3 CW pumps, cooling towers)
  - Condensate & Feedwater: 3 Condensate Pumps, 3 Condensate Booster Pumps, feedwater heaters, 2 Turbine-Driven Reactor Feedwater Pumps (TDRFPs), digital 1-element / 3-element Feedwater Level Control (FWLC)
- [~] **Electrical Distribution (FSAR Ch. 8)** (Class 1E undervoltage and transfer ✅):
  - 500 kV / 230 kV / 115 kV offsite grid, Main Generator (~1,207 MWe gross, exciter, synchroscope, breaker sync logic)
  - Unit Auxiliary & Startup Transformers, 4.16 kV Safety Buses (`SM-7`, `SM-8`, `SM-85`), 480 V MCCs, 125 V / 250 V DC battery & charger buses
  - Emergency Diesel Generators (`DG-1`, `DG-2`, `DG-3` HPCS DG) with auto-start on LOOP/LOCA, load sequencer, and manual paralleling
- [~] **RPS & PCIS (FSAR Ch. 7.2, 7.3)** (scram signals ✅, mode switch ✅):
  - Authentic 2-channel / 4-division 1-out-of-2-taken-twice scram logic, Reactor Mode Switch (`SHUTDOWN`, `REFUEL`, `STARTUP/HOT STANDBY`, `RUN`), scram reset & SDV drain
  - Exact FSAR trip setpoints (high APRM/IRM flux, high RPV pressure, RPV Level 3/2/1/8, MSIV closure, turbine stop/control valve fast closure, high drywell pressure, low condenser vacuum)
- [~] **ECCS, Safe Shutdown & Mark II Containment (FSAR Ch. 6, 7.3, 7.4)** (HPCS hysteresis and ADS logic ✅; containment model ⬜, volumes need confirming):
  - HPCS, LPCS, RHR Loops A/B/C (LPCI, Shutdown Cooling, Suppression Pool Cooling, Containment Spray), RCIC, ADS (auto/manual inhibit & timer), Standby Liquid Control (SLC)
  - Mark II Drywell + Wetwell (Suppression Pool) thermal-hydraulics, downcomer steam condensation, vacuum breakers, containment spray & venting
- [~] **Annunciator System** (ISA-18.1 tile state machine ✅ in `mcr/components/annunciator_tile_logic.gd`):
  - Authentic ISA-18.1 / CGS tile state machine (`NORMAL` → `ALARM_FLASH` + horn → `ACK_STEADY` → `CLEARED_SLOW_FLASH` / `RESET`), Lamp Test, Silence, Acknowledge, Reset per panel

---

## Phase 4: 3D Main Control Room & Reusable Hardware Kit (`mcr/`)
- [~] **Player & Camera Controller (`mcr/player/`)** — logic ✅ (`player_logic.gd`: movement, look clamp, bookmarks P601/P602/P603/P800/P835); scene wiring and hover UI ⬜:
  - First-person walking around the Main Control Room (WASD + mouse look)
  - Click-to-focus / smooth zoom onto any benchboard or vertical panel section, free cursor interaction while focused, quick-jump camera bookmarks for panels (`P601`, `P602`, `P603`, `P800s`, etc.)
  - Live hover inspection tooltip showing exact CGS tag ID, description, and engineering value
- [~] **3D Reusable Hardware Components (`mcr/components/`)** — logic ✅ for annunciator tile (ISA-18.1), analog meter (damped needle), switches (rotary, spring-return), lamps, FCD rod matrix (185 rods, notches 00–48), tag registry (hover text), procedural switch click; visual geometry ⬜ (needs rendered check):
  - CGS teal-blue benchboard & vertical panel geometry with stainless trim, black borders, and color-coded mimic bus tape
  - GE Edgewise Vertical & Horizontal Analog Meters (curved glass, accurate scales, colored danger/caution bands, smooth damped needle)
  - GE SBM Pistol-Grip Breaker Switches (with spring-return, pull-to-lock, sync permit)
  - Metallic Rotary Control Switches (`CLOSE/NOR/OPEN`, `STOP/AUTO/START`, mode switches)
  - Faceted Red/Green/Amber/Blue/White Jewel Indicator Lights & Backlit Pushbuttons
  - Overhead Annunciator Panel Modules (e.g., `ANN PANEL P800-C6`) with crisp legible tile text
  - Full Core Display (FCD) 185-rod illuminated matrix (`FULL IN`, `FULL OUT`, `ACCUM`, `SCRAM`, `DRIFT`) + 4-rod display + rod select pushbutton matrix
  - Digital/Chart Recorders & Plant Process Computer / SPDS screens
- [~] **Control Room Shell & Audio (`mcr/room/`, `assets/`)** — room, horseshoe and back-panel cabinets laid out from the 1981 Elev. 501 floor plan ✅ (`mcr/room/layout.json`, assumed scale); Blender-built benchboards, equipment library, drop ceiling, troffers, carpet ✅ (`tools/blender/build_mcr.py`); Shift Supervisor desk, stanchions, doors ⬜; click audio generator ✅ (`switch_click.gd`), sound playback ⬜:
  - Accurate horseshoe/wrap-around Main Control Room layout, drop-ceiling fluorescent lighting, carpet, Shift Supervisor desk, stanchions/doors
  - Procedural/sampled control room audio: switch clacks, breaker thumps, annunciator horns/chimes, ambient HVAC hum

---

## Phase 5: Panel-by-Panel Control Room Population (`mcr/panels/`)
Build each panel directly from `docs/reference_index.md` + `references/` photos + FSAR Ch. 7/8/10:
- [~] **H13-P603** (Reactor Core; ID user-confirmed 2026-12-16; content from photos; HPCS/RHR not part of this board): Full Core Display, CRD controls, SRM/IRM/APRM meters & status tiles, Reactor Mode Switch, Manual SCRAM pushbuttons, RPS, Recirculation flow/pump controls
- [~] **H13-P601** (ECCS & Containment; content from confirmed photos, `mcr/panels/panel_data.gd`). Contents from user-confirmed P601 photos, see `docs/panel_P601.md` (MSIV/RHR isolation, ADS 1, SRVs, MS-V-19/RHR-V-8/MS-V-67A, CMS-LR-3, CMS-TR-5, LPCS-P-1, RHR-P-2A). HPCS, RCIC and other RHR loops not photographed; layout partly known: HPCS, LPCS, RHR A/B/C, RCIC, ADS, Containment isolation & drywell/wetwell instrumentation
- [~] **H13-P602** (Reactor Recirc, ASD and feedwater; FSAR-assigned, `mcr/panels/panel_data.gd`): RPV Level Control (FWLC), TDRFP A/B, RWCU, SLC, Main Steam / MSIVs / SRVs
- [x] **H13-P835** (Board Y, feedwater heater and MS preseparator drain level control; photos 8 and 9 in `references/`)
- [x] **Area radiation monitors, radwaste monitor, RWCU rack, reactor building drain sump timers, leak detection** (found in photos, not in the original plan)
- [~] **Electrical Benchboards (`P800` series)** (FSAR-assigned Board C; `mcr/panels/panel_data.gd`): `BUS SM-7`, `BUS SM-8`, `BUS SM-85`, `DG-1`/`DG-2`/`DG-3`, Backup Power, Main Generator & Synchroscope, `ANN PANEL P800-C6`
- [~] **Turbine & BOP Benchboards** (photo content in `UNASSIGNED-TURBINE-BOP`; panel IDs not seen): Main Turbine / EHC, Condensate & Booster Pumps, Circulating Water (`CW-P-1A/B/C`), Steam Evaporators, Main Condenser

---

## Phase 6: Operating Modes, Initial Conditions & FSAR Ch. 15 Malfunctions
- [~] **Initial Condition (IC) Presets** (IC-01 to IC-05 defined; IC-05 FSAR-sourced and critical in the core model; others assumed; `sim/malfunctions/ic_presets.gd`):
  - `IC-01`: Cold Shutdown (Mode 4, 100°F, atmospheric, all 185 rods `00`, RHR SDC running)
  - `IC-02`: Approach to Criticality / Startup (Mode 2, SRM range, ready for BPWS rod pull)
  - `IC-03`: Hot Standby / Heatup & Pressurization (Mode 2/3, 500–920 psig)
  - `IC-04`: Low Power (~15% rated, Turbine Rolling / Ready to Sync)
  - `IC-05`: 100% Rated Full Power Equilibrium (Mode 1, 3544 MWt, equilibrium Xenon)
- [~] **Instructor / Malfunction Panel (`ui/`)** (time acceleration ✅, IC save/load ✅, trend channels ✅; malfunction triggers and HUD ⬜; FSAR transient catalogue ✅ definitions only):
  - Time acceleration (`1x`, `2x`, `5x`, `10x`, pause), IC save/load, trend plotter
  - FSAR Ch. 15 Transients: Turbine Trip (with & without bypass), MSIV Closure, Loss of Feedwater, Recirc Pump Trip / Seizure, Control Rod Drop / Continuous Withdrawal, Small/Large Break LOCA, Loss of Offsite Power (LOOP) / Station Blackout (SBO), ATWS
- [~] **End-to-End Validation** (100 % steady balance checks in pieces ✅; full startup and transient validation ⬜ — transients not simulated yet):
  - Verify steady-state heat balance at 100% power against FSAR Table 1.3-1 / Ch. 10
  - Verify Cold Shutdown → Criticality → Heatup → Sync → 100% Power full startup sequence
  - Verify key FSAR Ch. 15 transient responses (peak pressure, minimum water level, SCRAM timing, ECCS actuation)

---

## Progress Log

- **2026-12-16**: Initialized git repo, configured `.gitignore` (excluding `references/` and `.godot/`), linked `origin` (`https://github.com/LemionLaLemon/vibecoded-cgs.git`), confirmed Godot `4.7.2.stable.official`, and authored `agents.md` and `plan.md`.
- **2026-12-16**: Created `project.godot` (Godot 4.7, Forward+, no main scene yet), `sim/ mcr/ ui/ assets/ docs/` (with `.gitkeep`), and headless runner `tests/run_tests.gd` (auto-discovers `res://tests/test_*.gd`). Verified: `godot --headless --script res://tests/run_tests.gd` exits 0, 2/2 self-checks pass. Next: FSAR extraction into `docs/cgs_design_data.md` and `sim/data/cgs_constants.gd`.
- **2026-12-16 (Phase 0 data)**: Extracted FSAR values into `docs/cgs_design_data.md` and `sim/data/cgs_constants.gd` (tested). Corrected rating to 3544 MWt. Could not verify in FSAR: `SRM-LCRM-600A..D` tags, 20 jet pumps, 43 LPRM strings, 4 SRM / 8 IRM counts, `12.0 in` control cell pitch. Numeric trip setpoints still to extract.
- **2026-12-16 (Phase 1, KEigenSolver1D)**: Ported ndiffusion 1-D k-eigenvalue solver (slab/cylinder/sphere, Robin BCs, Gauss-Seidel + Thomas, power iteration) to `sim/neutronics/`. Verified against an independent dense eigen-solve of the same scheme (matches to ~1e-9). 25/25 headless tests pass.
- **2026-12-16 (cross-check)**: Compiled upstream ndiffusion (scratch build, not in repo) and ran its driver. Port matches all 10 computed cases. 45/45 headless tests pass.
- **2026-12-16 (Phase 1, KEigenSolver2D)**: Ported structured XY/RZ k-eigenvalue solver with CG (default) and line-GS inner solvers. Cross-checked against the compiled upstream on 4 cases (XY/RZ × 1g/2g2m), all within 1e-8. Shared helpers: `tridiagonal_solver.gd`, `sweep_floor.gd`, `linalg.gd`. 61/61 headless tests pass.
- **2026-12-16 (Phase 1, 1-D fixed-source and time-dependent)**: Ported `FixedSourceSolver1D` and `TimeDependentSolver1D` (with delayed neutrons and the Aitken accelerator). Cross-checked against the compiled upstream: fixed source 1g slab and 2g sphere downscatter to 1e-7; kinetics critical stays at 1 and the $0.50 step gives 1.8990090 (BE) and 1.8991404 (CN). Fixed a Materials aliasing bug in `copy()`. 76/76 headless tests pass.
- **2026-12-16 (Phase 1, 2-D fixed-source and time-dependent)**: Refactored the 2-D stencil and CG into `structured_2d_operator.gd`, then ported `FixedSourceSolver2D` and `TimeDependentSolver2D`. Cross-checked against the compiled upstream (XY/RZ, 1g/2g2m, CG and GS, kinetics BE and CN). 96/96 headless tests pass.
- **2026-12-16 (benchmarks)**: Added Ringhals-4 1-D and TWIGL 2-D published-benchmark tests (`tests/test_benchmarks.gd`); both pass at upstream tolerances. Suite: 102/102, ~30 s.
- **2026-12-16 (core)**: Synthetic BWR library calibrated to §15.0 nominal; added assumed absorber terms; built radial 764-assembly XY core; nominal state critical at calibrated rod insertion 0.1001 with assumed Xe 0.5 / Sm 0.3. 117/117 tests pass.
- **2026-12-16 (steam)**: Ported IF97 saturation, region 1 (subcooled liquid) and region 2 (superheated vapour) to `sim/thermal_hydraulics/steam_tables.gd`, with coefficients generated from the installed `iapws` package (`steam_tables_data.gd`). Verified to 1e-7 relative against `iapws` at 6 region-1 and 4 region-2 states, and psat(500 K). Region 3 not implemented. 149/149 tests pass.
- **2026-12-16 (boiling channel)**: Drift-flux (Zuber-Findlay) axial channel on IF97 saturation. Standard C0 = 1.13 gives core average void 35.6 %; the FSAR target 41.32 % needs C0 = 0.966, outside the usual BWR range. Gap recorded in `docs/cgs_design_data.md` §9, not tuned away. 155/155 tests pass.
- **2026-12-16 (fuel)**: Fuel rod radial conduction (UO2 pellet, gap, Zircaloy clad, coolant film) with legacy 8x8 dimensions, since GNF2 rod data is not in the FSAR. Energy balance and plausibility tests only. 160/160 tests pass.
- **2026-12-16 (Phase 4 input)**: 40 reference photos catalogued by five subagents into `docs/reference_index.md` (raw in `docs/reference_catalog/`). Found panels and systems not in the plan (radiation monitors, RWCU, drain sump, leak detection, DEH, Moore controllers); recorded for Phase 5. P601 photo missing.
- **2026-12-16 (P601 check)**: FSAR text and figure labels give no P601 layout. Only a 4,000 lb benchboard weight in §3.10. Gap recorded; the P601 panel stays blocked until photos or a layout source arrive. Added H13-P835 and the newly found monitor panels to Phase 5.
- **2026-12-16 (P601)**: User confirmed the ECCS/ADS/containment photos are P601. Inventory in `docs/panel_P601.md`. Web search for a public P601 layout found nothing usable, so none was used.
- **2026-12-16 (RPV)**: Lumped RPV model (level and pressure, saturated mass and energy balance) using FSAR vessel ID, normal level and rated flow. Heat-balance steam flow is within 5 % of the FSAR value, and the balanced state is stationary. Vessel height is an assumption. 166/166 tests pass.
- **2026-12-16 (Phase 4 M4 report)**: Phase 4 logic built and tested headless (player, components, FCD rod matrix, tag registry, shell, click audio). 204/204 tests pass. Visual geometry, lighting, and in-engine playback are not verified; headless Godot cannot render.
- **2026-12-16 (Phase 2 and 3 completed in order)**: Phase 2 items modelled (fuel, boiling channel, RPV, recirc, CRD scram, NMS); Phase 3 items modelled (RPS, ECCS initiation, mode switch, bus undervoltage, BOP basics, annunciator logic). Containment and several setpoints remain open. Phase 4 items coded: tile, meter, switch, lamp, FCD, tag tooltip, player, camera focus, recorder, shell, click sound. Visual checks not possible headless. 263/263 tests pass.
- **2026-12-16 (Phase 4 visual + Phase 5 start)**: main scene is the project entry point. Xvfb render check done: `docs/visual/mcr_populated_p602.png`. Phase 5 panel data written (`mcr/panels/panel_data.gd`) for P601 (user-confirmed), P602 and P800 (FSAR-assigned), P603 (user-confirmed ID), P835 (plate seen). Turbine/BOP boards and radiation monitors not yet placed. 432 headless checks pass.
- **2026-12-16 (Phase 5 populated)**: Panel data covers P601, P602, P800, P603 (user-confirmed ID), P835, and photo-only groups for turbine/BOP, radiation monitors, RWCU/drain, and workstations. Placement in the shell is done for H13 panels. 500/500 checks pass.
- **2026-12-16 (Phase 6 started)**: IC presets, time acceleration, transient catalogue (mapping unverified), instructor save/load and trend channels. 556/556 tests pass.
- **2026-12-16 (plant kernel)**: First coupled transient: point kinetics, library reactivity, scram travel, RPS trip, RPV, and Way-Wigner decay heat. Steady state holds; a manual scram gives a prompt drop and a decay-heat tail. Scram magnitude depends on assumed absorber coefficients. Malfunction scheduler added. 580/580 tests pass.
- **2026-12-16 (void coupling)**: Kernel void now comes from the drift-flux channel table over power and core flow. Reducing flow lowers power through void reactivity. Pressure dependence of void is still missing. 587/587 tests pass.
- **2026-12-16 (OpenMC tuning)**: Rod absorber coefficients tuned to the OpenMC reduced-core total rod worth (23,070 pcm). Critical rod insertion moves to 0.610 with the assumed Xe/Sm. Scram: 10 % point matched; 50 % point and the tail are not. 589/589 tests pass.
- **2026-12-16 (CRD scram)**: Table 3.1.4-1 found in Columbia TS Amendment 194 (ADAMS ML052730023) and used for the scram profile. Notch 00 extrapolated. The 10 % point of the kernel scram curve moved from 2.03 s to 2.25 s, so the earlier 10 % match was coincidental. 594/594 tests pass.
- **2026-12-16 (ongoing)**: Scram tail: rod-worth shape scanned (no single shape fits), delayed-neutron set ruled out. Containment: FSAR 6.2 volume columns settled (drywell first), lumped pool heat-up added, coupled to SRV discharge. Switch click playback node added. 601/601 tests pass.
- **2026-12-16 (NMS monitors and panels)**: `sim/safety/nms_monitors.gd` adds LPRM downscale 2 % and upscale 100 % (FSAR Table 7.6-3), APRM averaging over unbypassed in-range LPRMs with a rod block below the minimum, IRM group trips (startup and refuel only), and SRM high-high with shorting links. IRM and SRM setpoints are TS values and are assumed. The FSAR gives 43 strings of 4 detectors (172), but one figure label reads "171 LPRMS"; the model uses 172. Panel titles added to the shell; P835 and the radiation/RWCU/PPC groups are populated from photos, with placeholder positions. 633/633 tests pass.
- **2026-12-16 (control room remodel)**: Room rebuilt from the user's 1981 floor plan (Elev. 501 ft) at an assumed 14 px/ft. Horseshoe P601/P602/P603/P840/P820/P800, cabinet rows, columns and C91 workstations generated parametrically in Blender (`tools/blender/build_mcr.py`) and exported as GLB with smooth-by-angle normals. Equipment library modelled from the user's equipment photos. Boards dressed with untagged hardware in outlined sections; tagged components keep pick bodies and label plates. 658/658 tests pass. Details and assumptions in `docs/cgs_design_data.md` §38.
- **2026-12-16 (equipment library + P603)**: Equipment rebuilt one item at a time, Terra style. There are 22 items, each with a Blender generator, a `.blend`, its own `.tscn` and a script (`mcr/equipment/`). P603 is rebuilt piece by piece from photos 08-34-28, 08-34-31, 08-34-41, 08-56-44 and 09-00-20 (`mcr/panels/p603/`). The floor-plan scale is corrected to 20 px/ft using the 144 mm DX1000 as the reference. Other boards still use the generic shell. 686/686 tests pass. See `docs/cgs_design_data.md` §39.
- **2026-12-16 (pistol grip, curved meters, human scale)**: Pistol-grip switch rebuilt from the AR-EX photos: round post, rounded grip block with a gusset, steel collar and white pointer ring, domed slotted screws on a textured base. The edgewise meter front is now an arc (R 170 mm, 30 mm proud) with the pointer swinging on its pivot; bold numerals and a wider pointer gap as in photo 08-56-44. Player eye height raised from 1.4 m to 1.65 m (1.78 m operator), checked with a scale figure against the operator photos. The equipment preview gained `--elev/--tz/--fov`. Tests 686/686.
- **2026-12-16 (P603 photo match, 08-34-31)**: Fitted a distorted pinhole camera to the wide P603 photo and rendered from it. Traced the demarcation lines and moved items to their back-projected positions. Added the bypass joystick, status display, SDV test-switch guard and RFW hand station. Paint, lighting, the full-core display, rod select buttons, DX screens and the desk lip all matched to the photo (design doc §41). Tests 686/686.
- **2026-12-16 (P603 in-game check)**: Fixed full-core display modules sticking out of the octagon. DX1000 keypad and lower front re-measured. Annunciator boxes rebuilt (flat box, rimmed windows, nameplate on the border). Status displays levelled. The board is offset 0.18 m from the full-core display (08-34-41 camera fit), and its right end is now modelled: status displays, meter groups, a fifth DX1000, the M/A station, amber lamps and resets. Tests 686/686.

