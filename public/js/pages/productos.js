/**
 * Script de página: productos.js
 */
function openModal(id) {
            const modal   = document.getElementById(id);
            const content = document.getElementById(id + 'Content');
            modal.classList.remove('hidden');
            modal.classList.add('flex');
            requestAnimationFrame(() => {
                modal.style.opacity = '1';
                if (content) content.style.transform = 'scale(1)';
            });
        }

        function closeModalAnim(modalId, contentId) {
            const modal   = document.getElementById(modalId);
            const content = document.getElementById(contentId);
            modal.style.opacity = '0';
            if (content) content.style.transform = 'scale(0.95)';
            setTimeout(() => {
                modal.classList.add('hidden');
                modal.classList.remove('flex');
                modal.style.opacity = '';
                if (content) content.style.transform = '';
            }, 300);
        }

        function openEditModal(producto) {
            const updateUrl = (window.APP.rutas.updateProducto || "").replace(":id", producto.id_producto);
            document.getElementById('formEditar').action = updateUrl;
            document.getElementById('edit_nombre').value = producto.nombre;
            document.getElementById('edit_precio').value = producto.precio;
            document.getElementById('edit_id_categoria').value = producto.id_categoria;
            document.getElementById('edit_img_actual').value = producto.img || '';
            document.getElementById('edit_retornable').checked = (producto.retornable == 1 || producto.retornable === true);
            document.getElementById('editProductoSubtitle').textContent = 'Editando: ' + producto.nombre;

            const zone    = document.getElementById('editUploadZone');
            const preview = document.getElementById('editPreview');
            if (producto.img) {
                preview.src = (window.APP.assetUrl || "") + producto.img;
                zone.classList.add('has-image');
            } else {
                preview.src = '';
                zone.classList.remove('has-image');
            }
            document.getElementById('edit_img_file').value = '';

            // Limpiar checkboxes de materiales paca en edición
            document.querySelectorAll('.edit-mat-p-check').forEach(chk => {
                chk.checked = false;
                const inputId = chk.dataset.targetInput;
                const input = document.getElementById(inputId);
                if (input) { input.disabled = true; input.value = 1; }
            });

            // ── Presentación en pacas ──
            const presentaciones = producto.presentaciones || [];
            const pres = presentaciones.length > 0 ? presentaciones[0] : null;

            const tienePresToggle = document.getElementById('edit_tiene_presentacion');
            const presFields = document.getElementById('edit_presentacion_fields');
            const presNombre = document.getElementById('edit_presentacion_nombre');
            const presUnids = document.getElementById('edit_presentacion_unidades');
            const presPrecio = document.getElementById('edit_presentacion_precio');

            if (pres) {
                if (tienePresToggle) tienePresToggle.checked = true;
                if (presNombre) presNombre.value = pres.nombre || '';
                if (presUnids) presUnids.value = pres.unidades_por_paca || 18;
                if (presPrecio) presPrecio.value = pres.precio_paca || '';
            } else {
                if (tienePresToggle) tienePresToggle.checked = false;
                if (presNombre) presNombre.value = `Paca x 18 de ${producto.nombre}`;
                if (presUnids) presUnids.value = 18;
                if (presPrecio) presPrecio.value = (parseFloat(producto.precio || 0) * 18).toFixed(2);
            }
            togglePresentacionSection('edit_presentacion_fields', !!pres);

            openModal('modalEditar');
        }

        function confirmDeleteProduct(idProducto) {
            Swal.fire({
                title: '¿Estás seguro?',
                text: 'Esta acción eliminará el producto permanentemente.',
                icon: 'warning',
                showCancelButton: true,
                confirmButtonColor: '#ef4444',
                cancelButtonColor: '#64748b',
                confirmButtonText: '<i class="fas fa-trash mr-2"></i>Sí, eliminar',
                cancelButtonText: 'Cancelar',
                customClass: { popup: 'rounded-[2rem] font-outfit' }
            }).then((result) => {
                if (result.isConfirmed) {
                    document.getElementById('deleteProductForm' + idProducto).submit();
                }
            });
        }

        // ── Upload zone handlers ──
        function handleFileSelect(input, zoneId, previewId) {
            const zone = document.getElementById(zoneId);
            const preview = document.getElementById(previewId);
            if (input.files && input.files[0]) {
                const file = input.files[0];
                if (file.size > 5 * 1024 * 1024) {
                    Swal.fire({ 
                        icon: 'warning', 
                        title: 'Archivo muy grande', 
                        text: 'La imagen no debe superar 5MB.', 
                        confirmButtonColor: '#0ea5e9', 
                        customClass: { popup: 'rounded-[2rem] font-outfit' } 
                    });
                    input.value = '';
                    return;
                }
                const reader = new FileReader();
                reader.onload = function(e) {
                    preview.src = e.target.result;
                    zone.classList.add('has-image');
                };
                reader.readAsDataURL(file);
            }
        }

        function removeImage(zoneId, inputId, previewId) {
            const zone = document.getElementById(zoneId);
            const input = document.getElementById(inputId);
            const preview = document.getElementById(previewId);
            input.value = '';
            preview.src = '';
            zone.classList.remove('has-image');
        }

        // Drag & drop support
        document.querySelectorAll('.upload-zone').forEach(zone => {
            zone.addEventListener('dragover', e => {
                e.preventDefault();
                zone.classList.add('drag-over');
            });
            zone.addEventListener('dragleave', e => {
                e.preventDefault();
                zone.classList.remove('drag-over');
            });
            zone.addEventListener('drop', e => {
                e.preventDefault();
                zone.classList.remove('drag-over');
                const fileInput = zone.querySelector('input[type="file"]');
                if (e.dataTransfer.files.length > 0) {
                    fileInput.files = e.dataTransfer.files;
                    const event = new Event('change', { bubbles: true });
                    fileInput.dispatchEvent(event);
                }
            });
        });

        // Close modal on outside click
        window.addEventListener('click', function(e) {
            ['modalCrear','modalEditar'].forEach(id => {
                if (e.target.id === id) closeModalAnim(id, id + 'Content');
            });
        });

        // Real-time Search
        document.getElementById('searchProductos')?.addEventListener('input', function() {
            const term = this.value.toLowerCase();
            document.querySelectorAll('.producto-card').forEach(card => {
                card.style.display = card.dataset.nombre.includes(term) ? '' : 'none';
            });
        });

