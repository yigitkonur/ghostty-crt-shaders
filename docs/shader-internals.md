# Shader internals

The "translate internals into user-friendly verbs" promise — backed by the math.

## Algorithm (per fragment)

```
1. Sample iChannel0 at uv             → centerRgb
2. Compute luminance L = dot(rgb, LUMA)
3. Bright-pass gate: gated = L * smoothstep(BRIGHT_THRESH, BRIGHT_THRESH+0.20, L)
4. Repeat (1)-(3) for 4 cardinal neighbours at offset GLOW_OFFSET
5. glow = gatedCenter * GLOW_CENTER_W + sum(gatedNeighbours) * GLOW_CROSS_W
6. Polynomial vignette: vig.x * vig.y * 15, where vig = uv * (1 - uv.yx)
7. scanline = (1 - SCANLINE_AMP) + SCANLINE_AMP * sin(uv.y * iResY * π * 1.5)
8. flicker  = (1 - FLICKER_AMP)  + FLICKER_AMP  * sin(iTime * 100)
9. color = bgColor + PHOSPHOR * glow * scanline * flicker
10. color = mix(color, centerRgb, MIX_ORIG)      ← preserves original-colour cue
11. color = color / (1 + color * TONEMAP_K)      ← Reinhard rolloff
12. fragColor = vec4(color, 1.0)                  ← opaque, no bg leak-through
```

## Knob ↔ user-facing flag table

| GLSL constant     | CLI flag                                          | Range     | What it controls |
|-------------------|---------------------------------------------------|-----------|------------------|
| `PHOSPHOR`        | (per-color preset, not a flag)                    | `vec3`    | The phosphor tint colour. |
| `MIX_ORIG`        | `--color-preservation` / `--colors`               | 0–100 %   | Final `mix(tinted, original, MIX_ORIG)`. |
| `TONEMAP_K`       | `--highlight-softness` / `--soft`                 | 0–100 %   | Reinhard `c / (1 + c·K)` rolloff. |
| `BRIGHT_THRESH`   | `--glow-threshold` / `--threshold`                | 0–100 %   | Smoothstep gate on per-neighbour glow contribution. |
| `GLOW_OFFSET`     | `--glow-size` (px)                                | 0–5 px    | UV offset to the cardinal taps. |
| `GLOW_CENTER_W`   | `--glow-strength`                                 | 0–300 %   | Centre tap weight in the glow sum. Baseline = 100 % = 1.6. |
| `SCANLINE_AMP`    | `--scanline`                                      | 0–100 %   | Amplitude of `sin(y * iResY * π * 1.5)`. |
| `FLICKER_AMP`     | `--flicker`                                       | 0–100 %   | Amplitude of `sin(iTime * 100)`. |

## Why these specific design choices

### 1. Sample luminance, not red channel

Original `thijskok/blue-crt.glsl` did `texture(...).r` — only the red channel. That makes cyan (R=0, G=1, B=1) read as zero, so the shader paints nothing over it and the original cyan leaks through. Sampling `dot(rgb, LUMA)` gives a faithful brightness map for any colour.

### 2. `fragColor.a = 1.0`

The upstream shader output `vec4(color, clamp(textAlpha + glow * 0.5, 0, 1))` — a transparent alpha. Ghostty composites the shader output over its own rendered frame using that alpha, so any region with low alpha showed *through* to the original colours. That's the "bright cyan band on htop's column-header row" bug. We output opaque alpha; the shader fully owns the pixel.

### 3. 5-tap single-scale glow, not 9-tap two-scale

The upstream had inner (offsets ±0.001) and outer (±0.0025) cardinal crosses. We collapse to a single cross at ±0.0015 with weights tuned so the integrated glow energy stays the same (Σw = 3.4 in both designs). Texture samples: 9 → 5. Visual difference: negligible at typical viewing distance.

### 4. Bright-pass smoothstep

Without it, every cell — including dark canvas between text — contributes to glow, blurring text edges. With `gatedLum = L * smoothstep(BRIGHT_THRESH, BRIGHT_THRESH+0.20, L)`, only luminous cells participate. Text edges stay sharp.

### 5. `mix(tinted, original, MIX_ORIG)`

A pure-phosphor look reduces the whole screen to one hue. When two cells differ only by background colour (e.g. selection bar in htop), the eye loses the cue. Mixing N% of the original RGB back preserves that perceptual cue without giving up the CRT character.

### 6. Reinhard tonemap `c / (1 + c · K)`

The phosphor tint is intentionally HDR-ish (`vec3(0.4, 0.8, 1.2)` for blue — blue channel > 1). Combined with the glow multiplier, bright cells push values well past 1.0 in every channel. Without tonemapping they'd hard-clamp at 1.0 in all three channels, producing pure-white blowouts that read as "white" not "bright blue". Reinhard rolls them off asymptotically; bright cells stay clearly blue.

### 7. Polynomial vignette

`uv * (1 - uv.yx)` is a cheap parabolic falloff peaking at the centre. `length(uv - 0.5)` would need a `sqrt`. Same visual; one fewer transcendental.

## Performance

Per-fragment cost on Apple Silicon (Metal, post-processing pass):

| Op                              | Count | Notes |
|---------------------------------|------:|-------|
| `texture(iChannel0, …)`         | **5** | The bottleneck. Hundreds of cycles each, hidden by multi-threading. |
| `dot(rgb, LUMA)`                | 5     | 1 muladd each. |
| `smoothstep`                    | 5     | Cheap. |
| `mix`                           | 1     | Cheap. |
| `vec3 / (1 + vec3 * k)`         | 1     | 3 muladds + 3 divs. |
| Polynomial vignette `pow(...,0.5)` | 1  | 1 pow. |
| `sin` (scanline + flicker)      | 2     | 1 hardware instruction each. |

Per [WWDC20 "Optimize Metal apps and games"](https://developer.apple.com/videos/play/wwdc2020/10603/), post-processing on Apple Silicon GPUs is texture-sampler-limited; ALU is plentiful. Holding texture samples constant at 5 across all 33 variants means switching color/tier has zero perf impact.

## References

- **WWDC20 "Optimize Metal apps and games with GPU counters"** — texture sampler is the limiter for post-processing.
- **WWDC16 "Advanced Metal Shader Optimization"** — texture reads cost hundreds of cycles.
- **[RasterGrid: Efficient Gaussian blur with linear sampling](https://www.rastergrid.com/blog/2010/09/efficient-gaussian-blur-with-linear-sampling/)** — validates 9-tap → 5-tap is a normal target.
- **[Qwerasd CRTS port (Tim Lottes, public domain)](https://github.com/rbarrielabrystech/ghostty-time-machine/blob/main/shaders/crt.glsl)** — peak-channel tonemap, linear-space blur.
- **[marcellobarile crt-phosphor](https://github.com/marcellobarile/ghostty-chrome-decay/blob/main/shaders/crt-phosphor.glsl)** — Reinhard tonemap + mix-back-original.
- **[Sinacosa crt-ghostty-shader](https://github.com/Sinacosa/crt-ghostty-shader/blob/main/crt.glsl)** — polynomial vignette, `iBackgroundColor` uniform.
- **[bcjordan ghost-rice (sarphiv)](https://github.com/bcjordan/ghost-rice/blob/main/shaders/crt.glsl)** — daily-driver subtlety.
- **[Ghostty issue #7747 — SIGUSR2 reload](https://github.com/ghostty-org/ghostty/issues/7747)** — confirms SIGUSR2 is the only safe reload signal.
