import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../../../core/config/app_router.dart';
import '../../../../core/config/injection_container.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/factura_pos_dialog.dart';
import '../../../../core/widgets/panel_scaffold.dart';

class VentasPage extends StatefulWidget {
  const VentasPage({super.key});

  @override
  State<VentasPage> createState() => _VentasPageState();
}

class _VentasPageState extends State<VentasPage> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _ventas = [];

  @override
  void initState() {
    super.initState();
    _loadVentas();
  }

  Future<void> _loadVentas() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await sl<DioClient>().get(ApiConstants.ventas);
      if (!mounted) return;
      final body = response.data as Map? ?? {};
      final raw = body['ventas'];
      final list = raw is Map && raw['data'] is List
          ? raw['data'] as List
          : (raw is List ? raw : []);
      setState(() {
        _ventas = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudieron cargar las ventas.';
        _loading = false;
      });
    }
  }

  Future<void> _cambiarEstado(int idVenta, String estado) async {
    try {
      await sl<DioClient>().patch(
        ApiConstants.ventaCambiarEstado(idVenta),
        data: {'estado': estado},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Estado actualizado a $estado'), backgroundColor: AppTheme.successColor),
      );
      _loadVentas();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error al actualizar estado'), backgroundColor: AppTheme.errorColor),
      );
    }
  }

  Future<void> _cambiarEstadoPago(int idVenta, String estadoPago) async {
    try {
      await sl<DioClient>().patch(
        ApiConstants.ventaCambiarEstadoPago(idVenta),
        data: {'estado_pago': estadoPago},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Pago actualizado a $estadoPago'), backgroundColor: AppTheme.successColor),
      );
      _loadVentas();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error al actualizar pago'), backgroundColor: AppTheme.errorColor),
      );
    }
  }

  Future<void> _showPosDialog() async {
    List<Map<String, dynamic>> usuarios = [];
    List<Map<String, dynamic>> productos = [];
    try {
      final res = await Future.wait([
        sl<DioClient>().get(ApiConstants.adminUsuarios),
        sl<DioClient>().get(ApiConstants.catalogo),
      ]);
      usuarios = ((res[0].data as Map?)?['usuarios'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      productos = ((res[1].data as Map?)?['productos'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudieron cargar clientes/productos para POS.'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    if (!mounted || usuarios.isEmpty || productos.isEmpty) return;

    int selectedCliente = (usuarios.first['id_usuario'] as num).toInt();
    int selectedProducto = (productos.first['id_producto'] as num).toInt();
    String metodoPago = 'Efectivo';
    final cantCtrl = TextEditingController(text: '1');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Nueva Venta POS'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: selectedCliente,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Cliente *'),
                  items: usuarios.map((u) {
                    return DropdownMenuItem(
                      value: (u['id_usuario'] as num).toInt(),
                      child: Text((u['nombres'] ?? '').toString(), overflow: TextOverflow.ellipsis),
                    );
                  }).toList(),
                  onChanged: (v) => setDialogState(() => selectedCliente = v ?? selectedCliente),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  initialValue: selectedProducto,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Producto *'),
                  items: productos.map((p) {
                    return DropdownMenuItem(
                      value: (p['id_producto'] as num).toInt(),
                      child: Text(
                        '${p['nombre']} (\$${p['precio']})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (v) => setDialogState(() => selectedProducto = v ?? selectedProducto),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: cantCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Cantidad *'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: metodoPago,
                  decoration: const InputDecoration(labelText: 'Método de pago'),
                  items: const [
                    DropdownMenuItem(value: 'Efectivo', child: Text('Efectivo')),
                    DropdownMenuItem(value: 'Transferencia', child: Text('Transferencia')),
                    DropdownMenuItem(value: 'Tarjeta', child: Text('Tarjeta')),
                  ],
                  onChanged: (v) => setDialogState(() => metodoPago = v ?? 'Efectivo'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Registrar Venta')),
          ],
        ),
      ),
    );

    final cantidad = int.tryParse(cantCtrl.text) ?? 0;
    if (ok != true || cantidad <= 0) return;

    try {
      final response = await sl<DioClient>().post(
        ApiConstants.ventasPOS,
        data: {
          'id_cliente': selectedCliente,
          'metodo_pago': metodoPago,
          'items': [
            {'id_producto': selectedProducto, 'cantidad': cantidad},
          ],
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Venta POS registrada.'), backgroundColor: AppTheme.successColor),
      );
      _loadVentas();
      final ventaId = (response.data is Map && response.data['venta'] is Map)
          ? (response.data['venta']['id'] ?? response.data['venta']['id_venta'])
          : null;
      if (ventaId is num) {
        FacturaPosDialog.show(context, ventaId.toInt());
      }
    } on DioException catch (e) {
      if (!mounted) return;
      final msg = (e.response?.data is Map && e.response?.data['message'] != null)
          ? e.response!.data['message'].toString()
          : 'Error al registrar venta POS.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppTheme.errorColor),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PanelScaffold(
      title: 'Ventas y POS',
      subtitle: 'Control de pedidos, pagos y punto de venta',
      currentRoute: AppRouter.ventas,
      actions: [
        IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadVentas),
      ],
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showPosDialog,
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.point_of_sale),
        label: const Text('Venta POS'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, style: const TextStyle(color: AppTheme.errorColor)),
                      const SizedBox(height: 8),
                      ElevatedButton(onPressed: _loadVentas, child: const Text('Reintentar')),
                    ],
                  ),
                )
              : _ventas.isEmpty
                  ? const Center(child: Text('No hay ventas registradas.'))
                  : RefreshIndicator(
                      onRefresh: _loadVentas,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                        itemCount: _ventas.length,
                        itemBuilder: (context, index) {
                          final v = _ventas[index];
                          final id = (v['id_venta'] as num).toInt();
                          final estado = (v['estado'] ?? 'Pendiente').toString();
                          final pago = (v['estado_pago'] ?? 'Pendiente').toString();
                          final cliente = (v['cliente'] is Map && v['cliente']['usuario'] is Map)
                              ? v['cliente']['usuario']['nombres'].toString()
                              : 'Cliente';
                          final color = AppTheme.getEstadoVentaColor(estado);

                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppTheme.borderColor),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Venta #$id • $cliente',
                                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: color.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        estado,
                                        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w800),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Total: \$${v['total'] ?? 0} • Pago: $pago (${v['metodo_pago'] ?? 'Efectivo'})',
                                        style: const TextStyle(color: AppTheme.textSecondaryColor, fontSize: 13),
                                      ),
                                    ),
                                    TextButton.icon(
                                      onPressed: () => FacturaPosDialog.show(context, id),
                                      icon: const Icon(Icons.receipt_long_outlined, size: 16),
                                      label: const Text('Ticket POS'),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: ['Pendiente', 'En Camino', 'Entregado', 'Cancelado'].map((est) {
                                    return ChoiceChip(
                                      label: Text(est, style: const TextStyle(fontSize: 11)),
                                      selected: estado == est,
                                      onSelected: estado == est ? null : (_) => _cambiarEstado(id, est),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  children: ['Pendiente', 'Confirmado', 'Rechazado'].map((ep) {
                                    return ActionChip(
                                      label: Text('Pago: $ep', style: const TextStyle(fontSize: 11)),
                                      backgroundColor: pago == ep
                                          ? AppTheme.secondaryColor.withValues(alpha: 0.14)
                                          : null,
                                      onPressed: pago == ep ? null : () => _cambiarEstadoPago(id, ep),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
