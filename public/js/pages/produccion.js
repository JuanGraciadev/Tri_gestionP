/**
 * produccion.js — Control de Producción
 */

// ── Modales ──────────────────────────────────────────────────────────────────
function openModal(id) {
    const m = document.getElementById(id);
    if (!m) return;
    m.classList.remove('hidden');
    m.classList.add('flex');

    if (id === 'modalIniciar') {
        const loteInput = document.getElementById('loteProduccionInput');
        if (loteInput && !loteInput.value) {
            const today = new Date().toISOString().slice(0, 10).replace(/-/g, '');
            const rnd = Math.floor(100 + Math.random() * 900);
            loteInput.value = `LOT-${today}-${rnd}`;
        }
        onProductoChanged();
        onModalidadChanged();
    }
}
function closeModal(id) { const m = document.getElementById(id); if (m) { m.classList.add('hidden'); m.classList.remove('flex'); } }

window.addEventListener('click', function(e) {
    if (e.target.id === 'modalIniciar') closeModal('modalIniciar');
});

// ── Confirmar Finalizar ───────────────────────────────────────────────────────
function confirmarFinalizar(id, lote) {
    Swal.fire({
        title: '¿Finalizar producción?',
        html:  `<p class="text-slate-600">El lote <strong>${lote}</strong> pasará a <strong>Finalizada</strong>.<br>Se registrará el ingreso al inventario de productos terminados.</p>`,
        icon:  'question',
        showCancelButton:   true,
        confirmButtonColor: '#10b981',
        cancelButtonColor:  '#94a3b8',
        confirmButtonText:  '<i class="fas fa-flag-checkered mr-2"></i>Sí, finalizar',
        cancelButtonText:   'Cancelar',
        customClass: { popup: 'rounded-[2rem] font-outfit' }
    }).then(r => { if (r.isConfirmed) document.getElementById('finalizarForm' + id).submit(); });
}

// ── Confirmar Cancelar ────────────────────────────────────────────────────────
function confirmarCancelar(id, lote) {
    Swal.fire({
        title: '¿Cancelar producción?',
        html:  `<p class="text-slate-600">El lote <strong>${lote}</strong> pasará a <strong>Cancelada</strong>.<br>La materia prima e insumos descontados serán devueltos al inventario.</p>`,
        icon:  'warning',
        showCancelButton:   true,
        confirmButtonColor: '#ef4444',
        cancelButtonColor:  '#94a3b8',
        confirmButtonText:  '<i class="fas fa-times mr-2"></i>Sí, cancelar',
        cancelButtonText:   'Volver',
        customClass: { popup: 'rounded-[2rem] font-outfit' }
    }).then(r => { if (r.isConfirmed) document.getElementById('cancelarForm' + id).submit(); });
}

// ── Receta dinámica de insumos ────────────────────────────────────────────────
let filaIndex = 0;

