# ghostty-crt-shaders

CRT-style phosphor shaders for [Ghostty](https://ghostty.org/), plus a tiny CLI to switch them live with one keystroke.

- **11 colors × 3 readability tiers = 33 shaders.** Same 5-texture-sample budget on every variant, so swapping is free.
- **Hot-reload over SIGUSR2.** No terminal restart. `ghostty-crt red` and your screen flips in <1 s.
- **Two modes — `default` and `crt`.** Toggle the whole effect off without losing your last picked preset.
- **Pure bash CLI, ~450 LoC.** `jq` required, `fzf` optional. No daemons, no network calls.

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/yigitkonur/ghostty-crt-shaders/main/install.sh | bash
```

The installer:
1. Clones to `~/.local/share/ghostty-crt-shaders`.
2. Symlinks `~/.local/bin/ghostty-crt`.
3. Copies the 33 shaders into `~/.config/ghostty/local-shaders/phosphors/`.
4. Adds a managed block to `~/.config/ghostty/config` (in `default` mode — nothing visible yet).

Make sure `~/.local/bin` is on your `$PATH`.

## Quickstart

```bash
ghostty-crt              # interactive picker (fzf if installed, numbered menu otherwise)
ghostty-crt on           # turn CRT on with last picked preset
ghostty-crt off          # back to default look
ghostty-crt toggle       # flip default ↔ crt
ghostty-crt red          # shorthand: set color to red, keep tier, mode=crt
ghostty-crt set amber readable
ghostty-crt status       # current mode, color, tier, knob values, Ghostty pid
ghostty-crt list         # all colors + tiers
```

Each command that changes the shader sends `SIGUSR2` to Ghostty so the change is live in under a second. If Ghostty isn't running, the change applies at next launch.

### Live preview while picking

When you run `ghostty-crt` with no arguments and `fzf` is installed, **every arrow keypress in the picker applies that color (or tier) live in Ghostty**. Walk the list — your terminal recolors in real time. Press <kbd>Enter</kbd> to keep the highlighted choice; press <kbd>Esc</kbd> to revert to whatever was active before you opened the picker.

If `fzf` isn't installed the picker falls back to a numbered menu (no live preview).

## Colors

| Color    | Vibe                                                     |
|----------|----------------------------------------------------------|
| `amber`  | Warm, Hercules era                                       |
| `blue`   | Cool electric phosphor                                   |
| `cyan`   | Turquoise, sci-fi terminal                               |
| `green`  | P1 / VT220 classic                                       |
| `magenta`| Synthwave hot pink                                       |
| `orange` | Halloween / Blade Runner                                 |
| `paper`  | Mac Plus warm-white — closest to "no shader"             |
| `pearl`  | P4 cool-white, neutral                                   |
| `purple` | Vaporwave deep                                           |
| `red`    | Radar / nightvision (eye-strain — readability knobs pushed) |
| `sepia`  | Old-photo warm brown                                     |

## Tiers (readability vs CRT intensity)

| Tier        | Color preservation | Highlight softness | Glow threshold | Feel |
|-------------|--------------------|--------------------|----------------|------|
| `readable`  | 20–40 %            | 50–55 %            | 35 %           | Daily-driver. Highlighted UI keeps its color. |
| `balanced`  | 10–25 %            | 30–40 %            | 25 %           | Clear CRT character, no blowouts. |
| `deep`      | 5–12 %             | 20–30 %            | 15 %           | Almost monochrome phosphor; gentle rolloff. |

Tier-name aliases: `subtle / calm / soft → readable`, `classic / medium → balanced`, `bold / vivid / strong → deep`.

## Power-user knobs

Override individual shader parameters on top of a preset. The CLI writes a one-off `~/.config/ghostty-crt/custom.glsl` and points the config there.

```bash
ghostty-crt tune red --soft 70 --scanline 30 --glow-threshold 45
ghostty-crt tune amber readable --colors 50 --flicker 2
```

| Flag                                  | Maps to (in the GLSL)            | Range     | What it does |
|---------------------------------------|----------------------------------|-----------|--------------|
| `--color-preservation` / `--colors`   | `MIX_ORIG`                       | 0–100 %   | How much of the original cell colour is mixed back into the tinted output. |
| `--highlight-softness` / `--soft`     | `TONEMAP_K`                      | 0–100 %   | How softly bright bands roll off (vs clamping to white). |
| `--glow-threshold` / `--threshold`    | `BRIGHT_THRESH`                  | 0–100 %   | Brightness below which a cell doesn't glow. |
| `--glow-size`                         | `GLOW_OFFSET`                    | 0–5 px    | Halo spread radius. |
| `--glow-strength`                     | `GLOW_CENTER_W`                  | 0–300 %   | Phosphor halo intensity. |
| `--scanline`                          | `SCANLINE_AMP`                   | 0–100 %   | Scanline visibility. |
| `--flicker`                           | `FLICKER_AMP`                    | 0–100 %   | CRT mains-hum amount. |

## How it works (short version)

Every shader is the same template: sample the rendered terminal at 5 points (center + 4 cardinal neighbours), compute a luminance-gated phosphor glow, add a polynomial vignette and a subtle scanline modulation, mix some original RGB back in for legibility, and Reinhard-tonemap the result to roll off blowouts.

Three knobs define the readability/intensity trade-off:
- **MIX_ORIG** — how much original colour to preserve (0–1).
- **TONEMAP_K** — Reinhard rolloff `c / (1 + c·K)` (0–1).
- **BRIGHT_THRESH** — luminance below which neighbours barely glow (0–1).

See [`docs/shader-internals.md`](docs/shader-internals.md) for the full architecture and the references used.

## The managed block

The CLI only ever touches a fenced block in your Ghostty config:

```
# === ghostty-crt:managed (do not edit by hand — use `ghostty-crt`) ===
# mode = crt   color = red   tier = readable
custom-shader = /Users/you/.config/ghostty/local-shaders/cursor_warp_glass.glsl
custom-shader = /Users/you/.config/ghostty/local-shaders/phosphors/red-readable.glsl
# === ghostty-crt:end ===
```

`ghostty-crt off` keeps the block but drops the phosphor line. `ghostty-crt uninstall` removes the block entirely. Nothing else in your config is ever modified.

## Uninstall

```bash
ghostty-crt uninstall                       # removes the managed block + copied shaders
rm -rf ~/.local/share/ghostty-crt-shaders   # removes the repo
rm -f  ~/.local/bin/ghostty-crt             # removes the CLI symlink
```

## Compatibility

- **Ghostty 1.2+** (required for SIGUSR2 reload — earlier versions need `⌘⇧,` to reload).
- **macOS** and **Linux**.
- Requires `bash` ≥ 4 and `jq`. `fzf` is optional.

## Performance

Every variant has the same per-fragment cost: 5 `texture(iChannel0, …)` samples + a handful of ALU ops (luminance, smoothstep, mix, Reinhard tonemap, sin × 2). Apple Silicon GPUs are texture-sampler-limited for post-processing per [WWDC20](https://developer.apple.com/videos/play/wwdc2020/10603/), so 5 samples is the bottom rung you'd want before the effect stops being a CRT shader.

## License

MIT. See [LICENSE](LICENSE).

## Credits

Design influences read end-to-end during the build:
- [thijskok/ghostty-shaders](https://github.com/thijskok/ghostty-shaders) — original amber/blue/green starting point.
- [marcellobarile/ghostty-chrome-decay](https://github.com/marcellobarile/ghostty-chrome-decay) — Reinhard tonemap + mix-back-original pattern.
- [Qwerasd / Tim Lottes CRTS](https://github.com/rbarrielabrystech/ghostty-time-machine/blob/main/shaders/crt.glsl) — bright-pass gating, peak-channel tonemap idea.
- [Sinacosa/crt-ghostty-shader](https://github.com/Sinacosa/crt-ghostty-shader/blob/main/crt.glsl) — `iBackgroundColor` uniform, polynomial vignette, `BASE_MIX` pattern.
- [bcjordan/ghost-rice (sarphiv)](https://github.com/bcjordan/ghost-rice/blob/main/shaders/crt.glsl) — daily-driver subtlety, aperture-grille work.
