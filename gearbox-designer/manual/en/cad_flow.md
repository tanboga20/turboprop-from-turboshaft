# {{tool cad.flow}}

## What it does

This page writes a ready folder that solves a propeller blade in Ansys. The folder holds two calculations:

- Ansys Fluent solves the flow round the blade and gives thrust and torque.
- ANSYS Mechanical APDL gives the stress of the blade, how far it bends and its natural frequencies.

Each result stands beside that of the app in a table.

## When to use it

Use it to check the calculation of the blade by another method. It also helps when a strength analysis of the propeller shaft or the gearbox needs the load of the air.

Without Ansys on your computer, take the folder to one that has it.

## Inputs

| Field or button | What does it do? |
| --- | --- |
| {{ui flowpack_point}} | Chooses the flight point at which the blade is solved. The points come from the page {{tool calc.blade}}. |
| {{ui flowpack_mesh}} | Chooses into how many cells the air is divided. A fine mesh takes longer. |
| {{ui ui_out_folder}} | The place where the package is written. |
| {{ui ui_out_choose}} | Lets you choose this place. |
| {{ui flowpack_write}} | Writes the folder. |
| {{ui flowpack_open}} | Opens the last folder written. |
| {{ui flowpack_blade_page}} | Goes to the page where you can change the blade. |

{{shot cad_flow_page}}

## Step by step

1. Calculate the blade on the page {{tool calc.blade}}. If you skip this step, the page takes the blade of the example.
2. Choose a point in the list {{ui flowpack_point}} (1).
3. For the first try leave the list {{ui flowpack_mesh}} (2) as it is.
4. Press {{ui flowpack_write}} (3).
5. Open the folder and read the file `BENI_OKU.txt`.
6. Double-click `1_FLUENT.bat` and wait until it ends.
7. For the strength of the blade, double-click `3_PAL_GERILME.bat`.

If the result of Fluent is in the folder, its pressure loads the blade. If not, the load comes from the app.

## Reading the result

The results are in the folder `sonuc`. For the flow, open the file `karsilastirma.txt`.

| Line | What does it tell? |
| --- | --- |
| Thrust, torque, power | The values of the whole propeller. The difference says by how many per cent the result of Fluent is larger. |
| The solution has settled | Thrust and torque are the mean of the last 100 iterations, and that mean no longer changes. If the line says CAUTION instead, do not use the numbers. |
| Moment on the hub | The bending moments of one blade at the propeller axis. |
| Load along one blade | Where on the blade the load sits. |

The loads for a strength analysis are in the files `pal_yuku.csv`, `gobek_yuku.csv` and `yukler.inp` in the same folder.

For the strength of the blade, open the file `gerilme.txt`.

| Line | What does it tell? |
| --- | --- |
| Centrifugal force | The force with which the turning blade pulls its root outwards. |
| Bending moments | The thrust bends the blade forward, the torque against the rotation. Both are the values at the root. |
| Largest stress in the root section | The app calculates the root as a round bar. ANSYS solves its real shape. |
| Largest stress along the blade | The line below it tells the place. |
| Natural frequencies | Beside each one stands by how many rpm the speed must change until the blade resonates. Those closer than 100 rpm are marked with !. |

At its end the table says why the numbers differ.

Under the title of each table stands the kind of comparison:

- {{ui compare_own_model}}: Ansys finds a part of the inputs itself. This is the case for the table of Fluent, and for the strength of the blade when the pressure of Fluent loads it.
- {{ui compare_same_inputs}}: all inputs come from the app. This is the case for the strength of the blade without Fluent. It checks the solution only and does not show that the inputs are right.

### A propeller that was measured

The wind tunnel measurement of the propeller NACA 5868-9 is published (NACA TR 640).

{{ui compare_measured}}. The propeller has 3 blades, a diameter of 3.048 m, 1000 rpm and a blade angle of 25°. The air is that at sea level. The app and Fluent solved the same points, Fluent with the medium mesh.

| Flight speed [m/s] | Thrust [N]: measured | app | Fluent | Torque [Nm]: measured | app | Fluent |
| --: | --: | --: | --: | --: | --: | --: |
| 30.5 | 3965 | 4011 | 3953 | 1683 | 1713 | 1671 |
| 40.6 | 2957 | 3080 | 2969 | 1440 | 1494 | 1465 |
| 50.8 | 1765 | 1871 | 1775 | 1010 | 1055 | 1041 |

The thrust of Fluent was less than 1 % off the measured one, its torque 3 % at most. The largest difference of the app was 6 % in thrust and 4 % in torque.

In the wind tunnel an engine nacelle stood behind the propeller. Neither calculation has one. For the table the measured coefficients were turned into force and torque at this speed.

The strength of the same blade was solved too: solid aluminium, 40.6 m/s. {{ui compare_same_inputs}}.

| | App | ANSYS |
| --- | --: | --: |
| Bending moment of the thrust at the root [Nm] | 958 | 806 |
| Largest stress in the root section [MPa] | 25.5 | 23.9 |
| Largest stress along the blade [MPa] | 37.3 | 27.8 |

The difference comes from the centrifugal force, which pulls the bent blade straight. With this effect switched off in ANSYS, the moment and the stress at the root were less than 1 % off those of the app. The app leaves this effect out, so here it found more stress and stayed on the safe side.

A hollow steel blade is another matter. Its thin wall also bends by itself, and the bar of the app does not know this. For the same blade in hollow steel ANSYS found 240 MPa where the round shank turns into the blade section. The largest stress the app found along the blade is 92 MPa. For a hollow blade always look at the table of ANSYS.

## Example

Open this page without changing the blade. It then uses the example blade of the page {{tool calc.blade}}. Choose the cruise point in the list, leave the medium mesh and write the folder.

When `1_FLUENT.bat` has finished, look for the line “has settled” in `karsilastirma.txt` first. Then look at the difference in thrust and torque. If it is close to that of the measured propeller above, the two methods say the same.

If the difference is very large, solve take-off and climb too. In slow flight a part of the blade can stall. That is where the calculation of the app is least reliable.

## Limits and common problems

| What do you see? | Why? | What should you do? |
| --- | --- | --- |
| The window says that Ansys Fluent was not found | This computer has no Ansys, or an old version. | Take the folder to a computer with Ansys 2023 R1 or later. |
| Fluent did not start | Fluent waits in an error box that cannot be seen. | Open Fluent from the Start menu, solve the error it shows and try again. |
| Fluent did not finish the solution | The licence was not reached, or the memory was too small. | Connect to the network of your school. If that does not help, choose the coarse mesh. |
| The solution has not settled | At that point the blade is stalled or close to it. | Choose a faster flight point. |

- Fuselage, wing and engine cowling are not in the model. The air meets the propeller straight on.
- The flow is taken as turbulent over the whole blade. This makes the torque a little larger.
- The load files hold the load of the air alone. If you build your own strength analysis, add the centrifugal force.
- `3_PAL_GERILME.bat` holds the blade in a rigid hub. The hub and the blade bearing are not in the model, and they lower the real frequencies.
- The table gives the steady stress. Vibration, gusts, fatigue and flutter are not calculated.
- The result is for preliminary design. It is no proof for flight.