function agregarFilaInsumo() {
    const insumos = window.INSUMOS || [];
    if (!insumos.length) {
        Swal.fire({ icon: 'warning', title: 'Sin insumos', text: 'No hay insumos registrados. Ve al módulo de Insumos y registra materias primas primero.', confirmButtonColor: '#0d9488' });
        return;
    }

    const container = document.getElementById('recetaContainer');
    const idx = filaIndex++;
    const modalidad = getModalidadSeleccionada();

    // Opciones del select
    const opts = insumos.map(i => {
        const badge = i.stock <= 0 ? ' ⚠ AGOTADO' : (i.stock <= i.stock_minimo ? ' ⚠ bajo' : '');
        return `<option value="${i.id}">${i.nombre} (${i.stock} ${i.unidad})${badge}</option>`;
    }).join('');

    const fila = document.createElement('div');
    fila.className = 'grid grid-cols-1 sm:grid-cols-12 gap-2 items-center bg-slate-50 border border-slate-200 rounded-2xl p-2.5';
    fila.id = `receta-fila-${idx}`;
    fila.innerHTML = `
        <div class="sm:col-span-5">
            <select name="receta[${idx}][id_materia_prima]" onchange="calcularTotales()"
                    class="w-full px-3 py-2 bg-white border border-slate-200 rounded-xl text-xs font-bold text-slate-700 outline-none focus:border-teal-400 cursor-pointer receta-select">
                <option value="">Seleccione insumo…</option>
                ${opts}
            </select>
        </div>
        <div class="sm:col-span-2">
            <input type="number" name="receta[${idx}][cantidad]" oninput="calcularTotales()"
                   value="1" min="0.001" step="0.001" placeholder="Cant"
                   class="w-full px-2.5 py-2 bg-white border border-slate-200 rounded-xl text-xs font-bold text-slate-700 outline-none focus:border-teal-400 text-center receta-cant"
                   title="Cantidad">
            <input type="hidden" name="receta[${idx}][cantidad_por_unidad]" class="receta-cant-legacy" value="1">
        </div>
        <div class="sm:col-span-3">
            <select name="receta[${idx}][tipo]" onchange="calcularTotales()"
                    class="w-full px-2.5 py-2 bg-white border border-slate-200 rounded-xl text-xs font-bold text-slate-700 outline-none focus:border-teal-400 cursor-pointer receta-tipo">
                <option value="por_paca" ${modalidad === 'PACAS' ? 'selected' : ''}>x Cada Paca</option>
                <option value="total" ${modalidad !== 'PACAS' ? 'selected' : ''}>Total Directo</option>
                <option value="por_unidad">x Cada Unidad</option>
            </select>
        </div>
        <div class="sm:col-span-2 flex items-center justify-between gap-1">
            <span class="text-xs font-black text-teal-700 truncate receta-subtotal" id="receta-subtotal-${idx}">0 uds</span>
            <button type="button" onclick="eliminarFilaInsumo(${idx})"
                    class="w-7 h-7 rounded-xl bg-rose-50 text-rose-400 hover:bg-rose-500 hover:text-white transition-all flex items-center justify-center shrink-0 cursor-pointer">
                <i class="fas fa-times text-xs"></i>
            </button>
        </div>`;

    container.appendChild(fila);
    calcularTotales();
}

function eliminarFilaInsumo(idx) {
    document.getElementById(`receta-fila-${idx}`)?.remove();
    calcularTotales();
}

// ── LÓGICA DE PACAS Y PRESENTACIONES EN PRODUCCIÓN ───────────────────────────

function getProductoSeleccionado() {
    const prodId = parseInt(document.getElementById('prodSelect')?.value, 10);
    if (!prodId || !window.PRODUCTOS_DATA) return null;
    return window.PRODUCTOS_DATA.find(p => p.id === prodId) || null;
}

function getModalidadSeleccionada() {
    const checked = document.querySelector('input[name="modalidad"]:checked');
    return checked ? checked.value : 'PACAS';
}

function seleccionarModalidad(mod) {
    const radio = document.getElementById(mod === 'PACAS' ? 'modPacas' : 'modUnidades');
    if (radio) {
        radio.checked = true;
    }
    onModalidadChanged();
}

function onProductoChanged() {
    const producto = getProductoSeleccionado();
    const presSelect = document.getElementById('presSelect');
    const alertSinPres = document.getElementById('sinPresentacionesAlert');

    if (!presSelect) return;
    presSelect.innerHTML = '';

    if (!producto) {
        presSelect.innerHTML = '<option value="">Selecciona la presentación...</option>';
        if (alertSinPres) alertSinPres.classList.add('hidden');
        onModalidadChanged();
        calcularTotales();
        return;
    }

    const presentaciones = producto.presentaciones || [];

    if (presentaciones.length > 0) {
        if (alertSinPres) alertSinPres.classList.add('hidden');
        presentaciones.forEach((pres, i) => {
            const opt = document.createElement('option');
            opt.value = pres.id;
            opt.textContent = `${pres.nombre} (${pres.unidades_por_paca} uds/paca) — $${pres.precio_paca}`;
            if (i === 0) opt.selected = true;
            presSelect.appendChild(opt);
        });

        // Mantener la modalidad actual o por defecto PACAS
        const modActual = getModalidadSeleccionada();
        seleccionarModalidad(modActual || 'PACAS');
    } else {
        presSelect.innerHTML = '<option value="">(Sin pacas configuradas)</option>';
        if (alertSinPres) alertSinPres.classList.remove('hidden');

        // Si no tiene pacas, seleccionamos unidades automáticamente
        seleccionarModalidad('UNIDADES');
    }

    calcularTotales();
}

