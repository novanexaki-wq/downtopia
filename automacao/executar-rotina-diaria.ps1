<#
.SYNOPSIS
    Rotina diaria unificada da Downtopia:
    1) Sincroniza novos produtos tech mais vendidos pela API oficial do AliExpress (Tracking ID: Downtopia)
    2) Atualiza vitrine-dados.json e gera novos criativos 1080x1080 + legendas prontas
    3) Se a Meta Instagram Graph API estiver configurada no .env, publica automaticamente o proximo post da fila
    4) Salva log completo em automacao\logs\
#>
param(
    [int]$GerarNovosPosts = 2,
    [int]$PublicarNoInstagram = 1,
    [switch]$UsarHotProducts
)

$ErrorActionPreference = "Continue"
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$logsDir = Join-Path $scriptDir "logs"
New-Item -ItemType Directory -Force -Path $logsDir | Out-Null
$logFile = Join-Path $logsDir ("rotina-" + (Get-Date).ToString("yyyy-MM-dd") + ".log")

function Log-Msg($msg) {
    $linha = "[$(Get-Date -Format 'dd/MM/yyyy HH:mm:ss')] $msg"
    Write-Output $linha
    Add-Content -Path $logFile -Value $linha -Encoding UTF8
}

Log-Msg "=== INICIO ROTINA AUTOMATICA DOWNTOPIA ==="

try {
    Log-Msg "Etapa 1/2: Sincronizando AliExpress API + gerando criativos..."
    $syncArgs = @{
        LimitePorBusca  = 4
        PrecoMinimo     = 50
        VendasMinimas   = 500
        GerarNovosPosts = $GerarNovosPosts
    }
    if ($UsarHotProducts) { $syncArgs["UsarHotProducts"] = $true }
    $outSync = & (Join-Path $scriptDir "aliexpress-api-sync.ps1") @syncArgs 2>&1
    foreach ($l in $outSync) { Log-Msg "  $l" }
} catch {
    Log-Msg "ERRO na sincronizacao AliExpress: $_"
}

# Verifica se Meta Instagram Graph API ja esta configurada
$envPath = Join-Path $scriptDir ".env"
$igPronto = $false
if (Test-Path $envPath) {
    $envTxt = Get-Content $envPath -Raw -Encoding UTF8
    if ($envTxt -match 'IG_USER_ID=\d+' -and $envTxt -notmatch 'seu_long_lived_page_access_token') {
        $igPronto = $true
    }
}

if ($igPronto -and $PublicarNoInstagram -gt 0) {
    try {
        Log-Msg "Etapa 2/2: Publicando $PublicarNoInstagram post(s) no Instagram via Meta Graph API..."
        $outIg = & (Join-Path $scriptDir "instagram-api-publish.ps1") -Quantidade $PublicarNoInstagram 2>&1
        foreach ($l in $outIg) { Log-Msg "  $l" }
    } catch {
        Log-Msg "ERRO ao publicar no Instagram: $_"
    }
} else {
    Log-Msg "Etapa 2/2: Meta Instagram Graph API ainda nao configurada em automacao\.env — posts salvos na fila local."
}

Log-Msg "=== FIM ROTINA AUTOMATICA DOWNTOPIA ==="
