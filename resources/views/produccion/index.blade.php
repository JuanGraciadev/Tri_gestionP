@extends('layouts.panel')

@section('title', 'Control de Producción')
@section('subtitle', 'Planificación y registro de órdenes de producción')

@section('content')
<!-- SweetAlert flash -->
                @if (session('alert'))
                <script>
                    document.addEventListener('DOMContentLoaded', function() {
                        Swal.fire({
                            icon:  '{{ session('alert.icon') }}',
                            title: '{!! addslashes(session('alert.title')) !!}',
                            text:  '{!! addslashes(session('alert.text')) !!}',
                            confirmButtonColor: '#10b981',
                            confirmButtonText:  '<i class="fas fa-check mr-2"></i>Entendido',
                            customClass: { popup: 'rounded-[2rem] font-outfit' }
                        });
                    });
                </script>
                @endif

                @if ($errors->any())
                <div class="bg-rose-50 border border-rose-200 text-rose-700 px-6 py-4 rounded-2xl shadow-sm mb-6">
                    <ul class="list-disc list-inside text-xs font-semibold space-y-1">
                        @foreach ($errors->all() as $error)<li>{{ $error }}</li>@endforeach
                    </ul>
                </div>
                @endif

                <!-- HEADER BANNER -->
                <div class="glass-card rounded-[2.5rem] border border-white overflow-hidden mb-8">
                    <div class="p-8 md:p-10 border-b border-slate-100 flex flex-col md:flex-row md:items-center justify-between gap-6 bg-gradient-to-r from-slate-50 to-white relative overflow-hidden">
                        <div class="absolute top-0 right-0 w-64 h-64 bg-emerald-500/5 rounded-full blur-3xl -mr-20 -mt-20 pointer-events-none"></div>
                        <div class="relative z-10">
                            <div class="inline-flex items-center gap-2 px-3 py-1.5 rounded-full bg-white border border-slate-200 shadow-sm mb-3">
                                <span class="w-2 h-2 rounded-full bg-emerald-500 animate-pulse"></span>
                                <span class="text-[10px] font-bold text-slate-600 uppercase tracking-widest">Planta de Producción</span>
                            </div>
                            <h2 class="text-3xl lg:text-4xl font-extrabold text-slate-800 tracking-tight">
                                Control de <span class="text-transparent bg-clip-text bg-gradient-to-r from-emerald-500 to-sky-600">Producción</span>
                            </h2>
                            <p class="text-slate-500 mt-2 font-medium">Inicia, monitorea y finaliza los procesos de producción de Trigestion.</p>
                        </div>
                        <button onclick="openModal('modalIniciar')"
                            class="relative z-10 bg-gradient-to-r from-emerald-500 to-sky-600 hover:shadow-[0_10px_25px_-5px_rgba(16,185,129,.4)] text-white px-8 py-4 rounded-[1.25rem] font-bold transition-all transform hover:-translate-y-1 flex items-center justify-center gap-2 tracking-wide cursor-pointer w-full md:w-auto">
                            <i class="fas fa-play"></i> Iniciar Producción
                        </button>
                    </div>

                    <!-- KPI STATS -->
                    @php
                        $enProceso  = $producciones->where('estado', 'En Producción')->count();
                        $finalizadas = $producciones->where('estado', 'Finalizada')->count();
                        $totalUnids  = $producciones->where('estado', 'Finalizada')->sum('cantidad');
                    @endphp
                    <div class="grid grid-cols-1 sm:grid-cols-3 gap-px bg-slate-100 border-b border-slate-100">
                        <div class="bg-white/80 p-6 text-center">
                            <div class="text-3xl font-black text-amber-500">{{ $enProceso }}</div>
                            <div class="text-xs font-bold text-slate-500 uppercase tracking-wider mt-1">En Producción</div>
                        </div>
                        <div class="bg-white/80 p-6 text-center">
                            <div class="text-3xl font-black text-emerald-500">{{ $finalizadas }}</div>
                            <div class="text-xs font-bold text-slate-500 uppercase tracking-wider mt-1">Finalizadas</div>
                        </div>
                        <div class="bg-white/80 p-6 text-center">
                            <div class="text-3xl font-black text-trigestion-500">{{ number_format($totalUnids) }}</div>
                            <div class="text-xs font-bold text-slate-500 uppercase tracking-wider mt-1">Unidades Producidas</div>
                        </div>
                    </div>

                    <!-- PRODUCTION CARDS GRID -->
                    <div class="p-8">
                        <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">

                            @forelse ($producciones as $prod)
                            <div class="glass-card rounded-[2.5rem] border border-slate-100 overflow-hidden hover:shadow-2xl hover:-translate-y-1 transition-all duration-300 group relative">
                                <div class="p-7 relative bg-gradient-to-b from-slate-50/50 to-white">

                                    <!-- Status Badge -->
                                    <div class="absolute top-5 right-5">
                                        @if ($prod->estado === 'Finalizada')
                                            <span class="px-3 py-1.5 bg-emerald-50 text-emerald-600 border border-emerald-200 text-[10px] font-black uppercase tracking-widest rounded-full shadow-sm flex items-center gap-1">
                                                <i class="fas fa-check-circle"></i> Finalizada
                                            </span>
                                        @elseif ($prod->estado === 'Cancelada')
                                            <span class="px-3 py-1.5 bg-rose-50 text-rose-600 border border-rose-200 text-[10px] font-black uppercase tracking-widest rounded-full shadow-sm flex items-center gap-1">
                                                <i class="fas fa-times-circle"></i> Cancelada
                                            </span>
                                        @else
                                            <span class="px-3 py-1.5 bg-amber-50 text-amber-600 border border-amber-200 text-[10px] font-black uppercase tracking-widest rounded-full shadow-sm animate-pulse flex items-center gap-1">
                                                <i class="fas fa-spinner fa-spin"></i> En Proceso
                                            </span>
                                        @endif
                                    </div>

                                    <!-- Icon -->
                                    <div class="w-14 h-14 rounded-2xl bg-emerald-50 border border-emerald-100 text-emerald-600 flex items-center justify-center text-2xl mb-5 shadow-sm group-hover:scale-110 transition-transform duration-300">
                                        <i class="fas fa-industry"></i>
                                    </div>

                                    <h3 class="text-xl font-black text-slate-800 mb-1 group-hover:text-emerald-600 transition-colors">
                                        Lote: {{ $prod->lote_produccion }}
                                    </h3>
                                    <p class="text-[13px] font-bold text-slate-400 mb-3 tracking-wide">
                                        {{ $prod->producto->nombre ?? 'Producto Desconocido' }}
                                    </p>

                                    @if ($prod->modalidad === 'PACAS')
                                    <div class="mb-4">
                                        <span class="inline-flex items-center gap-1.5 px-3 py-1 rounded-xl bg-sky-50 border border-sky-200 text-sky-700 text-xs font-black">
                                            <i class="fas fa-boxes-stacked text-sky-500"></i>
                                            {{ $prod->nombre_presentacion ?? ($prod->presentacion->nombre ?? 'Presentación en Paca') }}
                                        </span>
                                    </div>
                                    @endif

                                    <!-- Details grid -->
                                    <div class="space-y-3 mb-6 bg-slate-50 p-4 rounded-2xl border border-slate-100">
                                        @if ($prod->modalidad === 'PACAS')
                                        <div class="flex justify-between items-center text-sm">
                                            <span class="text-slate-500 font-medium flex items-center gap-2">
                                                <i class="fas fa-box text-sky-500 w-4"></i> Pacas
                                            </span>
                                            <span class="font-black text-sky-700">{{ $prod->cantidad_pacas }} pacas (x{{ $prod->unidades_por_paca }} unidades)</span>
                                        </div>
                                        <div class="w-full h-[1px] bg-slate-200/60"></div>
                                        <div class="flex justify-between items-center text-sm">
                                            <span class="text-slate-500 font-medium flex items-center gap-2">
                                                <i class="fas fa-cubes text-slate-400 w-4"></i> Total Unidades
                                            </span>
                                            <span class="font-black text-slate-700">{{ number_format($prod->cantidad) }} unidades</span>
                                        </div>
                                        @else
                                        <div class="flex justify-between items-center text-sm">
                                            <span class="text-slate-500 font-medium flex items-center gap-2">
                                                <i class="fas fa-cubes text-slate-400 w-4"></i> Cantidad
                                            </span>
                                            <span class="font-black text-slate-700">{{ number_format($prod->cantidad) }} unidades</span>
                                        </div>
                                        @endif
                                        <div class="w-full h-[1px] bg-slate-200/60"></div>
                                        <div class="flex justify-between items-center text-sm">
                                            <span class="text-slate-500 font-medium flex items-center gap-2">
                                                <i class="fas fa-user-gear text-slate-400 w-4"></i> Operario
                                            </span>
                                            <span class="font-bold text-slate-700">{{ $prod->usuario->nombres ?? $prod->usuario->name ?? 'N/A' }}</span>
                                        </div>
                                        @if ($prod->id_inventario_materia)
                                        <div class="w-full h-[1px] bg-slate-200/60"></div>
                                        <div class="flex justify-between items-center text-sm">
                                            <span class="text-slate-500 font-medium flex items-center gap-2">
                                                <i class="fas fa-boxes-stacked text-slate-400 w-4"></i> MP Vinculada
                                            </span>
                                            <span class="font-bold text-slate-700">#{{ $prod->id_inventario_materia }}</span>
                                        </div>
                                        @endif
                                        @if (!empty($prod->materiales_consumidos))
                                        <div class="w-full h-[1px] bg-slate-200/60"></div>
                                        <div>
                                            <span class="text-[11px] font-black text-slate-400 uppercase tracking-wider flex items-center gap-1 mb-1.5">
                                                <i class="fas fa-tags text-teal-400"></i> Insumos consumidos
                                            </span>
                                            @foreach($prod->materiales_consumidos as $mat)
                                            <div class="flex justify-between text-[11px] font-medium text-slate-500">
                                                <span>{{ $mat['nombre'] }}</span>
                                                <span class="font-black text-teal-600">{{ $mat['total_consumido'] }} {{ $mat['unidad_medida'] }}</span>
                                            </div>
                                            @endforeach
                                        </div>
                                        @endif
                                        @if ($prod->descripcion)
                                        <div class="w-full h-[1px] bg-slate-200/60"></div>
                                        <div class="text-[12px] text-slate-500 italic">"{{ $prod->descripcion }}"</div>
                                        @endif                                    </div>

                                    <!-- Action button -->
                                    @if ($prod->estado === 'En Producción')
                                        <div class="flex items-center gap-2">
                                            <button type="button"
                                                onclick="confirmarFinalizar({{ $prod->id_produccion }}, '{{ addslashes($prod->lote_produccion) }}')"
                                                class="flex-1 text-center py-3.5 rounded-xl border border-emerald-200 bg-emerald-50 text-emerald-600 font-bold hover:bg-emerald-500 hover:text-white hover:border-emerald-500 hover:shadow-lg hover:shadow-emerald-200 transition-all transform active:scale-95 text-[13px] cursor-pointer">
                                                <i class="fas fa-flag-checkered mr-1.5"></i> Finalizar
                                            </button>
                                            <button type="button"
                                                onclick="confirmarCancelar({{ $prod->id_produccion }}, '{{ addslashes($prod->lote_produccion) }}')"
                                                class="px-4 py-3.5 rounded-xl border border-rose-200 bg-rose-50 text-rose-600 font-bold hover:bg-rose-500 hover:text-white hover:border-rose-500 hover:shadow-lg hover:shadow-rose-200 transition-all transform active:scale-95 text-[13px] cursor-pointer"
                                                title="Cancelar producción">
                                                <i class="fas fa-times mr-1"></i> Cancelar
                                            </button>
                                        </div>
                                        <form id="finalizarForm{{ $prod->id_produccion }}" action="{{ route('produccion.finalizar', $prod->id_produccion) }}" method="POST" class="hidden">@csrf</form>
                                        <form id="cancelarForm{{ $prod->id_produccion }}" action="{{ route('produccion.cancelar', $prod->id_produccion) }}" method="POST" class="hidden">@csrf</form>
                                    @elseif ($prod->estado === 'Finalizada')
                                        <button disabled class="w-full block text-center py-3.5 rounded-xl border border-slate-200 bg-slate-50 text-slate-400 font-bold cursor-not-allowed text-[13px]">
                                            <i class="fas fa-check-double mr-1.5"></i> Lote Completado
                                        </button>
                                    @else
                                        <button disabled class="w-full block text-center py-3.5 rounded-xl border border-rose-200 bg-rose-50/50 text-rose-400 font-bold cursor-not-allowed text-[13px]">
                                            <i class="fas fa-ban mr-1.5"></i> Cancelada
                                        </button>
                                    @endif
                                </div>
                            </div>
                            @empty
                            <div class="col-span-full p-20 text-center bg-slate-50 rounded-3xl border-2 border-dashed border-slate-200">
                                <div class="w-20 h-20 bg-white rounded-full flex items-center justify-center mx-auto mb-4 text-slate-300 shadow-sm">
                                    <i class="fas fa-clipboard-list text-3xl"></i>
                                </div>
                                <p class="text-slate-500 font-medium text-lg">No hay procesos de producción registrados.</p>
                                <button onclick="openModal('modalIniciar')" class="mt-4 text-emerald-600 font-bold hover:underline cursor-pointer">
                                    Iniciar primera producción
                                </button>
                            </div>
                            @endforelse
                        </div>
                    </div>
                </div>

