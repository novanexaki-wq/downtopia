"""
Automacao em nuvem da Downtopia (GitHub Actions - ubuntu-latest):
1. Consulta a API oficial do AliExpress Open Platform (BRL, PT, BR, Tracking ID Downtopia)
2. Filtra apenas produtos tech/gamer relevantes com alta avaliacao e vendas
3. Atualiza vitrine-dados.json e gera criativos 1080x1080 + legendas em Imagens/posts/vitrine/
4. Opcionalmente publica o proximo post 'pronto' via Meta Instagram Graph API (quando secrets IG_* existirem)
"""
import hashlib
import hmac
import io
import json
import os
import re
import time
import urllib.parse
import urllib.request
from datetime import datetime, timezone, timedelta
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
VITRINE_JSON = ROOT / "vitrine-dados.json"
LOGO_PATH = ROOT / "Imagens" / "logotipo1.png"
POSTS_DIR = ROOT / "Imagens" / "posts" / "vitrine"
FILA_JSON = POSTS_DIR / "fila-posts.json"
BRT = timezone(timedelta(hours=-3))

KEYWORDS = [
    "NVMe SSD",
    "gaming microphone",
    "gaming headset",
    "mechanical keyboard",
    "gaming mouse",
    "wireless gamepad",
    "portable monitor gaming",
    "USB-C hub",
]
BLOCKLIST_RE = re.compile(
    r"beb[êe]|baby\s*monitor|fralda|maquiagem|batom|roupa|vestido|sapato|chinelo|pet\b|cachorro|gato",
    re.IGNORECASE,
)


def brl(val: float) -> str:
    if val <= 0:
        return ""
    s = f"{val:,.2f}".replace(",", "X").replace(".", ",").replace("X", ".")
    return f"R$ {s}"


def categorize(title: str):
    d = title.lower()
    if re.search(r"ssd|nvme|sata|ram\b|ddr4|ddr5|hub usb|usb-c|docking|monitor|roteador|wifi|pendrive|adaptador|placa", d):
        return "hardware", "Hardware & Periféricos"
    if re.search(r"fifine|microfone|headset|fone|teclado|mouse|controle|controlador|gamepad|8bitdo|gamer|gaming|webcam|captura|stream", d):
        return "gamer", "Setup Gamer & Áudio"
    return "gadgets", "Gadgets & Ferramentas"


def sign_aliexpress(params: dict, secret: str) -> str:
    base = "".join(f"{k}{params[k]}" for k in sorted(params.keys()))
    return hmac.new(secret.encode("utf-8"), base.encode("utf-8"), hashlib.sha256).hexdigest().upper()


def query_aliexpress(app_key: str, app_secret: str, tracking_id: str, keyword: str, use_hot: bool = False):
    method = "aliexpress.affiliate.hotproduct.query" if use_hot else "aliexpress.affiliate.product.query"
    params = {
        "app_key": app_key,
        "method": method,
        "sign_method": "sha256",
        "timestamp": str(int(time.time() * 1000)),
        "keywords": keyword,
        "target_currency": "BRL",
        "target_language": "PT",
        "ship_to_country": "BR",
        "tracking_id": tracking_id,
        "sort": "LAST_VOLUME_DESC",
        "page_no": "1",
        "page_size": "5",
    }
    params["sign"] = sign_aliexpress(params, app_secret)
    url = "https://api-sg.aliexpress.com/sync?" + urllib.parse.urlencode(sorted(params.items()))
    req = urllib.request.Request(url, headers={"User-Agent": "DowntopiaBot/1.0"})
    with urllib.request.urlopen(req, timeout=30) as resp:
        data = json.loads(resp.read().decode("utf-8"))
    key = "aliexpress_affiliate_hotproduct_query_response" if use_hot else "aliexpress_affiliate_product_query_response"
    return data.get(key, {}).get("resp_result", {}).get("result", {}).get("products", {}).get("product", []) or []


def load_font(size: int, bold: bool = False):
    candidates = [
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
        "C:/Windows/Fonts/segoeuib.ttf" if bold else "C:/Windows/Fonts/segoeui.ttf",
    ]
    for path in candidates:
        if os.path.exists(path):
            return ImageFont.truetype(path, size)
    return ImageFont.load_default()


