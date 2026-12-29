// Controle touch-friendly do menu dropdown CATEGORIAS (Desktop + Celulares)
// + Busca Global Instantânea Downtopia (Ctrl+K ou botão no topo)
document.addEventListener('DOMContentLoaded', () => {
    const dropItems = document.querySelectorAll('.botton-header .drop-hover');

    function fecharTodos(exceto) {
        dropItems.forEach(item => {
            if (item !== exceto) {
                item.classList.remove('drop-open');
                const trigger = item.querySelector(':scope > a');
                if (trigger) trigger.setAttribute('aria-expanded', 'false');
            }
        });
    }

    dropItems.forEach(item => {
        const trigger = item.querySelector(':scope > a');
        if (!trigger) return;

        trigger.setAttribute('aria-haspopup', 'true');
        if (!trigger.hasAttribute('aria-expanded')) {
            trigger.setAttribute('aria-expanded', 'false');
        }

        trigger.addEventListener('click', (e) => {
            e.preventDefault();
            e.stopPropagation();
            const jaAberto = item.classList.contains('drop-open');
            fecharTodos(item);
            if (jaAberto) {
                item.classList.remove('drop-open');
                trigger.setAttribute('aria-expanded', 'false');
            } else {
                item.classList.add('drop-open');
                trigger.setAttribute('aria-expanded', 'true');
            }
        });
    });

    document.addEventListener('click', (e) => {
        if (!e.target.closest('.botton-header .drop-hover')) {
            fecharTodos(null);
        }
    });

    document.addEventListener('keydown', (e) => {
        if (e.key === 'Escape') {
            fecharTodos(null);
            fecharBuscaGlobal();
        }
    });

    inicializarBuscaGlobal();
});

