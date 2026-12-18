# Build OpenFIRE App (ESP32 7.x custom) with dongle link/pedal status support.
# Run from Windows PowerShell (any directory):
#   powershell -ExecutionPolicy Bypass -File build-windows.ps1
# Prereqs: Qt 6.x MinGW build + CMake (both come with the Qt online installer).

param(
    [string]$QtDir   = "C:\Qt\6.9.0\mingw_64",
    [string]$MinGwDir = "C:\Qt\Tools\mingw1310_64",
    [string]$CmakeExe = ""
)

$ErrorActionPreference = "Stop"
$Repo = $PSScriptRoot

# ---- locate CMake (Qt tools or PATH) -----------------------------------------
if (-not $CmakeExe) {
    $candidates = @(
        "$MinGwDir\..\CMake_64\bin\cmake.exe",
        "$MinGwDir\..\CMake\bin\cmake.exe",
        "C:\Program Files\CMake\bin\cmake.exe"
    )
    foreach ($c in $candidates) {
        if (Test-Path $c) { $CmakeExe = $c; break }
    }
}
if (-not $CmakeExe -or -not (Test-Path $CmakeExe)) {
    $cmakeCmd = Get-Command cmake -ErrorAction SilentlyContinue
    if ($cmakeCmd) { $CmakeExe = $cmakeCmd.Source }
}
if (-not $CmakeExe -or -not (Test-Path $CmakeExe)) {
    throw "CMake not found. Pass -CmakeExe <path> or install CMake (Qt online installer: Tools > CMake)."
}

# ---- locate MinGW g++ (default: Qt Tools dir, fallback PATH) ------------------
$gcc = Join-Path $MinGwDir "bin\g++.exe"
if (-not (Test-Path $gcc)) {
    $g = Get-Command g++ -ErrorAction SilentlyContinue
    if ($g) { $gcc = $g.Source; $MinGwDir = Split-Path $g.Source }
    else { throw "MinGW g++ not found. Pass -MinGwDir <path>." }
}

Write-Host "Qt    : $QtDir" -ForegroundColor Cyan
Write-Host "MinGW : $MinGwDir" -ForegroundColor Cyan
Write-Host "CMake : $CmakeExe" -ForegroundColor Cyan

$env:PATH = "$QtDir\bin;$MinGwDir\bin;" + $env:PATH

$BuildDir = Join-Path $Repo "build"
& $CmakeExe -S $Repo -B $BuildDir -G "MinGW Makefiles" `
    -DCMAKE_BUILD_TYPE=Release `
    -DQT_QMAKE_EXECUTABLE="$QtDir\bin\qmake.exe"
if ($LASTEXITCODE -ne 0) { throw "CMake configure failed." }

& $CmakeExe --build $BuildDir --parallel
if ($LASTEXITCODE -ne 0) { throw "Build failed." }

$exe = Get-ChildItem -Path $BuildDir -Recurse -Filter "OpenFIREapp*.exe" | Select-Object -First 1
if ($exe) {
    Write-Host ""
    Write-Host "OK: $($exe.FullName)" -ForegroundColor Green
    Write-Host "Copy it next to your other OpenFIRE portable app files, or run it in place." -ForegroundColor Green
}
