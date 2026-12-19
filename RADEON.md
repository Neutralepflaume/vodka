# VODKA 0.8.1 · Radeon RX 6600 experiment

This branch ports the Radeon changes from my 0.7.7 experimental build to [upstream v0.8.1](https://github.com/skuza-oss/vodka/releases/tag/v0.8.1). It keeps the upstream AMD branch cleanup and ray-query guards. The screen-probe value placement work follows [PR #3586](https://github.com/skuza-oss/vodka/pull/3586) and [issue #3576](https://github.com/skuza-oss/vodka/issues/3576). The exact-half experiment is based on work in larp-more-better.

## Three single runs

RX 6600 8 GB, Ryzen 5 5500, 1920 × 1080, Series S, hardware ray tracing, FSR and XeSS 2× frame generation. The FPS column counts rendered frames before interpolation. All three runs used the same copied save, stationary camera, stream budget 1400, card budget 6400, 60 FPS test cap, 1 MB kept mips and nine pipeline workers. Each started with a separate cold cache. Sampling began after at least 60 seconds with no pending pipelines or missing draws. Each window covered about 122 seconds and 24 host reports. Captures were taken outside the scored windows.

| Build | Rendered FPS | Graphics queue ms | Copy wait ms | VRAM MB | Windows budget MB | Draws/frame |
|---|---:|---:|---:|---:|---:|---:|
| Previous 0.7.7 Radeon v17 | 27.13 | 31.68 | 4.49 | 6510 | 6506 | 2511 |
| Official 0.8.0 | 32.79 | 24.62 | 4.45 | 6343 | 6525 | 2638 |
| 0.8.1 with this profile | 35.09 | 22.66 | 4.49 | 6136 | 6520 | 2563 |

Run order was official 0.8.0, modified 0.8.1, then the previous 0.7.7 Radeon v17 with its matching shader pack. The old build used the same 1400 stream budget for this comparison instead of its usual 1800. Against v17, the new port gained 29.3% rendered FPS and used 374 MB less VRAM. Both reported 14 host intervals over 100 ms. Compute shader a53a7977fe762268 averaged 5.671 ms on v17, 0.199 ms on official 0.8.0 and 0.168 ms on the port. The large improvement on this shader was already present upstream in this comparison.

Against official 0.8.0 the observed difference was +7.0% rendered FPS and about 207 MB less VRAM. Draw count was 2.9% lower in the second run. Host intervals above 100 ms numbered 15 and 14. These measurements do not isolate individual patches or demonstrate better hitch behavior. Three post-run frames per build showed no obvious missing geometry or textures. Motion, dense scenes, other adapters and long sessions still need testing.

## Reproduce the profile

Build the Windows core from this branch with the upstream toolchain and matching v0.8.1 replacement shaders. Use a separate cache. Translator inputs changed and the first preparation can take a long time. Use a new PowerShell session in this checkout and run the following before launching the built core from that session.

```powershell
$profileSettings = & ./scripts/radeon-stage2.ps1 -Fast2302 -ReduceScratch -EarlyCopyKB 256
foreach ($pair in $profileSettings.Environment.GetEnumerator()) {
    Set-Item "Env:$($pair.Key)" $pair.Value
}
$env:LARP_PRELOAD_NO_DEPTH = 'drawn'
$env:LARP_HEAP_DIRECT = '1'
$env:LARP_PIPELINE_WORKERS = '9'
$env:LARP_KEPT_MIPS_MB = '1'
$env:LARP_LAZY_PIPELINES = '1'
$env:LARP_RT = 'hardware'
```

Use the same environment for shader preparation and play. Pass --console series-s to both and --stream-budget 1400 --card-budget 6400 to run. The profile uses a 256 MB extra reserve, copy-slab budget gating, 256 KiB early copy threshold, the 54-program fast-FP list plus 2302 and the 6697 / 9c15 aggsink profiles. The upstream copy threshold remains 2 MiB without an override. The extra eight fast-FP candidates, exact FP16, mip reuse and small hash-buffer gap placement are optional and were off in this comparison. Leave the RT position copies intact.

The port passed 87 focused GPU tests, 11 shader tests, 12 key tests, five compatibility checks and two separate D3D12 device test runs in the test configuration. The compatibility checks pin the modified translator and verify the official replacement shader hashes.