// ==========================================================
// BUSCA GLOBAL INSTANTÂNEA DOWNTOPIA (TODAS AS PÁGINAS)
// ==========================================================
const CATALOGO_BUSCA_DOWNTOPIA = [
    // Guias & Tutoriais
    { titulo: 'Servidor NAS Pessoal (2026): O Que É, Nuvem Doméstica e Qual Modelo Escolher', url: '/tutorial-servidor-nas-pessoal-nuvem-domestica', tipo: 'Hardware & NAS • Novo', icone: 'bi-hdd-network-fill', tags: 'servidor nas pessoal nuvem domestica privada sem mensalidade qnap ts-464c mini nas case hd ssd raid backup rede local jonsbo truenas vitrine' },
    { titulo: 'Rufus Windows 11 (2026): Como Criar Pendrive Bootável GPT/UEFI e Conta Local', url: '/tutorial-rufus-windows-11-pendrive', tipo: 'Windows 11 • Novo', icone: 'bi-usb-drive-fill', tags: 'rufus windows 11 pendrive bootavel gpt uefi conta local offline sem conta microsoft tpm 2.0 secure boot iso formatar' },
    { titulo: 'Como Jogar Clash Royale no PC Sem Lag (2026): Atalhos 1–4 e Ajustes', url: '/tutorial-clash-royale-pc-atalhos-sem-lag', tipo: 'Supercell PC • Novo', icone: 'bi-keyboard-fill', tags: 'clash royale pc sem lag travando atalhos teclado 1 2 3 4 tela cheia f11 supercell id google play games configurar' },
    { titulo: 'Como Usar o Ventoy Passo a Passo (Pendrive Multiboot Windows 11 e Linux)', url: '/tutorial-ventoy-multiboot', tipo: 'Tutorial • Novo', icone: 'bi-layers-fill', tags: 'ventoy como usar passo a passo pendrive multiboot windows 11 linux secure boot mok manager gpt uefi mbr iso' },
    { titulo: 'Google Play Games PC vs BlueStacks (2026): Qual É Mais Leve e Seguro?', url: '/tutorial-google-play-games-vs-bluestacks', tipo: 'Comparativo • Novo', icone: 'bi-google-play', tags: 'google play games pc vs bluestacks emulador leve seguro ban supercell clash royale clash of clans free fire last war whiteout survival' },
    { titulo: 'PC ou Notebook Novo com Windows 11: 10 Configurações Essenciais (2026)', url: '/tutorial-configurar-pc-novo-windows-11', tipo: 'Windows 11 • Novo', icone: 'bi-sliders', tags: 'pc novo notebook windows 11 configurar primeiro dia bloatware privacidade hz monitor ssd crystaldiskinfo ponto restauracao' },
    { titulo: 'Como Deixar o Roblox Mais Leve e Aumentar FPS em PC Fraco (2026)', url: '/tutorial-roblox-aumentar-fps-pc-fraco', tipo: 'Otimização • Novo', icone: 'bi-speedometer2', tags: 'roblox aumentar fps pc fraco travando lag leve grafico manual shift f5 limpar cache notebook' },
    { titulo: 'Quantos Gigas Pesam os Jogos Mais Populares no PC (2026)? Tabela SSD', url: '/tutorial-quantos-gigas-pesam-jogos-pc', tipo: 'Guia Gamer', icone: 'bi-hdd-stack-fill', tags: 'quantos gigas tem roblox free fire cs2 valorant fortnite lol rocket league tamanho jogos pc ssd liberar espaco wiztree' },
    { titulo: 'qBittorrent É Seguro? Guia Completo de Configuração e Boas Práticas (2026)', url: '/tutorial-qbittorrent-seguro-configuracao', tipo: 'Segurança • Novo', icone: 'bi-shield-fill-check', tags: 'qbittorrent e seguro virus configuracao open source linux iso sha256 limite banda torrent legal' },
    { titulo: 'Rufus vs. Ventoy vs. Media Creation Tool (2026): Qual o Melhor?', url: '/tutorial-rufus-vs-ventoy-vs-media-creation-tool', tipo: 'Comparativo', icone: 'bi-usb-drive-fill', tags: 'rufus ventoy media creation tool comparativo pendrive bootavel windows 11 linux steamos qual escolher' },
    { titulo: 'Como Saber se Meu PC Suporta o Windows 11 (TPM 2.0 e Secure Boot)', url: '/tutorial-pc-suporta-windows-11', tipo: 'Tutorial', icone: 'bi-shield-check', tags: 'windows 11 suporta compativel tpm 2.0 secure boot pc health check integridade bios ptt ftpm' },
    { titulo: 'Como Instalar o Windows 11 ou 10 pelo Pendrive Passo a Passo', url: '/tutorial-instalar-windows-pendrive', tipo: 'Tutorial', icone: 'bi-windows', tags: 'instalar windows 11 10 pendrive formatar iso microsoft ventoy rufus bios uefi boot' },
    { titulo: 'PC Novo ou Formatado: Top 10 Programas Gratuitos (Checklist)', url: '/tutorial-programas-pc-novo', tipo: 'Guia Definitivo', icone: 'bi-check2-square', tags: 'pc novo formatado windows essenciais checklist instalar primeiro 2026 gratis' },
    { titulo: 'Como Configurar o Rufus para Criar Pendrive USB Bootável', url: '/tutorial-rufus-usb', tipo: 'Tutorial', icone: 'bi-usb-drive-fill', tags: 'rufus pendrive usb bootavel iso img gpt uefi mbr bios formatar' },
    { titulo: 'Como Baixar e Instalar o SteamOS no Portátil ou PC', url: '/tutorial-steamos-instalacao', tipo: 'Tutorial', icone: 'bi-steam', tags: 'steamos valve instalar steam deck legion go linux gamer reimage' },
    { titulo: 'Como Compactar e Proteger Arquivos com Senha AES-256 no 7-Zip', url: '/tutorial-7zip-senha', tipo: 'Tutorial', icone: 'bi-file-earmark-zip-fill', tags: '7zip senha criptografia compactar zip rar proteger documentos' },
    { titulo: 'Como Configurar o OBS Studio para Gravar a Tela Sem Travar', url: '/tutorial-obs-gravar-tela', tipo: 'Tutorial', icone: 'bi-broadcast-pin', tags: 'obs studio gravar tela gameplay video live mkv rnnoise' },
    { titulo: 'Como Desinstalar Programas e Limpar Sobras no Revo Uninstaller', url: '/tutorial-revo-limpeza', tipo: 'Tutorial', icone: 'bi-trash3-fill', tags: 'revo uninstaller desinstalar limpar windows registro sobras' },
    { titulo: 'Como Baixar e Sincronizar Legendas no VLC Media Player', url: '/tutorial-vlc-legendas', tipo: 'Tutorial', icone: 'bi-cone-striped', tags: 'vlc legendas filme serie sincronizar vlsub video' },
    { titulo: 'Como Criar Documentos Compatíveis com Word e Exportar PDF no LibreOffice', url: '/tutorial-libreoffice-pdf', tipo: 'Tutorial', icone: 'bi-file-earmark-richtext-fill', tags: 'libreoffice word docx pdf curriculo escritorio gratis' },

    // Reviews de Programas, Sistemas & Jogos
    { titulo: 'Review: Half-Life 2 & The Orange Box (Até 80% OFF na Steam — 7 Itens)', url: '/review-half-life-2-orange-box', tipo: 'Gameteca • Promoção', icone: 'bi-tag-fill', tags: 'half life 2 orange box promocao 80 desconto steam valve episode one two lost coast deathmatch portal team fortress 2 gordon freeman cidade 17 requisitos pc fraco' },
    { titulo: 'Review: Half-Life: Restored (Mod 100% Gratuito na Steam)', url: '/review-half-life-restored', tipo: 'Gameteca • Grátis', icone: 'bi-gift-fill', tags: 'half life restored gratis gratuito mod steam vector conteudo cortado beta black mesa 1998 gordon freeman 500 mb' },
    { titulo: 'Review: Whiteout Survival no PC (Oficial 2026 via Google Play Games)', url: '/review-whiteout-survival', tipo: 'Gameteca • Novo', icone: 'bi-snow2', tags: 'whiteout survival pc windows century games google play games fornalha estrategia sobrevivencia gelo alianca sincronizar conta gratis' },
    { titulo: 'Review: WizTree (Analisador de Espaço em Disco SSD/HD em 5 Segundos)', url: '/review-wiztree', tipo: 'Review • Novo', icone: 'bi-pie-chart-fill', tags: 'wiztree espaco disco ssd hd cheio mft ntfs windirstat mapa visual pastas gigantes limpeza windows gratis portatil' },
    { titulo: 'Review: Free Fire no PC (Oficial 2026 via Google Play Games)', url: '/review-free-fire', tipo: 'Gameteca • Novo', icone: 'bi-fire', tags: 'free fire pc garena google play games oficial windows battle royale contra squad 4v4 requisitos gratis teclado mouse' },
    { titulo: 'Review: CrystalDiskInfo (Saúde S.M.A.R.T. e Temperatura de SSD/HD)', url: '/review-crystaldiskinfo', tipo: 'Review', icone: 'bi-hdd-fill', tags: 'crystaldiskinfo crystal disk info saude ssd hd smart temperatura nvme sata diagnostico open source gratis' },
    { titulo: 'Review: ShareX (Capturador de Tela, Prints, OCR e GIFs Open Source)', url: '/review-sharex', tipo: 'Review • Novo', icone: 'bi-crop', tags: 'sharex print screen capturar tela anotacoes desfoque ocr texto gif rolagem windows open source gratis' },
    { titulo: 'Review: Rocket League Grátis no PC (Epic Games & Crossplay)', url: '/review-rocket-league', tipo: 'Gameteca • Novo', icone: 'bi-trophy-fill', tags: 'rocket league pc gratis epic games futebol carros crossplay requisitos camera controles' },
    { titulo: 'Review Clássico: Portal 2 (2011) — Solo, Co-op e Universo Half-Life', url: '/review-portal-2', tipo: 'Gameteca • Novo', icone: 'bi-award-fill', tags: 'portal 2 valve coop cooperativo glados wheatley half life oficina steam steamos bazzite requisitos' },
    { titulo: 'Review: HandBrake (Conversor e Compressor de Vídeos Open Source)', url: '/review-handbrake', tipo: 'Review', icone: 'bi-film', tags: 'handbrake conversor compressor video mp4 mkv h264 h265 hevc av1 nvenc reduzir tamanho video gratis open source' },
    { titulo: 'Review: Brawl Stars no PC (Oficial via Google Play Games)', url: '/review-brawl-stars', tipo: 'Gameteca', icone: 'bi-stars', tags: 'brawl stars pc windows supercell id google play games wasd mouse 3v3 combate fute brawl gratis' },
    { titulo: 'Review: Clash Royale no PC (Oficial via Google Play Games)', url: '/review-clash-royale', tipo: 'Gameteca', icone: 'bi-trophy-fill', tags: 'clash royale pc windows supercell id google play games cartas estrategia arena deck gratis' },
    { titulo: 'Review: Google Play Games para PC (Oficial Google para Windows)', url: '/review-google-play-games-pc', tipo: 'Review • Novo', icone: 'bi-google-play', tags: 'google play games pc android windows oficial emulador virtualizacao clash of clans clash royale last war gratis' },
    { titulo: 'Review: Clash of Clans no PC (Oficial via Google Play Games)', url: '/review-clash-of-clans', tipo: 'Gameteca • Novo', icone: 'bi-shield-shaded', tags: 'clash of clans pc windows supercell id google play games estrategia vila guerra clas gratis' },
    { titulo: 'Review: Bazzite OS (O "SteamOS" para Qualquer PC e Placas NVIDIA)', url: '/review-bazzite-os', tipo: 'Gameteca • Novo', icone: 'bi-gpu-card', tags: 'bazzite os steamos linux gamer fedora atomic nvidia amd rog ally legion go dual boot console' },
    { titulo: 'Review: Windows Media Creation Tool (Ferramenta Oficial Microsoft)', url: '/review-media-creation-tool', tipo: 'Review', icone: 'bi-windows', tags: 'media creation tool microsoft windows 11 10 pendrive bootavel iso oficial rufus ventoy' },
    { titulo: 'Review: League of Legends (LoL) — Modos e Requisitos PC', url: '/review-league-of-legends', tipo: 'Gameteca • Novo', icone: 'bi-trophy-fill', tags: 'league of legends lol riot games moba 5v5 aram tft requisitos pc fraco gratis' },
    { titulo: 'Review Clássico: Portal (2007) — Universo Half-Life', url: '/review-portal', tipo: 'Gameteca • Novo', icone: 'bi-award-fill', tags: 'portal 2007 valve glados aperture science half life black mesa quebra cabeca steam steamos' },
    { titulo: 'Review: Roblox — Jogos Grátis, Roblox Studio e Controle Parental', url: '/review-roblox', tipo: 'Gameteca • Novo', icone: 'bi-boxes', tags: 'roblox studio gratis pc celular console requisitos seguranca controle parental familias robux' },
    { titulo: 'Review: Counter-Strike 2 (CS2) — História, Source 2 e Requisitos PC', url: '/review-counter-strike-2', tipo: 'Gameteca', icone: 'bi-crosshair', tags: 'counter strike cs2 cs 1.6 csgo valve steam fps tatico historia half life requisitos pc gratis' },
    { titulo: 'Review Clássico: Half-Life (1998) — O Berço do Counter-Strike', url: '/review-half-life', tipo: 'Gameteca', icone: 'bi-award-fill', tags: 'half life 1998 gordon freeman black mesa valve goldsrc counter strike classico 25 anos steam' },
    { titulo: 'Review: Ventoy (Pendrive USB Multiboot Open Source)', url: '/review-ventoy', tipo: 'Review', icone: 'bi-layers-fill', tags: 'ventoy pendrive multiboot usb iso windows 11 linux rufus formatar open source' },
    { titulo: 'Review: Fortnite (Battle Royale, Construção Zero, LEGO & Requisitos PC)', url: '/review-fortnite', tipo: 'Gameteca', icone: 'bi-trophy-fill', tags: 'fortnite epic games battle royale construcao zero lego crossplay requisitos pc gratis jogo' },
    { titulo: 'Review: Free Download Manager (Acelerador e Gerenciador Gratuito)', url: '/review-free-download-manager', tipo: 'Review', icone: 'bi-download', tags: 'free download manager fdm gerenciador acelerador downloads pausa retomar torrent http gratis' },
    { titulo: 'Review: qBittorrent (Cliente BitTorrent Open Source Sem Anúncios)', url: '/review-qbittorrent', tipo: 'Review', icone: 'bi-cloud-arrow-down-fill', tags: 'qbittorrent torrent download iso linux ubuntu livre open source' },
    { titulo: 'Review: SteamOS (O Sistema Operacional Gamer da Valve)', url: '/review-steamos', tipo: 'Gameteca', icone: 'bi-steam', tags: 'steamos valve steam deck proton jogos linux sistema operacional' },
    { titulo: 'Review: Rufus (Criador de Pendrive USB Bootável)', url: '/review-rufus', tipo: 'Review', icone: 'bi-usb-drive-fill', tags: 'rufus pendrive usb bootavel iso windows linux portatil' },
    { titulo: 'Review: Audacity (Editor de Áudio — Download Limpo GitHub)', url: '/review-audacity', tipo: 'Review', icone: 'bi-soundwave', tags: 'audacity audio voz podcast ruido microfone editor msi github' },
    { titulo: 'Review: VALORANT (FPS Tático Gratuito e Requisitos para PC)', url: '/review-valorant', tipo: 'Gameteca', icone: 'bi-crosshair', tags: 'valorant riot games fps tiro gratis requisitos pc 144 fps' },
    { titulo: 'Review: Linux Mint (Sistema Gratuito Fácil e Rápido)', url: '/review-linux-mint', tipo: 'Review', icone: 'bi-ubuntu', tags: 'linux mint sistema operacional cinnamon xfce dual boot pc antigo' },
    { titulo: 'Review: Last War: Survival Game (PC & Mobile)', url: '/review-last-war', tipo: 'Gameteca', icone: 'bi-fire', tags: 'last war survival jogo pc celular estrategia zumbi' },
    { titulo: 'Review: Heyming OS (Mais de 50 Jogos Retrô no Navegador)', url: '/review-heyming-os', tipo: 'Gameteca', icone: 'bi-controller', tags: 'heyming os jogos retro navegador doom nes pacman gratis' },
    { titulo: 'Review: 7-Zip (Descompactador Leve e Open Source)', url: '/review-7zip', tipo: 'Review', icone: 'bi-file-earmark-zip-fill', tags: '7-zip 7zip rar zip iso descompactar utilitario' },
    { titulo: 'Review: VLC Media Player (Player Universal de Vídeos)', url: '/review-vlc', tipo: 'Review', icone: 'bi-cone-striped', tags: 'vlc player video mp4 mkv 4k codecs audio' },
    { titulo: 'Review: Brave Browser (Navegador Rápido e Privado)', url: '/review-brave', tipo: 'Review', icone: 'bi-shield-shaded', tags: 'brave navegador browser bloqueador anuncios privacidade chrome' },
    { titulo: 'Review: Steam (Maior Plataforma de Jogos para PC)', url: '/review-steam', tipo: 'Review', icone: 'bi-steam', tags: 'steam jogos pc loja valve free to play nuvem' },
    { titulo: 'Review: Discord (Voz, Vídeo e Chat para Comunidades)', url: '/review-discord', tipo: 'Review', icone: 'bi-discord', tags: 'discord chat voz chamada gamer comunidade servidor' },
    { titulo: 'Review: OBS Studio (Gravação de Tela e Transmissões)', url: '/review-obs-studio', tipo: 'Review', icone: 'bi-broadcast-pin', tags: 'obs studio stream live twitch youtube gravar tela' },
    { titulo: 'Review: Revo Uninstaller Free (Desinstalação Completa)', url: '/review-revo-uninstaller', tipo: 'Review', icone: 'bi-trash3-fill', tags: 'revo uninstaller desinstalar limpeza windows manutencao' },
    { titulo: 'Review: GIMP (Editor de Imagens Gratuito Alternativa ao Photoshop)', url: '/review-gimp', tipo: 'Review', icone: 'bi-palette-fill', tags: 'gimp editor fotos imagens photoshop gratis design psd' },
    { titulo: 'Review: Notion (Anotações, Tarefas e Produtividade)', url: '/review-notion', tipo: 'Review', icone: 'bi-journal-bookmark-fill', tags: 'notion anotacoes notas estudos kanban produtividade organizacao' },
    { titulo: 'Review: LibreOffice (Suíte Office Gratuita Offline)', url: '/review-libreoffice', tipo: 'Review', icone: 'bi-file-earmark-richtext-fill', tags: 'libreoffice office word excel powerpoint planilhas textos gratis' },

    // Seções do Portal
    { titulo: 'Catálogo: Programas & Apps Essenciais (22 Softwares)', url: '/programas-apps', tipo: 'Categoria', icone: 'bi-grid-3x3-gap-fill', tags: 'programas apps downloads gratuitos windows catalogo' },
    { titulo: 'Gameteca Downtopia (Reviews de Jogos & Clássicos PC)', url: '/gameteca', tipo: 'Categoria', icone: 'bi-controller', tags: 'gameteca jogos games reviews classicos requisitos pc gratis' },
    { titulo: 'Tutoriais & Guias Práticos (20 Guias Ilustrados)', url: '/tutoriais', tipo: 'Categoria', icone: 'bi-journal-check', tags: 'tutoriais guias passo a passo aprender dicas comparativo' },
    { titulo: 'Vitrine Downtopia (Achados, Periféricos & Cupons)', url: '/vitrine', tipo: 'Ofertas', icone: 'bi-bag-heart-fill', tags: 'vitrine ofertas promocoes cupons aliexpress perifericos hardware gadgets setup gamer' }
];