def render_creative(prod: dict, out_png: Path, short_code: str):
    W, H = 1080, 1080
    # Paleta midnight-slate suave e sofisticada (alinhada aos carrosseis editoriais)
    img = Image.new("RGB", (W, H), (22, 26, 44))
    draw = ImageDraw.Draw(img)

    # Subtle 6px editorial hairline top strip
    draw.rectangle([0, 0, W, 6], fill=(134, 197, 232))

    # Downtopia logo
    if LOGO_PATH.exists():
        logo = Image.open(LOGO_PATH).convert("RGBA")
        lw = 225
        lh = int(logo.height * (lw / logo.width))
        logo = logo.resize((lw, lh), Image.LANCZOS)
        img.paste(logo, (58, 38), logo)

    f_badge = load_font(18, True)
    f_cat = load_font(17, True)
    f_title = load_font(29, True)
    f_strike = load_font(22, False)
    f_price = load_font(54, True)
    f_meta = load_font(20, True)
    f_code = load_font(32, True)
    f_footer = load_font(24, True)

    # Store badge (soft frosted pill)
    draw.rounded_rectangle([730, 44, 1022, 86], radius=21, fill=(38, 46, 74), outline=(134, 197, 232), width=2)
    draw.text((876, 65), f"VITRINE • {prod['loja'].upper()}", fill=(244, 246, 252), font=f_badge, anchor="mm")

    # Clean off-white product frame
    fx, fy, fw, fh = 110, 148, 860, 445
    draw.rounded_rectangle([fx, fy, fx + fw, fy + fh], radius=26, fill=(250, 251, 255), outline=(130, 146, 185), width=2)

    try:
        req = urllib.request.Request(prod["imagem"], headers={"User-Agent": "Mozilla/5.0"})
        with urllib.request.urlopen(req, timeout=20) as r:
            pimg = Image.open(io.BytesIO(r.read())).convert("RGBA")
        pad = 24
        scale = min((fw - pad * 2) / pimg.width, (fh - pad * 2) / pimg.height)
        nw, nh = int(pimg.width * scale), int(pimg.height * scale)
        pimg = pimg.resize((nw, nh), Image.LANCZOS)
        img.paste(pimg, (fx + (fw - nw) // 2, fy + (fh - nh) // 2), pimg)
    except Exception as e:
        print(f"Aviso imagem {prod['id']}: {e}")

    # Soft rose discount badge
    if prod.get("descontoNumerico", 0) > 0:
        draw.rounded_rectangle([776, 168, 950, 218], radius=25, fill=(214, 112, 146))
        draw.text((863, 193), f"-{prod['descontoNumerico']}% OFF", fill="white", font=load_font(22, True), anchor="mm")

    # Category + title
    draw.text((64, 622), prod["categoriaLabel"].upper(), fill=(134, 197, 232), font=f_cat)
    titulo = prod["titulo"][:74] + ("..." if len(prod["titulo"]) > 74 else "")
    words, lines, cur = titulo.split(), [], ""
    for w in words:
        test = (cur + " " + w).strip()
        if len(test) <= 44:
            cur = test
        else:
            lines.append(cur)
            cur = w
    if cur:
        lines.append(cur)
    draw.text((64, 654), "\n".join(lines[:2]), fill=(244, 246, 252), font=f_title, spacing=8)

    # Frosted slate price card
    draw.rounded_rectangle([64, 756, 1016, 930], radius=22, fill=(30, 37, 60), outline=(115, 130, 170), width=2)
    if prod.get("precoOriginal") and prod["precoOriginal"] != prod["precoAtual"]:
        old_txt = f"De {prod['precoOriginal']}"
        draw.text((94, 774), old_txt, fill=(182, 192, 216), font=f_strike)
        bbox = draw.textbbox((94, 774), old_txt, font=f_strike)
        mid_y = (bbox[1] + bbox[3]) // 2
        draw.line([(bbox[0], mid_y), (bbox[2], mid_y)], fill=(182, 192, 216), width=2)

    draw.text((90, 806), prod["precoAtual"], fill=(118, 216, 182), font=f_price)

    meta = []
    if prod.get("vendasNumerico", 0) > 0:
        v_fmt = f"{prod['vendasNumerico']:,}".replace(",", ".")
        meta.append(f"+{v_fmt} vendas")
    if prod.get("avaliacao"):
        meta.append(f"Avaliação {prod['avaliacao']}")
    if meta:
        draw.text((94, 886), "  •  ".join(meta), fill=(224, 194, 132), font=f_meta)

    draw.text((986, 788), "CÓD. VITRINE", fill=(182, 192, 216), font=f_cat, anchor="ra")
    draw.text((986, 818), short_code, fill=(134, 197, 232), font=f_code, anchor="ra")
    draw.text((986, 868), "downtopia.com.br/vitrine", fill=(182, 192, 216), font=load_font(17, False), anchor="ra")

    # Refined editorial footer CTA pill
    draw.rounded_rectangle([110, 960, 970, 1024], radius=32, fill=(44, 53, 86), outline=(134, 197, 232), width=2)
    draw.text((540, 992), "Link na bio  •  downtopia.com.br/vitrine", fill=(244, 246, 252), font=f_footer, anchor="mm")

    POSTS_DIR.mkdir(parents=True, exist_ok=True)
    img.save(out_png, "PNG")


def sync_vitrine():
    app_key = os.getenv("ALIEXPRESS_APP_KEY", "").strip()
    app_secret = os.getenv("ALIEXPRESS_APP_SECRET", "").strip()
    tracking_id = os.getenv("ALIEXPRESS_TRACKING_ID", "Downtopia").strip() or "Downtopia"
    use_hot = os.getenv("ALIEXPRESS_USE_HOT", "false").lower() == "true"

    if not app_key or not app_secret:
        print("Secrets ALIEXPRESS_APP_KEY / ALIEXPRESS_APP_SECRET nao configurados. Pulando sync.")
        return 0

    vitrine = json.loads(VITRINE_JSON.read_text(encoding="utf-8"))
    produtos = vitrine.get("produtos", [])
    seen_ids = {str(p.get("id", "")) for p in produtos}
    seen_titles = {re.sub(r"[^a-z0-9]", "", (p.get("titulo") or "").lower())[:24] for p in produtos}

    now_brt = datetime.now(BRT)
    hoje = now_brt.strftime("%d/%m/%Y")
    added = []

    for kw in KEYWORDS:
        try:
            items = query_aliexpress(app_key, app_secret, tracking_id, kw, use_hot=use_hot)
        except Exception as e:
            print(f"Erro na busca '{kw}': {e}")
            continue
        for p in items:
            pid = str(p.get("product_id", ""))
            title = str(p.get("product_title", "")).strip()
            promo = str(p.get("promotion_link", "")).strip()
            if not pid or pid in seen_ids or not promo or not title:
                continue
            if BLOCKLIST_RE.search(title):
                continue
            orig = float(p.get("target_original_price") or 0)
            atual = float(p.get("target_sale_price") or 0)
            vendas = int(re.sub(r"[^\d]", "", str(p.get("lastest_volume") or "0")) or 0)
            if atual < 50 or vendas < 500:
                continue
            tkey = re.sub(r"[^a-z0-9]", "", title.lower())[:24]
            if tkey in seen_titles:
                continue
            desc_pct = round(((orig - atual) / orig) * 100) if orig > atual > 0 else 0
            slug, label = categorize(title)
            short_title = title[:82].strip() + "..." if len(title) > 85 else title

            obj = {
                "id": pid,
                "loja": "AliExpress",
                "categoria": slug,
                "categoriaLabel": label,
                "titulo": short_title,
                "descricao": title,
                "imagem": str(p.get("product_main_image_url", "")),
                "precoOriginal": brl(orig),
                "precoAtual": brl(atual),
                "precoNumerico": round(atual, 2),
                "desconto": f"{desc_pct}%" if desc_pct > 0 else "",
                "descontoNumerico": desc_pct,
                "vendas": str(vendas),
                "vendasNumerico": vendas,
                "avaliacao": str(p.get("evaluate_rate", "")),
                "envioBrasil": bool(re.search(r"brasil|\bbr\b", title, re.IGNORECASE)),
                "novidade": True,
                "loteData": hoje,
                "url": promo,
                "cupom": "",
                "cupomValor": "",
                "cupomMinimo": "",
                "cupomValidade": "",
            }
            produtos.insert(0, obj)
            added.append(obj)
            seen_ids.add(pid)
            seen_titles.add(tkey)

    if added:
        vitrine["atualizadoEm"] = now_brt.strftime("%d/%m/%Y %H:%M")
        vitrine["total"] = len(produtos)
        vitrine["novidades"] = len(added)
        vitrine["produtos"] = produtos
        VITRINE_JSON.write_text(json.dumps(vitrine, ensure_ascii=False, indent=4), encoding="utf-8")
        print(f"Vitrine atualizada com {len(added)} novos produtos! Total: {len(produtos)}")

        fila = json.loads(FILA_JSON.read_text(encoding="utf-8")) if FILA_JSON.exists() else []
        fila_ids = {str(x.get("id", "")) for x in fila}
        for prod in added[:3]:
            if prod["id"] in fila_ids:
                continue
            code = "#" + prod["id"][-6:]
            png = POSTS_DIR / f"produto-{prod['id']}.png"
            txt = POSTS_DIR / f"produto-{prod['id']}.txt"
            render_creative(prod, png, code)
            legenda = (
                f"⚡ ACHADO TECH NA VITRINE DOWNTOPIA ({prod['loja']})!\n\n"
                f"📦 {prod['titulo']}\n"
                f"💸 De {prod['precoOriginal']} por apenas {prod['precoAtual']} (-{prod['descontoNumerico']}% OFF!)\n"
                f"🔥 Mais de {prod['vendasNumerico']:,} pedidos • Avaliação positiva: {prod['avaliacao']}\n\n"
                f"🛒 Como comprar com segurança:\n"
                f"Acesse nossa Vitrine oficial no link da bio (www.downtopia.com.br/vitrine) e procure pelo código {code}!\n\n"
                f"⚠️ Oferta por tempo limitado — preço e estoque podem mudar a qualquer momento na loja.\n\n"
                f"#Downtopia #VitrineTech #OfertasTech #AliExpressBrasil #SetupGamer #Hardware #Tecnologia #AchadosTech"
            ).replace(",", ".")
            txt.write_text(legenda, encoding="utf-8")
            fila.append({
                "id": prod["id"],
                "codigo": code,
                "loja": prod["loja"],
                "categoria": prod["categoria"],
                "titulo": prod["titulo"],
                "precoAtual": prod["precoAtual"],
                "desconto": prod["desconto"],
                "urlAfiliado": prod["url"],
                "imagemPost": f"Imagens/posts/vitrine/{png.name}",
                "legendaArquivo": f"Imagens/posts/vitrine/{txt.name}",
                "status": "pronto",
                "instagramUrl": "",
                "geradoEm": now_brt.strftime("%d/%m/%Y %H:%M"),
            })
            print(f"Criativo gerado: {png.name}")
        FILA_JSON.write_text(json.dumps(fila, ensure_ascii=False, indent=4), encoding="utf-8")
    else:
        print("Nenhum produto novo encontrado nesta execucao.")
    return len(added)


def publish_instagram():
    ig_user_id = os.getenv("IG_USER_ID", "").strip()
    token = os.getenv("IG_ACCESS_TOKEN", "").strip()
    default_host = "https://graph.facebook.com" if token.startswith("EAA") else "https://graph.instagram.com"
    ig_api_host = os.getenv("IG_API_HOST", default_host).rstrip("/")
    base_url = os.getenv("SITE_BASE_URL", "https://www.downtopia.com.br").rstrip("/")

    if not ig_user_id or not token or not FILA_JSON.exists():
        print("Meta Instagram Graph API nao configurada nos Secrets. Pulando publicacao automatica.")
        return

    fila = json.loads(FILA_JSON.read_text(encoding="utf-8"))
    target = next((x for x in fila if x.get("status") == "pronto"), None)
    if not target:
        print("Nenhum post 'pronto' na fila para publicar.")
        return

    fname = str(target["imagemPost"]).replace("\\", "/").split("/")[-1]
    image_url = f"{base_url}/Imagens/posts/vitrine/{fname}"
    txt_name = str(target["legendaArquivo"]).replace("\\", "/").split("/")[-1]
    caption_path = POSTS_DIR / txt_name
    caption = caption_path.read_text(encoding="utf-8")

    # Wait briefly if Vercel deploy is still rolling out
    time.sleep(35)

    create_data = urllib.parse.urlencode({"image_url": image_url, "caption": caption, "access_token": token}).encode()
    req1 = urllib.request.Request(f"{ig_api_host}/v22.0/{ig_user_id}/media", data=create_data, method="POST")
    with urllib.request.urlopen(req1, timeout=30) as r1:
        cid = json.loads(r1.read().decode("utf-8"))["id"]

    time.sleep(5)
    pub_data = urllib.parse.urlencode({"creation_id": cid, "access_token": token}).encode()
    req2 = urllib.request.Request(f"{ig_api_host}/v22.0/{ig_user_id}/media_publish", data=pub_data, method="POST")
    with urllib.request.urlopen(req2, timeout=30) as r2:
        pub_id = json.loads(r2.read().decode("utf-8"))["id"]

    target["status"] = "publicado"
    target["instagramMediaId"] = pub_id
    target["publicadoEm"] = datetime.now(BRT).strftime("%d/%m/%Y %H:%M")
    FILA_JSON.write_text(json.dumps(fila, ensure_ascii=False, indent=4), encoding="utf-8")
    print(f"Publicado automaticamente no Instagram! Media ID: {pub_id}")


if __name__ == "__main__":
    mode = os.getenv("RUN_MODE", "sync")
    if mode == "publish":
        publish_instagram()
    else:
        sync_vitrine()
