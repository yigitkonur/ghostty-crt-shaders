# shaders/

**Generated files. Do not hand-edit.** Edit [`../lib/template.glsl`](../lib/template.glsl) or [`../lib/presets.json`](../lib/presets.json), then run [`../lib/generate.sh`](../lib/generate.sh).

| | readable | balanced | deep |
|---|---|---|---|
| **amber**   | `amber-readable.glsl`   | `amber-balanced.glsl`   | `amber-deep.glsl`   |
| **blue**    | `blue-readable.glsl`    | `blue-balanced.glsl`    | `blue-deep.glsl`    |
| **cyan**    | `cyan-readable.glsl`    | `cyan-balanced.glsl`    | `cyan-deep.glsl`    |
| **green**   | `green-readable.glsl`   | `green-balanced.glsl`   | `green-deep.glsl`   |
| **magenta** | `magenta-readable.glsl` | `magenta-balanced.glsl` | `magenta-deep.glsl` |
| **orange**  | `orange-readable.glsl`  | `orange-balanced.glsl`  | `orange-deep.glsl`  |
| **paper**   | `paper-readable.glsl`   | `paper-balanced.glsl`   | `paper-deep.glsl`   |
| **pearl**   | `pearl-readable.glsl`   | `pearl-balanced.glsl`   | `pearl-deep.glsl`   |
| **purple**  | `purple-readable.glsl`  | `purple-balanced.glsl`  | `purple-deep.glsl`  |
| **red**     | `red-readable.glsl`     | `red-balanced.glsl`     | `red-deep.glsl`     |
| **sepia**   | `sepia-readable.glsl`   | `sepia-balanced.glsl`   | `sepia-deep.glsl`   |

Each file is ~50 lines and has identical per-fragment cost (5 texture samples). See [`../docs/shader-internals.md`](../docs/shader-internals.md) for the algorithm and the knob-to-flag mapping.