function normalizarTextoBusca(str) {
    return (str || '')
        .toLowerCase()
        .normalize('NFD')
        .replace(/[\u0300-\u036f]/g, '');
}

function fecharBuscaGlobal() {
    const overlay = document.getElementById('downtopia-busca-overlay');
    if (overlay) {
        overlay.classList.remove('aberto');
        overlay.setAttribute('aria-hidden', 'true');
    }
}

function abrirBuscaGlobal() {
    const overlay = document.getElementById('downtopia-busca-overlay');
    const input = document.getElementById('downtopia-busca-input');
    if (!overlay) return;
    overlay.classList.add('aberto');
    overlay.setAttribute('aria-hidden', 'false');
    if (input) {
        input.focus();
        input.select();
    }
    renderizarResultadosBusca(input ? input.value : '');
}

function renderizarResultadosBusca(termo) {
    const lista = document.getElementById('downtopia-busca-resultados');
    if (!lista) return;

    const q = normalizarTextoBusca(termo).trim();
    const filtrados = q
        ? CATALOGO_BUSCA_DOWNTOPIA.filter(item =>
            normalizarTextoBusca(`${item.titulo} ${item.tipo} ${item.tags}`).includes(q)
          )
        : CATALOGO_BUSCA_DOWNTOPIA.slice(0, 6);

    if (!filtrados.length) {
        lista.innerHTML = `<div class="busca-vazia">Nenhum resultado para "<strong>${termo.replace(/</g, '&lt;')}</strong>". Tente buscar por <em>PC novo</em>, <em>Rufus</em>, <em>SteamOS</em>, <em>PDF</em> ou <em>Vitrine</em>.</div>`;
        return;
    }

    lista.innerHTML = filtrados.slice(0, 10).map(item => `
        <a href="${item.url}" class="busca-resultado-item">
            <span class="busca-res-icone"><i class="bi ${item.icone}" aria-hidden="true"></i></span>
            <span class="busca-res-texto">
                <span class="busca-res-tipo">${item.tipo}</span>
                <strong>${item.titulo}</strong>
            </span>
            <i class="bi bi-arrow-right busca-res-seta" aria-hidden="true"></i>
        </a>
    `).join('');
}

