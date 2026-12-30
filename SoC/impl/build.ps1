param(
    [ValidateSet('sort', 'course')]
    [string]$Image = 'sort',
    [ValidateSet('cloud', 'ooc')]
    [string]$Target = 'cloud',
    [ValidateSet('block', 'distributed')]
    [string]$Storage = 'block',
    [ValidateRange(0, 1)]
    [int]$Prediction = 1
)

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$images = Join-Path $root "out/soc/$Image"
foreach ($name in 'inst.coe', 'data.coe') {
    if (-not (Test-Path -LiteralPath (Join-Path $images $name))) {
        throw "Missing $name. Run tests/run_soc.py with the intended image first."
    }
}

$vivado = if ($env:VIVADO_BIN) {
    Join-Path $env:VIVADO_BIN 'vivado.bat'
} else {
    (Get-Command vivado.bat).Source
}
$folder = if ($Target -eq 'cloud') { 'cloud' } else { 'impl' }
$name = if ($Target -eq 'cloud' -and $Prediction -eq 1) { $Image } else { "$Image-p$Prediction" }
if ($Storage -eq 'block') { $name += '-bram' }
$script = if ($Target -eq 'cloud') { 'cloud.tcl' } else { 'implement.tcl' }
$build = New-Item -ItemType Directory -Force (Join-Path $root "out/$folder/$name")

Push-Location $build.FullName
try {
    & $vivado -mode batch -source (Join-Path $PSScriptRoot $script) -tclargs $images $Prediction $Storage
    if ($LASTEXITCODE -ne 0) { throw "Vivado failed. See $($build.FullName)/vivado.log" }
} finally {
    Pop-Location
}