<!-- ══ Modal Iniciar Producción ══ -->
    <div id="modalIniciar" class="fixed inset-0 bg-slate-900/60 hidden z-50 flex items-center justify-center p-4 backdrop-blur-sm overflow-y-auto">
        <div class="glass-card rounded-[2.5rem] w-full max-w-3xl overflow-hidden shadow-[0_30px_60px_rgba(0,0,0,.18)] border border-white my-8 max-h-[92vh] flex flex-col bg-white">
            <div class="p-6 sm:p-8 border-b border-slate-100 flex justify-between items-center bg-slate-50/50 shrink-0">
                <div class="flex items-center gap-3">
                    <div class="w-12 h-12 rounded-2xl bg-emerald-500/10 text-emerald-600 flex items-center justify-center text-xl border border-emerald-500/20">
                        <i class="fas fa-play"></i>
                    </div>
                    <div>
                        <h3 class="text-xl sm:text-2xl font-black text-slate-800">Iniciar Producción</h3>
                        <p class="text-xs sm:text-sm text-slate-500 mt-0.5">Configura un nuevo lote por pacas o unidades sueltas</p>
                    </div>
                </div>
                <button type="button" onclick="closeModal('modalIniciar')" class="w-10 h-10 rounded-full bg-white text-slate-400 hover:text-red-500 hover:rotate-90 transition-all border border-slate-100 shadow-sm cursor-pointer shrink-0">
                    <i class="fas fa-times"></i>
                </button>
            </div>

            <form id="formIniciarProduccion" action="{{ route('produccion.store') }}" method="POST" class="p-6 sm:p-8 space-y-6 overflow-y-auto flex-1">
                @csrf

                <!-- Producto Terminado -->
                <div class="space-y-2">
                    <label class="text-[11px] font-black text-slate-400 uppercase tracking-widest ml-1">Producto Terminado *</label>
                    <div class="relative">
                        <span class="absolute inset-y-0 left-0 flex items-center pl-4 text-slate-400 z-10"><i class="fas fa-tint"></i></span>
                        <i class="fas fa-chevron-down absolute right-4 top-1/2 -translate-y-1/2 text-slate-400 pointer-events-none z-10 text-xs"></i>
                        <select name="id_producto" id="prodSelect" required onchange="onProductoChanged()"
                            class="w-full pl-11 pr-10 py-3.5 bg-slate-50 border-2 border-slate-100 rounded-2xl focus:ring-4 focus:ring-emerald-500/10 focus:border-emerald-500 outline-none transition-all font-bold text-slate-700 text-sm appearance-none cursor-pointer">
                            <option value="">Seleccione el producto a fabricar...</option>
                            @foreach ($productos as $p)
                                <option value="{{ $p->id_producto }}" data-precio="{{ $p->precio }}">
                                    {{ $p->nombre }} — ${{ number_format($p->precio, 2) }} ({{ $p->presentaciones->count() }} pacas disp.)
                                </option>
                            @endforeach
                        </select>
                    </div>
                </div>

                <!-- Selector de Modalidad (Pacas vs Unidades) -->
                <div class="space-y-2">
                    <label class="text-[11px] font-black text-slate-400 uppercase tracking-widest ml-1">Modalidad de Producción</label>
                    <div class="grid grid-cols-1 sm:grid-cols-2 gap-3">
                        <div onclick="seleccionarModalidad('PACAS')" id="cardModalidadPacas"
                             class="p-3.5 rounded-2xl border-2 border-sky-500 bg-sky-50/70 shadow-sm transition-all flex items-center gap-3 cursor-pointer">
                            <input type="radio" name="modalidad" value="PACAS" id="modPacas" checked class="sr-only">
                            <div id="iconModalidadPacas" class="w-9 h-9 rounded-xl bg-sky-500 text-white flex items-center justify-center font-bold text-sm shrink-0 shadow-sm transition-all">
                                <i class="fas fa-boxes-stacked"></i>
                            </div>
                            <div class="flex-1">
                                <div class="text-xs font-black text-slate-800 flex items-center justify-between">
                                    <span>Por Pacas / Bultos</span>
                                    <span id="badgePacasActivo" class="text-[9px] font-bold text-sky-600 bg-sky-100 px-1.5 py-0.5 rounded-md">Activo</span>
                                </div>
                                <div class="text-[10px] text-slate-400">Ej. 10 pacas de 18 botellas</div>
                            </div>
                        </div>

                        <div onclick="seleccionarModalidad('UNIDADES')" id="cardModalidadUnidades"
                             class="p-3.5 rounded-2xl border-2 border-slate-200 bg-white hover:border-slate-300 transition-all flex items-center gap-3 cursor-pointer">
                            <input type="radio" name="modalidad" value="UNIDADES" id="modUnidades" class="sr-only">
                            <div id="iconModalidadUnidades" class="w-9 h-9 rounded-xl bg-slate-100 text-slate-400 flex items-center justify-center font-bold text-sm shrink-0 transition-all">
                                <i class="fas fa-cubes"></i>
                            </div>
                            <div class="flex-1">
                                <div class="text-xs font-black text-slate-800 flex items-center justify-between">
                                    <span>Unidades Sueltas</span>
                                    <span id="badgeUnidadesActivo" class="hidden text-[9px] font-bold text-emerald-600 bg-emerald-100 px-1.5 py-0.5 rounded-md">Activo</span>
                                </div>
                                <div class="text-[10px] text-slate-400">Ej. 100 unidades individuales</div>
                            </div>
                        </div>
                    </div>
                </div>

                <!-- CONTENEDOR MODALIDAD: PACAS -->
                <div id="bloquePacas" class="space-y-4 p-4 rounded-2xl bg-sky-50/60 border border-sky-100">
                    <div class="space-y-2">
                        <label class="text-[11px] font-black text-sky-800 uppercase tracking-widest flex items-center justify-between">
                            <span>Presentación Comercial (Paca) *</span>
                            <span class="text-[10px] font-semibold text-sky-600 normal-case">Configura insumos automáticos</span>
                        </label>
                        <div class="relative">
                            <span class="absolute inset-y-0 left-0 flex items-center pl-4 text-sky-500 z-10"><i class="fas fa-box-open"></i></span>
                            <i class="fas fa-chevron-down absolute right-4 top-1/2 -translate-y-1/2 text-slate-400 pointer-events-none z-10 text-xs"></i>
                            <select name="id_presentacion" id="presSelect" onchange="onPresentacionChanged()"
                                class="w-full pl-11 pr-10 py-3 bg-white border border-sky-200 rounded-xl focus:ring-4 focus:ring-sky-500/10 focus:border-sky-400 outline-none transition-all font-bold text-slate-700 text-sm appearance-none cursor-pointer">
                                <option value="">Selecciona la presentación...</option>
                            </select>
                        </div>
                        <div id="sinPresentacionesAlert" class="hidden p-3 rounded-xl bg-amber-50 border border-amber-200 text-amber-800 text-xs font-medium flex items-center gap-2">
                            <i class="fas fa-triangle-exclamation text-amber-500 shrink-0"></i>
                            <span>Este producto no tiene pacas configuradas. Ve a <strong>Catálogo de Productos</strong> y haz clic en <strong>Pacas</strong> para crearlas, o cambia a <strong>Unidades Sueltas</strong>.</span>
                        </div>
                    </div>

                    <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
                        <div class="space-y-2">
                            <label class="text-[11px] font-black text-sky-800 uppercase tracking-widest">Cantidad de Pacas a Fabricar *</label>
                            <input type="number" name="cantidad_pacas" id="cantidadPacasInput" value="10" min="1" step="1" oninput="calcularTotales()"
                                class="w-full px-4 py-3 bg-white border border-sky-200 rounded-xl focus:ring-4 focus:ring-sky-500/10 focus:border-sky-400 outline-none transition-all font-black text-sky-700 text-base">
                        </div>
                        <div class="flex flex-col justify-end">
                            <div class="p-3 bg-white/90 rounded-xl border border-sky-200/80">
                                <div class="text-[10px] uppercase font-bold text-slate-400 tracking-wider">Total a fabricar</div>
                                <div class="text-sm font-black text-sky-700" id="resumenTotalUnidadesPaca">0 unidades</div>
                                <div class="text-[11px] text-slate-500" id="resumenMultiplicacionPaca">0 pacas × 0 uds/paca</div>
                            </div>
                        </div>
                    </div>
                </div>

                <!-- CONTENEDOR MODALIDAD: UNIDADES SUELTAS -->
                <div id="bloqueUnidades" class="hidden space-y-3 p-4 rounded-2xl bg-emerald-50/60 border border-emerald-100">
                    <label class="text-[11px] font-black text-emerald-800 uppercase tracking-widest">Cantidad de Unidades Sueltas a Fabricar *</label>
                    <div class="relative">
                        <span class="absolute inset-y-0 left-0 flex items-center pl-4 text-emerald-500"><i class="fas fa-layer-group"></i></span>
                        <input type="number" name="cantidad" id="cantidadUnidadesInput" value="100" min="1" oninput="calcularTotales()"
                            class="w-full pl-11 pr-4 py-3 bg-white border border-emerald-200 rounded-xl focus:ring-4 focus:ring-emerald-500/10 focus:border-emerald-400 outline-none transition-all font-black text-emerald-700 text-base">
                    </div>
                </div>

                <!-- PREVIEW DE INVENTARIO / CONSUMOS REQUERIDOS -->
                <div class="space-y-2">
                    <div class="flex justify-between items-center ml-1">
                        <label class="text-[11px] font-black text-slate-400 uppercase tracking-widest">
                            <i class="fas fa-clipboard-check text-emerald-500 mr-1"></i> Verificación de Insumos &amp; Stock
                        </label>
                        <span class="text-[10px] text-slate-400 font-bold" id="statusVerificacionStock">Cálculo dinámico</span>
                    </div>

                    <div id="resumenInsumosContainer" class="p-4 rounded-2xl bg-slate-50 border border-slate-200/80 space-y-2 text-xs">
                        <div class="text-slate-400 italic text-center py-2">
                            Selecciona un producto y cantidad para previsualizar las materias primas requeridas.
                        </div>
                    </div>
                </div>

                <!-- Código de Lote & Materia Prima Opcional -->
                <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
                    <div class="space-y-2">
                        <label class="text-[11px] font-black text-slate-400 uppercase tracking-widest ml-1">Código de Lote *</label>
                        <div class="relative">
                            <span class="absolute inset-y-0 left-0 flex items-center pl-4 text-slate-400"><i class="fas fa-barcode"></i></span>
                            <input type="text" name="lote_produccion" id="loteProduccionInput" required placeholder="Ej. LOTE-{{ date('Ymd') }}-01"
                                class="w-full pl-11 pr-4 py-3.5 bg-slate-50 border-2 border-slate-100 rounded-2xl focus:ring-4 focus:ring-emerald-500/10 focus:border-emerald-500 outline-none transition-all font-bold text-slate-700 text-sm">
                        </div>
                    </div>

                    <div class="space-y-2">
                        <label class="text-[11px] font-black text-slate-400 uppercase tracking-widest ml-1">MP / Envases <span class="text-slate-400 font-normal normal-case">(Opcional)</span></label>
                        <div class="relative">
                            <span class="absolute inset-y-0 left-0 flex items-center pl-4 text-slate-400 z-10"><i class="fas fa-boxes-stacked"></i></span>
                            <i class="fas fa-chevron-down absolute right-4 top-1/2 -translate-y-1/2 text-slate-400 pointer-events-none z-10 text-xs"></i>
                            <select name="id_inventario_materia" class="w-full pl-11 pr-9 py-3.5 bg-slate-50 border-2 border-slate-100 rounded-2xl focus:ring-4 focus:ring-emerald-500/10 focus:border-emerald-500 outline-none transition-all text-slate-700 text-sm appearance-none">
                                <option value="">No deducir lote de envase / Genérico</option>
                                @foreach ($materiaPrima as $mp)
                                    <option value="{{ $mp->id_inventario_materia }}">
                                        @if ($mp->id_retornables)
                                            MP-{{ $mp->id_inventario_materia }} (Retornables #{{ $mp->id_retornables }}) — Qty: {{ $mp->ingreso ?? 0 }}
                                        @else
                                            MP-{{ $mp->id_inventario_materia }}: {{ $mp->detalle->tipo_envase ?? 'Envases' }} (Lote: {{ $mp->detalle->lote->codigo_lote ?? 'N/A' }}) — Qty: {{ $mp->ingreso ?? 0 }}
                                        @endif
                                    </option>
                                @endforeach
                            </select>
                        </div>
                    </div>
                </div>

                <!-- Descripción o Notas -->
                <div class="space-y-2">
                    <label class="text-[11px] font-black text-slate-400 uppercase tracking-widest ml-1">Descripción o Notas</label>
                    <textarea name="descripcion" rows="2" placeholder="Instrucciones especiales o notas del lote..."
                        class="w-full px-4 py-3 bg-slate-50 border-2 border-slate-100 rounded-2xl focus:ring-4 focus:ring-emerald-500/10 focus:border-emerald-500 outline-none transition-all text-slate-700 text-sm resize-none"></textarea>
                </div>

                <!-- Insumos manuales especificados por el usuario -->
                <div id="seccionRecetaManual" class="space-y-3 pt-2">
                    <div class="flex justify-between items-center">
                        <div>
                            <label class="text-[11px] font-black text-slate-500 uppercase tracking-widest ml-1">
                                Materias Primas &amp; Insumos a Descontar
                            </label>
                            <p class="text-[10px] text-slate-400 ml-1">Indica insumos por paca, por unidad o el total directo a descontar</p>
                        </div>
                        <button type="button" onclick="agregarFilaInsumo()"
                            class="px-2.5 py-1 rounded-lg bg-teal-50 border border-teal-200 text-teal-600 hover:bg-teal-100 text-xs font-bold transition-all flex items-center gap-1 cursor-pointer">
                            <i class="fas fa-plus text-[10px]"></i> Añadir Insumo
                        </button>
                    </div>

                    <div id="recetaContainer" class="space-y-2">
                        <!-- Filas manuales con cálculo dinámico (por paca, por unidad, total) -->
                    </div>
                </div>

                <!-- Footer -->
                <div class="flex justify-end gap-3 pt-4 border-t border-slate-100 shrink-0">
                    <button type="button" onclick="closeModal('modalIniciar')" class="px-6 py-3.5 text-slate-500 font-bold hover:bg-slate-100 rounded-xl transition-colors cursor-pointer text-sm">Cancelar</button>
                    <button type="submit" id="btnIniciarProduccion" class="bg-gradient-to-r from-emerald-500 to-sky-600 text-white px-8 py-3.5 rounded-xl font-bold shadow-lg shadow-emerald-500/20 transition-all transform active:scale-95 hover:-translate-y-0.5 flex items-center gap-2 cursor-pointer text-sm">
                        <i class="fas fa-cogs"></i> Iniciar Producción
                    </button>
                </div>
            </form>
        </div>
    </div>
@endsection

@php
    $insumosJson = $insumosData ?? ($insumos ?? collect())->map(function ($i) {
        return [
            'id'           => $i->id_materia_prima,
            'nombre'       => $i->nombre,
            'stock'        => (float) $i->stock,
            'unidad'       => $i->unidad_medida ?? 'uds.',
            'stock_minimo' => (float) $i->stock_minimo,
        ];
    })->values()->all();
@endphp

@push('scripts')
<script>
    // Datos de insumos y productos para cálculo de recetas y pacas
    window.INSUMOS = @json($insumosJson);
    window.PRODUCTOS_DATA = @json($productosData);
</script>
<script src="{{ asset('js/pages/produccion.js') }}"></script>
@endpush
