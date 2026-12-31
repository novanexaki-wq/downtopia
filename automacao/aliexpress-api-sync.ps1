<#
.SYNOPSIS
    Consulta a API oficial do AliExpress Affiliate Open Platform (aliexpress.affiliate.hotproduct.query)
    para buscar os produtos de tecnologia mais vendidos no Brasil (BRL) com seu Tracking ID (Downtopia),
    atualiza o vitrine-dados.json e gera automaticamente novos posts via gerar-posts-vitrine.ps1.

.EXAMPLE
    .\automacao\aliexpress-api-sync.ps1 -PalavrasChave "SSD NVMe,Microfone Gamer,Monitor Portatil,Teclado Mecanico" -LimitePorBusca 10
#>
param(
    [string]$PalavrasChave = "NVMe SSD,gaming microphone,gaming headset,mechanical keyboard,gaming mouse,wireless gamepad,portable monitor gaming,USB-C hub",
    [int]$LimitePorBusca = 4,
    [double]$PrecoMinimo = 50,
    [int]$VendasMinimas = 500,
    [int]$GerarNovosPosts = 3,
    [switch]$UsarHotProducts,
    [switch]$Simular
)

$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$rootDir = Split-Path -Parent $scriptDir
$envFile = Join-Path $scriptDir ".env"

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
$appKey = $cfg["ALIEXPRESS_APP_KEY"]
$appSecret = $cfg["ALIEXPRESS_APP_SECRET"]
$trackingId = if ($cfg["ALIEXPRESS_TRACKING_ID"]) { $cfg["ALIEXPRESS_TRACKING_ID"] } else { "Downtopia" }

if (-not $appKey -or $appKey -eq "seu_app_key_aqui" -or -not $appSecret -or $appSecret -eq "seu_app_secret_aqui") {
    Write-Warning "Credenciais da AliExpress Open Platform nao configuradas em $envFile."
    Write-Output "1. Solicite acesso em: https://portals.aliexpress.com/affiportals/web/tools/open_api.htm"
    Write-Output "2. Copie automacao\.env.example para automacao\.env e preencha ALIEXPRESS_APP_KEY e ALIEXPRESS_APP_SECRET."
    exit 1
}

function Sign-AliExpressRequest([hashtable]$params, [string]$secret) {
    $sortedKeys = $params.Keys | Sort-Object
    $sb = New-Object System.Text.StringBuilder
    foreach ($k in $sortedKeys) {
        [void]$sb.Append($k).Append($params[$k])
    }
    $hmac = New-Object System.Security.Cryptography.HMACSHA256
    $hmac.Key = [System.Text.Encoding]::UTF8.GetBytes($secret)
    $hashBytes = $hmac.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($sb.ToString()))
    return ([BitConverter]::ToString($hashBytes) -replace '-', '').ToUpperInvariant()
}

function Invoke-AliExpressProducts([string]$keyword, [int]$pageSize, [bool]$useHot) {
    $endpoint = "https://api-sg.aliexpress.com/sync"
    $ts = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds().ToString()
    $methodName = if ($useHot) { "aliexpress.affiliate.hotproduct.query" } else { "aliexpress.affiliate.product.query" }
    $params = @{
        app_key          = $appKey
        method           = $methodName
        sign_method      = "sha256"
        timestamp        = $ts
        keywords         = $keyword
        target_currency  = "BRL"
        target_language  = "PT"
        ship_to_country  = "BR"
        tracking_id      = $trackingId
        sort             = "LAST_VOLUME_DESC"
        page_no          = "1"
        page_size        = $pageSize.ToString()
    }
    $params["sign"] = Sign-AliExpressRequest $params $appSecret
    $query = ($params.GetEnumerator() | Sort-Object Name | ForEach-Object {
        "$([Uri]::EscapeDataString($_.Name))=$([Uri]::EscapeDataString($_.Value))"
    }) -join "&"

    $wcApi = New-Object System.Net.WebClient
    $wcApi.Encoding = [System.Text.Encoding]::UTF8
    $rawJson = $wcApi.DownloadString("${endpoint}?${query}")
    $wcApi.Dispose()
    $resp = $rawJson | ConvertFrom-Json
    if ($resp.error_response) {
        Write-Warning "AliExpress API error ($($resp.error_response.code)): $($resp.error_response.msg) | $($resp.error_response.sub_msg)"
    }
    return $resp
}

function Format-BRLNum([double]$num) {
    if ($num -le 0) { return "" }
    return "R$ " + $num.ToString("N2", [System.Globalization.CultureInfo]::GetCultureInfo("pt-BR"))
}

function Get-CatSlug($titulo) {
    $d = $titulo.ToLowerInvariant()
    if ($d -match 'ssd|nvme|sata|ram\b|ddr4|ddr5|hub usb|usb-c|docking|monitor|roteador|wifi|pendrive|adaptador|placa|gabinete externo') {
        return @{ slug = "hardware"; label = "Hardware & Periféricos" }
    }
    if ($d -match 'fifine|microfone|headset|fone|teclado|mouse|controle|controlador|gamepad|8bitdo|gamer|gaming|webcam|captura|stream') {
        return @{ slug = "gamer"; label = "Setup Gamer & Áudio" }
    }
    return @{ slug = "gadgets"; label = "Gadgets & Ferramentas" }
}

