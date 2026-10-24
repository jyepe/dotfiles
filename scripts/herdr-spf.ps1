# herdr-spf.ps1 - superfile picker wired to Herdr tabs.
# Opened as a Herdr popup keybinding: runs spf in chooser mode. Pressing e
# (or Enter) on a file, or E on the current directory, closes the popup and
# opens a new Herdr tab running nvim at that location. Quitting with q/esc
# writes no chooser file: the popup just closes and nothing is opened.
#
# Quoting notes (Windows; popup commands run through cmd.exe /d /c, pane
# shells are pwsh):
# - The picked path never appears inside the pane command string. For files it
#   travels as one --env SPF_TARGET=<leaf> argument (Windows filenames cannot
#   contain double quotes, so native argv quoting stays intact); the pane
#   command is the static text 'nvim $env:SPF_TARGET' and pwsh expands it as a
#   single argument even when the name contains spaces.
# - --cwd values may contain spaces but never embedded quotes; PS native argv
#   quoting handles that.

[CmdletBinding()]
param(
    # Test hook: stand in for the path spf would have written; skips launching spf.
    [string]$PickOverride
)

$ErrorActionPreference = 'Stop'

if (-not $env:HERDR_BIN_PATH) {
    Write-Host 'herdr-spf: HERDR_BIN_PATH is missing; run this from a Herdr popup.'
    Start-Sleep -Seconds 3
    exit 1
}

if ($PickOverride) {
    $picked = $PickOverride
} else {
    $chooser = Join-Path $env:TEMP ('spf-chooser-' + [guid]::NewGuid().ToString('N') + '.txt')

    # Start superfile where the underlying pane is, when Herdr can tell us.
    if ($env:HERDR_ACTIVE_PANE_CWD -and
        (Test-Path -LiteralPath $env:HERDR_ACTIVE_PANE_CWD -PathType Container)) {
        Set-Location -LiteralPath $env:HERDR_ACTIVE_PANE_CWD
    }

    & spf --chooser-file $chooser

    # No chooser file means the user quit with q/esc: nothing to open.
    if (-not (Test-Path -LiteralPath $chooser)) { exit 0 }
    $raw = Get-Content -LiteralPath $chooser -Raw -Encoding UTF8
    Remove-Item -LiteralPath $chooser -Force -ErrorAction SilentlyContinue

    # Multi-select writes newline-separated paths; take the first.
    $lines = @($raw -split "`r?`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' })
    if ($lines.Count -eq 0) { exit 0 }
    $picked = $lines[0]
}

if (-not $picked -or -not (Test-Path -LiteralPath $picked)) { exit 0 }

$isDir = Test-Path -LiteralPath $picked -PathType Container
$leaf = Split-Path $picked -Leaf
if (-not $leaf) { $leaf = $picked }

if ($isDir) {
    $root = $picked
    $paneCommand = 'nvim .'
} else {
    $root = Split-Path $picked -Parent
    if (-not $root) { $root = $picked }
    $paneCommand = 'nvim $env:SPF_TARGET'
}

$createArgs = @('tab', 'create')
if ($env:HERDR_ACTIVE_WORKSPACE_ID) {
    $createArgs += @('--workspace', $env:HERDR_ACTIVE_WORKSPACE_ID)
}
$createArgs += @('--label', $leaf, '--cwd', $root, '--focus')
if (-not $isDir) {
    $createArgs += @('--env', ('SPF_TARGET=' + $leaf))
}

$resp = & $env:HERDR_BIN_PATH @createArgs | Out-String
if ($LASTEXITCODE -ne 0) {
    Write-Host 'herdr-spf: failed to create tab:'
    Write-Host $resp
    Start-Sleep -Seconds 3
    exit 1
}

$paneId = ($resp | ConvertFrom-Json).result.root_pane.pane_id
if (-not $paneId) {
    Write-Host 'herdr-spf: could not read the new tab pane id.'
    Start-Sleep -Seconds 3
    exit 1
}

& $env:HERDR_BIN_PATH pane run $paneId $paneCommand
exit $LASTEXITCODE
