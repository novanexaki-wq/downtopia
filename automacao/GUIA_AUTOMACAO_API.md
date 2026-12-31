# Guia de Automação Oficial — Downtopia (AliExpress API + Instagram Graph API)

O sistema de automação da **Downtopia** está pronto para rodar tanto **na nuvem (GitHub Actions + Vercel — sem precisar deixar o PC ligado)** quanto **localmente no Windows**.

---

## Status Atual das Integrações
- **AliExpress Affiliate Open Platform (`AppKey: 570316`, `Tracking ID: Downtopia`):** **ATIVO E VALIDADO** (`aliexpress.affiliate.product.query` funcionando em BRL/PT/BR; `Advanced API / Hot Products` em análise).
- **Instagram Comercial (`@novanexaki` — Categoria Tecnologia):** **ATIVO** com 6 posts no ar e fila pronta de 8 novos produtos gerados.
- **Meta Instagram Graph API:** Pendente apenas vincular `@novanexaki` a uma Página do Facebook e cadastrar `IG_USER_ID` + `IG_ACCESS_TOKEN`.
- **Shopee Affiliate Open API:** Prevista para a próxima fase (o site `vitrine.html`, `gerar-posts-vitrine.ps1` e a fila já têm suporte pronto para Shopee).

---

## Opção A — Piloto Automático 100% na Nuvem (GitHub Actions + Vercel) — RECOMENDADO
O workflow `.github/workflows/automacao-vitrine-instagram.yml` já está configurado para rodar **2× por dia (11h e 19h BRT)** automaticamente (igual ao seu `atualizar-feeds.yml`):

1. No repositório GitHub `novanexaki-wq/downtopia`, vá em **Settings → Secrets and variables → Actions → New repository secret** e adicione:
   - `ALIEXPRESS_APP_KEY` = `570316`
   - `ALIEXPRESS_APP_SECRET` = *(seu App Secret)*
   - `ALIEXPRESS_TRACKING_ID` = `Downtopia`
2. *(Para postar automaticamente no Instagram sem navegador)* adicione também:
   - `IG_USER_ID` = *(ID da conta comercial `@novanexaki` vinculada à Página do Facebook)*
   - `IG_ACCESS_TOKEN` = *(Long-Lived Token da Meta Graph API com `instagram_basic` e `instagram_content_publish`)*
3. Toda execução vai: buscar best-sellers tech no AliExpress → atualizar `vitrine-dados.json` → gerar criativos `1080×1080` → subir pro GitHub (Vercel publica automaticamente em `www.downtopia.com.br`) → publicar o próximo post no Instagram `@novanexaki`!

---

## Opção B — Automação Local no Windows
- **Rodar manualmente agora:**
  ```powershell
  .\automacao\executar-rotina-diaria.ps1
  ```
- **Instalar agendamento diário (11h e 19h) no Windows:**
  ```powershell
  .\automacao\instalar-agendamento-windows.ps1
  ```
- Os logs ficam salvos em `automacao\logs\rotina-AAAA-MM-DD.log`.
- **Segurança:** o arquivo local `automacao\.env` está bloqueado pelo `automacao\.gitignore` para nunca vazar no GitHub.
