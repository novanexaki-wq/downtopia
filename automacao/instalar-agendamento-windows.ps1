<#
.SYNOPSIS
    Instala (ou atualiza) uma tarefa agendada no Windows Task Scheduler para rodar a rotina
    automatica da Downtopia todos os dias as 11:00 e 19:00.
#>
param(
    [string]$NomeTarefa = "Downtopia-Vitrine-Diaria",
    [string]$HoraManha = "11:00",
    [string]$HoraNoite = "19:00"
)

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$runner = Join-Path $scriptDir "executar-rotina-diaria.ps1"

$action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$runner`""
$trigger1 = New-ScheduledTaskTrigger -Daily -At $HoraManha
$trigger2 = New-ScheduledTaskTrigger -Daily -At $HoraNoite
$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries

Register-ScheduledTask -TaskName $NomeTarefa -Action $action -Trigger @($trigger1, $trigger2) -Settings $settings -Description "Atualiza Vitrine Downtopia via AliExpress API e publica fila no Instagram" -Force | Out-Null
Write-Output "Tarefa agendada '$NomeTarefa' configurada com sucesso para rodar diariamente as $HoraManha e $HoraNoite!"
