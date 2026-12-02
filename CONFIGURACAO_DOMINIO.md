# Guia de Configuração de Domínio e Status - Downtopia

**Última atualização:** 02/12/2026  
**Domínio:** `www.downtopia.com.br` / `downtopia.com.br`  
**Provedor de Registro:** Registro.br  
**Hospedagem:** Vercel (`al-solucoes/downtopia`)  
**Repositório GitHub:** `https://github.com/novanexaki-wq/downtopia`

---

## 1. Dados de Apontamento DNS Recomendados pela Vercel (Registro.br)

Para eliminar o alerta `DNS Change Recommended` no painel da Vercel e usar a faixa mais recente de servidores globais:

| Tipo | Nome / Entrada | Valor Anterior | Novo Destino Recomendado | Observação |
| :--- | :--- | :--- | :--- | :--- |
| **A** | *(vazio ou @)* | `76.76.21.21` | `216.198.79.1` | Aponta a raiz `downtopia.com.br` para o servidor dedicado da Vercel |
| **CNAME** | `www` | `cname.vercel-dns.com.` | `77d78bdf7789e195.vercel-dns-017.com.` | Aponta `www.downtopia.com.br` (no Registro.br manter o ponto final) |

---

## 2. Status Atual das Integrações

* **Site em Produção (`www.downtopia.com.br`):** Online com SSL/HTTPS ativo, 0% de taxa de erro e 25 páginas publicadas (Home, 11 Reviews, 5 Tutoriais, Gameteca, Programas & Apps, Vitrine AliExpress, Anuncie, Sobre, Contato e Política de Privacidade).
* **Google AdSense (`ca-pub-4463917848367701`):** Propriedade verificada, `ads.txt` publicado e site submetido para revisão (*Status: Preparando*).
* **Google Search Console:** Propriedade `https://www.downtopia.com.br/` verificada, `sitemap.xml` enviado e indexação da Home solicitada.
* **Vercel Web Analytics & Speed Insights:** Scripts oficiais instalados em todas as páginas HTML para monitoramento gratuito de visitas e Core Web Vitals.

---

## 3. Próximos Passos

1. **Atualizar DNS no Registro.br** conforme a tabela da Seção 1 para que ambos os domínios fiquem com selo verde na Vercel.
2. **Acompanhar o painel da Vercel** (Analytics e Speed Insights) e o **Google Search Console** nos próximos dias.
3. **Aguardar o retorno do Google AdSense** no e-mail `novanexaki@gmail.com`.
4. **Atualizar a Vitrine** sempre que desejar: salvar novas planilhas `.xls`/`.xlsx` em `D:\Arquivos\Documentos\Site\Vitrine-Downtopia`, rodar `atualizar-vitrine.ps1` e subir o `vitrine-dados.json`.
