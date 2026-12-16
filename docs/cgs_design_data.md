# CGS Design Data (extracted from FSAR, Amendment 67)

Source: `/home/lemion/Nuclear_Docs/CGS_FSAR/chapters/`. Every value below cites the FSAR file it came from. Items marked **UNVERIFIED** were in `plan.md` but could not be found in the FSAR text and must not be used as ground truth until confirmed.

## 1. Plant Ratings

| Parameter | Value | Source |
| :--- | :--- | :--- |
| Authorized maximum rated thermal power | **3544 MWt** | `1.1_INTRODUCTION.md`, `4.3_NUCLEAR_DESIGN.md` (Neutronic Design Values table) |
| ECCS design-basis power | 3468 MWt | `1.3_COMPARISON_TABLES.md` (Table 1.3-2, thermal & hydraulic design) |
| Pre-uprate basis (historical) | 3486 MWt | `5.1_Summary_Description.md` note 2 |
| Design power limit (incl. margin, as stated in 1.1) | 3629 MWt | `1.1_INTRODUCTION.md` |
| Turbine generator rating | 1,230,000 kVA @ 0.975 PF, 25 kV, 60 Hz, 1800 rpm | `8.2_OFFSITE_POWER_SYSTEM.md`, `10.2_TURBINE_GENERATOR.md` |
| Gross electrical output | ~1230 MWe (from 1.1 text) | `1.1_INTRODUCTION.md` (text partly garbled in source; confirm before use) |
| Net electrical output | ~1190 MWe | `1.1_INTRODUCTION.md` (text partly garbled in source) |
| Rated steam flow | 10.477 × 10⁶ lb/hr | `1.3_COMPARISON_TABLES.md` |
| Rated core coolant flow | 108.5 × 10⁶ lb/hr | `1.3_COMPARISON_TABLES.md`, `4.3_NUCLEAR_DESIGN.md` |
| Core inlet enthalpy | 528.5 Btu/lb | `4.3_NUCLEAR_DESIGN.md` |
| Reactor dome pressure (nominal) | 1035 psia (`4.3`), 1020 psia steam dome (`1.3`) | see both files |
| Generator speed | 1800 rpm | `10.2_TURBINE_GENERATOR.md` |

**Conflict with `plan.md`**: `plan.md` Phase 6 says 100% = **3,486 MWt** and Phase 3 says gross ~**1,207 MWe**. The FSAR states the current licensed rating is **3544 MWt**; 3486 MWt is the historical pre-uprate basis. `plan.md` has been corrected to 3544 MWt. The gross MWe figure should be confirmed against `1.1` before use (its text is garbled in the source; the generator rating of 1230 MVA is clear).

## 2. Core Geometry & Fuel

| Parameter | Value | Source |
| :--- | :--- | :--- |
| Fuel assemblies | **764** | `4.3_NUCLEAR_DESIGN.md`, `1.3_COMPARISON_TABLES.md` |
| Fuel assembly pitch | **6.00 in.** | `4.3_NUCLEAR_DESIGN.md` |
| Control rods (blades) | **185** | `4.6_FUNCTIONAL_DESIGN_OF_REACTIVITY_CONTROL_SYSTEMS.md` |
| Control blade absorber | B₄C, total blade span 9.75 in., blade thickness 0.260 in. | `4.3_NUCLEAR_DESIGN.md` |
| Recirculation loops | **2 external loops** | `1.2_GENERAL_PLANT_DESCRIPTION.md` |

**UNVERIFIED (not found in FSAR text)**: `plan.md` states "12.0 in pitch" for the control cell — the FSAR gives 6.00 in as the fuel assembly pitch; confirm before use. The count of **20 jet pumps** and **43 LPRM strings** / **4 SRM / 8 IRM** could not be confirmed by search (the search hit neither a count nor a tag list) and must be checked in `4.4`, `7.6`, and `1.2` before being encoded.

## 3. Reactor Vessel Water Levels

Elevation datum 0.00 in. = vessel reference (`5.3_REACTOR_VESSEL.md`, Figure page 115).

| Level | Elevation (in.) | Meaning | Source |
| :--- | :--- | :--- | :--- |
| L8 | 582.0 | High water level trip (function per `5.2`/`7.2`) | `5.3` |
| L7 | 568.0 | High water level steam line alarm | `5.3` |
| — | 563.55 | Normal water level | `5.3` |
| L4 | 559.0 | Feedwater low water level alarm | `5.3` |
| L3 | 540.5 | Low water level **scram** | `5.3`, `7.2_REACTOR_PROTECTION_TRIP_SYSTEM.md` Table 7.2-1 |
| L2 | 477.5 | Low water level (function per `5.2`/`7.3`) | `5.3` |
| L1 | 398.5 | Low water level, top of active fuel | `5.3` |
| — | 366.31 | Top of the active fuel zone | `5.3` |
| — | 216.31 | Bottom of active fuel zone | `5.3` |
| — | 181.0 | Recirc outlet nozzle | `5.3` |
| — | 172.5 | Recirc inlet nozzle | `5.3` |

## 4. Reactor Protection System (RPS) Instrument Set

Source: `7.2_REACTOR_PROTECTION_TRIP_SYSTEM.md`, Table 7.2-1. Each instrument has 4 channels (A–D).

| Function | Instrument tag | Type |
| :--- | :--- | :--- |
| Reactor vessel high pressure scram | `MS-PS-23A-D` (B22-N023A-D) | Pressure switch |
| Drywell high pressure scram | `RPS-PS-2A-D` (C72-N002A-D) | Pressure switch |
| Reactor vessel low water level (level 3) scram | `MS-LIS-24A-D` (B22-N024A-D) | Level switch |
| Scram discharge volume high water level | `CRD-LT-12A-D` / `CRD-LIS-601A-D` / `CRD-LT-13A-D` / `CRD-LS-613-A-D` | Level transmitter / switch |
| Turbine throttle valve closure | `RPS-POS-33T/1A-4A`, `RPS-POS-33T/1B-4B` | Position switch |
| Turbine governor valve fast closure | `RPS-PS-5A-D` (C72-N005A-D) | Pressure switch |
| Main steam isolation valve closure | `MS-V-22 A-D`, `MS-V-28 A-D` | Position switch |
| Neutron monitoring | IRM, APRM, OPRM | — |

**Trip setpoint values** (numeric psig/in. thresholds for each tag) are **not yet extracted**; they are in Ch. 7.2 Technical Specifications/Table 7.2-1 continuation and Ch. 7.2 setpoint tables and must be transcribed from the source before the trip logic is implemented. Do not invent them.

## 5. Electrical Distribution

Source: `8.3_ONSITE_POWER_SYSTEMS.md`, `8.2_OFFSITE_POWER_SYSTEM.md`.

