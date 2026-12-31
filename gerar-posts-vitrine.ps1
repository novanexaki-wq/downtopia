<#
.SYNOPSIS
    Gera automaticamente artes 1080x1080 no padrao visual da Downtopia e legendas prontas para Instagram
    a partir do arquivo vitrine-dados.json (AliExpress e Shopee), mantendo historico para nao repetir posts.

.EXAMPLE
    .\gerar-posts-vitrine.ps1 -Quantidade 5 -OrdenarPor Vendas
    .\gerar-posts-vitrine.ps1 -Quantidade 3 -Categoria gamer -OrdenarPor Desconto
#>
param(
    [int]$Quantidade = 5,
    [ValidateSet("Vendas", "Desconto", "Novidades")]
    [string]$OrdenarPor = "Vendas",
    [ValidateSet("todas", "hardware", "gamer", "gadgets")]
    [string]$Categoria = "todas",
    [ValidateSet("todas", "AliExpress", "Shopee")]
    [string]$Loja = "todas",
    [switch]$IncluirJaGerados
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$baseDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$jsonPath = Join-Path $baseDir "vitrine-dados.json"
$logoPath = Join-Path $baseDir "Imagens\logotipo1.png"
$outDir = Join-Path $baseDir "Imagens\posts\vitrine"
$filaPath = Join-Path $outDir "fila-posts.json"

if (-not (Test-Path $jsonPath)) { throw "Arquivo vitrine-dados.json nao encontrado em $jsonPath" }
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$dados = Get-Content $jsonPath -Raw -Encoding UTF8 | ConvertFrom-Json
$produtos = @($dados.produtos)

if ($Categoria -ne "todas") {
    $produtos = @($produtos | Where-Object { $_.categoria -eq $Categoria })
}
if ($Loja -ne "todas") {
    $produtos = @($produtos | Where-Object { $_.loja -eq $Loja })
}

# Carrega historico de IDs ja gerados/publicados para evitar repeticao
$filaExistente = New-Object System.Collections.ArrayList
$idsVistos = @{}
if (Test-Path $filaPath) {
    try {
        $parsed = Get-Content $filaPath -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($item in $parsed) {
            if ($item -and $item.id) {
                [void]$filaExistente.Add($item)
                $idsVistos[$item.id] = $true
            }
        }
    } catch { }
}

if (-not $IncluirJaGerados) {
    $produtos = @($produtos | Where-Object { -not $idsVistos.ContainsKey($_.id) })
}

# Filtra produtos com imagem e preco validos
$produtos = @($produtos | Where-Object { $_.imagem -and $_.precoAtual -and $_.titulo })

switch ($OrdenarPor) {
    "Desconto"  { $produtos = @($produtos | Sort-Object descontoNumerico, vendasNumerico -Descending) }
    "Novidades" { $produtos = @($produtos | Sort-Object novidade, vendasNumerico -Descending) }
    default     { $produtos = @($produtos | Sort-Object vendasNumerico, descontoNumerico -Descending) }
}

$selecionados = @($produtos | Select-Object -First $Quantidade)
if ($selecionados.Count -eq 0) {
    Write-Output "Nenhum produto novo disponivel com os filtros informados. Use -IncluirJaGerados para regerar."
    exit 0
}

function Draw-RoundRect($g, $brush, $pen, $x, $y, $w, $h, $r) {
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $r * 2
    $p.AddArc($x, $y, $d, $d, 180, 90)
    $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $p.CloseFigure()
    if ($brush) { $g.FillPath($brush, $p) }
    if ($pen) { $g.DrawPath($pen, $p) }
    $p.Dispose()
}

$logoImg = [System.Drawing.Image]::FromFile($logoPath)
$wc = New-Object System.Net.WebClient
$wc.Headers.Add("User-Agent", "Mozilla/5.0")
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$novosRegistros = New-Object System.Collections.ArrayList

foreach ($prod in $selecionados) {
    $safeId = ($prod.id -replace '[^a-zA-Z0-9_-]', '')
    if (-not $safeId) { $safeId = [guid]::NewGuid().ToString().Substring(0, 8) }

    $pngFile = Join-Path $outDir ("produto-$safeId.png")
    $txtFile = Join-Path $outDir ("produto-$safeId.txt")

    $size = 1080
    $bmp = New-Object System.Drawing.Bitmap($size, $size)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

    # Fundo editorial midnight-slate suave (sofisticado e harmonico com o feed)
    $bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Rectangle(0,0,$size,$size)), [System.Drawing.Color]::FromArgb(255, 19, 23, 38), [System.Drawing.Color]::FromArgb(255, 29, 34, 56), 140)
    $g.FillRectangle($bgBrush, 0, 0, $size, $size)
    $barBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Rectangle(0,0,$size,6)), [System.Drawing.Color]::FromArgb(255, 134, 197, 232), [System.Drawing.Color]::FromArgb(255, 178, 152, 232), 0)
    $g.FillRectangle($barBrush, 0, 0, $size, 6)

    # Logo Downtopia topo esquerdo + badge Loja topo direito
    $lw = 225; $lh = [int]($logoImg.Height * ($lw / $logoImg.Width))
    $g.DrawImage($logoImg, 58, 38, $lw, $lh)

    $sfCenter = New-Object System.Drawing.StringFormat; $sfCenter.Alignment = [System.Drawing.StringAlignment]::Center
    $sfRight = New-Object System.Drawing.StringFormat; $sfRight.Alignment = [System.Drawing.StringAlignment]::Far
    $whiteBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 244, 246, 252))
    $cyanBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 134, 197, 232))
    $mutedBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 182, 192, 216))
    $greenBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 118, 216, 182))
    $pinkBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 214, 112, 146))
    $yellowBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 224, 194, 132))

    $fBadge = New-Object System.Drawing.Font("Segoe UI", 14, [System.Drawing.FontStyle]::Bold)
    $fCat = New-Object System.Drawing.Font("Segoe UI", 13, [System.Drawing.FontStyle]::Bold)
    $fTitle = New-Object System.Drawing.Font("Segoe UI", 22, [System.Drawing.FontStyle]::Bold)
    $fStrike = New-Object System.Drawing.Font("Segoe UI", 18, [System.Drawing.FontStyle]::Strikeout)
    $fPrice = New-Object System.Drawing.Font("Segoe UI", 42, [System.Drawing.FontStyle]::Bold)
    $fMeta = New-Object System.Drawing.Font("Segoe UI", 15, [System.Drawing.FontStyle]::Bold)
    $fFooter = New-Object System.Drawing.Font("Segoe UI", 20, [System.Drawing.FontStyle]::Bold)

    $lojaTexto = ("VITRINE • " + $prod.loja.ToUpperInvariant())
    $lojaBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(180, 38, 46, 74))
    $lojaPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(140, 134, 197, 232), 1.5)
    Draw-RoundRect $g $lojaBrush $lojaPen 740 44 282 42 21
    $g.DrawString($lojaTexto, $fBadge, $whiteBrush, [float]881, [float]53, $sfCenter)

    # Moldura suave do produto
    $frameX = 110; $frameY = 148; $frameW = 860; $frameH = 445
    $wb = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 250, 251, 255))
    $framePen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(110, 165, 180, 220), 2)
    Draw-RoundRect $g $wb $framePen $frameX $frameY $frameW $frameH 26

    try {
        $bytes = $wc.DownloadData($prod.imagem)
        $ms = New-Object System.IO.MemoryStream(,$bytes)
        $pim = [System.Drawing.Image]::FromStream($ms)
        $pad = 24
        $scale = [math]::Min(($frameW - $pad*2) / $pim.Width, ($frameH - $pad*2) / $pim.Height)
        $dw = [int]($pim.Width * $scale)
        $dh = [int]($pim.Height * $scale)
        $dx = $frameX + [int](($frameW - $dw) / 2)
        $dy = $frameY + [int](($frameH - $dh) / 2)
        $g.DrawImage($pim, $dx, $dy, $dw, $dh)
        $pim.Dispose(); $ms.Dispose()
    } catch {
        Write-Warning "Falha ao baixar imagem de $($prod.id): $_"
    }

    # Selo de desconto no canto superior direito da moldura
    if ($prod.descontoNumerico -gt 0) {
        Draw-RoundRect $g $pinkBrush $null 776 168 174 52 26
        $g.DrawString("-" + $prod.descontoNumerico + "% OFF", (New-Object System.Drawing.Font("Segoe UI", 17, [System.Drawing.FontStyle]::Bold)), $whiteBrush, [float]863, [float]179, $sfCenter)
    }

    # Selo Envio do Brasil (se houver)
    if ($prod.envioBrasil) {
        $brBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 0, 156, 59))
        Draw-RoundRect $g $brBrush $null 130 168 230 44 22
        $g.DrawString("ENVIO DO BRASIL", $fBadge, $whiteBrush, [float]245, [float]178, $sfCenter)
        $brBrush.Dispose()
    }

    # Categoria + Titulo
    $catText = $prod.categoriaLabel.ToUpperInvariant()
    $g.DrawString($catText, $fCat, $cyanBrush, [float]64, [float]618)

    $tituloLimpo = $prod.titulo
    if ($tituloLimpo.Length -gt 78) { $tituloLimpo = $tituloLimpo.Substring(0, 75).Trim() + "..." }
    $titleRect = [System.Drawing.RectangleF]::new([float]64, [float]648, [float]952, [float]92)
    $g.DrawString($tituloLimpo, $fTitle, $whiteBrush, $titleRect)

    # Card de preco + prova social (slate fosco)
    $priceCardBg = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(215, 30, 37, 60))
    $priceCardPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(95, 165, 180, 220), 1.5)
    Draw-RoundRect $g $priceCardBg $priceCardPen 64 756 952 174 22

    if ($prod.precoOriginal -and $prod.precoOriginal -ne $prod.precoAtual) {
        $g.DrawString("De " + $prod.precoOriginal, $fStrike, $mutedBrush, [float]94, [float]774)
    }
    $g.DrawString($prod.precoAtual, $fPrice, $greenBrush, [float]90, [float]804)

    $metaLinha = @()
    if ($prod.vendasNumerico -gt 0) { $metaLinha += ("+" + $prod.vendasNumerico.ToString("N0", [System.Globalization.CultureInfo]::GetCultureInfo("pt-BR")) + " vendas") }
    if ($prod.avaliacao) { $metaLinha += ("Avaliação " + $prod.avaliacao) }
    if ($metaLinha.Count -gt 0) {
        $g.DrawString(($metaLinha -join "  •  "), $fMeta, $yellowBrush, [float]94, [float]886)
    }

    # Codigo do produto na direita do card
    $g.DrawString("CÓD. VITRINE", $fCat, $mutedBrush, [float]986, [float]786, $sfRight)
    $shortCode = "#" + $safeId.Substring([math]::Max(0, $safeId.Length - 6))
    $g.DrawString($shortCode, (New-Object System.Drawing.Font("Segoe UI", 24, [System.Drawing.FontStyle]::Bold)), $cyanBrush, [float]986, [float]814, $sfRight)
    $g.DrawString("downtopia.com.br/vitrine", (New-Object System.Drawing.Font("Segoe UI", 13, [System.Drawing.FontStyle]::Regular)), $mutedBrush, [float]986, [float]862, $sfRight)

    # Botao CTA rodape suave
    $pillBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Rectangle(110, 960, 860, 64)), [System.Drawing.Color]::FromArgb(220, 44, 53, 86), [System.Drawing.Color]::FromArgb(220, 56, 48, 88), 0)
    $pillPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(160, 134, 197, 232), 2)
    Draw-RoundRect $g $pillBrush $pillPen 110 960 860 64 32
    $g.DrawString("Link na bio  •  downtopia.com.br/vitrine", $fFooter, $whiteBrush, [float]540, [float]977, $sfCenter)

    $bmp.Save($pngFile, [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose()

    # Legenda pronta para Instagram
    $precoLinha = if ($prod.precoOriginal -and $prod.precoOriginal -ne $prod.precoAtual) {
        "💸 De $($prod.precoOriginal) por apenas $($prod.precoAtual) (-$($prod.descontoNumerico)% OFF!)"
    } else {
        "💸 Por apenas $($prod.precoAtual)"
    }
    $cupomLinha = if ($prod.cupom) { "`n🎟️ Cupom disponível: $($prod.cupom) ($($prod.cupomValor))" } else { "" }
    $provaLinha = if ($prod.vendasNumerico -gt 0) { "`n🔥 Mais de $($prod.vendasNumerico.ToString('N0', [System.Globalization.CultureInfo]::GetCultureInfo('pt-BR'))) pedidos • Avaliação positiva: $($prod.avaliacao)" } else { "" }

    $legenda = @"
⚡ ACHADO TECH NA VITRINE DOWNTOPIA ($($prod.loja))!

📦 $($prod.titulo)
$precoLinha$cupomLinha$provaLinha

🛒 Como comprar com segurança:
Acesse nossa Vitrine oficial no link da bio (www.downtopia.com.br/vitrine) e procure pelo produto ou código $shortCode!

⚠️ Oferta por tempo limitado — preço e estoque podem mudar a qualquer momento na loja.

💬 Curtiu esse achado? Comente "QUERO" ou salve este post para não perder!

#Downtopia #VitrineTech #OfertasTech #$($prod.loja)Brasil #SetupGamer #Hardware #Tecnologia #AchadosTech #PromocaoTech #PCGamer
"@
    [System.IO.File]::WriteAllText($txtFile, $legenda, $utf8NoBom)

    [void]$novosRegistros.Add([PSCustomObject]@{
        id = $prod.id
        codigo = $shortCode
        loja = $prod.loja
        categoria = $prod.categoria
        titulo = $prod.titulo
        precoAtual = $prod.precoAtual
        desconto = $prod.desconto
        urlAfiliado = $prod.url
        imagemPost = $pngFile
        legendaArquivo = $txtFile
        status = "pronto"
        geradoEm = (Get-Date).ToString("dd/MM/yyyy HH:mm")
    })

    Write-Output "Gerado: $pngFile ($($prod.titulo))"
}

$logoImg.Dispose()
$wc.Dispose()

$filaFinal = New-Object System.Collections.ArrayList
foreach ($x in $filaExistente) { if ($x -and $x.id) { [void]$filaFinal.Add($x) } }
foreach ($x in $novosRegistros) { if ($x -and $x.id) { [void]$filaFinal.Add($x) } }
$filaJson = ConvertTo-Json -InputObject $filaFinal.ToArray() -Depth 5
[System.IO.File]::WriteAllText($filaPath, $filaJson, $utf8NoBom)
Write-Output "Total gerado nesta execucao: $($novosRegistros.Count) | Fila salva em: $filaPath"
