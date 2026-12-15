# AGENTS.md — Columbia Generating Station (CGS) Control Room Simulator

This file defines the ground-truth rules, architecture, conventions, and session handoff workflow for all agents working on this repository.

## 1. Mission & Non-Negotiable Rules

- **Goal**: Build a 100% technically and visually accurate singleplayer **Godot 4 (3D)** control room simulator of **Columbia Generating Station (CGS)** (Energy Northwest, formerly WNP-2 — GE BWR/5-251, 764 fuel assemblies, 185 bottom-entry cruciform control rods, Mark II containment).
- **No `README.md`**: Do **not** create a `README.md` unless the user explicitly asks for one later.
- **Regular Git Tracking & Push**: Quota is constrained across sessions. Commit and `git push origin main` after **every completed task or sub-milestone**, updating the checkboxes and progress log in `plan.md` in the same commit.
- **No Fake / Simplified Placeholder Physics**:
  - Core neutronics **must** be a genuine GDScript port of [`bwhewe-13/NeutronDiffusion`](https://github.com/bwhewe-13/NeutronDiffusion) (multigroup finite-volume neutron diffusion + delayed neutron precursor kinetics), coupled to real BWR/5 thermal-hydraulics (void & Doppler feedback, Xenon/Samarium poisoning, two-loop jet-pump recirculation).
  - Never fabricate setpoints, tag numbers, or panel layouts when they exist in the FSAR or reference photos.

## 2. Authoritative Local Sources

| Source | Path / URL | Usage |
| :--- | :--- | :--- |
| **CGS FSAR (Amendment 67)** | `/home/lemion/Nuclear_Docs/CGS_FSAR/` | Primary engineering ground truth (`TABLE_OF_CONTENTS.md`, `FIGURE_INDEX.md`, `chapters_summary.json`, `chapters/`, `figures/`). |
| **Control Room Reference Photos** | `/home/lemion/Documents/egs/references/` | 40 high-resolution photos of the actual CGS simulator control room (benchboards, vertical panels, meters, switches, annunciators, Full Core Display, plant cutaway). **Gitignored** — never commit these images. |
| **NeutronDiffusion (`ndiffusion`)** | `https://github.com/bwhewe-13/NeutronDiffusion` | MIT-licensed C++17 multigroup diffusion reference implementation to port into GDScript (`sim/neutronics/`). |
| **Git Remote** | `https://github.com/LemionLaLemon/vibecoded-cgs.git` | `origin` remote (`main` branch). |

## 3. Environment & Toolchain

- **Godot Engine**: Godot `4.7.2.stable.official` at `/home/lemion/.local/bin/godot`
- **Language**: GDScript (strictly typed everywhere).
- **Headless Testing**: Run automated physics and logic tests via:
  ```bash
  /home/lemion/.local/bin/godot --headless --path /home/lemion/Documents/egs --script res://tests/run_tests.gd
  ```
- **Context Conservation**: Do **not** read all 40 images in `references/` in a single turn. Maintain `docs/reference_index.md` as photos are inspected so future sessions only open the exact photo(s) needed for the active panel.

## 4. Architecture & Separation of Concerns

Keep the simulation kernel completely decoupled from 3D rendering so the entire plant can run deterministically headless (for testing, benchmarking, and future multiplayer/instructor expansion):

```text
/home/lemion/Documents/egs/
├── project.godot
├── agents.md                 # This file
├── plan.md                   # Master phased roadmap & live progress tracker
├── docs/
│   ├── cgs_design_data.md    # Extracted FSAR constants, setpoints, P&ID notes
│   └── reference_index.md    # Index mapping references/*.jpg -> panel IDs & tags
├── sim/                      # Pure simulation (ZERO Node3D / UI dependencies)
│   ├── data/                 # CGS constants, cross-section tables, trip setpoints
│   ├── neutronics/           # GDScript port of bwhewe-13/NeutronDiffusion + BWR core coupling
│   ├── thermal_hydraulics/   # Fuel, axial void channel, RPV, Recirc, Steam/FW/Condenser
│   ├── electrical/           # Offsite, Main Gen, 4.16kV SM-7/SM-8/SM-85, DC, DG-1/2/3
│   ├── safety/               # RPS, PCIS, ECCS (HPCS/LPCS/RHR/RCIC/ADS), SLC, Mark II
│   ├── control/              # CRD/RWM, EHC, FWLC, Recirc Flow Control, Annunciator logic
│   ├── malfunctions/         # FSAR Ch. 15 transients & Initial Condition (IC) presets
│   └── plant_kernel.gd       # Fixed-timestep orchestrator & PlantState bus
├── mcr/                      # 3D Main Control Room (Godot Node3D scenes)
│   ├── room/                 # Control room shell, lighting, desks, audio
│   ├── components/           # Reusable 3D GE meters, SBM pistol-grips, rotary switches,
│   │                         # jewel lamps, annunciator tiles, Full Core Display, CRTs
│   ├── panels/               # H13-P601, H13-P602, H13-P603, H13-P800s, Electrical/Turbine
│   └── player/               # First-person walk + panel zoom/focus + switch interaction
├── ui/                       # Minimal HUD, tag tooltip, IC/Malfunction instructor overlay
├── assets/                   # Materials, shaders, procedural textures, audio
└── tests/                    # Headless GDScript verification & benchmark suite
```

## 5. Coding & Performance Standards (GDScript)

1. **Strict Static Typing**: Always type variables, function parameters, and return types (`var flux: PackedFloat64Array`, `func step(dt: float) -> void:`). Avoid `Variant` in hot loops.
2. **Numeric Performance for `ndiffusion`**:
   - Use `PackedFloat64Array` and `PackedInt32Array` with flat 1-D indexing (`g * n_cells + i` or `i * n_groups + g` matching `ndiffusion`'s cache-friendly layout) rather than nested `Array`s of objects.
   - Pre-allocate scratch vectors inside solver instances so `step(dt)` performs zero per-tick heap allocations.
   - Run the neutronics/TH kernel on a fixed simulation timestep (with sub-stepping / Crank-Nicolson theta-weighting for stiff transients and SCRAMs) decoupled from render FPS.
3. **Engineering Units**:
   - Internally use **SI units** (m, kg, s, K, Pa, W, cm for neutron cross sections/diffusion lengths matching `ndiffusion`), and convert at the instrument display layer to authentic CGS US customary units (`psig`/`psia`, `°F`, `inches` above TAF, `Mlbm/hr`, `gpm`, `MWt`/`MWe`, `kV`, `amps`, `cps`, `seconds` period).
4. **CGS Visual Fidelity**:
   - Match the exact CGS control room palette and hardware seen in `references/`: teal-blue steel panels, black mimic bus borders & color-coded flow tape, GE vertical/horizontal edgewise meters, GE SBM black pistol-grip breaker switches, brushed metal rotary selectors (`CLOSE/NOR/OPEN`, `STOP/AUTO/START`), faceted red/green/amber/blue/white jewel lamps, white backlit lockout pushbuttons, overhead annunciator matrices (e.g., `ANN PANEL P800-C6`), and the 185-rod Full Core Display.

## 6. Session Startup & Handoff Checklist

At the start of **every** session:
1. Run `git status` and `git log -n 5 --oneline` in `/home/lemion/Documents/egs/`.
2. Read `plan.md` to identify the current phase and next unchecked `[ ]` item.
3. Read only the specific FSAR chapters / `docs/` files / `references/` images needed for that task.

Before ending a task (or before running low on context/quota):
1. Run headless Godot tests (`tests/run_tests.gd`) and verify zero script parse/runtime errors.
2. Update `plan.md` (check off completed items, record notes/decisions in the Progress Log).
3. Stage, commit with a clear conventional message (e.g., `feat(neutronics): port 1D multigroup KEigenSolver from ndiffusion`), and `git push origin main`.
