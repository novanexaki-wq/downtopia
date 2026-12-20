<#
.SYNOPSIS
    Le todos os arquivos .xls/.xlsx exportados do AliExpress (ou Shopee) em D:\Arquivos\Documentos\Site\Vitrine-Downtopia
    e gera automaticamente o arquivo vitrine-dados.json com categorias inteligentes e campos numericos para ordenacao.
#>

$sourceFolder = "D:\Arquivos\Documentos\Site\Vitrine-Downtopia"
$outputJson = "d:\Arquivos\Documentos\Site\Downtopia\vitrine-dados.json"

function Parse-Numero($valorStr) {
    if ([string]::IsNullOrWhiteSpace($valorStr)) { return 0 }
    $clean = $valorStr -replace '[^\d\.,]', ''
    if ($clean -match ',\d{2}$' -and $clean -match '\.') {
        $clean = $clean -replace '\.', '' -replace ',', '.'
    } elseif ($clean -match ',\d{2}$') {
        $clean = $clean -replace ',', '.'
    } else {
        $clean = $clean -replace ',', ''
    }
    $out = 0.0
    if ([double]::TryParse($clean, [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$out)) {
        return [math]::Round($out, 2)
    }
    return 0
}

function Format-BRL($valorStr) {
    if ([string]::IsNullOrWhiteSpace($valorStr)) { return "" }
    $num = Parse-Numero $valorStr
    if ($num -gt 0) {
        return "R$ " + $num.ToString("N2", [System.Globalization.CultureInfo]::GetCultureInfo("pt-BR"))
    }
    return $valorStr.Trim()
}

function Get-CategoriaProduto($desc, $fileName) {
    $fn = $fileName.ToLowerInvariant()
    if ($fn -match '^gamer[-_]') { return @{ slug = "gamer"; label = "Setup Gamer & Áudio" } }
    if ($fn -match '^hardware[-_]') { return @{ slug = "hardware"; label = "Hardware & Periféricos" } }
    if ($fn -match '^gadgets[-_]') { return @{ slug = "gadgets"; label = "Gadgets & Ferramentas" } }

    $d = $desc.ToLowerInvariant()

    # 1. Hardware, Armazenamento, Redes e Conectividade
    if ($d -match 'ssd|nvme|sata|memória|memoria|ram\b|ddr4|ddr5|hub usb|usb-c|docking|hdmi|displayport|placa-mãe|placa mae|placa de vídeo|placa de video|\bgpu\b|\brtx\b|\brx\s*\d|processador|ryzen|intel core|gabinete|cooler|water cooler|fonte atx|monitor|roteador|wi-fi|wifi|switch ethernet|adaptador|pendrive|cartão sd|cartao sd|micro sd') {
        return @{ slug = "hardware"; label = "Hardware & Periféricos" }
    }

    # 2. Setup Gamer, Controles, Audio, Perifericos de Jogo e Consoles Retro
    if ($d -match 'gamesir|controle|controlador|gamepad|joystick|microfone|ampligame|fifine|headset|fone gamer|teclado|mouse\b|mousepad|cadeira gamer|console|portátil|portatil|r36s|anbernic|miyoo|retroid|switch|xbox|playstation|ps5|ps4|streaming|webcam|captura|gamer|gaming|rgb') {
        return @{ slug = "gamer"; label = "Setup Gamer & Áudio" }
    }

    # 3. Gadgets, Ferramentas, Acessorios, Carregadores, Smartwatches, Optica e Outros
    return @{ slug = "gadgets"; label = "Gadgets & Ferramentas" }
}

function Get-LojaProduto($url, $fileName) {
    $u = ($url + " " + $fileName).ToLowerInvariant()
    if ($u -match 'shopee|shope\.ee') { return "Shopee" }
    return "AliExpress"
}

function Get-TituloCurto($desc) {
    $t = $desc -replace '^\[Envio do Brasil[^\]]*\]\s*', ''
    $t = $t.Trim()
    if ($t.Length -gt 85) {
        $corte = $t.Substring(0, 85)
        $ultimoEspaco = $corte.LastIndexOf(' ')
        if ($ultimoEspaco -gt 40) { $corte = $corte.Substring(0, $ultimoEspaco) }
        return $corte.TrimEnd(',', '-', ' ', '/') + "..."
    }
    return $t
}

$xlsFiles = @(Get-ChildItem -Path $sourceFolder -File | Where-Object { $_.Extension -in @(".xls", ".xlsx") } | Sort-Object LastWriteTime -Descending)
if (-not $xlsFiles -or $xlsFiles.Count -eq 0) {
    Write-Error "Nenhum arquivo .xls ou .xlsx encontrado em $sourceFolder"
    exit 1
}

$lotesPorArquivo = @()
$seenKeys = @{}

$excel = New-Object -ComObject Excel.Application
$excel.Visible = $false
$excel.DisplayAlerts = $false

try {
    for ($fileIdx = 0; $fileIdx -lt $xlsFiles.Count; $fileIdx++) {
        $file = $xlsFiles[$fileIdx]
        $isMaisRecente = ($fileIdx -eq 0 -and $xlsFiles.Count -gt 1)
        $loteData = $file.LastWriteTime.ToString("dd/MM/yyyy")
        $itensDoArquivo = New-Object System.Collections.ArrayList

        $wb = $excel.Workbooks.Open($file.FullName)
        $ws = $wb.Sheets.Item(1)
        $rows = $ws.UsedRange.Rows.Count
        $cols = $ws.UsedRange.Columns.Count

        $headers = @{}
        for ($c = 1; $c -le $cols; $c++) {
            $hName = $ws.Cells.Item(1, $c).Text.Trim()
            if ($hName) { $headers[$hName] = $c }
        }

        for ($r = 2; $r -le $rows; $r++) {
            $id = if ($headers.ContainsKey("ProductId")) { $ws.Cells.Item($r, $headers["ProductId"]).Text.Trim() } else { "" }
            $promoUrl = if ($headers.ContainsKey("Promotion Url")) { $ws.Cells.Item($r, $headers["Promotion Url"]).Text.Trim() } else { "" }
            if ([string]::IsNullOrWhiteSpace($promoUrl)) { continue }

            $dedupKey = if ($id) { $id } else { $promoUrl }
            if ($seenKeys.ContainsKey($dedupKey)) { continue }
            $seenKeys[$dedupKey] = $true

            $imgUrl = if ($headers.ContainsKey("Image Url")) { $ws.Cells.Item($r, $headers["Image Url"]).Text.Trim() } else { "" }
            $desc = if ($headers.ContainsKey("Product Desc")) { $ws.Cells.Item($r, $headers["Product Desc"]).Text.Trim() } else { "" }
            $originPrice = if ($headers.ContainsKey("Origin Price")) { $ws.Cells.Item($r, $headers["Origin Price"]).Text.Trim() } else { "" }
            $discountPrice = if ($headers.ContainsKey("Discount Price")) { $ws.Cells.Item($r, $headers["Discount Price"]).Text.Trim() } else { "" }
            $discount = if ($headers.ContainsKey("Discount")) { $ws.Cells.Item($r, $headers["Discount"]).Text.Trim() } else { "" }
            $sales = if ($headers.ContainsKey("Sales180Day")) { $ws.Cells.Item($r, $headers["Sales180Day"]).Text.Trim() } else { "" }
            $feedback = if ($headers.ContainsKey("Positive Feedback")) { $ws.Cells.Item($r, $headers["Positive Feedback"]).Text.Trim() } else { "" }
            $codeName = if ($headers.ContainsKey("Code Name")) { $ws.Cells.Item($r, $headers["Code Name"]).Text.Trim() } else { "" }
            $codeValue = if ($headers.ContainsKey("Code Value")) { $ws.Cells.Item($r, $headers["Code Value"]).Text.Trim() } else { "" }
            $codeMin = if ($headers.ContainsKey("Code Minimum Spend")) { $ws.Cells.Item($r, $headers["Code Minimum Spend"]).Text.Trim() } else { "" }
            $codeEnd = if ($headers.ContainsKey("Code End Time")) { $ws.Cells.Item($r, $headers["Code End Time"]).Text.Trim() } else { "" }

            $cat = Get-CategoriaProduto $desc $file.Name
            $loja = Get-LojaProduto $promoUrl $file.Name
            $envioBrasil = $desc -match 'Envio do Brasil|Estoque no Brasil|Envio Nacional'

            [void]$itensDoArquivo.Add([PSCustomObject]@{
                id = $id
                loja = $loja
                categoria = $cat.slug
                categoriaLabel = $cat.label
                titulo = Get-TituloCurto $desc
                descricao = $desc
                imagem = $imgUrl
                precoOriginal = Format-BRL $originPrice
                precoAtual = Format-BRL $discountPrice
                precoNumerico = Parse-Numero $discountPrice
                desconto = $discount
                descontoNumerico = [int](Parse-Numero $discount)
                vendas = $sales
                vendasNumerico = [int](Parse-Numero $sales)
                avaliacao = $feedback
                envioBrasil = $envioBrasil
                novidade = $isMaisRecente
                loteData = $loteData
                url = $promoUrl
                cupom = $codeName
                cupomValor = Format-BRL $codeValue
                cupomMinimo = Format-BRL $codeMin
                cupomValidade = if ($codeEnd -match '^(\d{4})-(\d{2})-(\d{2})') { "$($matches[3])/$($matches[2])/$($matches[1])" } else { $codeEnd }
            })
        }
        $wb.Close($false)
        $lotesPorArquivo += ,@($itensDoArquivo.ToArray())
    }
} finally {
    $excel.Quit()
    [System.Runtime.Interopservices.Marshal]::ReleaseComObject($excel) | Out-Null
}

# Mistura inteligente (intercalacao):
# 1) Separa os itens da planilha mais recente ($novos) dos itens das planilhas anteriores ($antigos, tambem intercalados entre si).
# 2) Intercala 1 novo e 1 antigo para que o visitante veja novidades logo na primeira tela misturadas aos destaques anteriores.
$produtosLista = New-Object System.Collections.ArrayList

if ($lotesPorArquivo.Count -eq 1) {
    foreach ($item in $lotesPorArquivo[0]) { [void]$produtosLista.Add($item) }
} else {
    $novos = @($lotesPorArquivo[0])

    # Intercala as planilhas anteriores em round-robin para variar os lotes antigos tambem
    $lotesAntigos = @()
    for ($i = 1; $i -lt $lotesPorArquivo.Count; $i++) {
        $lotesAntigos += ,@($lotesPorArquivo[$i])
    }
    $antigosLista = New-Object System.Collections.ArrayList
    $maxAntigo = 0
    foreach ($lote in $lotesAntigos) {
        if ($lote.Count -gt $maxAntigo) { $maxAntigo = $lote.Count }
    }
    for ($idx = 0; $idx -lt $maxAntigo; $idx++) {
        foreach ($lote in $lotesAntigos) {
            if ($idx -lt $lote.Count) {
                [void]$antigosLista.Add($lote[$idx])
            }
        }
    }
    $antigos = @($antigosLista.ToArray())

    # Intercala 1 item novo com 1 item antigo ate esgotar ambas as listas
    $maxTotal = [Math]::Max($novos.Count, $antigos.Count)
    for ($k = 0; $k -lt $maxTotal; $k++) {
        if ($k -lt $novos.Count) { [void]$produtosLista.Add($novos[$k]) }
        if ($k -lt $antigos.Count) { [void]$produtosLista.Add($antigos[$k]) }
    }
}

$produtos = @($produtosLista.ToArray())

# Le tambem event_promotion*.csv (banners promocionais oficiais de campanhas AliExpress)
$eventos = New-Object System.Collections.ArrayList
$csvFiles = @(Get-ChildItem -Path $sourceFolder -File | Where-Object { $_.Extension -eq ".csv" -and $_.Name -match 'event_promotion' } | Sort-Object LastWriteTime -Descending)
foreach ($csvFile in $csvFiles) {
    $rowsCsv = Import-Csv -Path $csvFile.FullName
    foreach ($row in $rowsCsv) {
        $size = ($row.'promo size' + "").Trim()
        $link = ($row.link + "").Trim()
        $pic  = ($row.picture + "").Trim()
        if ($size -and $link -and $pic) {
            [void]$eventos.Add([PSCustomObject]@{
                tamanho = $size
                idioma = ($row.'promo language' + "").Trim()
                trackingId = ($row.'tracking id' + "").Trim()
                url = $link
                imagem = $pic
                arquivo = $csvFile.Name
            })
        }
    }
}

$payload = [PSCustomObject]@{
    atualizadoEm = (Get-Date).ToString("dd/MM/yyyy HH:mm")
    total = $produtos.Count
    novidades = @($produtos | Where-Object { $_.novidade }).Count
    totalEventos = $eventos.Count
    eventos = @($eventos.ToArray())
    produtos = $produtos
}

$json = $payload | ConvertTo-Json -Depth 5
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($outputJson, $json, $utf8NoBom)

Write-Output "Sucesso! $($produtos.Count) produtos e $($eventos.Count) banners de campanha (event_promotion) exportados para $outputJson"