function onModalidadChanged() {
    const modalidad = getModalidadSeleccionada();
    const bloquePacas = document.getElementById('bloquePacas');
    const bloqueUnidades = document.getElementById('bloqueUnidades');

    const cardPacas = document.getElementById('cardModalidadPacas');
    const cardUnidades = document.getElementById('cardModalidadUnidades');
    const iconPacas = document.getElementById('iconModalidadPacas');
    const iconUnidades = document.getElementById('iconModalidadUnidades');
    const badgePacas = document.getElementById('badgePacasActivo');
    const badgeUnidades = document.getElementById('badgeUnidadesActivo');

    if (modalidad === 'PACAS') {
        if (bloquePacas) bloquePacas.classList.remove('hidden');
        if (bloqueUnidades) bloqueUnidades.classList.add('hidden');

        // Estilos Pacas Activo (Sky Blue)
        if (cardPacas) cardPacas.className = 'p-3.5 rounded-2xl border-2 border-sky-500 bg-sky-50/70 shadow-sm transition-all flex items-center gap-3 cursor-pointer';
        if (iconPacas) iconPacas.className = 'w-9 h-9 rounded-xl bg-sky-500 text-white flex items-center justify-center font-bold text-sm shrink-0 shadow-sm transition-all';
        if (badgePacas) badgePacas.classList.remove('hidden');

        // Estilos Unidades Inactivo
        if (cardUnidades) cardUnidades.className = 'p-3.5 rounded-2xl border-2 border-slate-200 bg-white hover:border-slate-300 transition-all flex items-center gap-3 cursor-pointer';
        if (iconUnidades) iconUnidades.className = 'w-9 h-9 rounded-xl bg-slate-100 text-slate-400 flex items-center justify-center font-bold text-sm shrink-0 transition-all';
        if (badgeUnidades) badgeUnidades.classList.add('hidden');
    } else {
        if (bloquePacas) bloquePacas.classList.add('hidden');
        if (bloqueUnidades) bloqueUnidades.classList.remove('hidden');

        // Estilos Pacas Inactivo
        if (cardPacas) cardPacas.className = 'p-3.5 rounded-2xl border-2 border-slate-200 bg-white hover:border-slate-300 transition-all flex items-center gap-3 cursor-pointer';
        if (iconPacas) iconPacas.className = 'w-9 h-9 rounded-xl bg-slate-100 text-slate-400 flex items-center justify-center font-bold text-sm shrink-0 transition-all';
        if (badgePacas) badgePacas.classList.add('hidden');

        // Estilos Unidades Activo (Emerald Green)
        if (cardUnidades) cardUnidades.className = 'p-3.5 rounded-2xl border-2 border-emerald-500 bg-emerald-50/70 shadow-sm transition-all flex items-center gap-3 cursor-pointer';
        if (iconUnidades) iconUnidades.className = 'w-9 h-9 rounded-xl bg-emerald-500 text-white flex items-center justify-center font-bold text-sm shrink-0 shadow-sm transition-all';
        if (badgeUnidades) badgeUnidades.classList.remove('hidden');
    }

    // Actualizar select de insumos si modalidad cambió
    document.querySelectorAll('#recetaContainer > div').forEach(row => {
        const selectTipo = row.querySelector('.receta-tipo');
        if (selectTipo) {
            const optPaca = selectTipo.querySelector('option[value="por_paca"]');
            if (modalidad === 'UNIDADES') {
                if (optPaca) optPaca.disabled = true;
                if (selectTipo.value === 'por_paca') {
                    selectTipo.value = 'total';
                }
            } else {
                if (optPaca) optPaca.disabled = false;
            }
        }
    });

    calcularTotales();
}

function onPresentacionChanged() {
    calcularTotales();
}