| Equipment | FSAR tag | Notes |
| :--- | :--- | :--- |
| Class 1E 4.16 kV Division 1 bus | `SM-7` | Supplies Div 1 ESF loads and CRD pump `CRD-P-1A` |
| Class 1E 4.16 kV Division 2 bus | `SM-8` | Div 2 ESF loads |
| Class 1E 4.16 kV Division 3 bus | `SM-4`? | Div 3 (HPCS) — tag to be confirmed; `SM-4` is the non-1E normal switchgear bus in `8.3` |
| Non-Class 1E 4.16 kV subbus | `SM-75`, `SM-85`, `SM-72`, `SM-82` | **Feeders/subbuses, not Class 1E buses**. `plan.md` listed `SM-85` as a bus — the FSAR shows it as a subbus/feeder breaker (`8-85/1`). |
| Standby diesel generators | Div 1, Div 2 DGs; Div 3 DG | Tags `DG-1`, `DG-2`, `DG-3` appear in `8.3` and `17.2` |
| Undervoltage (2nd level) | 89.4% of nominal, sustained ~8 s | `8.3` |
| Primary UV trip | 3.5 s timer | `8.3` |
| Turbine generator breaker rating | 1,230 MVA | `8.2` |

## 6. Turbine-Generator

| Parameter | Value | Source |
| :--- | :--- | :--- |
| Turbine layout | Tandem-compound: 1 double-flow HP + 3 double-flow LP | `10.2_TURBINE_GENERATOR.md` |
| Speed | 1800 rpm | `10.2` |
| Last-stage blade length | 47 in. | `10.2` |
| Generator | 25 kV, 60 Hz, 1,230,000 kVA, 0.975 PF, water-cooled stator, H₂-cooled rotor | `10.2`, `8.2` |

## 7. Sources Not Yet Extracted (open Phase 0 work)

- Ch. 7.2/7.3 trip and actuation **numeric** setpoints (Table 7.2-1 continuation, Table 7.3-x)
- Ch. 15 transient definitions (Phase 6)
- Ch. 10.3/10.4 feedwater, condensate, condenser ratings (Phase 3)
- Ch. 6 ECCS pump flow/head (Phase 3)

## 8. Core Neutronics Calibration Targets (for the synthetic 2-group library)

No lattice-physics 2-group library for CGS or any BWR/5 was found (web search 2026-12-16; the NRC cross-section report ML13204A296 returned HTTP 403, not read). The core library will therefore be **synthetic and calibrated to the FSAR targets below**. These are not lattice-accurate.

| Target | Value | Source |
| :--- | :--- | :--- |
| Cold shutdown margin, highest-worth rod out | ≥ 0.38 % Δk/k (analytic) / ≥ 0.28 % (test) | `4.6_FUNCTIONAL_DESIGN_OF_REACTIVITY_CONTROL_SYSTEMS.md` (Tech Spec text) |
| Core average rated void fraction | 41.24 % (rated, steady state) / 41.32 % (nominal) / 43.1 % | `15.0_GENERAL.md` Table 15.0-2 item 18 |
| Initial core average void (transient case) | 41.8 % | `15.8_ANTICIPATED_TRANSIENTS_WITHOUT_SCRAM.md` table |
| Doppler coefficient (nominal, EOC-1) | 0.311 ¢/°F (nominal); 0.227 (EOC-1) | `15.0_GENERAL.md` Table 15.0-2 item 16 |
| Doppler coefficient (ATWS case) | −0.31087 %/°F | `15.8_ANTICIPATED_TRANSIENTS_WITHOUT_SCRAM.md` table |
| Void reactivity coefficient (nominal, EOC-1) | 7.48 ¢/% (rated, nominal) | `15.0_GENERAL.md` Table 15.0-2 item 17 |
| Void reactivity coefficient (ATWS case) | −12.937 ¢/% | `15.8_ANTICIPATED_TRANSIENTS_WITHOUT_SCRAM.md` table |
| Rated thermal power used in analysis | 3486 MWt (analysis rated), 3544 MWt (licensed uprated) | `15.0_GENERAL.md` Table 15.0-2 item 1; `4.3_NUCLEAR_DESIGN.md` |
| Core flow (rated) | 108.5 × 10⁶ lb/hr | `15.0_GENERAL.md` item 3 |

**Conflicts to resolve before calibrating:** the void coefficient differs in sign and magnitude between §15.0 (+7.48 ¢/%) and §15.8 (−12.937 ¢/%), and the Doppler units differ (¢/°F vs %/°F). These come from different analysis cases and must not be averaged. The calibration will pick one case explicitly, and that choice will be written here.

### 8.1 Calibration case selected (user decision, 2026-12-16)

The synthetic core library is calibrated to the **FSAR §15.0 nominal case** (Table 15.0-2, `15.0_GENERAL.md`):
- Doppler coefficient: 0.311 ¢/°F (nominal)
- Void reactivity coefficient: 7.48 ¢/% (rated value as shown in the table)
- Core average void fraction: 41.32 % (nominal), 41.24 % (rated)

The §15.8 ATWS values (void −12.937 ¢/%, Doppler −0.31087 %/°F, Table 15.8-1) are **not** used for calibration: they belong to the ATWS analysis, which is outside the normal-operation target.

### 8.2 Synthetic two-group library (implemented: `sim/neutronics/bwr_synthetic_xs.gd`)

**Status: synthetic, not lattice-accurate.** Calibrated to §8.1 targets and verified in `tests/test_neutronics.gd`:
- Void coefficient (FSAR 15.0, −7.48 ¢/%) reproduced to 1e-6
- Doppler coefficient (FSAR 15.0, −0.311 ¢/°F) reproduced to 1e-6
- Reflective slab (infinite medium) solved with `KEigenSolver1D` recovers the analytic k∞ to 1e-7

**Derived constants:** N1 = 0.033987 /cm, N2_ref = 0.010462 /cm, C_F = 0.55765 (void factor on thermal fission), dk/dT = −3.6387e-5 per K, dk/dα = −0.04862 per unit α.

**Assumptions not in the FSAR** (each a free choice that calibration does not determine):
- β_eff = 0.0065, used for the ¢-to-Δk conversion (the FSAR gives no delayed-neutron fraction)
- k∞ = 1.20 at the nominal state
- Fast absorption A1 = 0.010/cm, downscatter S12 = 0.020/cm, thermal absorption A2 = 0.080/cm, D1 = 1.30 cm, D2 = 0.40 cm
- Void enters only through thermal fission (spectrum hardening). Void-dependent moderation is not modeled.

**Consequence of the targets with these structures:** fast fission N1 dominates k∞ (about 1.13 of 1.20), while the thermal share is about 0.067. The Doppler target fixes that split, so it is a feature of the calibration, not evidence about the real core.

**Not yet modeled:** control rods (notch), Xe-135, Sm-149, soluble boron, moderator temperature, and the 764-bundle radial map. These are the next steps in Phase 1.

### 8.3 Absorber and poison terms (assumed, implemented in `bwr_synthetic_xs.gd`)

No numeric rod worth, xenon worth, or samarium worth could be extracted from the FSAR text, so these are assumptions:
- Control rod: ROD_A1 = 0.05, ROD_A2 = 0.40 per unit rod-in fraction
- Xenon-135: XE_A2 = 0.02 per unit normalized concentration
- Samarium-149: SM_A2 = 0.005 per unit normalized concentration
- Soluble boron: BORON_A2 = 0.001 per unit normalized concentration

