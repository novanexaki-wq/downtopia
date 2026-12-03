// Controle touch-friendly do menu dropdown CATEGORIAS (Desktop + Celulares)
document.addEventListener('DOMContentLoaded', () => {
    const dropItems = document.querySelectorAll('.botton-header .drop-hover');
    if (!dropItems.length) return;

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

        // Em toque ou clique no botão CATEGORIAS, mantém o menu aberto até escolher uma opção ou tocar fora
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

    // Fecha ao tocar/clicar fora do menu
    document.addEventListener('click', (e) => {
        if (!e.target.closest('.botton-header .drop-hover')) {
            fecharTodos(null);
        }
    });

    // Fecha ao pressionar ESC
    document.addEventListener('keydown', (e) => {
        if (e.key === 'Escape') {
            fecharTodos(null);
        }
    });
});
