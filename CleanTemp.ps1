# PuliziaSicura.ps1
# Script PowerShell per pulire cache e file temporanei con calcolo spazio liberato

# Funzione per verificare privilegi amministrativi
function Test-Admin {
    $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($currentUser)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# Rilancia lo script come amministratore se non lo è
if (-not (Test-Admin)) {
    Write-Host "Richiesta permessi di amministratore..."
    Start-Process -FilePath "powershell.exe" -ArgumentList "-ExecutionPolicy Bypass -File `"$PSCommandPath`"" -Verb RunAs
    exit
}

Write-Host "Pulizia in corso, attendere..."

# Variabile per contare bytes liberati
[int64]$bytesLiberati = 0

# Funzione per cancellare file e contare lo spazio liberato
function Delete-AndCount($path) {
    if (Test-Path $path) {
        # Trova i file corrispondenti
        $files = Get-ChildItem -Path $path -Recurse -File -ErrorAction SilentlyContinue
        foreach ($file in $files) {
            try {
                $size = $file.Length
                Remove-Item -LiteralPath $file.FullName -Force -ErrorAction SilentlyContinue
                $global:bytesLiberati += $size
            } catch {
                # Ignora errori (file in uso, ecc.)
            }
        }
    }
}

# Lista di percorsi da pulire (pattern di file incluso)
$percorsi = @(
    "$env:TEMP\*",
    "$env:TMP\*",
    "C:\Windows\Temp\*",
    "C:\Windows\Prefetch\*",
    "C:\Windows\SoftwareDistribution\Download\*"
)

foreach ($p in $percorsi) {
    Delete-AndCount $p
}

# Pulizia cache Chrome e Edge
$browserPaths = @(
    "$env:LOCALAPPDATA\Google\Chrome\User Data\*",
    "$env:LOCALAPPDATA\Microsoft\Edge\User Data\*"
)

foreach ($profile in $browserPaths) {
    $dirs = Get-ChildItem -Path $profile -Directory -ErrorAction SilentlyContinue
    foreach ($dir in $dirs) {
        Delete-AndCount "$($dir.FullName)\Cache\*"
        Delete-AndCount "$($dir.FullName)\GPUCache\*"
        Delete-AndCount "$($dir.FullName)\Crashpad\reports\*"
    }
}

# Pulizia cache Firefox
$firefoxProfiles = Get-ChildItem -Path "$env:APPDATA\Mozilla\Firefox\Profiles\" -Directory -ErrorAction SilentlyContinue
foreach ($profile in $firefoxProfiles) {
    Delete-AndCount "$($profile.FullName)\cache2\entries\*"
    Delete-AndCount "$($profile.FullName)\minidumps\*"
}

# Pulizia cache Opera
$operaPaths = @(
    "$env:APPDATA\Opera Software\Opera Stable",
    "$env:LOCALAPPDATA\Opera Software\Opera GX Stable"
)
foreach ($op in $operaPaths) {
    Delete-AndCount "$op\Cache\*"
    Delete-AndCount "$op\GPUCache\*"
    Delete-AndCount "$op\Crashpad\reports\*"
}

# Pulizia cache NVIDIA
Delete-AndCount "$env:LOCALAPPDATA\NVIDIA\GLCache\*"
Delete-AndCount "$env:LOCALAPPDATA\NVIDIA Corporation\NV_Cache\*"
Delete-AndCount "C:\ProgramData\NVIDIA Corporation\Drs\*.log"

# Pulizia cache VSCode
Delete-AndCount "$env:APPDATA\Code\Cache\*"
Delete-AndCount "$env:APPDATA\Code\CachedData\*"
Delete-AndCount "$env:APPDATA\Code\GPUCache\*"
Delete-AndCount "$env:APPDATA\Code\Crashpad\reports\*"

# Pulizia cache Visual Studio
$vsDirs = Get-ChildItem -Path "$env:LOCALAPPDATA\Microsoft\VisualStudio\" -Directory -ErrorAction SilentlyContinue
foreach ($vsDir in $vsDirs) {
    Delete-AndCount "$($vsDir.FullName)\ComponentModelCache\*"
}

# Pulizia dump files vari
Delete-AndCount "$env:LOCALAPPDATA\CrashDumps\*.dmp"
Delete-AndCount "$env:LOCALAPPDATA\Temp\*.dmp"
Delete-AndCount "$env:LOCALAPPDATA\Temp\*.mdmp"
Delete-AndCount "C:\Windows\Minidump\*.dmp"

# Mostra spazio liberato
$mb = [math]::Round($bytesLiberati / 1MB, 2)
$gb = [math]::Round($bytesLiberati / 1GB, 3)

Write-Host ""
Write-Host "Pulizia completata."
Write-Host "Spazio liberato: $mb MB ($gb GB)"
Pause
