/**
 * catalogo.js — Catálogo de cliente
 * Soporta compra por Unidad y por Paca (presentación comercial).
 */
const CSRF = window.APP?.csrf || document.querySelector('meta[name="csrf-token"]').getAttribute('content');

// ── Badge de cantidad en el botón de carrito del topbar ─────────────────────
function actualizarBadge(count) {
    const badge = document.getElementById('cartBadge');
    if (!badge) return;
    if (count > 0) {
        badge.textContent = count;
        badge.classList.remove('hidden');
    } else {
        badge.classList.add('hidden');
    }
}

// ── Agregar al carrito (Unidad o Paca) ──────────────────────────────────────
function agregarAlCarrito(idProducto, nombre) {
    const selectEl = document.getElementById('modo-' + idProducto);
    const params   = { id_producto: idProducto, cantidad: 1 };

    let textoItem = nombre;

    if (selectEl) {
        const opt    = selectEl.options[selectEl.selectedIndex];
        const presId = opt.dataset.presId;

        if (presId) {
            // Es una paca
            params.id_presentacion = presId;
            textoItem = opt.dataset.nombre || opt.text.trim();
        }
    }

    fetch(window.APP.rutas.carritoAgregar, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/x-www-form-urlencoded',
            'X-CSRF-TOKEN': CSRF,
            'Accept': 'application/json'
        },
        body: new URLSearchParams(params)
    })
    .then(r => r.json())
    .then(data => {
        if (data.ok) {
            actualizarBadge(data.total_items);
            Swal.fire({
                icon: 'success',
                title: '¡Añadido!',
                text: textoItem + ' se agregó al carrito.',
                confirmButtonColor: '#009ee3',
                confirmButtonText: 'Ver Carrito',
                showCancelButton: true,
                cancelButtonText: 'Seguir Comprando',
                customClass: { popup: 'rounded-[2rem] font-outfit' }
            }).then(r => {
                if (r.isConfirmed) {
                    window.location.href = window.APP.rutas.checkout;
                }
            });
        } else {
            Swal.fire({ icon: 'warning', title: 'Atención', text: data.msg, confirmButtonColor: '#009ee3', customClass: { popup: 'rounded-[2rem] font-outfit' } });
        }
    })
    .catch(() => {
        Swal.fire({ icon: 'error', title: 'Error', text: 'No se pudo conectar. Intenta de nuevo.', confirmButtonColor: '#009ee3' });
    });
}

// ── Actualizar etiqueta de ahorro al cambiar el selector ─────────────────────
document.addEventListener('DOMContentLoaded', () => {

    // Badge inicial
    if (window.APP?.rutas?.carritoObtener) {
        fetch(window.APP.rutas.carritoObtener)
            .then(r => r.json())
            .then(data => {
                if (data.ok && data.carrito) {
                    const total = data.carrito.reduce((acc, i) => acc + i.cantidad, 0);
                    actualizarBadge(total);
                }
            })
            .catch(() => {});
    }

    // Escuchar cambios en los selectores de presentación
    document.querySelectorAll('[id^="modo-"]').forEach(sel => {
        const idProducto = sel.id.replace('modo-', '');
        const ahorroEl   = document.getElementById('ahorro-' + idProducto);

        sel.addEventListener('change', () => {
            const opt    = sel.options[sel.selectedIndex];
            const presId = opt.dataset.presId;

            if (!ahorroEl) return;

            if (presId) {
                const precioPaca    = parseFloat(opt.dataset.precio);
                const unidades      = parseInt(opt.dataset.unidades, 10);
                // Precio de referencia por unidad (tomado de la primera opción)
                const precioUnidad  = parseFloat(sel.options[0].dataset.precio);
                const precioNormal  = precioUnidad * unidades;
                const ahorro        = precioNormal - precioPaca;

                if (ahorro > 0.01) {
                    ahorroEl.querySelector('span').textContent =
                        'Ahorras $' + ahorro.toFixed(2) + ' comprando esta paca';
                    ahorroEl.classList.remove('hidden');
                } else {
                    ahorroEl.classList.add('hidden');
                }
            } else {
                ahorroEl.classList.add('hidden');
            }
        });
    });
});
