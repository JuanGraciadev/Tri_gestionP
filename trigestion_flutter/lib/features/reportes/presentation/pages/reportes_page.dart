import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../../core/config/app_router.dart';
import '../../../../core/config/injection_container.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/panel_scaffold.dart';

class ReportesPage extends StatefulWidget {
  const ReportesPage({super.key});

  @override
  State<ReportesPage> createState() => _ReportesPageState();
}

class _ReportesPageState extends State<ReportesPage> {
  bool _loading = true;
  String? _error;
  String _filtro = '30dias';
  DateTime? _fechaInicio;
  DateTime? _fechaFin;
  Map<String, dynamic> _data = {};

  static const _filtros = {
    'hoy': 'Hoy',
    'ayer': 'Ayer',
    '7dias': '7 días',
    '30dias': '30 días',
    'este_mes': 'Este mes',
    'mes_anterior': 'Mes anterior',
    'este_ano': 'Este año',
    'personalizado': 'Personalizado',
  };

  static const _palette = [
    Color(0xFF4F46E5),
    Color(0xFF0EA5E9),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFFEF4444),
    Color(0xFF8B5CF6),
    Color(0xFF14B8A6),
    Color(0xFFF97316),
  ];

  @override
  void initState() {
    super.initState();
    _loadReportes();
  }

  String _formatYmd(DateTime d) {
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2023),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: _fechaInicio != null && _fechaFin != null
          ? DateTimeRange(start: _fechaInicio!, end: _fechaFin!)
          : DateTimeRange(start: now.subtract(const Duration(days: 29)), end: now),
    );
    if (picked != null && mounted) {
      setState(() {
        _filtro = 'personalizado';
        _fechaInicio = picked.start;
        _fechaFin = picked.end;
      });
      _loadReportes();
    }
  }

  Future<void> _loadReportes() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final params = <String, dynamic>{'filtro': _filtro};
      if (_filtro == 'personalizado' && _fechaInicio != null && _fechaFin != null) {
        params['fecha_inicio'] = _formatYmd(_fechaInicio!);
        params['fecha_fin'] = _formatYmd(_fechaFin!);
      }
      final response = await sl<DioClient>().get(
        ApiConstants.reportes,
        queryParameters: params,
      );
      if (!mounted) return;
      final body = response.data is Map
          ? Map<String, dynamic>.from(response.data as Map)
          : <String, dynamic>{};
      setState(() {
        _data = body;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudieron cargar los reportes.';
        _loading = false;
      });
    }
  }

  List<Map<String, dynamic>> _asList(dynamic val) {
    if (val is List) {
      return val.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return [];
  }

  Map<String, dynamic> _asMap(dynamic val) {
    if (val is Map) {
      return Map<String, dynamic>.from(val);
    }
    return {};
  }

  double _toDouble(dynamic val) {
    if (val is num) return val.toDouble();
    return double.tryParse('${val ?? 0}') ?? 0.0;
  }

  int _toInt(dynamic val) {
    if (val is num) return val.toInt();
    return int.tryParse('${val ?? 0}') ?? 0;
  }

  String _formatMoney(num value) {
    return value.toStringAsFixed(2);
  }

  Color _parseHexColor(String hex, {Color fallback = AppTheme.indigoColor}) {
    final clean = hex.replaceAll('#', '').trim();
    if (clean.length == 6) {
      final parsed = int.tryParse('FF$clean', radix: 16);
      if (parsed != null) return Color(parsed);
    }
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    final kpis = _asMap(_data['kpis']);
    final rango = _asMap(_data['rango']);
    final ventasDia = _asMap(_data['ventas_por_dia']);
    final ventasEstadoMap = _asMap(_data['ventas_por_estado']);
    final ventasPago = _asList(_data['ventas_por_metodo_pago']);
    final topProductos = _asList(_data['top_productos']);
    final ventasCategoria = _asList(_data['ventas_por_categoria']);
    final estadoInvList = _asList(_data['estado_inventario']);
    final dispCategoria = _asList(_data['disponibilidad_categoria']);
    final produccionList = _asList(_data['produccion']);

    return PanelScaffold(
      title: 'Reportes Generales',
      subtitle: rango.isNotEmpty
          ? 'Periodo: ${rango['inicio'] ?? ''} al ${rango['fin'] ?? ''}'
          : 'Inteligencia de negocio y métricas',
      currentRoute: AppRouter.reportes,
      actions: [
        IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadReportes),
      ],
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _filtros.entries.map((entry) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(entry.value),
                      selected: _filtro == entry.key,
                      onSelected: (_) {
                        if (entry.key == 'personalizado') {
                          _pickCustomRange();
                        } else {
                          setState(() => _filtro = entry.key);
                          _loadReportes();
                        }
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_error!, style: const TextStyle(color: AppTheme.errorColor)),
                            const SizedBox(height: 8),
                            ElevatedButton(onPressed: _loadReportes, child: const Text('Reintentar')),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadReportes,
                        child: ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            if (kpis.isNotEmpty) _buildKpisGrid(kpis),
                            const SizedBox(height: 18),
                            _buildChartCard(
                              title: 'Evolución de Ventas e Ingresos',
                              icon: Icons.show_chart_rounded,
                              iconColor: AppTheme.indigoColor,
                              child: _buildVentasPorDiaChart(ventasDia),
                            ),
                            const SizedBox(height: 16),
                            _buildChartCard(
                              title: 'Pedidos por Estado',
                              icon: Icons.pie_chart_rounded,
                              iconColor: AppTheme.successColor,
                              child: _buildVentasPorEstadoChart(ventasEstadoMap),
                            ),
                            const SizedBox(height: 16),
                            _buildChartCard(
                              title: 'Ventas por Categoría',
                              icon: Icons.category_rounded,
                              iconColor: AppTheme.primaryColor,
                              child: _buildVentasCategoriaChart(ventasCategoria),
                            ),
                            const SizedBox(height: 16),
                            _buildChartCard(
                              title: 'Top Productos Más Vendidos',
                              icon: Icons.emoji_events_rounded,
                              iconColor: AppTheme.warningColor,
                              child: _buildTopProductosChart(topProductos),
                            ),
                            if (topProductos.isNotEmpty) ...[
                              const SizedBox(height: 18),
                              _sectionTitle('Ranking: Productos Más Vendidos'),
                              ...topProductos.asMap().entries.map((entry) {
                                final idx = entry.key;
                                final p = entry.value;
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: AppTheme.borderColor),
                                  ),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 16,
                                        backgroundColor: AppTheme.indigoColor.withValues(alpha: 0.1),
                                        child: Text(
                                          '#${idx + 1}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w900,
                                            color: AppTheme.indigoColor,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              (p['nombre'] ?? 'Producto').toString(),
                                              style: const TextStyle(fontWeight: FontWeight.w800),
                                            ),
                                            Text(
                                              'Precio: \$${_formatMoney(_toDouble(p['precio']))} • ${_toInt(p['total_unidades'])} uds',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: AppTheme.textSecondaryColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        '\$${_formatMoney(_toDouble(p['total_ingresos']))}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          color: AppTheme.successColor,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                            if (ventasPago.isNotEmpty) ...[
                              const SizedBox(height: 18),
                              _sectionTitle('Ventas por Método de Pago'),
                              ...ventasPago.map((item) {
                                final metodo = (item['metodo'] ?? item['metodo_pago'] ?? 'Efectivo').toString();
                                final cant = _toInt(item['cantidad']);
                                final total = _toDouble(item['total']);
                                return _kvCard(
                                  metodo,
                                  '$cant pedidos • \$${_formatMoney(total)}',
                                );
                              }),
                            ],
                            if (estadoInvList.isNotEmpty) ...[
                              const SizedBox(height: 18),
                              _buildInventarioEstadoSection(kpis, estadoInvList),
                            ],
                            if (dispCategoria.isNotEmpty) ...[
                              const SizedBox(height: 18),
                              _sectionTitle('Disponibilidad por Categoría'),
                              ...dispCategoria.map((disp) {
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: AppTheme.borderColor),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            (disp['categoria'] ?? 'General').toString(),
                                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                                          ),
                                          Text(
                                            'Stock: ${_toInt(disp['stock_total'])} uds',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w900,
                                              color: AppTheme.primaryDarkColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: [
                                          _miniBadge('Productos: ${_toInt(disp['total_productos'])}', AppTheme.textSecondaryColor),
                                          _miniBadge('Normal: ${_toInt(disp['disponibles'])}', AppTheme.successColor),
                                          _miniBadge('Bajo: ${_toInt(disp['bajo_stock'])}', AppTheme.warningColor),
                                          _miniBadge('Agotado: ${_toInt(disp['agotados'])}', AppTheme.errorColor),
                                        ],
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                            if (produccionList.isNotEmpty) ...[
                              const SizedBox(height: 18),
                              _sectionTitle('Resumen de Producción'),
                              ...produccionList.take(8).map((p) {
                                final estado = (p['estado'] ?? '').toString();
                                final color = estado == 'Finalizado'
                                    ? AppTheme.successColor
                                    : estado == 'Cancelado'
                                        ? AppTheme.errorColor
                                        : AppTheme.primaryColor;
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: AppTheme.borderColor),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              (p['producto_nombre'] ?? 'Producto').toString(),
                                              style: const TextStyle(fontWeight: FontWeight.w800),
                                            ),
                                            Text(
                                              'Operario: ${p['usuario'] ?? 'N/A'} • ${_toInt(p['cantidad'])} uds',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: AppTheme.textSecondaryColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      _miniBadge(estado, color),
                                    ],
                                  ),
                                );
                              }),
                            ],
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildKpisGrid(Map<String, dynamic> kpis) {
    final ingresos = _toDouble(kpis['ingresos_totales']);
    final ventasValidas = _toInt(kpis['ventas_validas']);
    final ticketPromedio = _toDouble(kpis['ticket_promedio']);
    final productosVendidos = _toInt(kpis['productos_vendidos']);
    final devoluciones = _asMap(kpis['devoluciones']);
    final enConsumo = _toInt(devoluciones['en_consumo']);
    final devueltos = _toInt(devoluciones['devueltos']);

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.25,
      children: [
        _kpiCard(
          title: 'Ingresos Totales',
          value: '\$${_formatMoney(ingresos)}',
          subtitle: 'Confirmado sin cancelaciones',
          icon: Icons.account_balance_wallet_rounded,
          color: AppTheme.successColor,
        ),
        _kpiCard(
          title: 'Ventas Procesadas',
          value: '$ventasValidas',
          subtitle: 'Ticket prom: \$${_formatMoney(ticketPromedio)}',
          icon: Icons.receipt_long_rounded,
          color: AppTheme.indigoColor,
        ),
        _kpiCard(
          title: 'Productos Despachados',
          value: '$productosVendidos',
          subtitle: 'Unidades comercializadas',
          icon: Icons.inventory_2_rounded,
          color: AppTheme.primaryColor,
        ),
        _kpiCard(
          title: 'Envases en Consumo',
          value: '$enConsumo',
          subtitle: 'Devueltos a bodega: $devueltos',
          icon: Icons.recycling_rounded,
          color: AppTheme.warningColor,
        ),
      ],
    );
  }

  Widget _kpiCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              Flexible(
                child: Text(
                  title,
                  textAlign: TextAlign.right,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textSecondaryColor,
                  ),
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.textPrimaryColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10,
                  color: AppTheme.textSecondaryColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChartCard({
    required String title,
    required IconData icon,
    required Color iconColor,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.textPrimaryColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _emptyChartPlaceholder(String message, IconData icon) {
    return SizedBox(
      height: 150,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 36, color: AppTheme.textSecondaryColor.withValues(alpha: 0.4)),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.textSecondaryColor, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVentasPorDiaChart(Map<String, dynamic> ventasDia) {
    final labels = (ventasDia['labels'] is List)
        ? (ventasDia['labels'] as List).map((e) => e.toString()).toList()
        : <String>[];
    final ingresos = (ventasDia['ingresos'] is List)
        ? (ventasDia['ingresos'] as List).map(_toDouble).toList()
        : <double>[];
    final cantidades = (ventasDia['cantidades'] is List)
        ? (ventasDia['cantidades'] as List).map(_toInt).toList()
        : <int>[];

    if (labels.isEmpty || ingresos.isEmpty) {
      return _emptyChartPlaceholder(
        'No existen ventas registradas para el período seleccionado.',
        Icons.area_chart_rounded,
      );
    }

    final maxY = ingresos.reduce((a, b) => a > b ? a : b);
    final safeMaxY = maxY <= 0 ? 100.0 : maxY * 1.2;
    final spots = List.generate(
      ingresos.length,
      (i) => FlSpot(i.toDouble(), ingresos[i]),
    );
    final step = labels.length > 6 ? (labels.length / 5).ceil() : 1;

    return Column(
      children: [
        SizedBox(
          height: 210,
          child: LineChart(
            LineChartData(
              minY: 0,
              maxY: safeMaxY,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                getDrawingHorizontalLine: (value) => FlLine(
                  color: AppTheme.borderColor.withValues(alpha: 0.7),
                  strokeWidth: 1,
                ),
              ),
              borderData: FlBorderData(show: false),
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipItems: (touchedSpots) {
                    return touchedSpots.map((spot) {
                      final idx = spot.x.toInt();
                      final lbl = idx >= 0 && idx < labels.length ? labels[idx] : '';
                      final cant = idx >= 0 && idx < cantidades.length ? cantidades[idx] : 0;
                      return LineTooltipItem(
                        '$lbl\n\$${_formatMoney(spot.y)}\n$cant pedidos',
                        const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      );
                    }).toList();
                  },
                ),
              ),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 48,
                    getTitlesWidget: (value, meta) {
                      return SideTitleWidget(
                        axisSide: meta.axisSide,
                        child: Text(
                          '\$${value.toInt()}',
                          style: const TextStyle(fontSize: 10, color: AppTheme.textSecondaryColor),
                        ),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    interval: 1,
                    reservedSize: 28,
                    getTitlesWidget: (value, meta) {
                      final idx = value.toInt();
                      if (idx < 0 || idx >= labels.length || idx % step != 0) {
                        return const SizedBox.shrink();
                      }
                      return SideTitleWidget(
                        axisSide: meta.axisSide,
                        child: Text(
                          labels[idx],
                          style: const TextStyle(fontSize: 10, color: AppTheme.textSecondaryColor),
                        ),
                      );
                    },
                  ),
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  preventCurveOverShooting: true,
                  color: AppTheme.indigoColor,
                  barWidth: 3,
                  dotData: FlDotData(show: spots.length <= 15),
                  belowBarData: BarAreaData(
                    show: true,
                    color: AppTheme.indigoColor.withValues(alpha: 0.14),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVentasPorEstadoChart(Map<String, dynamic> ventasEstadoMap) {
    final labels = (ventasEstadoMap['labels'] is List)
        ? (ventasEstadoMap['labels'] as List).map((e) => e.toString()).toList()
        : <String>[];
    final data = (ventasEstadoMap['data'] is List)
        ? (ventasEstadoMap['data'] as List).map(_toDouble).toList()
        : <double>[];
    final colorsRaw = (ventasEstadoMap['colors'] is List)
        ? (ventasEstadoMap['colors'] as List).map((e) => e.toString()).toList()
        : <String>[];
    final rows = _asList(ventasEstadoMap['rows']);

    if (labels.isEmpty || data.isEmpty) {
      return _emptyChartPlaceholder(
        'No existen pedidos para el período seleccionado.',
        Icons.pie_chart_outline_rounded,
      );
    }

    final total = data.fold<double>(0, (sum, v) => sum + v);

    return Column(
      children: [
        SizedBox(
          height: 190,
          child: PieChart(
            PieChartData(
              sectionsSpace: 3,
              centerSpaceRadius: 40,
              sections: List.generate(labels.length, (i) {
                final val = data[i];
                final pct = total > 0 ? (val / total * 100).round() : 0;
                final col = i < colorsRaw.length
                    ? _parseHexColor(colorsRaw[i], fallback: _palette[i % _palette.length])
                    : _palette[i % _palette.length];
                return PieChartSectionData(
                  value: val,
                  color: col,
                  radius: 48,
                  title: '$pct%',
                  titleStyle: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                );
              }),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: List.generate(labels.length, (i) {
            final col = i < colorsRaw.length
                ? _parseHexColor(colorsRaw[i], fallback: _palette[i % _palette.length])
                : _palette[i % _palette.length];
            final row = i < rows.length ? rows[i] : <String, dynamic>{};
            final monto = _toDouble(row['total']);
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(color: col, shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
                Text(
                  '${labels[i]} (${data[i].toInt()}${monto > 0 ? ' • \$${_formatMoney(monto)}' : ''})',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ],
            );
          }),
        ),
      ],
    );
  }

  Widget _buildVentasCategoriaChart(List<Map<String, dynamic>> categorias) {
    if (categorias.isEmpty) {
      return _emptyChartPlaceholder(
        'No existen datos de categorías para el período seleccionado.',
        Icons.folder_open_rounded,
      );
    }

    final items = categorias.take(6).toList();
    final maxY = items
        .map((e) => _toDouble(e['total_ingresos']))
        .reduce((a, b) => a > b ? a : b);
    final safeMaxY = maxY <= 0 ? 100.0 : maxY * 1.2;

    return Column(
      children: [
        SizedBox(
          height: 200,
          child: BarChart(
            BarChartData(
              maxY: safeMaxY,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                getDrawingHorizontalLine: (value) => FlLine(
                  color: AppTheme.borderColor.withValues(alpha: 0.7),
                  strokeWidth: 1,
                ),
              ),
              borderData: FlBorderData(show: false),
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    final item = items[group.x];
                    return BarTooltipItem(
                      '${item['categoria_nombre']}\n\$${_formatMoney(rod.toY)}\n${_toInt(item['total_unidades'])} uds',
                      const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11),
                    );
                  },
                ),
              ),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 48,
                    getTitlesWidget: (value, meta) => SideTitleWidget(
                      axisSide: meta.axisSide,
                      child: Text(
                        '\$${value.toInt()}',
                        style: const TextStyle(fontSize: 10, color: AppTheme.textSecondaryColor),
                      ),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 32,
                    getTitlesWidget: (value, meta) {
                      final idx = value.toInt();
                      if (idx < 0 || idx >= items.length) return const SizedBox.shrink();
                      final name = (items[idx]['categoria_nombre'] ?? '').toString();
                      final shortName = name.length > 10 ? '${name.substring(0, 9)}…' : name;
                      return SideTitleWidget(
                        axisSide: meta.axisSide,
                        child: Text(
                          shortName,
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
                        ),
                      );
                    },
                  ),
                ),
              ),
              barGroups: List.generate(items.length, (i) {
                return BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: _toDouble(items[i]['total_ingresos']),
                      color: _palette[i % _palette.length],
                      width: 20,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTopProductosChart(List<Map<String, dynamic>> topProductos) {
    if (topProductos.isEmpty) {
      return _emptyChartPlaceholder(
        'No existen ventas de productos en este período.',
        Icons.emoji_events_outlined,
      );
    }

    final items = topProductos.take(6).toList();
    final maxY = items
        .map((e) => _toDouble(e['total_unidades']))
        .reduce((a, b) => a > b ? a : b);
    final safeMaxY = maxY <= 0 ? 10.0 : maxY * 1.25;

    return SizedBox(
      height: 200,
      child: BarChart(
        BarChartData(
          maxY: safeMaxY,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (value) => FlLine(
              color: AppTheme.borderColor.withValues(alpha: 0.7),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final item = items[group.x];
                return BarTooltipItem(
                  '${item['nombre']}\n${rod.toY.toInt()} uds\n\$${_formatMoney(_toDouble(item['total_ingresos']))}',
                  const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 36,
                getTitlesWidget: (value, meta) => SideTitleWidget(
                  axisSide: meta.axisSide,
                  child: Text(
                    '${value.toInt()}',
                    style: const TextStyle(fontSize: 10, color: AppTheme.textSecondaryColor),
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= items.length) return const SizedBox.shrink();
                  final name = (items[idx]['nombre'] ?? '').toString();
                  final shortName = name.length > 9 ? '${name.substring(0, 8)}…' : name;
                  return SideTitleWidget(
                    axisSide: meta.axisSide,
                    child: Text(
                      shortName,
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: List.generate(items.length, (i) {
            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: _toDouble(items[i]['total_unidades']),
                  color: AppTheme.primaryColor,
                  width: 20,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _buildInventarioEstadoSection(
    Map<String, dynamic> kpis,
    List<Map<String, dynamic>> estadoInvList,
  ) {
    final invKpi = _asMap(kpis['inventario']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Estado Actual del Inventario'),
        if (invKpi.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _miniBadge('Disponibles: ${_toInt(invKpi['disponibles'])}', AppTheme.successColor),
                _miniBadge('Bajo Stock: ${_toInt(invKpi['bajo_stock'])}', AppTheme.warningColor),
                _miniBadge('Agotados: ${_toInt(invKpi['agotados'])}', AppTheme.errorColor),
              ],
            ),
          ),
        ...estadoInvList.map((inv) {
          final estado = (inv['estado'] ?? 'Normal').toString();
          final color = estado == 'Normal'
              ? AppTheme.successColor
              : estado == 'Bajo Stock'
                  ? AppTheme.warningColor
                  : AppTheme.errorColor;
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (inv['nombre'] ?? 'Producto').toString(),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        '${inv['categoria'] ?? 'General'} • \$${_formatMoney(_toDouble(inv['precio']))}',
                        style: const TextStyle(fontSize: 12, color: AppTheme.textSecondaryColor),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${_toInt(inv['stock'])} uds',
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    _miniBadge(estado, color),
                  ],
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _miniBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
      ),
    );
  }

  Widget _kvCard(String keyLabel, String value, {Color valueColor = AppTheme.primaryDarkColor}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              keyLabel.replaceAll('_', ' ').toUpperCase(),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.textSecondaryColor,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}