Tested: each term lowers k∞, deeper insertion lowers it further, defaults are neutral, and the 1-D solver recovers the analytic k∞ with all terms active.

Still not modeled: moderator temperature, the 764-bundle radial map, and the spatial rod-pattern coupling.

### 8.4 Radial core model and nominal criticality (implemented: `sim/neutronics/core_radial_xy.gd`)

- **Geometry:** 764 assemblies on a 31 × 31 grid at 6.00 in (15.24 cm) pitch. Equivalent diameter 187.1 in, consistent with 764 assemblies at 6.00 in pitch (FSAR 1.3).
- **Approximation:** the assemblies are the 764 grid points nearest the centre. The FSAR loading map was not read, so the true outline is not reproduced.
- **Active height:** 150 in (FSAR 1.3). Axial buckling 6.8e-5 /cm² is applied to the fuel removal.
- **Result at the synthetic nominal state with no rods, Xe, or Sm:** keff = 1.19186 (converged, ~900 outer iterations; the dominance ratio is close to 1).
- **Calibrated critical rod insertion:** average rod-in fraction 0.10010, with ASSUMED Xe = 0.5 and Sm = 0.3. The nominal radial core is critical at that point (keff 1.000 ± 2e-3), which is the physical requirement that a BWR be critical at rated power.
- **Rod worth scale:** all rods in gives keff = 0.43. This follows from the assumed absorber coefficients (section 8.3) and is not checked against FSAR rod worth.
- **Not modeled:** axial dependence, the actual rod pattern (185 cells), and moderator temperature.

### 9. Boiling channel (implemented: `sim/thermal_hydraulics/boiling_channel_1d.gd`)

Inputs from the FSAR: core flow 108.5 Mlb/hr, core inlet enthalpy 528.5 Btu/lb, dome pressure 1020 psig, active height 150 in, equivalent core diameter 187.1 in (`1.3_COMPARISON_TABLES.md`, `15.0_GENERAL.md` Table 15.0-2, `4.3_NUCLEAR_DESIGN.md`). Power 3544 MWt, sine axial shape (assumed).

**Result:** the core-average void is **35.6 %** at the standard distribution parameter C0 = 1.13, against the FSAR target of **41.32 %** (§15.0 Table 15.0-2, item 18).

**Unresolved gap:** the FSAR value is reproduced only at C0 = 0.966, which is below the usual 1.0–1.2 range for BWR channels. The likely causes are the axial power shape, bypass and channel flow split, and the FSAR void definition (its analysis is not a 1-D channel). None of these is checked. The model is kept at C0 = 1.13 until the gap is resolved.

**Saturation:** verified against the installed `iapws` package to 1e-6 (Tsat, hf, hg at 7.134 MPa).

### 10. Fuel rod and fuel design data (`sim/thermal_hydraulics/fuel_rod_thermal.gd`)

- **Current design: GNF2, 10 × 10 array, 92 fuel rods and 2 large water rods per assembly** (`4.1_*`, `4.2_*`, FSAR text). Rod dimensions are **not** in the FSAR text.
- **Legacy design in the comparison table** (`1.3_COMPARISON_TABLES.md`, first column = CGS, but it describes an 8 × 8 array with 62 rods): pellet diameter 0.410 in, clad OD 0.483 in, clad wall 0.032 in, radial pellet-to-clad gap 0.0045 in, UO₂ at 95 % theoretical density. The model uses these legacy dimensions until GNF2 data is supplied.
- **Average LHGR** at rated: 4.18 kW/ft = 13.71 kW/m (`4.4_THERMAL_HYDRAULIC_DESIGN.md`). Core average power density 52.4 kW/L and average LHGR together reproduce the 3544 MWt core volume (67.6 m³ from 187.1 in × 150 in).
- **Assumed (not FSAR):** UO₂ conductivity (Martin 1988 correlation, scaled to 95 % TD), Zircaloy conductivity 13 W/(m K), gap conductance 5000 W/(m² K), coolant film 40000 W/(m² K).
- **Checks (tests only):** energy balance in the pellet, ordering of temperatures, rise of centreline with power, and a plausible centreline near 13.7 kW/m. No measured centreline temperature was available to validate against.

### 11. Reactor pressure vessel, lumped (implemented: `sim/thermal_hydraulics/rpv_lumped.gd`)

- **FSAR inputs:** inside diameter with clad 251 in (`5.3_REACTOR_VESSEL.md`, `1.3`), normal water level 563.55 in and the level definitions L1–L8 (`5.3`), rated power 3544 MWt, feedwater 426 °F (`15.0` Table 15.0-2), dome 1020 psig (`15.0`).
- **Assumed (not FSAR):** total vessel height above datum 21.0 m, used only for the steam-dome volume. The model uses a single saturated volume, with no internal structures and no separate downcomer.
- **Checks passed:** feedwater enthalpy at 426 °F near 940 kJ/kg; the heat-balance steam flow at 3544 MWt is within 5 % of the FSAR analysis value (15.73 Mlb/hr at 3629 MWt, scaled); the balanced rated state is stationary; a 2 % steam-flow reduction raises pressure and level.
- **Not modelled:** the separate steam dome and downcomer, two-phase level swell detail, and the L1–L8 trip logic (that belongs with the RPS).

### 12. Reactor recirculation (implemented: `sim/thermal_hydraulics/recirc_model.gd`)
- Rated core flow 108.5 Mlb/hr (FSAR 15.0 Table 15.0-2, item 3). Jet pump ratio M = 2.36 / 2.41 / 2.39 (FSAR 15.0, item 21).
- Drive flow ≈ 22.4 Mlb/hr at rated (derived from the core flow and M = 2.39), about 60,000 gpm on the total drive-flow meter (photo scale 0–110 x 1000 gpm).
- Assumed (not FSAR): natural circulation at zero speed is 30 % of rated core flow; water density 740 kg/m³ at 7.1 MPa.

### 13. Control rod scram (implemented: `sim/control/crd_scram.gd`)
- FSAR 4.6 Tech Spec scram insertion row: positions 45, 39, 25, 5 with times 0.528, 0.866, 1.917, 3.437 s. The pairing is not clear from the text: the times fall as the position number rises. The model does not interpolate this table. It uses constant-speed travel to full insertion in 3.437 s (the largest tabulated time), which satisfies the plan's "< 7 s" limit.
- Open item: confirm the table pairing against the original Tech Spec before using the time profile in transients.

### 14. Neutron monitoring trips (implemented: `sim/safety/nms_logic.gd`)
- FSAR 7.2: APRM fast trip 15 % power in STARTUP; turbine trip / load-rejection bypass below 29.5 % power; 2-out-of-4 voting for APRM upscale and inoperative trips.
- FSAR 15.0 Table 15.0-2 item 30: APRM thermal trip analysis setpoint (117 × 1.041) = 121.8 % NBR at 100 % core flow.
- Assumed: flow-bias slope 0.66 %/% flow, with the intercept chosen to give 121.8 % at 100 % flow. Technical Specification allowable values are not in the FSAR text.