function calcularTotales() {
    const producto = getProductoSeleccionado();
    const modalidad = getModalidadSeleccionada();

    let totalUnidades = 0;
    let cantidadPacas = 0;
    let presSeleccionada = null;

    if (modalidad === 'PACAS') {
        cantidadPacas = parseInt(document.getElementById('cantidadPacasInput')?.value, 10) || 0;
        const presId = parseInt(document.getElementById('presSelect')?.value, 10);

        if (producto && producto.presentaciones) {
            presSeleccionada = producto.presentaciones.find(p => p.id === presId) || producto.presentaciones[0];
        }

        const unidsPorPaca = presSeleccionada ? parseInt(presSeleccionada.unidades_por_paca, 10) : 1;
        totalUnidades = cantidadPacas * unidsPorPaca;

        const resUnidades = document.getElementById('resumenTotalUnidadesPaca');
        const resMult = document.getElementById('resumenMultiplicacionPaca');

        if (resUnidades) resUnidades.textContent = `${totalUnidades.toLocaleString('es-CO')} unidades`;
        if (resMult) resMult.textContent = `${cantidadPacas} pacas × ${unidsPorPaca} uds/paca`;

        // Sincronizar input cantidad para envío
        const cantUnidadesInput = document.getElementById('cantidadUnidadesInput');
        if (cantUnidadesInput) cantUnidadesInput.value = totalUnidades;
    } else {
        totalUnidades = parseInt(document.getElementById('cantidadUnidadesInput')?.value, 10) || 0;
    }

    // ── Calcular y Validar Requerimientos de Stock ──
    const consumosMap = {}; // id_materia_prima => { nombre, requerido, stock, unidad }

    // Insumos por unidad en modalidad UNIDADES (Receta del producto: garrafón consume tapas, termoencogibles...)
    if (modalidad === 'UNIDADES' && producto && producto.receta_base) {
        (producto.receta_base || []).forEach(m => {
            const req = (parseFloat(m.cantidad) || 0) * totalUnidades;
            if (!consumosMap[m.id_materia_prima]) {
                consumosMap[m.id_materia_prima] = {
                    nombre: m.nombre,
                    requerido: req,
                    stock: parseFloat(m.stock) || 0,
                    unidad: m.unidad_medida || 'uds'
                };
            } else {
                consumosMap[m.id_materia_prima].requerido += req;
            }
        });
    }

    // Insumos de la paca en modalidad PACAS
    if (modalidad === 'PACAS' && presSeleccionada) {
        (presSeleccionada.materiales_por_unidad || []).forEach(m => {
            const req = (parseFloat(m.cantidad) || 0) * totalUnidades;
            if (!consumosMap[m.id_materia_prima]) {
                consumosMap[m.id_materia_prima] = {
                    nombre: m.nombre,
                    requerido: req,
                    stock: parseFloat(m.stock) || 0,
                    unidad: m.unidad_medida || 'uds'
                };
            } else {
                consumosMap[m.id_materia_prima].requerido += req;
            }
        });

        (presSeleccionada.materiales_por_paca || []).forEach(m => {
            const req = (parseFloat(m.cantidad) || 0) * cantidadPacas;
            if (!consumosMap[m.id_materia_prima]) {
                consumosMap[m.id_materia_prima] = {
                    nombre: m.nombre,
                    requerido: req,
                    stock: parseFloat(m.stock) || 0,
                    unidad: m.unidad_medida || 'uds'
                };
            } else {
                consumosMap[m.id_materia_prima].requerido += req;
            }
        });
    }

    // Insumos manuales especificados por el usuario (por paca, por unidad o total directo)
    document.querySelectorAll('#recetaContainer > div').forEach(row => {
        const idMp = row.querySelector('.receta-select')?.value;
        const cant = parseFloat(row.querySelector('.receta-cant')?.value) || 0;
        const tipo = row.querySelector('.receta-tipo')?.value || (modalidad === 'PACAS' ? 'por_paca' : 'total');
        const subtotalEl = row.querySelector('.receta-subtotal');
        const legacyInput = row.querySelector('.receta-cant-legacy');

        let totalConsumoItem = 0;
        if (tipo === 'por_paca' && modalidad === 'PACAS') {
            totalConsumoItem = cant * cantidadPacas;
        } else if (tipo === 'por_unidad') {
            totalConsumoItem = cant * totalUnidades;
        } else {
            // 'total' directo
            totalConsumoItem = cant;
        }

        if (subtotalEl) {
            subtotalEl.textContent = `${totalConsumoItem.toLocaleString('es-CO')} uds`;
        }

        // Mantener legacy para compatibilidad si el backend lee cantidad_por_unidad
        if (legacyInput) {
            legacyInput.value = cant;
        }

        if (idMp && totalConsumoItem > 0) {
            const insumoData = (window.INSUMOS || []).find(i => String(i.id) === String(idMp));
            if (insumoData) {
                if (!consumosMap[idMp]) {
                    consumosMap[idMp] = {
                        nombre: insumoData.nombre,
                        requerido: totalConsumoItem,
                        stock: insumoData.stock,
                        unidad: insumoData.unidad
                    };
                } else {
                    consumosMap[idMp].requerido += totalConsumoItem;
                }
            }
        }
    });

    renderizarResumenInsumos(consumosMap, totalUnidades);
}

