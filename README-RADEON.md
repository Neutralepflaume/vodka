# VODKA v0.7.7 – Radeon RX 6000 night fixes

Branch `v0.7.7-radeon` by **[Neutralepflaume](https://github.com/Neutralepflaume)**: official VODKA v0.7.7 plus three commits for RDNA2 cards (RX 6400 to RX 6950 XT). It helps most at night, where these cards lose the most time, and somewhat by day as well. Everything else is unchanged upstream v0.7.7.

## What it changes

| Commit | What it does | Switch |
|---|---|---|
| Probe ray fix ([skuza-oss/vodka#3586](https://github.com/skuza-oss/vodka/pull/3586), issue [#3576](https://github.com/skuza-oss/vodka/issues/3576)) | `CS_ScreenProbes_ActivateRays` (`39f0e9aeb156a61c`) ran out of registers on Radeon and spilled to memory. It took ~2.8 ms per frame at night on v0.7.7, and up to ~100 ms in long sessions with full VRAM. With the fix it takes 0.07 ms. | `LARP_PLACE_VALUES` (on, `=0` turns it off) |
| Fast float math for 54 programs | On Radeon, v0.7.7 keeps fast float math off for every program. These 54 were each checked on an RX 6600, first with RGA and then in play (no NaN/Inf, no visible change). They take the mask other GPUs already use. The night lighting compute `a53a7977fe762268` gets ~25 % cheaper. | `LARP_AMD_FAST_FP_LIST` (replaces the list, empty = off) |
| Three switches on by default | `LARP_LOOP_EXIT`, `LARP_UNIFORM_FIRST_LANE`, `LARP_PIXEL_WAVE_SKIP`. About 1 % at night, no artefacts seen. | each `=0` turns it off |

Which cards are affected:
- **Probe fix:** every Radeon card.
- **Fast-math list:** every Radeon card except RX 9000. It was only measured on RDNA2 (RX 6600), so reports from RX 5000/7000 owners are welcome.
- **NVIDIA and Intel:** unchanged.

## Measured

Test setup:
- RX 6600 8 GB (PCIe 4.0 x8), Ryzen 5 5500, 24 GB DDR4, 1080p with FSR.
- Same save at dusk going into night, same scripted camera path. `LARP_CARD_TIMES` was on, and GPU time per frame was counted from minute 2.

| Build | GPU ms / frame | vs. official |
|---|---|---|
| official v0.7.7 | 49.6 | – |
| probe ray fix only | 47.9 | −3.9 % |
| this branch (all three) | ~42.5 | **−14 % (≈ +17 % FPS)** |

### Day and night

All changes are always active, day and night. They help most at night, because that is when the expensive lighting shaders run.

The day figures below are **estimates**, not an A/B measurement. They come from a two-hour play session on this branch (day, night, flying, fog, missions, shootouts) with `LARP_CARD_TIMES`, and are derived like this:
1. Take each phase's GPU time spent in the 54 listed programs.
2. Assume the speed-up measured at night: listed programs run ~28 % faster, so official v0.7.7 would spend ~39 % more on them.
3. Add 0.5–2.7 ms for the probe ray fix: 2.7 ms measured at night, not measured by day.
4. Add ~1 % for the three switches.

| Phase (RX 6600, 1080p FSR) | frame time on this branch | estimated gain vs. official v0.7.7 |
|---|---|---|
| Night, town and interiors | 55 ms (18 FPS) | **+15–17 % FPS** (measured at night: −14 % GPU time) |
| Morning fog | 54 ms (19 FPS) | ~+5–9 % |
| Day, missions, interiors, shootouts | 61 ms (16–17 FPS) | ~+5–8 % |
| Flying over water and islands | 37 ms (29 FPS) | ~+5–9 % |
| **Mixed play session overall** | – | **~+8–10 % FPS** |

Notes:
- These figures are for a GPU-bound system (the RX 6600 was at 98–100 %, the CPU at ~50 %). On a CPU-bound system the gain is smaller.
- The session ran without crashes or device removal.

## Build

Build it like upstream (see "Build from source" in `README.md`):

```powershell
git clone -b v0.7.7-radeon https://github.com/Neutralepflaume/vodka.git
cd vodka
.\scripts\build-release.ps1 -SkipInstaller
```

Notes:
- The translator changes, so the shader cache is rebuilt once on the first start.
- On AMD that first start can take long, because the driver compiles many pipelines. `LARP_LAZY_PIPELINES=1` shortens it a lot.
- Use a fresh Cargo target directory for this checkout. Do not share one with another VODKA source tree, or a stale build may reuse the wrong cache key.

VODKA is GPL-3.0-or-later. If you hand out a binary built from this branch, publish this source with it.

## Credits

- **Neutralepflaume**:
  - found and reported the probe ray regression (#3576)
  - ported the fix to v0.7.6 and v0.7.7 (#3586)
  - measured and picked the 54-program fast-math list and the default switches
  - did all the measurements above
- **conewaffler**: the value-placement pass behind the probe ray fix ([larpcity/larp#6596](https://github.com/larpcity/larp/pull/6596)).
- **soothad / [eldavier888](https://github.com/eldavier888)**: ported it to VODKA as the probe ray register fix (`eldavier888/vodka@13e6cae`), the basis of the first commit (authored by soothad).
- **[andrewpozdnakov7-jpg](https://github.com/andrewpozdnakov7-jpg)**: first merge of #3586 onto v0.7.7 and the moved translator pin.
- The VODKA maintainers and all contributors listed in `README.md`.
