<#
.SYNOPSIS
    Publica automaticamente o proximo post "pronto" da fila (Imagens\posts\vitrine\fila-posts.json)
    no Instagram Comercial @novanexaki usando a API oficial Meta Instagram Graph API v22.0.

.NOTES
    A Instagram Graph API exige que a imagem esteja acessivel via URL publica HTTPS (por isso as imagens
    em Imagens/posts/vitrine/ devem estar publicadas no deploy da Vercel em www.downtopia.com.br).

.EXAMPLE
    .\automacao\instagram-api-publish.ps1 -Quantidade 1
#>
param(
    [int]$Quantidade = 1,
    [string]$ProductId = "",
    [switch]$Simular
)

$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$rootDir = Split-Path -Parent $scriptDir
$envFile = Join-Path $scriptDir ".env"
$filaPath = Join-Path $rootDir "Imagens\posts\vitrine\fila-posts.json"

function Load-DotEnv($path) {
    $vars = @{}
    if (-not (Test-Path $path)) { return $vars }
    foreach ($line in Get-Content $path -Encoding UTF8) {
        $t = $line.Trim()
        if (-not $t -or $t.StartsWith("#")) { continue }
        $idx = $t.IndexOf("=")
        if ($idx -gt 0) {
            $k = $t.Substring(0, $idx).Trim()
            $v = $t.Substring($idx + 1).Trim().Trim('"').Trim("'")
            $vars[$k] = $v
        }
    }
    return $vars
}

$cfg = Load-DotEnv $envFile
$igUserId = $cfg["IG_USER_ID"]
$token = $cfg["IG_ACCESS_TOKEN"]
$defaultHost = if ($token -and $token.StartsWith("EAA")) { "https://graph.facebook.com" } else { "https://graph.instagram.com" }
$igApiHost = if ($cfg["IG_API_HOST"]) { $cfg["IG_API_HOST"].TrimEnd("/") } else { $defaultHost }
$baseUrl = if ($cfg["SITE_BASE_URL"]) { $cfg["SITE_BASE_URL"].TrimEnd("/") } else { "https://www.downtopia.com.br" }

if (-not $token -or $token -eq "seu_long_lived_page_access_token") {
    Write-Warning "IG_ACCESS_TOKEN nao configurado em $envFile."
    Write-Output "Gere o token em Meta for Developers -> 2. Gerar tokens de acesso e cole em automacao\.env."
    exit 1
}

if (-not $igUserId -or $igUserId -eq "seu_instagram_business_account_id") {
    Write-Output "Descobrindo IG_USER_ID automaticamente via $igApiHost/v22.0/me ..."
    $me = Invoke-RestMethod -Uri "$igApiHost/v22.0/me?fields=id,username&access_token=$([Uri]::EscapeDataString($token))" -Method Get -TimeoutSec 20
    if ($me.id) {
        $igUserId = [string]$me.id
        Write-Output "Conta Instagram verificada: @$($me.username) (IG_USER_ID: $igUserId)"
    } else {
        Write-Error "Nao foi possivel identificar o IG_USER_ID automaticamente."
        exit 1
    }
}

if (-not (Test-Path $filaPath)) {
    Write-Error "Fila de posts nao encontrada: $filaPath. Execute gerar-posts-vitrine.ps1 primeiro."
    exit 1
}

$rawFila = Get-Content $filaPath -Raw -Encoding UTF8 | ConvertFrom-Json
$fila = if ($rawFila -is [System.Array]) { $rawFila } else { @($rawFila) }
if ($ProductId) {
    $pendentes = @($fila | Where-Object { $_.id -eq $ProductId -and $_.status -eq "pronto" } | Select-Object -First 1)
} else {
    $pendentes = @($fila | Where-Object { $_.status -eq "pronto" } | Select-Object -First $Quantidade)
}

if ($pendentes.Count -eq 0) {
    Write-Output "Nenhum post com status 'pronto' na fila."
    exit 0
}

foreach ($item in $pendentes) {
    $fileName = Split-Path -Leaf $item.imagemPost
    $imageUrl = "$baseUrl/Imagens/posts/vitrine/$fileName"
    $caption = Get-Content $item.legendaArquivo -Raw -Encoding UTF8

    if ($Simular) {
        Write-Output "[SIMULACAO] Publicaria: $imageUrl"
        Write-Output "Legenda ($($caption.Length) chars): $($caption.Substring(0, [math]::Min(120, $caption.Length)))..."
        continue
    }

    Write-Output "1/2 Criando container de midia no Instagram para $fileName ($imageUrl)..."
    $createUri = "$igApiHost/v22.0/$igUserId/media"
    $createBody = @{
        image_url    = $imageUrl
        caption      = $caption
        access_token = $token
    }
    try {
        $container = Invoke-RestMethod -Uri $createUri -Method Post -Body $createBody -TimeoutSec 30
    } catch {
        $errBody = ""
        if ($_.Exception.Response) {
            $sr = New-Object System.IO.StreamReader($_.Exception.Response.GetResponseStream())
            $errBody = $sr.ReadToEnd()
            $sr.Close()
        }
        throw "Erro Meta API ao criar container: $errBody | $_"
    }
    if (-not $container.id) { throw "Falha ao criar container de midia." }

    Start-Sleep -Seconds 4

    Write-Output "2/2 Publicando midia $($container.id) no feed @novanexaki..."
    $pubUri = "$igApiHost/v22.0/$igUserId/media_publish"
    $pubBody = @{
        creation_id  = $container.id
        access_token = $token
    }
    $pub = Invoke-RestMethod -Uri $pubUri -Method Post -Body $pubBody -TimeoutSec 30

    $item.status = "publicado"
    $item | Add-Member -NotePropertyName "publicadoEm" -NotePropertyValue ((Get-Date).ToString("dd/MM/yyyy HH:mm")) -Force
    $item | Add-Member -NotePropertyName "instagramMediaId" -NotePropertyValue $pub.id -Force
    Write-Output "Publicado com sucesso! Media ID: $($pub.id)"
}

if (-not $Simular) {
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($filaPath, (ConvertTo-Json -InputObject $fila -Depth 5), $utf8NoBom)
}
