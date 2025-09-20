# Pulisce la RAM liberando la working set dei processi
Write-Host "Pulizia RAM in corso..."

# Se non è amministratore, rilancia se stesso con privilegi elevati
if (-not ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(`
    [Security.Principal.WindowsBuiltInRole]::Administrator)) {
    
    $arguments = "& '" + $myInvocation.MyCommand.Definition + "'"
    Start-Process powershell -Verb runAs -ArgumentList $arguments
    exit
}

# Funzione per liberare RAM dai processi attivi
function Clear-WorkingSet {
    Get-Process | ForEach-Object {
        try {
            [System.Diagnostics.Process]::GetProcessById($_.Id).MinWorkingSet = 1
            [System.Diagnostics.Process]::GetProcessById($_.Id).MaxWorkingSet = 1
        } catch {
            # Ignora errori (es. processi di sistema o accesso negato)
        }
    }
}

# Funzione per liberare cache e avviare garbage collection .NET
function Clear-SystemCache {
    [System.GC]::Collect()
    [System.GC]::WaitForPendingFinalizers()
    [System.GC]::Collect()
}

# Esecuzione
Clear-WorkingSet
Clear-SystemCache

Write-Host "Pulizia completata."
pause
