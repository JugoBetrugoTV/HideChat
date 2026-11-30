# Copies the addon from its working folder into this repository.
# Run it before committing:  .\sync.ps1
$src = Join-Path $PSScriptRoot '..\HideChat'
$dst = Join-Path $PSScriptRoot 'HideChat'
if (-not (Test-Path $src)) { throw "Addon folder not found: $src" }

robocopy $src $dst /MIR /XD .git .release /NFL /NDL /NJH /NJS /NP | Out-Null
if ($LASTEXITCODE -ge 8) { throw "robocopy failed ($LASTEXITCODE)" }

# GitHub shows these from the repository root.
Copy-Item (Join-Path $src 'README.md') (Join-Path $PSScriptRoot 'README.md') -Force
Copy-Item (Join-Path $src 'LICENSE')   (Join-Path $PSScriptRoot 'LICENSE')   -Force
Write-Host 'Synced.'
