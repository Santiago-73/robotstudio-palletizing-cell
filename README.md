# Robotic Palletizing Cell — ABB RobotStudio

An ABB IRB 4600-40/2.55 with a vacuum gripper palletizes two products from two conveyors. Programmed offline in RAPID and simulated in RobotStudio (RobotWare 6).

Course project for *Industrial Robotics and Offline Programming* at the University of Skövde, built by **Santiago Espinosa García** and **Miquel López Forner**.

![Demo](media/demo.gif)

*3× speed. [Full video](media/demo.mp4)*

## How it works

| Product | Route | Pallet pattern |
|---|---|---|
| Box 1 | Conveyor 2 → Euro pallet | 4-2 pattern, 2 layers (12 boxes) |
| Box 2 | Conveyor 1 → stacking table → half pallet | 3×2 blocks, 4 per layer, 3 layers (72 boxes) |

- Box 2 is first grouped into a block of six on the table, then moved to the half pallet in a single pick.
- A cardboard liner is placed between the half-pallet layers.
- When a pallet is full, the operator is notified. The robot keeps working with the other product until the replacement is confirmed.

## Implementation

- **RAPID:** one main loop, generic `PickAt` / `PlaceAt` routines with an optional approach height, and positions computed with `Offs` and `RelTool` on work objects.
- **Vacuum handling:** 1 s vacuum build-up, then confirmation through `DI_VacuumOk`.
- **Payloads:** `GripLoad` with separate load data for each box, the six-box block and the liner.
- **Smart Components:** conveyors, vacuum gripper, liner supply and pallet clearing.
- **Cell:** safety fencing, gate and light curtains.

## Repository structure

| Path | Content |
|---|---|
| `rapid/MainModule.mod` | Robot program |
| `rapid/CalibData.mod` | Tool and work object data |
| `rapid/EIO.cfg` | I/O signal configuration |
| `station/PalletizingCell.rspag` | RobotStudio Pack and Go |

## Run it

1. Open `station/PalletizingCell.rspag` in RobotStudio and follow the unpack wizard (RobotWare 6).
2. Start the simulation from the **Simulation** tab.
3. When a pallet is full, set `DI_Pallet1Replaced` or `DI_Pallet2Replaced` to 1, then back to 0.
