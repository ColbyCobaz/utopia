# Utopia

A pixel-art metroidvania where the whole world is simulated grain by grain, and you move it around with portals.

Wander from a night desert into a buried temple. Pull sand, water, magic and worse into your pocket with one portal, and send it out of the other.

![Utopia](icon.png)

## Play

You need a 64-bit Windows PC. Keep `Utopia.exe` and `sand.windows.x86_64.dll` in the same folder, then open `Utopia.exe`.

| Key | Xbox controller | What it does |
| --- | --- | --- |
| A / D | Left stick or D-pad | Walk |
| Space | A | Jump |
| S | Left stick down | Drop through thin platforms, or travel from a stone ring to another one you have woken (it empties your pocket) |
| Mouse | Right stick | Aim |
| Left mouse | LT | Pull things in |
| Right mouse | RT | Shoot them out |
| Both | LT + RT | Pull and shoot at once |
| E | RB | Tap to switch what you shoot, hold to charge a blast (once you find it) |
| Q | LB | Stick the cyan portal to a wall (once you find it) |
| F | B or X | Call it back |
| M | Y or View | Map (once you've found it) |
| Escape | Menu | Pause |
| F11 |  | Full screen |
| F3 |  | Frames per second |

Later on you can also step into the purple portal and come out of the cyan one, once it is stuck somewhere. Charge first and you come out flying.

## Open the project

1. Get [Godot 4.8](https://godotengine.org) (the standard version).
2. Import `project.godot` and press F5.

The sand runs in a small C library, `native/sand.c`. A built Windows copy is already in `native/bin`, so you only need to build it again if you change it. `native/build.bat` does that with [Zig](https://ziglang.org); edit the path to `zig.exe` in it first.

`native/gdextension_interface.h` is part of Godot Engine and is under its MIT license (see the top of the file).
