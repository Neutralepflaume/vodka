# Return process-local settings for a test harness. No persistent environment changes.
param(
    [ValidateRange(0,600)][int]$ExtraMB = 256,
    [switch]$Fast2302,
    [switch]$ReduceScratch,
    [switch]$FastLighting,
    [switch]$ReuseMips,
    [ValidateRange(0,2048)][int]$EarlyCopyKB = 256
)
$ErrorActionPreference = 'Stop'
$settings = [ordered]@{
    LARP_COPY_SLAB_BUDGET = '1'
    LARP_CARD_EXTRA_MB = "$ExtraMB"
}
if ($ReduceScratch) {
    $settings.LARP_SHADER_PROFILES = '6697dff15287e544=aggsink,9c15f00bc28065f6=aggsink'
}
if ($EarlyCopyKB -ne 2048) {
    $settings.LARP_COPY_EARLY_KB = "$EarlyCopyKB"
}
if ($ReuseMips) {
    $settings.LARP_KEPT_MIPS_MB = "16"
    $settings.LARP_MIP_REUSE = "1"
}
if ($Fast2302 -or $FastLighting) {
    # The environment replaces the entire list. Preserve the branch baseline.
    $source = Get-Content -Raw -LiteralPath "$PSScriptRoot/../crates/larp-shader/src/emit/mod.rs"
    $body = [regex]::Match($source, '(?s)const FAST_FP_LIST: .*?= &\[(.*?)\];')
    if (-not $body.Success) { throw 'Fast-FP list missing' }
    $ids = @([regex]::Matches($body.Groups[1].Value, '0x([0-9a-f]{16})') |
        ForEach-Object { $_.Groups[1].Value })
    if ($ids.Count -ne 54) { throw 'Recheck the baseline before extending it' }
    if ($Fast2302) { $ids += '230256e20bfd61ab' }
    if ($FastLighting) {
        # Offline gfx1032 screen. Recheck temporal stability before enabling by default.
        $ids += @(
            '71883e40620a567a', '8a7b68076089f7a8', 'bc6ca78d5425c179',
            '922e1d0ee1e19a85', '764ca63daec9c616', '44dfb4c9f4f58355',
            'a2352b9e2e9687eb', '3d547602bdedb4eb'
        )
    }
    $settings.LARP_AMD_FAST_FP_LIST = $ids -join ','
}
[pscustomobject]@{
    RunArguments = @('--stream-budget', '1400')
    Environment = $settings
}