### 15. RPS and ECCS initiation (implemented: `sim/safety/rps_logic.gd`, `sim/safety/eccs_logic.gd`)
- RPS: RPV low water level 3 scram at 540.5 in (FSAR 5.3, 7.2); RPV high pressure scram at 1086 psig (FSAR 15.0, Table 15.0-2 item 28, CGS column).
- ECCS: HPCS starts at L2 (477.5 in) and stops at L8 (582.0 in) (FSAR 5.3 levels). ADS: seven relief valves (FSAR 7.3).
- Not extracted from the FSAR text (inputs only): drywell high pressure scram, scram discharge volume level setpoint, ADS timer, RCIC and LPCS/LPCI initiation pressure. The FSAR 5.4 RCIC text gives level 1 and drywell pressure 2.0 psig, but the level reference is ambiguous.

### 16. Class 1E 4.16 kV bus undervoltage (implemented: `sim/electrical/bus_logic.gd`)
- FSAR 8.3: primary undervoltage 3.5 s for Divisions 1 and 2 (transfer to backup and load shed); second-level degraded voltage about 89.4 % of nominal for about 8 s (DG start and shed); Division 3 primary undervoltage 2 s.
- Nominal 4160 V (4.16 kV class). Load sequencing timers are not modelled.

### 17. Balance of plant basics (implemented: `sim/bop/bop_balance.gd`)
- Generator 1,230 MVA at 0.975 PF (FSAR 8.2). The "Gross output (MWe)" line in FSAR 10.2 reads "1,230,000", which looks like a kVA value rather than MWe. The model uses 1230 MVA, which gives about 1199 MW electrical and a gross efficiency of about 33.8 % at 3544 MWt.
- Three condensate pumps and three condensate booster pumps, each one-third capacity (FSAR 10.4).
- Turbine 1800 rpm, tandem compound (FSAR 10.2).
- Open: the number and type of reactor feed pumps (plan says two TDRFPs) is not confirmed in the text I read.

### 18. Reactor mode switch (implemented: `sim/safety/mode_switch.gd`)
- SHUTDOWN, REFUEL, STARTUP, RUN (FSAR 7.2). IRM upscale and inoperative trips are effective in REFUEL and STARTUP. APRM 15 % fast trip is active in STARTUP. SDV high-level trip bypass requires SHUTDOWN or REFUEL.

### 19. Containment (open)
- FSAR 6.2 containment table (`6.2_CONTAINMENT_SYSTEMS.md`): net free volume 200,540 ft³ (drywell, with vents) and 144,184 ft³; suppression chamber free volume minimum 142,500 ft³ and 112,197 ft³; pool cross-section 5,770 ft²; suppression pool water 639 x 10⁶ and 629 x 10⁶ (units as printed). The two columns are not labelled in the text read, so the CGS column is not confirmed. No containment thermal model is built yet.

### 20. Visual check procedure (Phase 4)
- Headless Godot cannot render. Visual checks use the virtual framebuffer: `xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-method gl_compatibility -- --screenshot=<png>`.
- `docs/visual/mcr_p602_placeholder.png` is the first check. It shows the placeholder benchboard at the P602 bookmark, with flat geometry and no meters or labels yet.

### 21. Visual inspection, populated room (2026-12-16)
- `docs/visual/mcr_populated_p602.png`: the benchboards P601 (left), P602 (centre), P603 (right), and the P800 board behind them, with component blocks coloured by kind and tag labels.
- Findings: the tag labels are too small to read from the default camera distance, so hover text and bookmark zoom are needed to read them. P835 is outside this view. The shell has no walls, floor, or ceiling yet, and only one directional light.
- The geometry is placeholder: panel positions are not from FSAR, and component sizes are not from the photos.

### 22. Visual inspection, room v2 (floor, walls, lights; per-view screenshots)
- `docs/visual/room_view_P602.png` and `docs/visual/room_view_P835.png`: floor, back wall, ceiling, and three omni lights are present. The ceiling lights glare, so the light energy needs reducing. The panel tags are still too small to read at the default distance.
- Photo-only groups (turbine/BOP, radiation monitors, RWCU/drain, workstations) sit on placeholder walls, outside the H13 panel list.
- Screenshot command: `xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-method gl_compatibility -- --view=<P601|P602|P603|P800|P835> --screenshot=<png>`.

### 23. Visual inspection, room v3 (closer bookmark view, larger tags, lower light energy)
- `docs/visual/room_view_P602_close.png`: camera 2.2 m from the bookmark; tag labels are legible for short tags (e.g. BUS SM-7, BUS SM-8). Long tags still overlap, so they need truncation or hover text.
- Light energy reduced to 0.5. The light fittings are still visible as bright points on the ceiling, which is expected for fittings.

### 24. Long tags and hover (room v4)
- On-panel labels are truncated to 14 characters with a "~" marker. The full tag and description appear on hover (`mcr/player/hover_picker.gd`, a physics raycast from the camera through the mouse position; text from `TagRegistry`).
- `docs/visual/room_view_P602_truncated.png`: rendered check of the truncated labels.
- Hover is not exercised headless; it needs an interactive run with a mouse.

### 25. Initial conditions and transient catalogue (Phase 6 start)
- `sim/malfunctions/ic_presets.gd`: IC-01 to IC-05. Only IC-05 uses FSAR values (3544 MWt, 1020 psig). Others are plan values with assumptions noted. IC-05 is tested as critical in the radial core model.
- `sim/malfunctions/sim_clock.gd`: pause, 1x, 2x, 5x, 10x.
- `sim/malfunctions/transient_catalog.gd`: 13 FSAR Chapter 15 events mapped to section numbers (§15.2.3 turbine trip, §15.2.4 MSIV closure, §15.2.7 loss of feedwater, §15.2.6 loss of AC power, §15.3.1 pump trip, §15.3.3 pump seizure, §15.4.9 rod drop, §15.4.2 rod withdrawal, §15.6.5 LOCA spectrum, §15.8 ATWS). Each section heading is checked against its file in tests.

### 26. Plant kernel, first coupled transient (implemented: `sim/plant_kernel.gd`)
- Point kinetics (six delayed-neutron groups with the FSAR-free β set used in the kinetics tests), reactivity from the synthetic library relative to the calibrated IC-05 state, control rod travel from `CrdScram`, RPS trips from `RpsLogic`, and the lumped RPV from `RpvLumped`.
- Steady state at rated holds within 1 % over 3 s. A manual scram drops neutron power to under 1 % within 0.5 s and under 0.3 % by 3 s. Decay heat (Way-Wigner 0.066 t^-0.2, assumed) keeps thermal power above 2 % at 10 s.
- Reactivity with all rods in is about -1.35 (k ≈ 0.43). It comes from the assumed absorber coefficients (section 8.3), so the scram magnitude is a placeholder, not a calibrated value.
- Not modelled: spatial power shape, void distribution from the channel model, feedwater control, and the level trips (L3 trip is wired but not tested in a transient).
- Loss of feedwater (feedwater set to zero, `fw_fraction = 0`): the RPV falls to the L3 scram level (540.5 in) and the RPS scram fires on `RPV_LOW_LEVEL_3`. Tested to occur within 300 s with the level near L3 at scram. The elapsed time is not compared with any FSAR value.

