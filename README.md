# Arm-Project

A 1-DOF test rig: an arm on a pivot with a motor and propeller at one end. A Pixhawk runs the motor so the arm's angle follows the pitch stick on an RC transmitter.

![The rig, with the arm resting on its lower stop](rig.jpg)

## Folders

| Folder        | Contents                                                                                                                    |
| ------------- | --------------------------------------------------------------------------------------------------------------------------- |
| `CAD`         | SolidWorks 2025 model. Open `Rig assembly.SLDASM`. `Rig print plates.3mf` has the printed parts, set up for a Bambu Lab A1. |
| `MATLAB`      | Simulink model of the rig and its controller (R2026b).                                                                      |
| `LUA Scripts` | ArduCopter scripts. `rig_control.lua` controls the arm. `spin_test.lua` runs the motor at 5% throttle.                      |

## Bill of materials

| Part                                | Qty   | Notes                                                           |
| ----------------------------------- | ----- | --------------------------------------------------------------- |
| Pixhawk 6C Mini                     | 1     | ArduCopter 4.7                                                  |
| microSD card                        | 1     | For the Pixhawk. Holds the script and logs.                     |
| RDY 5022 hub motor                  | 1     |                                                                 |
| 1045 propeller                      | 1     |                                                                 |
| Flash Hobby 40 A ESC                | 1     |                                                                 |
| Frienda 3-pin servo extension cable | 1     | ESC signal                                                      |
| PM02 power module                   | 1     |                                                                 |
| Zeee 3S 2200 mAh 120C LiPo          | 1     |                                                                 |
| FS-iA6B receiver                    | 1     |                                                                 |
| FS-i6 transmitter                   | 1     |                                                                 |
| SiK telemetry radio                 | 1     |                                                                 |
| 608-ZZ bearing                      | 2     | Pivot                                                           |
| M2×8 socket head screw              | 4     | Pixhawk to arm                                                  |
| M3×8 socket head screw              | 15    | 14 for the holders, ESC box and battery cup, 1 for the prop cap |
| M3×12 socket head screw             | 3     | Prop mount to motor                                             |
| M3×16 socket head screw             | 2     | Pivot pins to arm                                               |
| M4×5 countersunk screw              | 4     | Motor to arm. The CAD shows 8 mm.                               |
| eSUN PLA+ filament                  | 250 g | Printed parts                                                   |

## Print the parts

1. Open `Rig print plates.3mf` in Bambu Studio. Settings are already set.
2. Print all five plates. They take about 10 hours in total.

## Assemble the rig

`Rig assembly.SLDASM` shows where each part goes.

- Mount the Pixhawk with its arrow pointing toward the motor.
- Connect the ESC signal wire to output 8 on the Pixhawk, using the servo extension cable.
- Put the propeller on last, after testing the motor with `spin_test.lua`.

## Run the simulation

1. In MATLAB, open the `MATLAB` folder and run `rig_params.m`.
2. Open `rig_sim.slx` and press Run.

The scope shows the arm angle against its target, and the throttle. To change the target, edit `get_target` in the model. To change the rig's measurements, edit `rig_params.m`.

This graph replays 7 seconds of stick input from a real run through the model:

![Target, actual and simulated arm angle over 7 seconds](replay.png)

## Run the rig

1. Set the board parameters listed at the top of `rig_control.lua`.
2. Copy `rig_control.lua` to `APM/scripts` on the Pixhawk's SD card. Keep it the only script there.
3. With the throttle stick down, arm, then raise the throttle above halfway.
4. Leave the pitch stick centered while the arm lifts to level. The arm then follows the stick, up to 15° either way.

Lower the throttle to halfway or below, or disarm, to stop the motor.

## License

MIT, for the printed parts, assembly, simulation and scripts. The CAD models of bought parts belong to their makers and aren't covered.

- Battery model: [LiPo Battery](https://grabcad.com/library/lipo-battery) by Graham Baldwin
- Receiver model: [FS-IA6B](https://grabcad.com/library/fs-ia6b-1) by yagiz ozcetin
