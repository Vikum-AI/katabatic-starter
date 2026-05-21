# Cross-platform setup for Windows (PowerShell 5.1+).
param(
    [switch]$Clean,
    [switch]$EnsurePythonOnly
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
Set-Location $Root

function Write-Info([string]$Message) { Write-Host $Message }

function Test-Python311([string[]]$CommandParts) {
    try {
        & $CommandParts[0] ($CommandParts[1..($CommandParts.Length - 1)] + @(
            "-c", "import sys; sys.exit(0 if sys.version_info[:2]==(3,11) else 1)"
        )) 2>$null | Out-Null
        return $LASTEXITCODE -eq 0
    } catch {
        return $false
    }
}

function Find-Python311 {
    $candidates = @(
        ,@("python3.11"),
        ,@("py", "-3.11"),
        ,@("python3"),
        ,@("python")
    )
    foreach ($parts in $candidates) {
        $exe = $parts[0]
        if (-not (Get-Command $exe -ErrorAction SilentlyContinue)) { continue }
        if (Test-Python311 $parts) {
            return ,$parts
        }
    }
    return $null
}

function Refresh-Path {
    $env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" +
        [System.Environment]::GetEnvironmentVariable("Path", "User")
}

function Install-Uv {
    if (Get-Command uv -ErrorAction SilentlyContinue) { return }
    Write-Info "Installing uv (portable Python bootstrap)..."
    irm https://astral.sh/uv/install.ps1 | iex
    $uvBin = Join-Path $env:USERPROFILE ".local\bin"
    if (Test-Path $uvBin) {
        $env:Path = "$uvBin;$env:Path"
    }
}

function Install-Python-Uv {
    Install-Uv
    Write-Info "Installing Python 3.11 via uv..."
    uv python install 3.11 | Out-Null
    $py = (uv python find 3.11).Trim()
    return ,@($py)
}

function Install-Python-Winget {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        return $false
    }
    Write-Info "Installing Python 3.11 with winget..."
    try {
        winget install -e --id Python.Python.3.11 `
            --accept-package-agreements --accept-source-agreements `
            --disable-interactivity 2>$null
    } catch {
        winget install -e --id Python.Python.3.11 `
            --accept-package-agreements --accept-source-agreements
    }
    Start-Sleep -Seconds 5
    Refresh-Path
    return $true
}

function Install-Python-Choco {
    if (-not (Get-Command choco -ErrorAction SilentlyContinue)) {
        return $false
    }
    Write-Info "Installing Python 3.11 with Chocolatey..."
    choco install python311 -y --no-progress
    Refresh-Path
    return $true
}

function Install-Python {
    $usedPkg = $false
    if (Install-Python-Winget) { $usedPkg = $true }
    elseif (Install-Python-Choco) { $usedPkg = $true }
    else {
        return Install-Python-Uv
    }
    if ($usedPkg) {
        $found = Find-Python311
        if ($found) { return $found }
        throw "Python 3.11 was installed but is not on PATH yet. Close this terminal, open a new one, and run setup again."
    }
}

function Invoke-Python311([string[]]$CommandParts, [string[]]$SetupArgs) {
    $allArgs = $CommandParts[1..($CommandParts.Length - 1)] + @("$Root\scripts\setup.py") + $SetupArgs
    & $CommandParts[0] @allArgs
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

function Ensure-Python311 {
    $found = Find-Python311
    if ($found) {
        Write-Info ("Found Python 3.11: " + ($found -join " "))
        return $found
    }
    Write-Info "Python 3.11 not found; installing..."
    $installed = Install-Python
    if (-not $installed) {
        throw "Failed to install Python 3.11."
    }
    if ($installed[0] -match '[/\\]' -or $installed[0] -like '*.exe') {
        Write-Info ("Installed Python 3.11: " + $installed[0])
        return $installed
    }
    $found = Find-Python311
    if (-not $found) {
        throw "Python 3.11 still not available after install. Restart the terminal and run setup again."
    }
    Write-Info ("Found Python 3.11: " + ($found -join " "))
    return $found
}

if ($Clean) {
    if (Get-Command python3 -ErrorAction SilentlyContinue) {
        python3 "$Root\scripts\setup.py" --clean
    } elseif (Get-Command python -ErrorAction SilentlyContinue) {
        python "$Root\scripts\setup.py" --clean
    } elseif (Test-Path "$Root\.venv") {
        Remove-Item -Recurse -Force "$Root\.venv"
        Write-Info "Removed .venv"
    }
    exit 0
}

$py = Ensure-Python311
if ($EnsurePythonOnly) { exit 0 }

$setupArgs = @()
Invoke-Python311 $py $setupArgs
