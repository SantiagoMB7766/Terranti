param([string]$Godot = "", [switch]$Long, [switch]$Play)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$logDir = Join-Path $root 'build\diagnostico'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
$report = Join-Path $logDir $(if ($Play) {'LANZAMIENTO.txt'} else {'INFORME.txt'})
Set-Content -LiteralPath $report -Value "TERRANTI ALFA 0.14 - $(Get-Date -Format s)" -Encoding UTF8
function Note([string]$Message) { Write-Host $Message; Add-Content -LiteralPath $report -Value $Message -Encoding UTF8 }
try {
    if (!$Godot) {
        $candidate = Get-Command godot, godot4 -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($candidate) { $Godot = $candidate.Source }
    }
    if (!$Godot) {
        Add-Type -AssemblyName System.Windows.Forms
        $dialog = New-Object System.Windows.Forms.OpenFileDialog
        $dialog.Title = 'Selecciona el ejecutable de Godot (preferiblemente _console.exe)'
        $dialog.Filter = 'Godot ejecutable (*.exe)|*.exe'
        if ($dialog.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { throw 'No se selecciono Godot.' }
        $Godot = $dialog.FileName
    }
    $Godot = (Resolve-Path -LiteralPath $Godot).Path
    Note "Godot: $Godot"
    Note "Proyecto: $root"
    if ($Play) {
        # A source ZIP has no .godot cache; import before launching the scene.
        Note 'Importando recursos antes de jugar...'
        $importLog = Join-Path $logDir 'importacion-para-jugar.txt'
        $importProcess = Start-Process -FilePath $Godot -ArgumentList @('--headless','--editor','--import','--quit','--path', ('"'+$root+'"')) -RedirectStandardOutput $importLog -RedirectStandardError (Join-Path $logDir 'importacion-para-jugar.err.txt') -PassThru -NoNewWindow
        if (!$importProcess.WaitForExit(180000)) {
            try { $importProcess.Kill() } catch {}
            throw 'La importacion tardo demasiado. Revisa los registros de diagnostico.'
        }
        $importProcess.Refresh()
        $importErrors = Get-Content -LiteralPath (Join-Path $logDir 'importacion-para-jugar.err.txt') -ErrorAction SilentlyContinue
        if ($importProcess.ExitCode -ne 0 -or (($importErrors -join "`n") -match 'SCRIPT ERROR|Parse Error|ERROR:')) {
            throw 'No se pudieron importar los recursos. Revisa los registros de diagnostico.'
        }
        Start-Process -FilePath $Godot -ArgumentList @('--path', ('"'+$root+'"')) -WorkingDirectory $root
        exit 0
    }
    function Run-Step([string]$Name, [string[]]$ArgsList, [int]$Timeout = 180, [string]$Marker = '') {
        $stdout = Join-Path $logDir "$Name.out.txt"
        $stderr = Join-Path $logDir "$Name.err.txt"
        $engineLog = Join-Path $logDir "$Name.godot.txt"
        Remove-Item -LiteralPath $engineLog -ErrorAction SilentlyContinue
        $all = @('--headless', '--path', ('"'+$root+'"'), '--log-file', ('"'+$engineLog+'"')) + $ArgsList
        Note "[COMPROBANDO] $Name"
        $proc = Start-Process -FilePath $Godot -ArgumentList $all -RedirectStandardOutput $stdout -RedirectStandardError $stderr -PassThru -NoNewWindow
        if (!$proc.WaitForExit($Timeout * 1000)) {
            try { $proc.Kill() } catch {}
            throw "Tiempo maximo superado en $Name. Consulta $stdout y $stderr."
        }
        $proc.Refresh()
        $lines = @()
        foreach ($file in @($stdout,$stderr,$engineLog)) {
            if (Test-Path -LiteralPath $file) { $lines += Get-Content -LiteralPath $file }
        }
        $errors = @($lines | Select-String -Pattern 'SCRIPT ERROR|Parse Error|Parser Error|Compile Error|ERROR:|^FAIL:' | ForEach-Object {$_.Line} | Select-Object -Unique)
        if ($proc.ExitCode -ne 0 -or $errors.Count -gt 0 -or ($Marker -and !(($lines -join "`n").Contains($Marker)))) {
            Note "[FALLO] $Name (codigo $($proc.ExitCode))"
            foreach ($line in $errors) { Note $line }
            throw "Revisa los archivos de $Name en build\diagnostico."
        }
        Note "[OK] $Name"
    }
    Run-Step '01-importacion' @('--editor','--import','--quit') 180
    $scripts = @(Get-ChildItem -LiteralPath (Join-Path $root 'scripts') -Filter '*.gd') + @(Get-ChildItem -LiteralPath (Join-Path $root 'tests') -Filter '*.gd')
    foreach ($script in $scripts) {
        $relative = 'res://' + $script.Directory.Name + '/' + $script.Name
        Run-Step ('parse-'+$script.BaseName) @('--check-only','--script',$relative) 60
    }
    Run-Step '02-regresiones' @('--script','res://tests/test_regressions.gd') 180 'TERRANTI_REGRESSIONS_DONE'
    Run-Step '02b-alfa04' @('--script','res://tests/test_alpha04.gd') 180 'TERRANTI_ALPHA04_DONE'
    Run-Step '02c-alfa05' @('--script','res://tests/test_alpha05.gd') 180 'TERRANTI_ALPHA05_DONE'
    Run-Step '02d-alfa07' @('--script','res://tests/test_alpha07.gd') 180 'TERRANTI_ALPHA07_DONE'
    Run-Step '02e-alfa08' @('--script','res://tests/test_alpha08.gd') 180 'TERRANTI_ALPHA08_DONE'
    Run-Step '02f-alfa09' @('--script','res://tests/test_alpha09.gd') 180 'TERRANTI_ALPHA09_DONE'
    Run-Step '02g-alfa10' @('--script','res://tests/test_alpha10.gd') 180 'TERRANTI_ALPHA10_DONE'
    Run-Step '02g2-alfa11' @('--script','res://tests/test_alpha11.gd') 180 'TERRANTI_ALPHA11_DONE'
    Run-Step '02g3-alfa12' @('--script','res://tests/test_alpha12.gd') 180 'TERRANTI_ALPHA12_DONE'
    Run-Step '02g5-alfa14' @('--script','res://tests/test_alpha14.gd') 180 'TERRANTI_ALPHA14_DONE'
    Run-Step '02g4-alfa13' @('--script','res://tests/test_alpha13.gd') 180 'TERRANTI_ALPHA13_DONE'
    Run-Step '02g-alfa15' @('--script','res://tests/test_alpha15.gd') 180 'TERRANTI_ALPHA15_DONE'
    Run-Step '02g-alfa16' @('--script','res://tests/test_alpha16.gd') 180 'TERRANTI_ALPHA16_DONE'
    Run-Step '02g-alfa17' @('--script','res://tests/test_alpha17.gd') 180 'TERRANTI_ALPHA17_DONE'
    Run-Step '02g-alfa18' @('--script','res://tests/test_alpha18.gd') 180 'TERRANTI_ALPHA18_DONE'
    Run-Step '02g-alfa19' @('--script','res://tests/test_alpha19.gd') 180 'TERRANTI_ALPHA19_DONE'
    Run-Step '02g-alfa20' @('--script','res://tests/test_alpha20.gd') 180 'TERRANTI_ALPHA20_DONE'
    Run-Step '02g-alfa21' @('--script','res://tests/test_alpha21.gd') 180 'TERRANTI_ALPHA21_DONE'
    Run-Step '02g-alfa22' @('--script','res://tests/test_alpha22.gd') 180 'TERRANTI_ALPHA22_DONE'
    Run-Step '02g-alfa23' @('--script','res://tests/test_alpha23.gd') 180 'TERRANTI_ALPHA23_DONE'
    Run-Step '02g-alfa24' @('--script','res://tests/test_alpha24.gd') 180 'TERRANTI_ALPHA24_DONE'
    Run-Step '02g-alfa25' @('--script','res://tests/test_alpha25.gd') 180 'TERRANTI_ALPHA25_DONE'
    Run-Step '02g-alfa26' @('--script','res://tests/test_alpha26.gd') 180 'TERRANTI_ALPHA26_DONE'
    Run-Step '02h-resoluciones' @('--script','res://tests/test_interface.gd') 180 'TERRANTI_INTERFACE_DONE'
    Run-Step '03-interfaz' @('--','--smoke-ui') 90 'TERRANTI_UI_SMOKE_DONE'
    if ($Long) {
        Run-Step '03-calendario' @('--script','res://tests/test_calendar_soak.gd') 180 'TERRANTI_CALENDAR_SOAK_DONE'
        Run-Step '04-simulacion-larga' @('--script','res://tests/test_simulation.gd') 600 '"passed":true'
        Run-Step '05-mundos' @('--script','res://tests/test_soak.gd') 600 'TERRANTI_SOAK_DONE'
    }
    Note 'RESULTADO: OK en las pruebas ejecutadas. Falta jugar y validar visualmente en Windows.'
    exit 0
} catch {
    Note ('RESULTADO: FALLO - ' + $_.Exception.Message)
    Note 'Envia INFORME.txt y los registros del paso que ha fallado.'
    exit 1
} finally {
    Write-Host "Informe: $report"
}