### 27. Turbine trip against FSAR 15.2.3 (validation, NOT matched)
- FSAR 15.2.3.3.3: turbine trip with bypass peaks at 138 % neutron flux (stop valve scram and RPT limit the rise); with bypass failure it peaks at 308 %. FSAR 15.2.2 and 15.2.3 give dome pressure peaks of 1136 to 1244 psig for the bypass-failure cases.
- This model (`trip_turbine` in `sim/plant_kernel.gd`, bypass capacity 22.7 % NBR from FSAR Table 15.0-2 item 8): peak neutron power 1.00 (no rise), peak dome 1035 psig (bypass) and 1038 psig (no bypass). The mismatch is structural: no void collapse from the pressure rise, and an instantaneous scram. Relief valves are not modelled.
- Not tuned to the FSAR. The real validation needs void-pressure feedback and a stop-valve scram delay.

### 28. Void coupling in the plant kernel (fixed)
- Earlier the kernel set void as a function of power only, so the boiling channel was never used. It now takes void from a precomputed table of the drift-flux channel model over power (0–1.2) and core flow (0.4–1.0), with bilinear interpolation (`void_fraction` in `sim/plant_kernel.gd`).
- Results: nominal void 35.7 % (FSAR 41.3 %, the C0 gap in section 9 is still open). At 60 % flow the void is 45.7 %. Lower power gives positive reactivity, which is the expected BWR behaviour with a negative void coefficient.
- Test: reducing core flow to 80 % lowers power within 8 s.
- Still missing: pressure dependence of void. That is the mechanism behind the FSAR turbine-trip flux spike (section 27), so the turbine-trip mismatch is still open.

### 29. Tuning to the OpenMC reduced-core reference (openlwr-bench)
- Source: `~/Documents/openlwr-bench/report/nums.tex` and `out/ref_scram.json`. The reference is a reduced-core model (2×2 GE-like 10×10 rod cell and a 19×19 pin-explicit core). The report states it is not the Columbia loading. It is the only OpenMC reference available, and the user identified it as a reduced-size Columbia model.
- **Tuned:** ROD_A1 = 0.0082 and ROD_A2 = 0.0656 (scale 0.164 on the previous assumed values). Total rod worth at the nominal state is now 0.2307 Δk (23,070 pcm), matching the OpenMC all-185-rods worth.
- **Consequence:** the critical rod insertion for the radial core moved from 0.100 to **0.610** (about 61 % average insertion at rated, with the assumed Xe 0.5 and Sm 0.3). This is a real consequence of the reference's excess reactivity, not a physical result. Xenon and samarium are still assumed.
- **Scram comparison** (kernel vs OpenMC): 10 % power at 2.03 s vs 1.9 s (matched, tested). **50 % power is not matched**: 0.53 s vs 1.2 s, so the kernel's prompt drop is too fast. 1 % at 29 s vs 3.1 s; 10 s power 2.3 % vs 0.4 %. The **tail is not matched**. The kernel's void feedback (power falls, void falls, reactivity rises) and the assumed Λ are candidate causes; not yet tested.
- Not tuned: β (kernel uses the set in the kinetics tests, 0.0065; OpenMC gives 0.006582), the void and Doppler coefficients (FSAR-calibrated), and the single central rod (6,215 pcm in OpenMC; homogeneous model has no single-rod value).

### 30. Pressure-dependent void (added) and turbine trip against FSAR 15.2.3
- The void table now has a pressure dimension (6.0, 7.13, 8.0 MPa) as well as power and flow. The kernel uses dome pressure. Suite: 589/589.
- Turbine trip, kernel peaks: with bypass 1043 psig, no flux rise (peak power 1.00). Without bypass 1061 psig, no flux rise. FSAR 15.2.3: bypass-failure case reaches 308 % flux and about 1244 psig dome pressure.
- The gap is still there. The dominant remaining cause is the instantaneous stop-valve scram: the FSAR's flux spike needs the valve closing time, the 90 %-open scram threshold, and the stop-valve scram delay. Relief valves are still not modelled, which matters for the 1244 psig case.
- Not tuned to the FSAR.

### 31. Stop-valve closure, scram threshold and relief valves (added)
- FSAR inputs: turbine stop valve full-stroke closure 0.1 s (15.2.3); stop-valve scram when valves are 90 % open or less, bypassed below 29.5 % power (7.2, 15.2.3); relief function setpoints 1156 to 1196 psig and safety setpoints 1200 to 1241 psig (15.0 Table 15.0-2 item 19, column not confirmed).
- Model: valve closes linearly over 0.1 s; stop-valve scram at 90 % open; relief flow ramps from 1156 psig to 1241 psig and is ASSUMED to reach rated steam flow at full capacity.
- Results: scram at 0.010 s. Peak dome 1042 psig (bypass) and 1060 psig (no bypass). Peak neutron power 1.00 in both cases. Suite 589/589.
- Still unmatched against FSAR 15.2.3 (308 % flux and about 1244 psig dome for bypass failure). The model is missing the RPS response delay and the rod insertion delay before the scram starts moving the rods (FSAR 15.0 Table 15.0-2 item 26 gives the RPS response delay as "see LCS", value not extracted). Without those delays the power has no chance to rise.

### 32. Control rod scram times: Technical Specification Table 3.1.4-1 (resolved)
- Source: Columbia TS pages for Amendment 194 (NRC ADAMS ML052730023, page 3.1.4-3; cover letter ML051600123). Downloaded through the headed browser, text extracted with pdftotext.
- Table 3.1.4-1, maximum scram time from fully withdrawn (reactor steam dome > 800 psig): notch 45 = 0.430 s, notch 39 = 0.868 s, notch 25 = 1.936 s, notch 5 = 3.497 s. The notch position is the rod position, which resolves the pairing question from section 13.
- Notch 00 is not tabulated. Extrapolated with the 25-to-5 slope: about 3.89 s. Linear between points (`sim/control/crd_scram.gd`).
- These are limits. Rods may be faster, so the model is conservative. The FSAR 4.6 table (0.528 / 0.866 / 1.917 / 3.437 s) is an earlier table and disagrees; the TS values are used.
- Effect on the kernel scram curve: 50 % at 0.59 s, 10 % at 2.25 s (OpenMC 1.2 s and 1.9 s). The 10 % point moved away from OpenMC, so the earlier match was a coincidence of the old placeholder. Tail still mismatched (1 % at 29 s vs 3.1 s).

