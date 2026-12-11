# Consume a locally built Harness runtime and produce the NSIS installer.
# CI release builds set DSH_DESKTOP_RUNTIME_MODE=pinned and provide dist-exe/.

$ErrorActionPreference = 'Stop'
$appDirectory = Split-Path -Parent $PSScriptRoot
$runtimeMode = if ([string]::IsNullOrWhiteSpace($env:DSH_DESKTOP_RUNTIME_MODE)) {
    'local'
}
else {
    $env:DSH_DESKTOP_RUNTIME_MODE.Trim().ToLowerInvariant()
}
if ($runtimeMode -notin @('local', 'pinned')) {
    throw "Unknown DSH_DESKTOP_RUNTIME_MODE '$runtimeMode'. Use 'local' or 'pinned'."
}

switch ($runtimeMode) {
    'local' {
        if ([string]::IsNullOrWhiteSpace($env:DSH_HARNESS_REPO)) {
            $parentDirectory = Split-Path -Parent $appDirectory
            if ((Split-Path -Leaf $appDirectory) -eq 'desktop-tauri' -and (Split-Path -Leaf $parentDirectory) -eq 'apps') {
                $harnessDirectory = Split-Path -Parent $parentDirectory
            }
            else {
                $harnessDirectory = Join-Path $parentDirectory 'deepseek-harness'
            }
        }
        else {
            $harnessDirectory = (Resolve-Path -LiteralPath $env:DSH_HARNESS_REPO -ErrorAction Stop).Path
        }
        $runtimeSourceDirectory = Join-Path $harnessDirectory 'dist-exe'
        Write-Host "build-installer: consuming the locally compiled Harness runtime from $runtimeSourceDirectory"
    }
    'pinned' {
        $runtimeSourceDirectory = Join-Path $appDirectory 'dist-exe'
        Write-Host "build-installer: consuming the pinned runtime from $runtimeSourceDirectory"
    }
}

$runtimeFiles = @(
    (Join-Path $runtimeSourceDirectory 'deepseek-harness-sdk-runtime-win-x64.exe'),
    (Join-Path $runtimeSourceDirectory 'deepseek-harness-sdk-runtime-win-x64-rg.exe')
)
foreach ($runtimeFile in $runtimeFiles) {
    if (-not (Test-Path -LiteralPath $runtimeFile -PathType Leaf)) {
        if ($runtimeMode -eq 'local') {
            throw "Locally built runtime is missing: $runtimeFile. First run 'pnpm exec tsx scripts/build-exe-for-python-sdk.ts --targets=node24-win-x64' from the deepseek-harness repository."
        }
        throw "Pinned runtime asset is missing: $runtimeFile"
    }
}

$previousRuntimeSource = [Environment]::GetEnvironmentVariable('DSH_DESKTOP_RUNTIME_SOURCE_DIR', 'Process')
try {
    $env:DSH_DESKTOP_RUNTIME_SOURCE_DIR = $runtimeSourceDirectory
    & "$PSScriptRoot\prepare-runtime.ps1"
    if ($LASTEXITCODE -ne 0) {
        throw 'prepare-runtime.ps1 failed.'
    }
}
finally {
    if ($null -eq $previousRuntimeSource) {
        Remove-Item Env:DSH_DESKTOP_RUNTIME_SOURCE_DIR -ErrorAction SilentlyContinue
    }
    else {
        $env:DSH_DESKTOP_RUNTIME_SOURCE_DIR = $previousRuntimeSource
    }
}

& "$PSScriptRoot\prepare-node.ps1"
if ($LASTEXITCODE -ne 0) {
    throw 'prepare-node.ps1 failed.'
}

Push-Location $appDirectory
try {
    cargo tauri build
    if ($LASTEXITCODE -ne 0) {
        throw "cargo tauri build failed with exit code $LASTEXITCODE."
    }
}
finally {
    Pop-Location
}

$installer = Get-ChildItem (Join-Path $appDirectory 'target\release\bundle\nsis\*.exe') |
    Sort-Object LastWriteTime |
    Select-Object -Last 1
if (-not $installer) {
    throw 'cargo tauri build did not produce an NSIS installer.'
}
$size = [math]::Round($installer.Length / 1MB, 1)
Write-Host "build-installer: $($installer.FullName) ($size MB)"
