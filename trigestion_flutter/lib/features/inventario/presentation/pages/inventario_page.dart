import 'package:dio/dio.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/config/app_router.dart';
import '../../../../core/config/injection_container.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/panel_scaffold.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';

class InventarioPage extends StatefulWidget {
  const InventarioPage({super.key});

  @override
  State<InventarioPage> createState() => _InventarioPageState();
}

class _MovimientoItem {
  final bool isEntrada;
  final String categoria; // 'Producto' o 'Materia Prima'
  final String titulo;
  final String subtitulo;
  final int cantidad;
  final String fecha;
  final String ubicacion;

  const _MovimientoItem({
    required this.isEntrada,
    required this.categoria,
    required this.titulo,
    required this.subtitulo,
    required this.cantidad,
    required this.fecha,
    required this.ubicacion,
  });
}

class _InventarioPageState extends State<InventarioPage> {
  bool _loading = true;
  List<Map<String, dynamic>> _productos = [];
  List<Map<String, dynamic>> _registrosProductos = [];
  List<Map<String, dynamic>> _registrosMp = [];
  List<Map<String, dynamic>> _ventas = [];
  List<Map<String, dynamic>> _materiasPrimas = [];
  List<Map<String, dynamic>> _lotes = [];
  String? _errProductos;
  String? _errMaterias;
  String? _errLotes;
  String _movFiltro = 'todos'; // 'todos', 'entradas', 'salidas'

  @override
  void initState() {
    super.initState();
    _loadInventario();
  }