### 33. Scram physics round (K_REF, scram delay, rod motion check)
- **K_REF** lowered from 1.20 to 1.0779 (assumption). The radial core is now critical at about 20 % rod insertion (keff 1.0006), not 61 %. Cause: the old reference excess reactivity was too high for the rod worth from OpenMC. Calibrated rod position in tests and code updated to 0.200. Suite 594/594.
- **Scram delay:** rods start moving 1.1 s after the scram (midpoint of the 1.0–1.2 s header-vent delay in the OpenMC reference, `openlwr-bench/report/main.tex` "Common rod motion"). Rod travel then follows the Tech Spec profile.
- **Scram curve** (kernel vs OpenMC reference):
  - Tech Spec rod motion: 50 % at 1.45 s (OpenMC 1.2), 10 % at 2.31 s (1.9), 1 % at 9.5 s (3.1).
  - OpenMC's rod motion (16 notch/s from notch 30 after the delay): 50 % at 1.12 s, 10 % at 1.40 s, 1 % at 9.1 s.
  - Rod speed does not explain the tail. The 1 % point is about 9 s in both cases against 3.1 s in OpenMC. Remaining candidates are the delayed-neutron set, the generation time, and the reactivity at full insertion. Not tested.
- **Turbine trip** (FSAR 15.2.3) now shows a flux rise: peak power 1.024 with bypass and 1.030 without. Peak dome 1061 and 1077 psig. FSAR: 138 % and 308 %, and about 1244 psig for the bypass-failure case. Still far short, but the scram delay is now in the model.
- **Tail diagnosis:** neither the delayed-neutron fractions (OpenMC set substituted, tail unchanged at 1 % = 9.5 s) nor the rod motion (OpenMC motion, 1 % = 9.1 s) explains it. The kernel's end-of-scram reactivity from the critical position is −0.228 Δk. The OpenMC reference's shutdown k of 0.9303 implies a much shallower end-of-scram reactivity, and its report says its rod worth saturates after about 15 notches, whereas the homogeneous absorber here is close to linear in insertion. So the tail mismatch is a rod-worth shape difference. A single scale on the absorber cannot match both the total worth and the shape. Not fixed; would need a spatial or saturating rod-worth model.
- **Rod worth shape scan** (`scripts`-level scratch experiment, same total worth 0.2307 Δk, kept linear in the model): saturating shapes make the 1 % tail worse (1 % at 15 s for a = 2, 26 s for a = 4). Convex shapes (a = −1, −2) improve the 1 % tail (8.5 s, 7.8 s) but push 50 % to 1.56 s and 1.74 s and 10 % to 2.55 s and 2.84 s. No single shape matches all three OpenMC points (1.2, 1.9, 3.1 s). Linear (current model) is the best overall match. Residual mismatch is structural.

