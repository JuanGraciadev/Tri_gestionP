import 'package:flutter/material.dart';
import '../../../../core/config/app_router.dart';
import '../../../../core/config/injection_container.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/factura_pos_dialog.dart';
import '../../../../core/widgets/panel_scaffold.dart';

class MisComprasPage extends StatefulWidget {
  const MisComprasPage({super.key});

  @override
  State<MisComprasPage> createState() => _MisComprasPageState();
}

class _MisComprasPageState extends State<MisComprasPage> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _compras = [];

  @override
  void initState() {
    super.initState();
    _loadCompras();
  }

  Future<void> _loadCompras() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await sl<DioClient>().get(ApiConstants.misCompras);
      if (!mounted) return;
      final body = response.data as Map? ?? {};
      final list = (body['compras'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      setState(() {
        _compras = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudo cargar tu historial de compras.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PanelScaffold(
      title: 'Mis Compras',
      subtitle: 'Historial y seguimiento de pedidos',
      currentRoute: AppRouter.misCompras,
      actions: [
        IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadCompras),
      ],
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, style: const TextStyle(color: AppTheme.errorColor)),
                      const SizedBox(height: 8),
                      ElevatedButton(onPressed: _loadCompras, child: const Text('Reintentar')),
                    ],
                  ),
                )
              : _compras.isEmpty
                  ? const Center(child: Text('Aún no has realizado compras.'))
                  : RefreshIndicator(
                      onRefresh: _loadCompras,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _compras.length,
                        itemBuilder: (context, index) {
                          final c = _compras[index];
                          final idVenta = (c['id_venta'] as num).toInt();
                          final estado = (c['estado'] ?? 'Pendiente').toString();
                          final estadoPago = (c['estado_pago'] ?? 'Pendiente').toString();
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
                                    Text(
                                      'Pedido #$idVenta',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: color.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        estado,
                                        style: TextStyle(
                                          color: color,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Fecha: ${c['fecha'] ?? '-'} • Pago: $estadoPago',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondaryColor,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Total: \$${c['total'] ?? 0}',
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w900,
                                        color: AppTheme.primaryDarkColor,
                                      ),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: () => FacturaPosDialog.show(context, idVenta),
                                      icon: const Icon(Icons.receipt_outlined, size: 16),
                                      label: const Text('Ticket POS'),
                                    ),
                                  ],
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