function renderizarResumenInsumos(consumosMap, totalUnidades) {
    const container = document.getElementById('resumenInsumosContainer');
    const statusLabel = document.getElementById('statusVerificacionStock');
    if (!container) return;

    const items = Object.values(consumosMap);

    if (items.length === 0) {
        container.innerHTML = `
            <div class="text-slate-400 italic text-center py-2">
                ${totalUnidades > 0 ? 'Este lote no requiere insumos descontables configurados.' : 'Selecciona un producto y cantidad para previsualizar los insumos requeridos.'}
            </div>
        `;
        if (statusLabel) {
            statusLabel.textContent = totalUnidades > 0 ? 'Sin insumos requeridos' : 'Cálculo dinámico';
            statusLabel.className = 'text-[10px] text-slate-400 font-bold';
        }
        return;
    }

    let algunInsuficiente = false;
    let html = '<div class="space-y-1.5">';

    items.forEach(item => {
        const reqRedondeado = Math.round(item.requerido * 1000) / 1000;
        const suficiente = item.stock >= reqRedondeado;
        if (!suficiente) algunInsuficiente = true;

        html += `
            <div class="flex items-center justify-between p-2 rounded-xl ${suficiente ? 'bg-white border border-slate-200/80' : 'bg-rose-50/80 border border-rose-200'}">
                <div class="flex items-center gap-2">
                    <i class="fas ${suficiente ? 'fa-check text-emerald-500' : 'fa-triangle-exclamation text-rose-500'} text-xs"></i>
                    <span class="font-bold text-slate-700 text-xs">${item.nombre}</span>
                </div>
                <div class="flex items-center gap-3 text-xs">
                    <span class="text-slate-500">
                        Req: <strong class="text-slate-800">${reqRedondeado}</strong> ${item.unidad}
                    </span>
                    <span class="text-slate-400">|</span>
                    <span class="${suficiente ? 'text-slate-600' : 'text-rose-600 font-bold'}">
                        Disp: ${item.stock} ${item.unidad}
                    </span>
                    <span class="px-2 py-0.5 rounded-full text-[10px] font-black uppercase ${suficiente ? 'bg-emerald-100 text-emerald-700' : 'bg-rose-100 text-rose-700'}">
                        ${suficiente ? 'OK' : 'Insuficiente'}
                    </span>
                </div>
            </div>
        `;
    });

    html += '</div>';

    if (algunInsuficiente) {
        html += `
            <div class="p-2.5 rounded-xl bg-rose-50 border border-rose-200 text-rose-700 text-[11px] font-bold flex items-center gap-2 mt-2">
                <i class="fas fa-circle-exclamation text-rose-500 shrink-0"></i>
                <span>Stock insuficiente en uno o más insumos. La producción fallará al validar materias primas.</span>
            </div>
        `;
        if (statusLabel) {
            statusLabel.textContent = '⚠ Stock Insuficiente';
            statusLabel.className = 'text-[10px] text-rose-600 font-black';
        }
    } else {
        if (statusLabel) {
            statusLabel.textContent = '✓ Stock Disponible';
            statusLabel.className = 'text-[10px] text-emerald-600 font-black';
        }
    }

    container.innerHTML = html;
}

// Inicializar al cargar
document.addEventListener('DOMContentLoaded', function() {
    // Si ya hay un producto seleccionado por default
    const prodSelect = document.getElementById('prodSelect');
    if (prodSelect && prodSelect.value) {
        onProductoChanged();
    }
});
