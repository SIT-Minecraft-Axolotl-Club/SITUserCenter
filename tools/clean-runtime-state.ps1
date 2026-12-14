<#
.SYNOPSIS
    Remove runtime state that must never be shipped in a Blessing Skin release archive.

.DESCRIPTION
    tools/release.ps1 archives the working tree verbatim, `storage` included.
    If that tree has ever been booted (install wizard finished, one page rendered,
    PHPUnit executed), `storage` contains `install.lock`, compiled Twig/Blade
    templates, logs and test artefacts.  Shipping `storage/install.lock` makes a
    fresh deployment think it is already installed:

      * bootstrap/chkenv.php is skipped (public/index.php checks install.lock),
        so `.env` and APP_KEY are never generated;
      * App\Http\Middleware\RedirectToSetup no longer redirects to /setup;
      * the first option() call in AppServiceProvider::boot() queries the
        unconfigured database and the whole site answers HTTP 500.

    Run this immediately before creating the archive.

.PARAMETER Root
    Repository root.  Defaults to the parent directory of this script (tools/..).
#>
[CmdletBinding()]
param(
    [string]$Root = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path (Join-Path $Root 'artisan'))) {
    throw "'$Root' does not look like a Blessing Skin checkout (artisan not found)."
}

function Remove-IfExists([string]$RelativePath) {
    $full = Join-Path $Root $RelativePath
    if (Test-Path $full) {
        Remove-Item $full -Recurse -Force
        Write-Host "removed  $RelativePath"
    }
}

# 1. installation marker + generated secrets + environment file
Remove-IfExists 'storage/install.lock'
Remove-IfExists 'storage/options.php'
Remove-IfExists '.env'

# 2. logs
$logs = Join-Path $Root 'storage/logs'
if (Test-Path $logs) {
    Get-ChildItem $logs -File -Force | Where-Object { $_.Name -ne '.gitignore' } | ForEach-Object {
        Remove-Item $_.FullName -Force
        Write-Host "removed  storage/logs/$($_.Name)"
    }
}

# 3. compiled views, cache, sessions, debugbar data (keep the .gitignore placeholders)
foreach ($dir in 'storage/framework/views', 'storage/framework/cache', 'storage/framework/sessions', 'storage/debugbar') {
    $full = Join-Path $Root $dir
    if (-not (Test-Path $full)) { continue }
    Get-ChildItem $full -Force | Where-Object { $_.Name -ne '.gitignore' } | ForEach-Object {
        Remove-Item $_.FullName -Recurse -Force
        Write-Host "removed  $dir/$($_.Name)"
    }
}

# 4. PHPUnit leftovers
Remove-IfExists 'storage/framework/testing'

# 5. make sure the archive still carries the (empty) writable directories
foreach ($dir in 'storage/framework/views', 'storage/framework/cache', 'storage/framework/sessions', 'storage/logs', 'storage/debugbar') {
    $full = Join-Path $Root $dir
    if (-not (Test-Path $full)) {
        New-Item -ItemType Directory -Path $full -Force | Out-Null
        Write-Host "created  $dir"
    }
}

# 6. fail loudly if anything slipped through
$leaked = Get-ChildItem (Join-Path $Root 'storage') -Recurse -File -Force |
    Where-Object { $_.Name -ne '.gitignore' }
if ($leaked) {
    $leaked | ForEach-Object { Write-Host "LEAK     $($_.FullName.Substring($Root.Length + 1))" }
    throw 'runtime state is still present in storage/, refusing to continue'
}

Write-Host 'storage/ is clean: the archive can be installed from scratch.' -ForegroundColor Green