function inicializarBuscaGlobal() {
    const btnSocial = document.querySelector('.top-header .btn-social');
    if (btnSocial && !document.getElementById('btn-abrir-busca-global')) {
        const btn = document.createElement('button');
        btn.type = 'button';
        btn.id = 'btn-abrir-busca-global';
        btn.className = 'btn-busca-global';
        btn.setAttribute('aria-label', 'Buscar no Downtopia');
        btn.title = 'Buscar no site (Ctrl+K)';
        btn.innerHTML = '<i class="bi bi-search" aria-hidden="true"></i><span>Buscar</span>';
        btn.addEventListener('click', abrirBuscaGlobal);
        btnSocial.insertBefore(btn, btnSocial.firstChild);
    }

    if (!document.getElementById('downtopia-busca-overlay')) {
        const overlay = document.createElement('div');
        overlay.id = 'downtopia-busca-overlay';
        overlay.className = 'busca-modal-overlay';
        overlay.setAttribute('aria-hidden', 'true');
        overlay.setAttribute('role', 'dialog');
        overlay.setAttribute('aria-modal', 'true');
        overlay.setAttribute('aria-label', 'Busca rápida Downtopia');
        overlay.innerHTML = `
            <div class="busca-modal-caixa">
                <div class="busca-modal-topo">
                    <i class="bi bi-search" aria-hidden="true"></i>
                    <input type="search" id="downtopia-busca-input" placeholder="Buscar reviews, tutoriais, jogos ou ofertas..." autocomplete="off">
                    <button type="button" class="busca-modal-fechar" id="downtopia-busca-fechar" aria-label="Fechar busca">
                        <i class="bi bi-x-lg" aria-hidden="true"></i>
                    </button>
                </div>
                <div class="busca-modal-dica">Destaques e resultados instantâneos — pressione <strong>ESC</strong> para fechar</div>
                <div class="busca-modal-resultados" id="downtopia-busca-resultados"></div>
            </div>
        `;
        document.body.appendChild(overlay);

        overlay.addEventListener('click', (e) => {
            if (e.target === overlay) fecharBuscaGlobal();
        });
        document.getElementById('downtopia-busca-fechar')?.addEventListener('click', fecharBuscaGlobal);
        document.getElementById('downtopia-busca-input')?.addEventListener('input', (e) => {
            renderizarResultadosBusca(e.target.value);
        });
    }

    // Atalho Ctrl+K ou Cmd+K para abrir a busca rápida
    document.addEventListener('keydown', (e) => {
        if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'k') {
            e.preventDefault();
            abrirBuscaGlobal();
        }
    });
}

// Funções de compartilhamento rápido (WhatsApp, X e Copiar Link)
window.compartilharWhatsApp = function () {
    const titulo = document.title;
    const url = window.location.href;
    const texto = encodeURIComponent(`${titulo}\n${url}`);
    window.open(`https://api.whatsapp.com/send?text=${texto}`, '_blank', 'noopener,noreferrer');
};

window.compartilharX = function () {
    const titulo = encodeURIComponent(document.title);
    const url = encodeURIComponent(window.location.href);
    window.open(`https://twitter.com/intent/tweet?text=${titulo}&url=${url}`, '_blank', 'noopener,noreferrer');
};

window.copiarLinkPagina = function (botao) {
    const url = window.location.href;
    navigator.clipboard?.writeText(url).catch(() => {});
    if (!botao) return;
    const htmlOrig = botao.innerHTML;
    botao.innerHTML = '<i class="bi bi-check2" aria-hidden="true"></i> Link copiado!';
    botao.classList.add('copiado');
    setTimeout(() => {
        botao.innerHTML = htmlOrig;
        botao.classList.remove('copiado');
    }, 2200);
};