### 34. Containment: lumped suppression pool (added, `sim/safety/containment_lumped.gd`)
- FSAR 6.2 (`6.2_CONTAINMENT_SYSTEMS.md`): the table's first column is the drywell and the second is the suppression chamber (design-temperature row 340 / 275 °F). Drywell net free volume 200,540 ft³ (with vents); suppression chamber free volume 144,184 ft³; pool cross-section 5,770 ft². The 2nd column was not previously settled, and is now.
- Assumed (not FSAR): pool water depth 6.5 m. The FSAR text does not give the pool water depth or total volume in a usable form (the table's water-volume row has footnotes but no clear number).
- Model: all steam released to the pool condenses there, heating the pool. Drywell pressure equals the pool saturation pressure. Tested for volumes, pool heating, and saturation pressure. Suite 599/599.
- Not yet coupled to the plant kernel (steam release from the RPV, vent path, and air partial pressure are not modelled).
- **Relief discharge to pool (added):** relief-valve steam from the kernel heats the suppression pool through `ContainmentLumped.step_pool`. The turbine trip without bypass peaks at about 1077 psig, below the 1156 psig lowest relief setpoint, so the valves do not open there and the pool does not warm. The pool path is tested with the dome started at 1200 psig. Suite 600/600.

### 35. MSIV closure against FSAR 15.2.4 (added to the kernel)
- Model: all MSIVs close linearly over 3 s (worst case, FSAR 15.2.4). Steam flow is isolated, including the bypass. Scram at 85 % open (analysis value in FSAR 15.2.4).
- **Scram time matches:** 0.451 s in the model, FSAR 0.45 s.
- **Pressure response does not match:** model dome peaks at 1049 psig, and the relief valves never open (lowest setpoint 1156 psig). FSAR 15.2.4 has the relief valves opening at 3.08 s, and starts from 104.5 % of uprated power. Model peak power is 1.013.
- Likely causes, same family as the turbine trip: no void collapse from the pressure rise, and the model starts at 100 %, not 104.5 %. Not tuned. Suite 603/603.
- **Diagnosis of the MSIV pressure gap:** the FSAR does not give the vessel height or steam-dome volume (only the 251 in inside diameter), so the 21 m total height is an assumption. The lumped vessel puts the reactor heat into the whole saturated inventory, which damps the pressure rise. The scram also removes power 1.1 s after the 0.45 s scram signal. Together these give about 30 psi of rise before the scram takes hold. The FSAR needs about 130 psi in 3 s to reach the relief setpoint. Not fixed: it needs a vessel heat-capacity or steam-volume value that the FSAR text does not give.
- **Quantified:** lowering the vessel level from 14.3 m to 3 m changes the MSIV peak only from 1037 to 1051 psig (lower levels trip L3 at once). Energy check: about 3.5 GW for 1.5 s into about 340 t of water is roughly 3 K, which is about 40 psi at saturation. So the model's 20–40 psi rise is consistent with its heat capacity. The FSAR's roughly 130 psi in 3 s needs either a much smaller effective inventory heat capacity or power staying high until well after the scram. The FSAR does not give the numbers to decide which, so the gap stays open.

### 36. Vessel volumes from FSAR Figure 5.1-2, and RPS response instant (per user instruction)
- **Vessel volumes:** FSAR Figure 5.1-2 (`5.1` source, "Coolant Volumes of the Boiling Water Reactor"): liquid below normal level 14,510 ft³ (lower plenum 4010, core 1990, upper plenum and separators 2290, downcomer 5210, recirculation 1010) and dome above normal level 7160 ft³. The earlier 21 m height assumption is removed. The effective area is now 28.7 m² (from the liquid volume and normal level), and the steam volume is the dome volume plus the area times the distance below normal level. The MSIV peak moves from 1049 to 1053 psig, so the volumes do not explain the pressure gap; the gap is dynamic.
- **RPS response:** assumed instant on relays (user instruction). The kernel delay before rod motion is set to 0. The OpenMC reference used a 1.0–1.2 s header-vent delay, so the scram-curve 10 % point moves to about 1.21 s, against 1.9 s. This deviation is accepted per instruction and recorded. The 50 % point and the tail are also no longer matched by the earlier argument (see section 33).
- Suite passes with the test updated to check current behaviour (10 % point near 1.21 s).

### 37. NMS monitors (LPRM, APRM, IRM, SRM)
- **Sourced (FSAR):** 43 LPRM strings with four detectors each (7.6.1.4.2.2), so 172 detectors. A figure label in 7.6 reads "171 LPRMS"; this is a discrepancy, and the model uses 172. LPRM downscale 2 % and upscale 100 % full scale (Table 7.6-3). APRM averages unbypassed LPRMs; bypassed readings are excluded (7.6.1.4.3.2). 8 IRM channels in two groups of four; each RPS trip logic channel gets two IRMs (7.2). IRM upscale and inoperative trips act only in STARTUP or REFUEL (7.2). Four SRMs with shorting links normally removing the SRM trip (7.2).
- **Assumed (Technical Specifications, not in FSAR text):** IRM upscale trip at 108 % of range; SRM high-high at 1e5 cps; APRM rod block below 3 LPRM inputs. The FSAR (7.6) states the setpoints are in the Technical Specifications.
- **Interpretation:** the IRM scram needs at least one unbypassed upscale trip in each IRM group of four (the FSAR says each trip system needs at least one IRM). This is recorded as an interpretation.
- **Not yet done:** monitors are not wired into the plant kernel; OPRM oscillation detection is not modelled.
- **Panel data:** SRM tags `SRM-LCRM-600A..D` are not used because the FSAR does not support them (plan Phase 0 note). Only the photo-read `SRM-LI-601A/B` tags appear on P603.

### 38. Control room geometry (Blender models and floor-plan layout)

- **Layout source:** the user-supplied WPPSS Hanford No. 2 control room floor plan, Elev. 501 ft (Bechtel, 12-11-81, docket 50-397, aperture card 8202020153-02), saved locally as `references/control_room_floor_plan_elev501.png` (not committed). Positions in `mcr/room/layout.json` are scan pixels traced from it: the horseshoe (P601, P602, P603 on the diagonal, Board A P840, Board B P820, Board C P800), the back-panel cabinet rows, the two building columns, the C91 workstations and the room outline (offices, toilet and kitchen left out).
- **Scale: ASSUMED, 14 px/ft (0.02177 m/px).** The scan has no scale bar. The value fits the duplex cabinet depth (~3.3 ft), the double-door leaf (~3.3 ft) and a P601 length of about 20 ft. The room comes out at about 40 m x 29 m with a 2.29 m benchboard depth. Single-door arcs on the plan suggest a slightly larger scale (about 18-22 px/ft). The hand drawing is not consistent, so all dimensions carry about ±25 %.
- **Benchboard cross-section: ASSUMED from the photos.** Desk front 0.89-0.92 m with a steel nosing, desk sloping 14° to 1.18 m, vertical section to 2.31 m leaning back about 6°. Ceiling 3.7 m. Paint colour #8CC6CB, chosen by eye from the photos because the photos have uneven white balance.
- **Equipment models** (`tools/blender/build_mcr.py` -> `assets/mcr/comp_*.glb`): based on the user's equipment photos (GE CR104 pilot light, GE CR104P pushbutton, GE SB-1 pistol-grip switch, Yokogawa Model 180 edgewise and radial meters, Yokogawa DX1000 recorder). The valve control switch follows the control-room photos (knurled chrome ring, chrome bat handle). The GEMCO 404S catalogue picture was not used, on the user's instruction.
- **Dressing is visual only.** Each board face is filled with untagged annunciator boxes, meters and switch/lamp modules, laid out in outlined sections so the boards look like the photos. These items have no tags, no pick bodies and no plant data. Only the components in `PanelData` are pickable, and every one of them is placed (checked by a test).
- **Placeholders:** P835, the radiation monitors and the RWCU/drain group are not on the 1981 plan. They are mounted on the P687 and P625-P614 cabinet faces near the horseshoe. The turbine/BOP group is on Board B (P820) because photo 2026-05-01-08-29-57-170 shows H13-P820 BOARD B with generator/turbine auxiliaries (medium confidence). Board A (P840) has dressing only.

### 39. Equipment library and P603 rebuilt from the photos; floor-plan scale corrected

- **Equipment is modelled one item at a time**, as Terra Generating Station does. Each item has a generator in `tools/blender/equipment/<name>.py` that saves `mcr/equipment/<name>/<name>.blend`, with named parts at real size (Frame, Scale, Pointer, Handle, Lens, Button and so on). Godot imports the `.blend` directly. Each item has its own `.tscn` and script with tag exports, a PickBody, moving parts, and faces drawn through SubViewports (meter scales, recorder and NUMAC screens, the RWM CRT). There are 22 items so far: edgewise meter, DX1000, NUMAC APRM/RBM display, RWM CRT, four-rod display, reactor mode switch, annunciator tile and box, square, guarded and collared pushbuttons, IRM range switch, full-core display (module and assembly), rod select matrix (button and assembly), CR104 pilot light, square jewel light, CR104P pushbutton, J-handle, SB-1 pistol grip, valve control switch (from the control-room photos, not the GEMCO picture), key lock switch and nameplate.
- **Scale correction.** The 144 mm DX1000 front is a fixed catalogue size. Measured against it in photo 08-34-31 (639 px/m on the P603 vertical), the APRM/RBM displays are 250 × 156 mm, the CRT is 280 × 189 mm, the full-core display is about 0.82 m across (modules on a 23.5 mm pitch), and P603 is 2.45 m along its front. The SRM edgewise meters come out at 162 mm tall, which matches the model. P603 is 161 px on the floor plan, so the plan scale is **20 px/ft (0.01524 m/px)**, not the 14 px/ft assumed in §38. Single-door arcs on the plan then measure 3 ft. The room is now about 28 × 21 m, with boards 1.60 m deep and 2.46 m tall.
- **P603** (`mcr/panels/p603/`): the shell is `tools/blender/panels/p603_shell.py`. It has a desk front at 0.92 m with a stainless nosing, a desk 0.72 m deep, a vertical section 1.36 m tall leaning back 6°, and ends mitred at 22.5°. `p603.gd` places every item at positions measured from photo 08-34-31; the conversions are written as comments in the file. Tags come only from legible plates: APRM/RBM ODA, SRM-LCRM-600A-D, SRM-LI-601A-D, IRM-LR-603C, REACTOR MODE, RWM BYPASS SWITCH, FOUR ROD DISPLAY, ROD SELECT MATRIX, REACTOR SCRAM LOGIC A1/B1/A2/B2, the scram resets, IRM CHANNEL A-H and REACTOR VESSEL LEVEL CONTROL. Items whose plates are not legible are modelled but have no hover tag. ANN PANEL P603-A8 legends are transcribed from photo 08-34-41; illegible windows are left blank.
- **Pistol-grip control switch** (`j_handle_switch`, the benchboard switches in photos 09-19-48 and 09-19-56 and the user's desk photo): textured black 72 mm base with an octagonal relief ridge and four 11 mm domed slotted screws; a steel collar and a white pointer ring with a tab; a **round** 19 mm post to 54 mm; and a rounded 20 × 24 mm grip block reaching 70 mm out (12 mm behind the post), with a gusset under the junction (the heel seen end-on in 09-19-56).
- **Edgewise meters are curved.** The GE 180 front is an arc about a horizontal axis (R 170 mm): 30 mm proud at the middle, about 9 mm at the caps. That is why the ceiling lights streak horizontally across the glass in photo 08-56-44. The scale, unit strip, window and glass follow the arc, and the pointer swings about the pivot behind the panel (±0.35 rad over the drawn scale). Numerals are drawn bold at the photo's size, and the black pointer gap is 8 mm wide.
- **Human scale.** The player's eye height was 1.4 m, carried over from Terra, which is a person about 1.5 m tall, so every board looked too tall. It is now **1.65 m**, the eye of a 1.78 m operator. Checked with a 1.78 m figure (`--figure=P602:0.75` on a screenshot run) against the user's photos of operators at the desk: the desk lip is at hip height and the annunciators start just above head height.
- **Approximations still in P603:** desk x positions use a local photo scale (650-800 px/m) because of foreshortening, so they are good to about ±3 cm. The SDV test boxes are shown as guarded pushbuttons. The RFW controller on the desk is not modelled yet. The small joystick bypass switches use a scaled J-handle. The left annunciator box's name is not legible. Comparison: `docs/visual/p603_model_vs_photo.png`.
- The other boards (P601, P602, P840, P820, P800, P835 and the back panels) still use the generic swept profile and untagged dressing. They are to be rebuilt the same way.

### 40. Camera-matched measurement of P603 (supersedes the eyeballed positions in §39)

- **Vertical face.** A plane homography is fitted to the corners of the two 144 mm DX1000 fronts in photo 08-34-28 (1600 px copy, 1.6 px rms). Decomposing it with a square-pixel camera gives a focal length of 1706 px (38.7° vertical field of view). The camera stood 1.55 m out from the face and 0.59 m above the CRT centre, looking down 31°. `mcr/main.gd --p603cam=x,h,out,fwd,up,fov --screenshot=…` renders from that pose through a fixed 1600×1200 viewport, so the render can be blended over the photo. Result: `docs/visual/p603_photo_overlay.png`.
- **Desk.** With the camera known, 14 rod select button centres are back-projected onto a desk plane hinged at the junction. The plane that makes the lattice square is 99° to the vertical face (split as a 3° face lean and a 6° desk slope). The junction is set where the outline's top line runs, 1.5 cm from the face. The lattice pitch comes out at 30.2 mm with 6 mm residual. The desk is 0.63 m deep: 20.8 pitches from junction to steel edge in photo 08-34-31. The earlier 14° desk slope was wrong; it made the desk too tall.
- **Sizes from the fit:** CRT 0.30 × 0.21 m, NUMAC APRM/RBM 0.28 × 0.175 m, four-rod display 92 mm, mode switch 68 mm, full-core display about 0.88 m across (26.2 mm modules), vertical section 1.45 m above the junction. CRT centre 0.38-0.40 m above the junction.
- **Upper vertical items** (SRM, SBLC, RPV monitors, annunciators) come from a second homography in photo 08-34-31, using the measured items as control points (3-10 mm residual).
- **Not camera-matched:** the board ends (CRD, SDV interior, RFW) are only in the wide-angle photo, which has barrel distortion. They are good to about ±3 cm.

## 41. P603 matched to the wide photo 08-34-31

- **Camera.** A pinhole camera with two radial distortion terms is fitted (scipy least squares, soft-L1) to 24 features of known position on the P603 vertical and desk. The rms residual is 24 px on the 4032 px original. The camera stands 1.96 m above the floor and 0.78 m in front of the desk front, looking down 21°, with f = 2410 px (64° vertical field of view) and k1 = -0.061, k2 = 0.113. `mcr/main.gd --p603local=pos,fwd,up,fov --screenshot=…` renders from that pose. `tools/photomatch/undist31.py` removes the lens distortion from the photo and writes the photo, render and blend side by side. `tools/photomatch/bp31.py` back-projects photo pixels onto the face or desk plane. Result: `docs/visual/p603_vs_photo_08-34-31.png`.
- **Outlines traced.** The black demarcation lines were traced on the undistorted photo and back-projected:
  - full-core display frame: x -0.425…0.45, bottom h 0.495;
  - SRM A/B box: notched at its lower left, x -0.84…-0.455, h 0.58…1.06, step at h 0.79 to x -0.72;
  - SRM C/D: x 0.475…0.832, h 0.57…1.035;
  - IRM/APRM/RBM regions, left and right, each with a step;
  - SBLC: x 0.842…1.105, h 0.592…1.015;
  - RPV red box: x 1.125…1.29, h 0.453…0.907;
  - RFW region;
  - SDV and IRM boxes on the desk.

  Corners carry 12 mm chamfers (`poly()` in p603.gd).
- **Items moved** by 2–7 cm: SRM meter pairs, SRM status blocks, SRM DX1000s, scram group lamps, SBLC meters, lamps and keys, the RPV monitors, CRD lamps, SDV items, scram resets, and the CRD-end joysticks and keypad. Raised items (knobs, collars) project too far back, so their desk positions were taken from the 08-34-28 fit or corrected for height (about +0.02 m of d per 0.02 m of height).
- **New equipment:**
  - bypass joystick (octagonal escutcheon, knurled chrome collar, lever with a mushroom knob);
  - status display (screwed black plate with eight framed windows, at the top left);
  - SDV ATWS test switch guard;
  - RFW hand station.
- **Appearance:**
  - Paint #9EC3C5 (was the more saturated #8CC6CB), with an overhead field light so the desk reads brighter than the face, as in the photo.
  - Full-core display: every grid position inside a regular octagon now has a module, each module has a silver frame, unlit lenses are frosted grey and full-out lenses are pink-red.
  - Rod select buttons: thick black housings on bright base plates with light-grey lenses.
  - DX1000 screens dimmed; the SRM recorders show trend screens.
  - Desk front: a 44 mm chrome lip (was a 14 cm nosing).
  - Edgewise meter: R 135 mm, 40 mm proud.
- **The board is not centred on the full-core display.** Photo 08-34-41 (camera fitted the same way, `tools/photomatch/cam41.py`) shows P603 running about 1.70 m right of the full-core display at the vertical base, and about 1.34 m left of it. Equipment coordinates stay measured from the full-core display centre; `EQUIP_X = -0.18` (p603.gd, p603_shell.py) places that point 0.18 m left of the board centre. The shell is unchanged and still centred on the floor-plan segment.
- **Right end (08-34-41), now modelled:**
  - vertical face: a second pair of bypass/inoperable status displays at h 0.93 (x 1.42, 1.59), a group of four edgewise meters (x 1.41, h 0.795), a pair beside it (x 1.59), a single pair lower down (x 1.49, h 0.55), and a fifth DX1000 at x 1.475;
  - desk: the RFW manual/auto station (`ma_station`, silver case with a bar-graph window) at (1.30, 0.26), and three amber lamps over RESET pushbuttons at x 1.32/1.39/1.46. The pistol grips at (1.11, 0.52) and (1.22, 0.52) and the RFW hand station were confirmed.
- **Corrected after the in-game check:**
  - Full-core display plate chamfer: computed so that every rod module sits inside the octagon (modules had stuck out at the corners).
  - DX1000 lower front re-measured: LED slot, label card at x -36..+25 mm, an 8 × 4.5 mm ESC key, and the DISP/ENTER key as a 25 mm rounded diamond with an arrow on each lobe.
  - Annunciator boxes: flat 28 mm black boxes with a 40 mm bottom border carrying the nameplate and row numbers on the left border. Each window is a cream moulding with a raised rim and a recessed legend face.
  - The two left status displays are level at h 0.955, with the left annunciator box just above them.