$vitrinePath = Join-Path $rootDir "vitrine-dados.json"
$vitrine = Get-Content $vitrinePath -Raw -Encoding UTF8 | ConvertFrom-Json
$existentes = @{}
$titulosVistos = @{}
$listaFinal = New-Object System.Collections.ArrayList
foreach ($p in $vitrine.produtos) {
    $existentes[$p.id] = $true
    if ($p.titulo) {
        $chaveTit = ($p.titulo.ToLowerInvariant() -replace '[^a-z0-9]', '')
        if ($chaveTit.Length -gt 24) { $chaveTit = $chaveTit.Substring(0, 24) }
        if ($chaveTit) { $titulosVistos[$chaveTit] = $true }
    }
    [void]$listaFinal.Add($p)
}

$adicionados = 0
$hoje = (Get-Date).ToString("dd/MM/yyyy")

foreach ($kw in ($PalavrasChave -split ",")) {
    $kwTrim = $kw.Trim()
    if (-not $kwTrim) { continue }
    Write-Output "Buscando produtos AliExpress via API para: $kwTrim ..."
    $res = Invoke-AliExpressProducts $kwTrim $LimitePorBusca ([bool]$UsarHotProducts)
    $respRoot = if ($UsarHotProducts) {
        $res.aliexpress_affiliate_hotproduct_query_response.resp_result
    } else {
        $res.aliexpress_affiliate_product_query_response.resp_result
    }
    if ($respRoot -and $respRoot.resp_code -ne 200) {
        Write-Warning "Resposta API ($($respRoot.resp_code)): $($respRoot.resp_msg)"
    }
    $prods = $respRoot.result.products.product
    if (-not $prods) { continue }

    foreach ($p in $prods) {
        $idStr = [string]$p.product_id
        if (-not $idStr -or $existentes.ContainsKey($idStr)) { continue }
        if (-not $p.promotion_link) { continue }
        if ([string]$p.product_title -match 'beb[êe]|baby\s*monitor|fralda|maquiagem|batom|roupa|vestido|sapato|chinelo|\bpet\b') { continue }

        $orig = 0.0; [double]::TryParse([string]$p.target_original_price, [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$orig) | Out-Null
        $atual = 0.0; [double]::TryParse([string]$p.target_sale_price, [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$atual) | Out-Null
        if ($atual -lt $PrecoMinimo) { continue }
        $descPct = if ($orig -gt $atual -and $orig -gt 0) { [int][math]::Round((($orig - $atual) / $orig) * 100) } else { 0 }
        $vendasNum = 0; [int]::TryParse(([string]$p.lastest_volume -replace '[^\d]', ''), [ref]$vendasNum) | Out-Null
        if ($vendasNum -lt $VendasMinimas) { continue }

        $tituloCurto = [string]$p.product_title
        if ($tituloCurto.Length -gt 85) { $tituloCurto = $tituloCurto.Substring(0, 82).Trim() + "..." }
        $chaveTit = ($tituloCurto.ToLowerInvariant() -replace '[^a-z0-9]', '')
        if ($chaveTit.Length -gt 24) { $chaveTit = $chaveTit.Substring(0, 24) }
        if ($chaveTit -and $titulosVistos.ContainsKey($chaveTit)) { continue }
        if ($chaveTit) { $titulosVistos[$chaveTit] = $true }

        $cat = Get-CatSlug ([string]$p.product_title)

        $novo = [PSCustomObject]@{
            id = $idStr
            loja = "AliExpress"
            categoria = $cat.slug
            categoriaLabel = $cat.label
            titulo = $tituloCurto
            descricao = [string]$p.product_title
            imagem = [string]$p.product_main_image_url
            precoOriginal = Format-BRLNum $orig
            precoAtual = Format-BRLNum $atual
            precoNumerico = [math]::Round($atual, 2)
            desconto = if ($descPct -gt 0) { "$descPct%" } else { "" }
            descontoNumerico = $descPct
            vendas = [string]$vendasNum
            vendasNumerico = $vendasNum
            avaliacao = [string]$p.evaluate_rate
            envioBrasil = ([string]$p.product_title -match 'Brasil|BR')
            novidade = $true
            loteData = $hoje
            url = [string]$p.promotion_link
            cupom = ""
            cupomValor = ""
            cupomMinimo = ""
            cupomValidade = ""
        }
        [void]$listaFinal.Insert(0, $novo)
        $existentes[$idStr] = $true
        $adicionados++
        Write-Output "  + [$($novo.categoria)] $($novo.titulo) | $($novo.precoAtual) (-$($novo.descontoNumerico)%) | Vendas: $($novo.vendas)"
    }
}

Write-Output "Novos produtos AliExpress encontrados via API: $adicionados"
if (-not $Simular -and $adicionados -gt 0) {
    $vitrine.atualizadoEm = (Get-Date).ToString("dd/MM/yyyy HH:mm")
    $vitrine.total = $listaFinal.Count
    $vitrine.novidades = $adicionados
    $vitrine.produtos = @($listaFinal)
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($vitrinePath, (ConvertTo-Json -InputObject $vitrine -Depth 6), $utf8NoBom)
    Write-Output "vitrine-dados.json atualizado! Total de produtos: $($listaFinal.Count)"

    if ($GerarNovosPosts -gt 0) {
        & (Join-Path $rootDir "gerar-posts-vitrine.ps1") -Quantidade $GerarNovosPosts -OrdenarPor Novidades
    }
}