// ── SELECCIÓN DE MATERIAS PRIMAS Y PRESENTACIONES EN FORMULARIO DE PRODUCTO ──

function toggleMatInput(checkbox, inputId) {
    const input = document.getElementById(inputId);
    if (!input) return;
    input.disabled = !checkbox.checked;
    if (checkbox.checked && (!input.value || parseFloat(input.value) <= 0)) {
        input.value = 1;
    }
}

function togglePresentacionSection(containerId, isChecked) {
    const el = document.getElementById(containerId);
    if (!el) return;
    el.classList.toggle('hidden', !isChecked);
    el.querySelectorAll('input').forEach(input => {
        input.disabled = !isChecked;
    });
}

function actualizarSugerenciaPrecio(prefix) {
    const precioUnitInput = document.getElementById(`${prefix}_precio`);
    const unidsInput = document.getElementById(`${prefix}_presentacion_unidades`);
    const precioPacaInput = document.getElementById(`${prefix}_presentacion_precio`);
    const nombreInput = document.getElementById(`${prefix}_nombre`);
    const presNombreInput = document.getElementById(`${prefix}_presentacion_nombre`);

    const unids = parseInt(unidsInput?.value, 10) || 18;
    const precioUnit = parseFloat(precioUnitInput?.value) || 0;

    if (presNombreInput && (!presNombreInput.value || presNombreInput.dataset.auto !== 'false')) {
        const prodName = nombreInput?.value?.trim() || 'Producto';
        presNombreInput.value = `Paca x ${unids} de ${prodName}`;
    }

    if (precioPacaInput && (!precioPacaInput.value || precioPacaInput.dataset.auto !== 'false')) {
        if (precioUnit > 0) {
            precioPacaInput.value = (precioUnit * unids).toFixed(2);
        }
    }
}

document.addEventListener('DOMContentLoaded', function() {
    togglePresentacionSection('create_presentacion_fields', !!document.getElementById('create_tiene_presentacion')?.checked);
    const createNombre = document.getElementById('create_nombre');
    const createPrecio = document.getElementById('create_precio');
    const createUnids = document.getElementById('create_presentacion_unidades');
    const createPresNombre = document.getElementById('create_presentacion_nombre');
    const createPresPrecio = document.getElementById('create_presentacion_precio');

    createNombre?.addEventListener('input', function() {
        actualizarSugerenciaPrecio('create');
    });
    createPrecio?.addEventListener('input', function() {
        actualizarSugerenciaPrecio('create');
    });
    createUnids?.addEventListener('input', function() {
        actualizarSugerenciaPrecio('create');
    });
    createPresNombre?.addEventListener('input', function() {
        this.dataset.auto = 'false';
    });
    createPresPrecio?.addEventListener('input', function() {
        this.dataset.auto = 'false';
    });

    const editPrecio = document.getElementById('edit_precio');
    const editUnids = document.getElementById('edit_presentacion_unidades');
    const editPresNombre = document.getElementById('edit_presentacion_nombre');
    const editPresPrecio = document.getElementById('edit_presentacion_precio');

    editPrecio?.addEventListener('input', function() {
        if (editPresPrecio && !editPresPrecio.value) {
            actualizarSugerenciaPrecio('edit');
        }
    });
    editUnids?.addEventListener('input', function() {
        actualizarSugerenciaPrecio('edit');
    });
    editPresNombre?.addEventListener('input', function() {
        this.dataset.auto = 'false';
    });
    editPresPrecio?.addEventListener('input', function() {
        this.dataset.auto = 'false';
    });
});
