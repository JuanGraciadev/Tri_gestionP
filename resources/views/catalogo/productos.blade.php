@extends('layouts.panel')

@section('title', 'Gestión de Productos')
@section('subtitle', 'Administra artículos, precios, categorías y disponibilidad del catálogo')

@section('content')
<!-- ── Header Banner ──────────────────────────────────────────────────────────── -->
                <div class="flex flex-col md:flex-row justify-between items-start md:items-end gap-6 animate-fade-up">
                    <div>
                        <div class="inline-flex items-center gap-2 px-4 py-1.5 rounded-full bg-sky-50 border border-sky-100 text-sky-600 font-bold text-sm mb-4 shadow-sm">
                            <span class="w-2 h-2 rounded-full bg-sky-500 animate-pulse"></span>Catálogo Activo
                        </div>
                        <h1 class="text-4xl md:text-5xl font-black text-slate-800 tracking-tight leading-tight">
                            Catálogo de<br class="hidden md:block"/>
                            <span class="text-transparent bg-clip-text bg-gradient-to-r from-sky-500 to-indigo-600">Productos</span>
                        </h1>
                        <p class="text-slate-500 mt-3 text-base font-medium max-w-md">Administra precios, imágenes y estado de cada artículo del inventario.</p>
                    </div>
                    <button onclick="openModal('modalCrear')"
                        class="bg-gradient-to-r from-sky-500 to-indigo-600 text-white px-8 py-5 rounded-[1.5rem] font-bold shadow-[0_10px_40px_rgba(14,165,233,0.4)] transition-all transform hover:-translate-y-2 hover:shadow-[0_15px_50px_rgba(99,102,241,0.5)] flex items-center gap-3 overflow-hidden relative group w-full md:w-auto justify-center cursor-pointer">
                        <div class="absolute inset-0 bg-white/20 translate-y-full group-hover:translate-y-0 transition-transform duration-300"></div>
                        <div class="w-12 h-12 rounded-xl bg-white/20 backdrop-blur-md flex items-center justify-center border border-white/30 relative z-10 shrink-0">
                            <i class="fas fa-plus text-xl"></i>
                        </div>
                        <div class="relative z-10 text-left">
                            <div class="text-xs text-white/80 uppercase tracking-wider font-bold">Agregar</div>
                            <div class="text-lg">Nuevo Producto</div>
                        </div>
                    </button>
                </div>

                

                <!-- Validation Errors Alert -->
                @if ($errors->any())
                <div class="bg-rose-50 border border-rose-200 text-rose-700 px-6 py-4 rounded-2xl shadow-sm">
                    <div class="flex items-center gap-2 font-bold mb-1">
                        <i class="fas fa-triangle-exclamation"></i>
                        <span>Por favor corrige los errores del formulario:</span>
                    </div>
                    <ul class="list-disc list-inside text-xs font-semibold space-y-1">
                        @foreach ($errors->all() as $error)
                            <li>{{ $error }}</li>
                        @endforeach
                    </ul>
                </div>
                @endif

                <!-- ── Stats Grid ───────────────────────────────────────────────────────────── -->
                <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-6 animate-fade-up delay-100">
                    @php
                    $stats = [
                        ['Total Productos',  $totalProductos,  'fa-boxes-stacked', 'from-sky-400 to-indigo-500',    'text-sky-600',     'bg-sky-50',     'shadow-[0_10px_30px_rgba(14,165,233,0.15)]'],
                        ['Activos',          $activos,          'fa-circle-check',  'from-emerald-400 to-teal-500',  'text-emerald-600', 'bg-emerald-50', 'shadow-[0_10px_30px_rgba(16,185,129,0.15)]'],
                        ['Inactivos',        $inactivos,        'fa-circle-xmark',  'from-rose-400 to-red-500',      'text-rose-600',    'bg-rose-50',    'shadow-[0_10px_30px_rgba(225,29,72,0.15)]'],
                        ['Categorías',       $totalCategorias,  'fa-folder-open',   'from-violet-400 to-purple-500', 'text-violet-600',  'bg-violet-50',  'shadow-[0_10px_30px_rgba(139,92,246,0.15)]'],
                    ];
                    @endphp
                    @foreach ($stats as [$label, $val, $ico, $grad, $txt, $bg, $shadow])
                    <div class="stat-card glass-card rounded-[2.5rem] p-7 relative overflow-hidden group cursor-default">
                        <div class="absolute top-0 right-0 w-40 h-40 bg-gradient-to-br {{ $grad }} opacity-10 rounded-full blur-[30px] group-hover:opacity-25 group-hover:scale-150 transition-all duration-700"></div>
                        <div class="flex justify-between items-start mb-5 relative z-10">
                            <div class="w-14 h-14 rounded-[1.2rem] {{ $bg }} flex items-center justify-center {{ $txt }} text-2xl border border-white/80 {{ $shadow }} transform group-hover:rotate-6 group-hover:scale-110 transition-all duration-500">
                                <i class="fas {{ $ico }}"></i>
                            </div>
                        </div>
                        <div class="relative z-10">
                            <div class="text-5xl font-black text-slate-800 tracking-tighter mb-1 group-hover:translate-x-1 transition-transform">{{ $val }}</div>
                            <div class="text-slate-500 font-bold text-xs uppercase tracking-[0.2em] group-hover:text-slate-700 transition-colors">{{ $label }}</div>
                        </div>
                    </div>
                    @endforeach
                </div>

                <!-- ── Grid de Productos ───────────────────────────────────────────────── -->
                <div class="animate-fade-up delay-200">
                    <!-- Toolbar -->
                    <div class="glass-panel rounded-[2rem] p-5 mb-6 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
                        <div class="flex items-center gap-4">
                            <div class="w-12 h-12 rounded-[1.2rem] bg-gradient-to-br from-sky-500 to-indigo-600 text-white flex items-center justify-center text-xl shadow-lg shadow-sky-500/30 shrink-0">
                                <i class="fas fa-layer-group"></i>
                            </div>
                            <div>
                                <h2 class="text-xl font-black text-slate-800 tracking-tight">Todos los <span class="text-transparent bg-clip-text bg-gradient-to-r from-sky-500 to-indigo-600">Productos</span></h2>
                                <p class="text-slate-400 text-xs font-medium mt-0.5">{{ $totalProductos }} artículos registrados</p>
                            </div>
                        </div>
                        <div class="relative w-full sm:w-auto">
                            <i class="fas fa-search absolute left-4 top-1/2 -translate-y-1/2 text-slate-400 text-sm pointer-events-none"></i>
                            <input type="text" id="searchProductos" placeholder="Buscar producto..."
                                class="pl-10 pr-4 py-3 bg-white border border-slate-200 rounded-2xl focus:ring-4 focus:ring-sky-500/10 focus:border-sky-400 outline-none transition-all text-sm font-medium shadow-sm w-full sm:w-56">
                        </div>
                    </div>

                    <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-6" id="productosGrid">
                        @foreach ($productos as $p)
                            @php
                                $activo = (bool) $p->estado;
                                $imgUrl = $p->img ? asset($p->img) : null;
                            @endphp
                            <div class="producto-card glass-card rounded-[2.5rem] border border-white overflow-hidden shadow-[0_4px_20px_rgba(0,0,0,0.06)] hover:shadow-[0_20px_40px_rgba(14,165,233,0.15)] hover:-translate-y-2 transition-all duration-300 group flex flex-col"
                                 data-nombre="{{ strtolower($p->nombre) }}">

                                <!-- Image area -->
                                <div class="h-52 relative overflow-hidden flex items-center justify-center p-6"
                                     style="background: linear-gradient(135deg, #f0f9ff 0%, #e0f2fe 100%)">
                                    <div class="absolute inset-0 bg-[radial-gradient(circle_at_70%_30%,rgba(14,165,233,0.12)_0,transparent_60%)] group-hover:opacity-150 transition-opacity duration-500"></div>

                                    @if ($imgUrl)
                                        <img src="{{ $imgUrl }}" alt="{{ $p->nombre }}"
                                             class="max-w-[72%] max-h-[72%] object-contain relative z-10 group-hover:scale-110 transition-transform duration-700 drop-shadow-xl">
                                    @else
                                        <div class="w-20 h-20 rounded-[1.5rem] bg-white/80 flex items-center justify-center relative z-10 group-hover:scale-110 group-hover:rotate-6 transition-all duration-500 shadow-lg border border-sky-100">
                                            <i class="fas fa-box text-4xl text-sky-300"></i>
                                        </div>
                                    @endif

                                    <!-- Badges top-right -->
                                    <div class="absolute top-3 right-3 flex flex-col items-end gap-2 z-20">
                                        <span class="px-3 py-1 rounded-full text-[10px] font-black uppercase tracking-widest border shadow-sm backdrop-blur-md
                                            {{ $activo ? 'bg-emerald-50 text-emerald-600 border-emerald-200' : 'bg-slate-100 text-slate-500 border-slate-200' }}">
                                            {{ $activo ? 'Activo' : 'Inactivo' }}
                                        </span>
                                        @if ($p->retornable)
                                        <span class="px-3 py-1 rounded-full text-[10px] font-black uppercase tracking-widest border shadow-sm backdrop-blur-md bg-indigo-50 text-indigo-600 border-indigo-200">
                                            <i class="fas fa-rotate-left mr-1"></i> Retornable
                                        </span>
                                        @endif
                                        <span class="px-3 py-1 bg-white/90 backdrop-blur-md text-sky-700 text-[12px] font-black rounded-full shadow-sm border border-sky-100">
                                            ${{ number_format($p->precio, 2) }}
                                        </span>
                                    </div>

                                    <!-- Category chip bottom-left -->
                                    <div class="absolute bottom-3 left-3 z-20">
                                        <span class="inline-flex items-center gap-1.5 px-2.5 py-1 bg-white/80 backdrop-blur-md rounded-xl text-[10px] font-black text-indigo-600 border border-indigo-100 shadow-sm">
                                            <i class="fas fa-folder text-[9px]"></i>
                                            {{ $p->categoria->nombre ?? 'Sin categoría' }}
                                        </span>
                                    </div>
                                </div>

                                <!-- Content -->
                                <div class="p-5 flex-1 flex flex-col bg-white">
                                    <h3 class="text-base font-black text-slate-800 leading-tight mb-3 line-clamp-2 group-hover:text-sky-600 transition-colors flex-1">
                                        {{ $p->nombre }}
                                    </h3>

                                    <!-- Presentación comercial si existe -->
                                    @if ($p->presentaciones->isNotEmpty())
                                    <div class="mb-3 px-3.5 py-2 rounded-2xl bg-sky-50/80 border border-sky-100 flex items-center justify-between text-xs font-bold text-sky-700">
                                        <span class="flex items-center gap-2 truncate">
                                            <i class="fas fa-boxes-stacked text-sky-500"></i>
                                            <span class="truncate">{{ $p->presentaciones->first()->nombre }}</span>
                                        </span>
                                        <span class="px-2 py-0.5 rounded-full bg-white text-[10px] font-black border border-sky-200 shrink-0 shadow-xs">
                                            {{ $p->presentaciones->first()->unidades_por_paca }} uds
                                        </span>
                                    </div>
                                    @endif

                                    <div class="flex items-center gap-2 mt-auto">
                                        <!-- Edit button -->
                                        <button onclick="openEditModal({{ json_encode($p) }})"
                                            class="flex-1 py-2.5 rounded-2xl bg-slate-50 border-2 border-slate-100 text-slate-500 font-bold hover:bg-indigo-50 hover:text-indigo-600 hover:border-indigo-200 hover:shadow-[0_4px_15px_rgba(99,102,241,0.15)] transition-all flex items-center justify-center gap-2 text-xs cursor-pointer">
                                            <i class="fas fa-pen text-xs"></i> Editar
                                        </button>

                                        <!-- Toggle Status link -->
                                        <form method="POST" action="{{ route('productos.toggleEstado', $p->id_producto) }}" class="flex-1 inline">
                                            @csrf
                                            <button type="submit"
                                                class="w-full py-2.5 rounded-2xl bg-slate-50 border-2 border-slate-100 font-bold transition-all flex items-center justify-center gap-2 text-xs cursor-pointer
                                                {{ $activo ? 'text-slate-500 hover:bg-rose-50 hover:text-rose-600 hover:border-rose-200 hover:shadow-[0_4px_15px_rgba(225,29,72,0.15)]' : 'text-slate-500 hover:bg-emerald-50 hover:text-emerald-600 hover:border-emerald-200 hover:shadow-[0_4px_15px_rgba(16,185,129,0.15)]' }}">
                                                <i class="fas {{ $activo ? 'fa-ban' : 'fa-check-circle' }} text-xs"></i>
                                                {{ $activo ? 'Inhabilitar' : 'Activar' }}
                                            </button>
                                        </form>

                                        <!-- Delete Form -->
                                        <form action="{{ route('productos.destroy', $p->id_producto) }}" method="POST" class="inline" id="deleteProductForm{{ $p->id_producto }}">
                                            @csrf
                                            @method('DELETE')
                                            <button type="button" onclick="confirmDeleteProduct({{ $p->id_producto }})"
                                                class="w-10 h-10 rounded-2xl bg-slate-50 border-2 border-slate-100 text-slate-400 hover:bg-rose-50 hover:text-rose-600 hover:border-rose-200 hover:shadow-[0_4px_15px_rgba(225,29,72,0.15)] transition-all flex items-center justify-center shrink-0 cursor-pointer"
                                                title="Eliminar producto">
                                                <i class="fas fa-trash text-xs"></i>
                                            </button>
                                        </form>
                                    </div>
                                </div>
                            </div>
                        @endforeach

                        @if ($productos->isEmpty())
                        <div class="col-span-full py-24 text-center">
                            <div class="w-24 h-24 bg-gradient-to-br from-sky-50 to-indigo-50 rounded-3xl flex items-center justify-center mx-auto mb-6 text-sky-300 shadow-inner border border-sky-100">
                                <i class="fas fa-box-open text-4xl"></i>
                            </div>
                            <h3 class="text-xl font-black text-slate-700 mb-2">Sin productos registrados</h3>
                            <p class="text-slate-400 font-medium mb-6">Agrega tu primer artículo al catálogo.</p>
                            <button onclick="openModal('modalCrear')" class="inline-flex items-center gap-2 px-6 py-3 bg-gradient-to-r from-sky-500 to-indigo-600 text-white rounded-2xl font-bold text-sm shadow-lg shadow-sky-500/30 hover:-translate-y-1 transition-all cursor-pointer">
                                <i class="fas fa-plus"></i> Crear primer producto
                            </button>
                        </div>
                        @endif
                    </div>
                </div>

            </main>
        </div>
    </div>

    <!-- ── Modal Crear Producto ──────────────────────────────────────────────── -->
    <div id="modalCrear" class="fixed inset-0 bg-slate-900/50 backdrop-blur-sm hidden z-[100] flex items-center justify-center p-4 overflow-y-auto opacity-0 transition-opacity duration-300">
        <div class="glass-card rounded-[2.5rem] w-full max-w-4xl overflow-hidden my-8 transform scale-95 transition-transform duration-300 border border-white shadow-[0_30px_60px_rgba(0,0,0,0.15)] max-h-[92vh] flex flex-col bg-white" id="modalCrearContent">
            <div class="relative p-6 sm:p-8 overflow-hidden bg-gradient-to-r from-sky-500 to-indigo-600 shrink-0">
                <div class="absolute -top-10 -right-10 w-40 h-40 bg-white/10 rounded-full blur-2xl"></div>
                <div class="relative z-10 flex justify-between items-center">
                    <div class="flex items-center gap-4">
                        <div class="w-12 h-12 rounded-2xl bg-white/20 backdrop-blur-md flex items-center justify-center border border-white/30 text-white text-xl">
                            <i class="fas fa-box-open"></i>
                        </div>
                        <div>
                            <h3 class="text-2xl font-extrabold text-white tracking-tight">Nuevo Producto</h3>
                            <p class="text-white/70 text-sm font-medium mt-0.5">Configura el producto, su presentación en pacas y las materias primas a utilizar</p>
                        </div>
                    </div>
                    <button type="button" onclick="closeModalAnim('modalCrear','modalCrearContent')" class="w-10 h-10 rounded-full bg-white/20 text-white hover:bg-white hover:text-rose-500 transition-all border border-white/30 flex items-center justify-center cursor-pointer">
                        <i class="fas fa-times"></i>
                    </button>
                </div>
            </div>
            <form action="{{ route('productos.store') }}" method="POST" enctype="multipart/form-data" class="p-6 sm:p-8 space-y-6 overflow-y-auto flex-1">
                @csrf
                <div class="space-y-2">
                    <label class="text-[11px] font-black text-slate-400 uppercase tracking-widest">Nombre del Producto *</label>
                    <div class="relative">
                        <span class="absolute inset-y-0 left-0 flex items-center pl-4 text-slate-400"><i class="fas fa-tag text-sm"></i></span>
                        <input type="text" name="nombre" id="create_nombre" required placeholder="Ej. Botella de Agua 500ml"
                            class="w-full pl-11 pr-4 py-3.5 bg-slate-50 border-2 border-slate-100 rounded-2xl focus:ring-4 focus:ring-sky-500/10 focus:border-sky-400 outline-none transition-all font-medium text-slate-700 placeholder:text-slate-300">
                    </div>
                </div>
                <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
                    <div class="space-y-2">
                        <label class="text-[11px] font-black text-slate-400 uppercase tracking-widest">Precio Unitario ($) *</label>
                        <div class="relative">
                            <span class="absolute inset-y-0 left-0 flex items-center pl-4 text-slate-400 font-bold text-sm">$</span>
                            <input type="number" name="precio" id="create_precio" required min="0" step="0.01" placeholder="0.00"
                                class="w-full pl-8 pr-4 py-3.5 bg-slate-50 border-2 border-slate-100 rounded-2xl focus:ring-4 focus:ring-sky-500/10 focus:border-sky-400 outline-none transition-all font-medium text-slate-700">
                        </div>
                    </div>
                    <div class="space-y-2">
                        <label class="text-[11px] font-black text-slate-400 uppercase tracking-widest">Categoría *</label>
                        <div class="relative">
                            <span class="absolute inset-y-0 left-0 flex items-center pl-4 text-slate-400 z-10"><i class="fas fa-folder text-sm"></i></span>
                            <i class="fas fa-chevron-down absolute right-4 top-1/2 -translate-y-1/2 text-slate-400 pointer-events-none z-10 text-xs"></i>
                            <select name="id_categoria" required class="w-full pl-11 pr-9 py-3.5 bg-slate-50 border-2 border-slate-100 rounded-2xl focus:ring-4 focus:ring-sky-500/10 focus:border-sky-400 outline-none transition-all font-medium text-slate-700 appearance-none cursor-pointer">
                                <option value="">Seleccione...</option>
                                @foreach($categorias as $cat)
                                    <option value="{{ $cat->id_categoria }}">{{ $cat->nombre }}</option>
                                @endforeach
                            </select>
                        </div>
                    </div>
                </div>
                <div class="space-y-2">
                    <label class="text-[11px] font-black text-slate-400 uppercase tracking-widest flex items-center gap-2">¿Es Retornable?</label>
                    <div class="flex items-center gap-3">
                        <label class="relative inline-flex items-center cursor-pointer">
                            <input type="checkbox" name="retornable" value="1" id="create_retornable" class="sr-only peer">
                            <div class="w-11 h-6 bg-slate-200 peer-focus:outline-none rounded-full peer peer-checked:after:translate-x-full peer-checked:after:border-white after:content-[''] after:absolute after:top-[2px] after:left-[2px] after:bg-white after:border-slate-300 after:border after:rounded-full after:h-5 after:w-5 after:transition-all peer-checked:bg-sky-500"></div>
                            <span class="ml-3 text-sm font-medium text-slate-600">Sí, el envase es reutilizable y se devuelve</span>
                        </label>
                    </div>
                </div>
                <div class="space-y-2">
                    <label class="text-[11px] font-black text-slate-400 uppercase tracking-widest flex items-center gap-2">
                        Imagen del Producto <span class="px-2 py-0.5 rounded-md bg-slate-100 text-slate-400 text-[10px] normal-case font-bold">Opcional</span>
                    </label>
                    <div class="upload-zone" id="createUploadZone" onclick="document.getElementById('create_img_file').click()">
                        <input type="file" name="img_file" id="create_img_file" accept="image/jpeg,image/png,image/webp,image/gif,image/jpg" class="hidden" onchange="handleFileSelect(this, 'createUploadZone', 'createPreview')">
                        <img id="createPreview" class="preview-img" alt="Preview">
                        <button type="button" class="remove-btn" onclick="event.stopPropagation(); removeImage('createUploadZone', 'create_img_file', 'createPreview')">
                            <i class="fas fa-times"></i>
                        </button>
                        <div class="upload-placeholder">
                            <div class="w-14 h-14 bg-sky-50 border border-sky-100 rounded-2xl flex items-center justify-center mx-auto mb-3">
                                <i class="fas fa-cloud-arrow-up text-2xl text-sky-400"></i>
                            </div>
                            <p class="text-sm font-bold text-slate-600">Haz clic o arrastra una imagen aquí</p>
                            <p class="text-xs text-slate-400 mt-1">JPG, PNG, WEBP o GIF · Máx. 5MB</p>
                        </div>
                    </div>
                </div>

                <!-- ── SECCIÓN: PRESENTACIÓN EN PACAS (toggle, oculto por defecto) ── -->
                <div class="pt-4 border-t border-slate-100 space-y-4">
                    <div class="flex items-center justify-between p-4 rounded-2xl bg-sky-50/70 border border-sky-100">
                        <div class="flex items-center gap-3">
                            <div class="w-10 h-10 rounded-xl bg-sky-500 text-white flex items-center justify-center font-bold text-base shadow-sm">
                                <i class="fas fa-boxes-stacked"></i>
                            </div>
                            <div>
                                <h4 class="text-sm font-black text-slate-800">¿Maneja Presentación en Pacas?</h4>
                                <p class="text-[11px] text-slate-500">Activa si este producto se vende en pacas (ej. Paca x 18, x 24)</p>
                            </div>
                        </div>
                        <label class="relative inline-flex items-center cursor-pointer">
                            <input type="checkbox" name="tiene_presentacion" value="1" id="create_tiene_presentacion"
                                   onchange="togglePresentacionSection('create_presentacion_fields', this.checked)"
                                   class="sr-only peer">
                            <div class="w-11 h-6 bg-slate-200 peer-focus:outline-none rounded-full peer peer-checked:after:translate-x-full peer-checked:after:border-white after:content-[''] after:absolute after:top-[2px] after:left-[2px] after:bg-white after:border-slate-300 after:border after:rounded-full after:h-5 after:w-5 after:transition-all peer-checked:bg-sky-500"></div>
                        </label>
                    </div>

                    <div id="create_presentacion_fields" class="space-y-4 bg-slate-50/50 p-5 rounded-2xl border border-slate-200/80 hidden">
                        <div class="grid grid-cols-1 sm:grid-cols-3 gap-4">
                            <div class="sm:col-span-2 space-y-1.5">
                                <label class="text-[10px] font-black text-slate-500 uppercase tracking-widest">Nombre de la Presentación</label>
                                <input type="text" name="presentacion_nombre" id="create_presentacion_nombre" placeholder="Ej: Paca x 18"
                                       class="w-full px-3.5 py-2.5 bg-white border border-slate-200 rounded-xl text-xs font-bold text-slate-700 outline-none focus:border-sky-400">
                            </div>
                            <div class="space-y-1.5">
                                <label class="text-[10px] font-black text-slate-500 uppercase tracking-widest">Unidades / Paca *</label>
                                <input type="number" name="presentacion_unidades" id="create_presentacion_unidades" value="18" min="1" step="1"
                                       oninput="actualizarSugerenciaPrecio('create')"
                                       class="w-full px-3.5 py-2.5 bg-white border border-slate-200 rounded-xl text-xs font-black text-sky-600 text-center outline-none focus:border-sky-400">
                            </div>
                        </div>
                        <div class="space-y-1.5">
                            <label class="text-[10px] font-black text-slate-500 uppercase tracking-widest">Precio Venta por Paca ($)</label>
                            <div class="relative">
                                <span class="absolute inset-y-0 left-0 flex items-center pl-3.5 text-slate-400 font-bold text-xs">$</span>
                                <input type="number" name="presentacion_precio" id="create_presentacion_precio" min="0" step="0.01" placeholder="Calculado automáticamente si está vacío"
                                       class="w-full pl-8 pr-3.5 py-2.5 bg-white border border-slate-200 rounded-xl text-xs font-bold text-slate-700 outline-none focus:border-sky-400">
                            </div>
                        </div>
                    </div>
                </div>

                <div class="flex justify-end gap-3 pt-4 border-t border-slate-100">
                    <button type="button" onclick="closeModalAnim('modalCrear','modalCrearContent')" class="px-6 py-3.5 rounded-xl text-slate-500 font-bold hover:bg-slate-100 transition-colors cursor-pointer">Cancelar</button>
                    <button type="submit" class="bg-gradient-to-r from-sky-500 to-indigo-600 text-white px-8 py-3.5 rounded-xl font-bold shadow-lg shadow-sky-500/30 transition-all transform active:scale-95 hover:-translate-y-0.5 flex items-center gap-2 cursor-pointer">
                        <i class="fas fa-save"></i> Guardar Producto
                    </button>
                </div>
            </form>
        </div>
    </div>

    <!-- ── Modal Editar Producto ──────────────────────────────────────────────── -->
    <div id="modalEditar" class="fixed inset-0 bg-slate-900/50 backdrop-blur-sm hidden z-[100] flex items-center justify-center p-4 overflow-y-auto opacity-0 transition-opacity duration-300">
        <div class="glass-card rounded-[2.5rem] w-full max-w-4xl overflow-hidden my-8 transform scale-95 transition-transform duration-300 border border-white shadow-[0_30px_60px_rgba(0,0,0,0.15)] max-h-[92vh] flex flex-col bg-white" id="modalEditarContent">
            <div class="relative p-6 sm:p-8 overflow-hidden bg-gradient-to-r from-slate-800 to-slate-700 shrink-0">
                <div class="absolute -top-10 -right-10 w-40 h-40 bg-sky-500/20 rounded-full blur-2xl"></div>
                <div class="relative z-10 flex justify-between items-center">
                    <div class="flex items-center gap-4">
                        <div class="w-12 h-12 rounded-2xl bg-white/10 backdrop-blur-md flex items-center justify-center border border-white/20 text-white text-xl">
                            <i class="fas fa-pen-to-square"></i>
                        </div>
                        <div>
                            <h3 class="text-2xl font-extrabold text-white tracking-tight">Editar Producto</h3>
                            <p class="text-white/60 text-sm font-medium mt-0.5" id="editProductoSubtitle">Modifica los detalles del producto y sus presentaciones</p>
                        </div>
                    </div>
                    <button type="button" onclick="closeModalAnim('modalEditar','modalEditarContent')" class="w-10 h-10 rounded-full bg-white/10 text-white hover:bg-white hover:text-rose-500 transition-all border border-white/20 flex items-center justify-center cursor-pointer">
                        <i class="fas fa-times"></i>
                    </button>
                </div>
            </div>
            <form id="formEditar" method="POST" enctype="multipart/form-data" class="p-6 sm:p-8 space-y-6 overflow-y-auto flex-1">
                @csrf
                @method('PUT')
                <input type="hidden" name="img_actual" id="edit_img_actual">
                <div class="space-y-2">
                    <label class="text-[11px] font-black text-slate-400 uppercase tracking-widest">Nombre del Producto *</label>
                    <div class="relative">
                        <span class="absolute inset-y-0 left-0 flex items-center pl-4 text-slate-400"><i class="fas fa-tag text-sm"></i></span>
                        <input type="text" name="nombre" id="edit_nombre" required
                            class="w-full pl-11 pr-4 py-3.5 bg-slate-50 border-2 border-slate-100 rounded-2xl focus:ring-4 focus:ring-sky-500/10 focus:border-sky-400 outline-none transition-all font-medium text-slate-700">
                    </div>
                </div>
                <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
                    <div class="space-y-2">
                        <label class="text-[11px] font-black text-slate-400 uppercase tracking-widest">Precio Unitario ($) *</label>
                        <div class="relative">
                            <span class="absolute inset-y-0 left-0 flex items-center pl-4 text-slate-400 font-bold text-sm">$</span>
                            <input type="number" name="precio" id="edit_precio" required min="0" step="0.01"
                                class="w-full pl-8 pr-4 py-3.5 bg-slate-50 border-2 border-slate-100 rounded-2xl focus:ring-4 focus:ring-sky-500/10 focus:border-sky-400 outline-none transition-all font-medium text-slate-700">
                        </div>
                    </div>
                    <div class="space-y-2">
                        <label class="text-[11px] font-black text-slate-400 uppercase tracking-widest">Categoría *</label>
                        <div class="relative">
                            <span class="absolute inset-y-0 left-0 flex items-center pl-4 text-slate-400 z-10"><i class="fas fa-folder text-sm"></i></span>
                            <i class="fas fa-chevron-down absolute right-4 top-1/2 -translate-y-1/2 text-slate-400 pointer-events-none z-10 text-xs"></i>
                            <select name="id_categoria" id="edit_id_categoria" required class="w-full pl-11 pr-9 py-3.5 bg-slate-50 border-2 border-slate-100 rounded-2xl focus:ring-4 focus:ring-sky-500/10 focus:border-sky-400 outline-none transition-all font-medium text-slate-700 appearance-none cursor-pointer">
                                <option value="">Seleccione...</option>
                                @foreach($categorias as $cat)
                                    <option value="{{ $cat->id_categoria }}">{{ $cat->nombre }}</option>
                                @endforeach
                            </select>
                        </div>
                    </div>
                </div>
                <div class="space-y-2">
                    <label class="text-[11px] font-black text-slate-400 uppercase tracking-widest flex items-center gap-2">¿Es Retornable?</label>
                    <div class="flex items-center gap-3">
                        <label class="relative inline-flex items-center cursor-pointer">
                            <input type="checkbox" name="retornable" value="1" id="edit_retornable" class="sr-only peer">
                            <div class="w-11 h-6 bg-slate-200 peer-focus:outline-none rounded-full peer peer-checked:after:translate-x-full peer-checked:after:border-white after:content-[''] after:absolute after:top-[2px] after:left-[2px] after:bg-white after:border-slate-300 after:border after:rounded-full after:h-5 after:w-5 after:transition-all peer-checked:bg-sky-500"></div>
                            <span class="ml-3 text-sm font-medium text-slate-600">Sí, el envase es reutilizable y se devuelve</span>
                        </label>
                    </div>
                </div>
                <div class="space-y-2">
                    <label class="text-[11px] font-black text-slate-400 uppercase tracking-widest flex items-center gap-2">
                        Imagen del Producto <span class="px-2 py-0.5 rounded-md bg-slate-100 text-slate-400 text-[10px] normal-case font-bold">Vacío = mantener actual</span>
                    </label>
                    <div class="upload-zone" id="editUploadZone" onclick="document.getElementById('edit_img_file').click()">
                        <input type="file" name="img_file" id="edit_img_file" accept="image/jpeg,image/png,image/webp,image/gif,image/jpg" class="hidden" onchange="handleFileSelect(this, 'editUploadZone', 'editPreview')">
                        <img id="editPreview" class="preview-img" alt="Preview">
                        <button type="button" class="remove-btn" onclick="event.stopPropagation(); removeImage('editUploadZone', 'edit_img_file', 'editPreview')">
                            <i class="fas fa-times"></i>
                        </button>
                        <div class="upload-placeholder">
                            <div class="w-14 h-14 bg-sky-50 border border-sky-100 rounded-2xl flex items-center justify-center mx-auto mb-3">
                                <i class="fas fa-cloud-arrow-up text-2xl text-sky-400"></i>
                            </div>
                            <p class="text-sm font-bold text-slate-600">Haz clic o arrastra una nueva imagen</p>
                            <p class="text-xs text-slate-400 mt-1">JPG, PNG, WEBP o GIF · Máx. 5MB</p>
                        </div>
                    </div>
                </div>

                <!-- ── SECCIÓN: PRESENTACIÓN EN PACAS (EDIT) ── -->
                <div class="pt-4 border-t border-slate-100 space-y-4">
                    <div class="flex items-center justify-between p-4 rounded-2xl bg-sky-50/70 border border-sky-100">
                        <div class="flex items-center gap-3">
                            <div class="w-10 h-10 rounded-xl bg-sky-500 text-white flex items-center justify-center font-bold text-base shadow-sm">
                                <i class="fas fa-boxes-stacked"></i>
                            </div>
                            <div>
                                <h4 class="text-sm font-black text-slate-800">¿Maneja Presentación en Pacas?</h4>
                                <p class="text-[11px] text-slate-500">Activa si este producto se vende en pacas (ej. Paca x 18, x 24)</p>
                            </div>
                        </div>
                        <label class="relative inline-flex items-center cursor-pointer">
                            <input type="checkbox" name="tiene_presentacion" value="1" id="edit_tiene_presentacion"
                                   onchange="togglePresentacionSection('edit_presentacion_fields', this.checked)"
                                   class="sr-only peer">
                            <div class="w-11 h-6 bg-slate-200 peer-focus:outline-none rounded-full peer peer-checked:after:translate-x-full peer-checked:after:border-white after:content-[''] after:absolute after:top-[2px] after:left-[2px] after:bg-white after:border-slate-300 after:border after:rounded-full after:h-5 after:w-5 after:transition-all peer-checked:bg-sky-500"></div>
                        </label>
                    </div>

                    <div id="edit_presentacion_fields" class="space-y-4 bg-slate-50/50 p-5 rounded-2xl border border-slate-200/80 hidden">
                        <div class="grid grid-cols-1 sm:grid-cols-3 gap-4">
                            <div class="sm:col-span-2 space-y-1.5">
                                <label class="text-[10px] font-black text-slate-500 uppercase tracking-widest">Nombre de la Presentación</label>
                                <input type="text" name="presentacion_nombre" id="edit_presentacion_nombre" placeholder="Ej: Paca x 18"
                                       class="w-full px-3.5 py-2.5 bg-white border border-slate-200 rounded-xl text-xs font-bold text-slate-700 outline-none focus:border-sky-400">
                            </div>
                            <div class="space-y-1.5">
                                <label class="text-[10px] font-black text-slate-500 uppercase tracking-widest">Unidades / Paca *</label>
                                <input type="number" name="presentacion_unidades" id="edit_presentacion_unidades" value="18" min="1" step="1"
                                       oninput="actualizarSugerenciaPrecio('edit')"
                                       class="w-full px-3.5 py-2.5 bg-white border border-slate-200 rounded-xl text-xs font-black text-sky-600 text-center outline-none focus:border-sky-400">
                            </div>
                        </div>
                        <div class="space-y-1.5">
                            <label class="text-[10px] font-black text-slate-500 uppercase tracking-widest">Precio Venta por Paca ($)</label>
                            <div class="relative">
                                <span class="absolute inset-y-0 left-0 flex items-center pl-3.5 text-slate-400 font-bold text-xs">$</span>
                                <input type="number" name="presentacion_precio" id="edit_presentacion_precio" min="0" step="0.01" placeholder="Calculado automáticamente si está vacío"
                                       class="w-full pl-8 pr-3.5 py-2.5 bg-white border border-slate-200 rounded-xl text-xs font-bold text-slate-700 outline-none focus:border-sky-400">
                            </div>
                        </div>
                    </div>
                </div>

                <div class="flex justify-end gap-3 pt-4 border-t border-slate-100">
                    <button type="button" onclick="closeModalAnim('modalEditar','modalEditarContent')" class="px-6 py-3.5 rounded-xl text-slate-500 font-bold hover:bg-slate-100 transition-colors cursor-pointer">Cancelar</button>
                    <button type="submit" class="bg-gradient-to-r from-sky-500 to-indigo-600 text-white px-8 py-3.5 rounded-xl font-bold shadow-lg shadow-sky-500/30 transition-all transform active:scale-95 hover:-translate-y-0.5 flex items-center gap-2 cursor-pointer">
                        <i class="fas fa-floppy-disk"></i> Actualizar Producto
                    </button>
                </div>
            </form>
        </div>
    </div>
@endsection

@push('scripts')
<script>
    window.APP = window.APP || {};
    window.APP.rutas = window.APP.rutas || {};
    window.APP.rutas.updateProducto = '{{ route('productos.update', ':id') }}';
    window.APP.materiasPrimas = @json($materiasPrimas);
    window.APP.csrfToken = '{{ csrf_token() }}';
</script>
<script src="{{ asset('js/pages/productos.js') }}"></script>
@endpush