  List<Map<String, dynamic>> _extractList(dynamic body, List<String> keys) {
    if (body is List) {
      return body.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    if (body is Map) {
      for (final k in keys) {
        if (body[k] is List) {
          return (body[k] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
    }
    return [];
  }

  int _toInt(dynamic val) {
    if (val is num) return val.toInt();
    return int.tryParse('${val ?? 0}') ?? 0;
  }

  Future<void> _loadInventario() async {
    setState(() {
      _loading = true;
      _errProductos = null;
      _errMaterias = null;
      _errLotes = null;
    });

    final client = sl<DioClient>();
    final authState = context.read<AuthBloc>().state;
    final isAdmin = authState is AuthAuthenticated && authState.user.isAdmin;

    await Future.wait([
      () async {
        try {
          final res = await client.get(ApiConstants.inventarioProductos);
          _productos = _extractList(res.data, ['resumen', 'productos']);
          _registrosProductos = _extractList(res.data, ['registros']);
        } catch (_) {
          _errProductos = 'Error al cargar productos en inventario.';
        }
      }(),
      () async {
        try {
          final res = await client.get(ApiConstants.inventarioMateriasPrimas);
          _registrosMp = _extractList(res.data, ['registros', 'data']);
        } catch (_) {
          // No bloquea si no hay registros de materia prima
        }
      }(),
      () async {
        try {
          final res = await client.get(ApiConstants.materiasPrimas);
          _materiasPrimas = _extractList(
            res.data,
            ['data', 'materias_primas', 'materiasPrimas', 'registros'],
          );
        } catch (_) {
          _errMaterias = 'Error al cargar materias primas.';
        }
      }(),
      () async {
        try {
          final res = await client.get(ApiConstants.lotes);
          _lotes = _extractList(res.data, ['lotes', 'data']);
        } catch (_) {
          _errLotes = 'Error al cargar lotes.';
        }
      }(),
      if (isAdmin)
        () async {
          try {
            final res = await client.get(ApiConstants.ventas);
            _ventas = _extractList(res.data, ['ventas', 'data']);
          } catch (_) {
            // Silencioso si no aplica
          }
        }(),
    ]);
    if (!mounted) return;
    setState(() => _loading = false);
  }

  String _extractDioMsg(Object e, String fallback) {
    if (e is DioException && e.response?.data is Map) {
      final d = e.response!.data as Map;
      if (d['message'] != null) return d['message'].toString();
    }
    return fallback;
  }

  List<_MovimientoItem> _buildMovimientos() {
    final items = <_MovimientoItem>[];

    // 1. Entradas de Productos Terminados (por producción)
    for (final reg in _registrosProductos) {
      final prod = reg['producto'] is Map ? Map<String, dynamic>.from(reg['producto'] as Map) : <String, dynamic>{};
      final produccion = reg['produccion'] is Map ? Map<String, dynamic>.from(reg['produccion'] as Map) : <String, dynamic>{};
      final cant = _toInt(reg['cantidad']);
      if (cant <= 0) continue;
      final lote = (produccion['lote_produccion'] ?? 'Producción').toString();
      items.add(
        _MovimientoItem(
          isEntrada: true,
          categoria: 'Producto',
          titulo: (prod['nombre'] ?? 'Producto').toString(),
          subtitulo: 'Lote: $lote',
          cantidad: cant,
          fecha: (reg['fecha'] ?? '').toString(),
          ubicacion: (reg['bodega'] ?? 'Bodega Principal').toString(),
        ),
      );
    }

    // 2. Salidas de Productos Terminados (Ventas no canceladas - Admin)
    for (final v in _ventas) {
      final estado = (v['estado'] ?? '').toString();
      if (estado.toLowerCase() == 'cancelado') continue;
      final detalles = v['detalles'] is List ? v['detalles'] as List : const [];
      final fecha = (v['fecha'] ?? '').toString();
      final ventaId = v['id_venta'] ?? '';
      for (final d in detalles) {
        if (d is! Map) continue;
        final cant = _toInt(d['cantidad']);
        if (cant <= 0) continue;
        final prod = d['producto'] is Map ? Map<String, dynamic>.from(d['producto'] as Map) : <String, dynamic>{};
        items.add(
          _MovimientoItem(
            isEntrada: false,
            categoria: 'Producto',
            titulo: (prod['nombre'] ?? 'Producto #${d['id_producto'] ?? ''}').toString(),
            subtitulo: 'Venta #$ventaId • $estado',
            cantidad: cant,
            fecha: fecha,
            ubicacion: 'Despacho / POS',
          ),
        );
      }
    }

    // 3. Entradas y Salidas de Materia Prima (Lotes)
    for (final reg in _registrosMp) {
      final detalle = reg['detalle'] is Map ? Map<String, dynamic>.from(reg['detalle'] as Map) : <String, dynamic>{};
      final lote = detalle['lote'] is Map ? Map<String, dynamic>.from(detalle['lote'] as Map) : <String, dynamic>{};
      final codigoLote = (lote['codigo_lote'] ?? 'Sin lote').toString();
      final tipoEnvase = (detalle['tipo_envase'] ?? 'Insumo').toString();
      final proveedor = (detalle['proveedor'] ?? 'Proveedor').toString();
      final ingresoActual = _toInt(reg['ingreso']);
      var entradaOrig = _toInt(detalle['unidades'] ?? ingresoActual);
      if (entradaOrig < ingresoActual) entradaOrig = ingresoActual;
      final salidaCalc = entradaOrig - ingresoActual;
      final fecha = (reg['fecha'] ?? '').toString();
      final bodega = (reg['bodega'] ?? 'Bodega Principal').toString();

      if (entradaOrig > 0) {
        items.add(
          _MovimientoItem(
            isEntrada: true,
            categoria: 'Materia Prima',
            titulo: '$tipoEnvase ($codigoLote)',
            subtitulo: 'Proveedor: $proveedor',
            cantidad: entradaOrig,
            fecha: fecha,
            ubicacion: bodega,
          ),
        );
      }
      if (salidaCalc > 0) {
        items.add(
          _MovimientoItem(
            isEntrada: false,
            categoria: 'Materia Prima',
            titulo: '$tipoEnvase ($codigoLote)',
            subtitulo: 'Consumo en producción',
            cantidad: salidaCalc,
            fecha: fecha,
            ubicacion: bodega,
          ),
        );
      }
    }

    items.sort((a, b) => b.fecha.compareTo(a.fecha));
    return items;
  }

  Future<void> _showCrearMateriaDialog() async {
    final nombreCtrl = TextEditingController();
    final unidadCtrl = TextEditingController(text: 'uds');
    final stockCtrl = TextEditingController(text: '0');
    final stockMinCtrl = TextEditingController(text: '10');
    final bodegaCtrl = TextEditingController(text: 'Bodega Principal');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nuevo Insumo / Materia Prima'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nombreCtrl,
                decoration: const InputDecoration(labelText: 'Nombre *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: unidadCtrl,
                decoration: const InputDecoration(labelText: 'Unidad (ej: uds, kg, lt)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: stockCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Stock inicial'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: stockMinCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Stock mínimo'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: bodegaCtrl,
                decoration: const InputDecoration(labelText: 'Bodega'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Guardar')),
        ],
      ),
    );

    if (ok != true || nombreCtrl.text.trim().isEmpty) return;

    try {
      await sl<DioClient>().post(
        ApiConstants.materiasPrimas,
        data: {
          'nombre': nombreCtrl.text.trim(),
          'unidad_medida': unidadCtrl.text.trim(),
          'stock': double.tryParse(stockCtrl.text) ?? 0,
          'stock_minimo': double.tryParse(stockMinCtrl.text) ?? 10,
          'bodega': bodegaCtrl.text.trim(),
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Insumo creado.'), backgroundColor: AppTheme.successColor),
      );
      _loadInventario();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_extractDioMsg(e, 'No se pudo crear el insumo.')),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  Future<void> _showEntradaMateriaDialog(Map<String, dynamic> mp) async {
    final cantCtrl = TextEditingController();
    final obsCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Entrada: ${mp['nombre']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: cantCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Cantidad a ingresar *'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: obsCtrl,
              decoration: const InputDecoration(labelText: 'Observación (opcional)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Registrar')),
        ],
      ),
    );

    final cantidad = double.tryParse(cantCtrl.text) ?? 0;
    if (ok != true || cantidad <= 0) return;

    try {
      await sl<DioClient>().post(
        ApiConstants.materiasPrimasEntrada,
        data: {
          'id_materia_prima': mp['id_materia_prima'],
          'cantidad': cantidad,
          'observaciones': obsCtrl.text.trim(),
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Entrada registrada.'), backgroundColor: AppTheme.successColor),
      );
      _loadInventario();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_extractDioMsg(e, 'No se pudo registrar la entrada.')),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  Future<void> _showCrearLoteDialog() async {
    final codigoCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nuevo Lote'),
        content: TextField(
          controller: codigoCtrl,
          decoration: const InputDecoration(
            labelText: 'Código del Lote *',
            hintText: 'Ej: LOTE-2026-001',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Crear')),
        ],
      ),
    );
    if (ok != true || codigoCtrl.text.trim().isEmpty) return;

    try {
      await sl<DioClient>().post(
        ApiConstants.lotes,
        data: {'codigo_lote': codigoCtrl.text.trim()},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lote creado.'), backgroundColor: AppTheme.successColor),
      );
      _loadInventario();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_extractDioMsg(e, 'No se pudo crear el lote.')),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: PanelScaffold(
        title: 'Inventario y Movimientos',
        subtitle: 'Stock, entradas, salidas, insumos y lotes',
        currentRoute: AppRouter.inventario,
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadInventario),
        ],
        body: Column(
          children: [
            Container(
              color: Colors.white,
              child: const TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelColor: AppTheme.primaryDarkColor,
                unselectedLabelColor: AppTheme.textSecondaryColor,
                tabs: [
                  Tab(text: 'Productos'),
                  Tab(text: 'Entradas / Salidas'),
                  Tab(text: 'Insumos'),
                  Tab(text: 'Lotes'),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : TabBarView(
                      children: [
                        _buildProductosList(),
                        _buildMovimientosTab(),
                        _buildMateriasList(),
                        _buildLotesList(),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductosList() {
    if (_errProductos != null) {
      return _buildErrorRetry(_errProductos!);
    }
    if (_productos.isEmpty) {
      return const Center(child: Text('No hay productos en inventario.'));
    }

    final chartItems = _productos.take(6).toList();
    final maxStock = chartItems
        .map((e) => _toInt(e['stock_disponible'] ?? e['stock']).toDouble())
        .fold<double>(10, (a, b) => a > b ? a : b);

    return RefreshIndicator(
      onRefresh: _loadInventario,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.bar_chart_rounded, color: AppTheme.primaryDarkColor, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Stock Actual por Producto',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 170,
                  child: BarChart(
                    BarChartData(
                      maxY: maxStock * 1.25,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (v) => FlLine(
                          color: AppTheme.borderColor.withValues(alpha: 0.7),
                          strokeWidth: 1,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 34,
                            getTitlesWidget: (v, meta) => SideTitleWidget(
                              axisSide: meta.axisSide,
                              child: Text(
                                '${v.toInt()}',
                                style: const TextStyle(fontSize: 10, color: AppTheme.textSecondaryColor),
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            getTitlesWidget: (v, meta) {
                              final idx = v.toInt();
                              if (idx < 0 || idx >= chartItems.length) return const SizedBox.shrink();
                              final name = (chartItems[idx]['nombre'] ?? '').toString();
                              final short = name.length > 9 ? '${name.substring(0, 8)}…' : name;
                              return SideTitleWidget(
                                axisSide: meta.axisSide,
                                child: Text(short, style: const TextStyle(fontSize: 10)),
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: List.generate(chartItems.length, (i) {
                        final st = _toInt(chartItems[i]['stock_disponible'] ?? chartItems[i]['stock']);
                        final minSt = _toInt(chartItems[i]['stock_minimo']);
                        return BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: st.toDouble(),
                              color: st <= minSt ? AppTheme.warningColor : AppTheme.primaryColor,
                              width: 18,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
                ),
              ],
            ),
          ),
          ..._productos.map((item) {
            final nombre = (item['nombre'] ?? 'Producto').toString();
            final categoria = (item['categoria'] ?? '').toString();
            final stock = item['stock_disponible'] ?? item['stock'] ?? 0;
            final stockMin = item['stock_minimo'] ?? 0;
            final bajoStock = (num.tryParse('$stock') ?? 0) <= (num.tryParse('$stockMin') ?? 0);

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: bajoStock ? AppTheme.warningColor.withValues(alpha: 0.5) : AppTheme.borderColor,
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: (bajoStock ? AppTheme.warningColor : AppTheme.primaryColor)
                        .withValues(alpha: 0.12),
                    child: Icon(
                      Icons.water_drop,
                      color: bajoStock ? AppTheme.warningColor : AppTheme.primaryDarkColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(nombre, style: const TextStyle(fontWeight: FontWeight.w800)),
                        Text(
                          '${categoria.isNotEmpty ? '$categoria • ' : ''}Mínimo: $stockMin uds',
                          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondaryColor),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '$stock uds',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: bajoStock ? AppTheme.warningColor : AppTheme.primaryDarkColor,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildMovimientosTab() {
    final todos = _buildMovimientos();
    final totalEntradasProd = todos
        .where((m) => m.isEntrada && m.categoria == 'Producto')
        .fold<int>(0, (s, m) => s + m.cantidad);
    final totalSalidasProd = todos
        .where((m) => !m.isEntrada && m.categoria == 'Producto')
        .fold<int>(0, (s, m) => s + m.cantidad);
    final totalEntradasMp = todos
        .where((m) => m.isEntrada && m.categoria == 'Materia Prima')
        .fold<int>(0, (s, m) => s + m.cantidad);
    final totalSalidasMp = todos
        .where((m) => !m.isEntrada && m.categoria == 'Materia Prima')
        .fold<int>(0, (s, m) => s + m.cantidad);

    final totalEntradas = totalEntradasProd + totalEntradasMp;
    final totalSalidas = totalSalidasProd + totalSalidasMp;

    final filtrados = todos.where((m) {
      if (_movFiltro == 'entradas') return m.isEntrada;
      if (_movFiltro == 'salidas') return !m.isEntrada;
      return true;
    }).toList();

    final maxBar = [
      totalEntradasProd,
      totalSalidasProd,
      totalEntradasMp,
      totalSalidasMp,
      10,
    ].reduce((a, b) => a > b ? a : b).toDouble();

    return RefreshIndicator(
      onRefresh: _loadInventario,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: _movKpiCard(
                  label: 'Total Entradas (+)',
                  value: '+$totalEntradas',
                  color: AppTheme.successColor,
                  icon: Icons.arrow_downward_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _movKpiCard(
                  label: 'Total Salidas (−)',
                  value: '-$totalSalidas',
                  color: AppTheme.errorColor,
                  icon: Icons.arrow_upward_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.compare_arrows_rounded, color: AppTheme.indigoColor, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Entradas vs Salidas (Unidades)',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 170,
                  child: BarChart(
                    BarChartData(
                      maxY: maxBar * 1.25,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (v) => FlLine(
                          color: AppTheme.borderColor.withValues(alpha: 0.7),
                          strokeWidth: 1,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 38,
                            getTitlesWidget: (v, meta) => SideTitleWidget(
                              axisSide: meta.axisSide,
                              child: Text(
                                '${v.toInt()}',
                                style: const TextStyle(fontSize: 10, color: AppTheme.textSecondaryColor),
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            getTitlesWidget: (v, meta) {
                              final label = v.toInt() == 0 ? 'Productos' : 'Materia Prima';
                              return SideTitleWidget(
                                axisSide: meta.axisSide,
                                child: Text(
                                  label,
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: [
                        BarChartGroupData(
                          x: 0,
                          barsSpace: 8,
                          barRods: [
                            BarChartRodData(
                              toY: totalEntradasProd.toDouble(),
                              color: AppTheme.successColor,
                              width: 22,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                            ),
                            BarChartRodData(
                              toY: totalSalidasProd.toDouble(),
                              color: AppTheme.errorColor,
                              width: 22,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                            ),
                          ],
                        ),
                        BarChartGroupData(
                          x: 1,
                          barsSpace: 8,
                          barRods: [
                            BarChartRodData(
                              toY: totalEntradasMp.toDouble(),
                              color: AppTheme.successColor,
                              width: 22,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                            ),
                            BarChartRodData(
                              toY: totalSalidasMp.toDouble(),
                              color: AppTheme.errorColor,
                              width: 22,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.circle, size: 10, color: AppTheme.successColor),
                    SizedBox(width: 4),
                    Text('Entradas (+)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                    SizedBox(width: 16),
                    Icon(Icons.circle, size: 10, color: AppTheme.errorColor),
                    SizedBox(width: 4),
                    Text('Salidas (−)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: Text('Todos (${todos.length})'),
                selected: _movFiltro == 'todos',
                onSelected: (_) => setState(() => _movFiltro = 'todos'),
              ),
              ChoiceChip(
                label: const Text('Entradas (+)'),
                selected: _movFiltro == 'entradas',
                onSelected: (_) => setState(() => _movFiltro = 'entradas'),
              ),
              ChoiceChip(
                label: const Text('Salidas (−)'),
                selected: _movFiltro == 'salidas',
                onSelected: (_) => setState(() => _movFiltro = 'salidas'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (filtrados.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'No hay movimientos registrados en esta categoría.',
                  style: TextStyle(color: AppTheme.textSecondaryColor),
                ),
              ),
            )
          else
            ...filtrados.map((m) {
              final color = m.isEntrada ? AppTheme.successColor : AppTheme.errorColor;
              final sign = m.isEntrada ? '+' : '-';
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: color.withValues(alpha: 0.28)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: color.withValues(alpha: 0.12),
                      child: Icon(
                        m.isEntrada ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                        color: color,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppTheme.textSecondaryColor.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  m.categoria,
                                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
                                ),
                              ),
                              const SizedBox(width: 6),
                              if (m.fecha.isNotEmpty)
                                Text(
                                  m.fecha,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.textSecondaryColor,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(m.titulo, style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text(
                            '${m.subtitulo} • ${m.ubicacion}',
                            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondaryColor),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$sign${m.cantidad}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _movKpiCard({
    required String label,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: color),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textSecondaryColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMateriasList() {
    if (_errMaterias != null) {
      return _buildErrorRetry(_errMaterias!);
    }
    return RefreshIndicator(
      onRefresh: _loadInventario,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ElevatedButton.icon(
            onPressed: _showCrearMateriaDialog,
            icon: const Icon(Icons.add),
            label: const Text('Nuevo Insumo / Materia Prima'),
          ),
          const SizedBox(height: 12),
          if (_materiasPrimas.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('No hay materias primas registradas.')),
            )
          else
            ..._materiasPrimas.map((item) {
              final nombre = (item['nombre'] ?? 'Insumo').toString();
              final unidad = (item['unidad_medida'] ?? 'uds').toString();
              final stock = item['stock'] ?? 0;
              final stockMin = item['stock_minimo'] ?? 0;

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppTheme.borderColor),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AppTheme.indigoColor.withValues(alpha: 0.1),
                      child: const Icon(Icons.science_outlined, color: AppTheme.indigoColor),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(nombre, style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text(
                            'Stock: $stock $unidad (Mín: $stockMin)',
                            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondaryColor),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Registrar entrada',
                      icon: const Icon(Icons.add_circle_outline, color: AppTheme.secondaryColor),
                      onPressed: () => _showEntradaMateriaDialog(item),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildLotesList() {
    if (_errLotes != null) {
      return _buildErrorRetry(_errLotes!);
    }
    return RefreshIndicator(
      onRefresh: _loadInventario,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ElevatedButton.icon(
            onPressed: _showCrearLoteDialog,
            icon: const Icon(Icons.add),
            label: const Text('Nuevo Lote'),
          ),
          const SizedBox(height: 12),
          if (_lotes.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('No hay lotes registrados.')),
            )
          else
            ..._lotes.map((lote) {
              final codigo = (lote['codigo_lote'] ?? 'Lote #${lote['id_lote'] ?? ''}').toString();
              final detallesCount = lote['detalles_count'] ?? 0;
              final usuario = (lote['usuario'] is Map ? lote['usuario']['nombres'] : null)?.toString() ?? '';

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppTheme.borderColor),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AppTheme.secondaryColor.withValues(alpha: 0.12),
                      child: const Icon(Icons.inventory_2_outlined, color: AppTheme.secondaryColor),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(codigo, style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text(
                            usuario.isNotEmpty ? 'Responsable: $usuario' : 'Lote #${lote['id_lote'] ?? ''}',
                            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondaryColor),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '$detallesCount items',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.secondaryColor,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildErrorRetry(String msg) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(msg, style: const TextStyle(color: AppTheme.errorColor)),
          const SizedBox(height: 8),
          ElevatedButton(onPressed: _loadInventario, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}
