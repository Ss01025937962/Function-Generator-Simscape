# Op-Amp Function Generator – MATLAB/Simscape Simulation

B.Sc. project: design and circuit-level simulation of an op-amp function generator.

| Folder | Circuit | Outputs |
|---|---|---|
| `Version1_Square_Triangle` | Integrator + Schmitt trigger | Square and triangle waves |
| `Version2_Sine_Square_Triangle` | Version 1 + diode sine shaper + amplifier | Square, triangle and sine waves (3 scopes) |

![Version 2 schematic](Version2_Sine_Square_Triangle/schematic.png)

## Requirements
- MATLAB R2019b or newer
- Simulink
- Simscape (Simscape Electrical is **not** needed)

## How to run
1. Download this repository (green **Code** button → **Download ZIP**) and unzip it.
2. In MATLAB, open one of the two version folders and make it the **current folder**.
3. Run `RUN_ME_build_function_generator.m`.
4. The script builds `function_generator_circuit.slx`, runs the simulation (8 ms) and plots the waveforms.
   The frequency (and for Version 2 the sine peak and THD) is printed in the Command Window.

Keep all files of a version in the same folder: the `.ssc` files define the custom op-amp,
potentiometer, diode and probe blocks, and the `.png` files are their icons.

## Main results
| Quantity | Calculated | Simulated |
|---|---|---|
| Frequency | 1063.8 Hz | 1057.7 Hz (−0.57 %) |
| Square wave | ±10.5 V | ≈ ±10.5 V |
| Triangle wave | ±5.25 V | ≈ ±5.25 V |
| Sine wave (Version 2) | 5.12 V peak, 1.32 % THD (SPICE) | 5.11 V peak, 1.34 % THD |

## Component values
R1 = 10 kΩ pot, R2 = 10 kΩ, C1 = 47 nF, R3 = 10 kΩ, R4 = 20 kΩ,
R5 = 9.1 kΩ, R6 = 1.5 kΩ, D1/D2 = 1N4148, Rg = 1 kΩ, Rf = 9.1 kΩ, supplies ±12 V.
