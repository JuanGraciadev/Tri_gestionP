import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/config/app_router.dart';
import '../../../../core/config/injection_container.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/panel_scaffold.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';

class ProduccionPage extends StatefulWidget {
  const ProduccionPage({super.key});

  @override
  State<ProduccionPage> createState() => _ProduccionPageState();
}

class _ProduccionPageState extends State<ProduccionPage> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _producciones = [];
  List<Map<String, dynamic>> _productos = [];

  @override
  void initState() {
    super.initState();
    _loadProducciones();
  }

  Future<void> _loadProducciones() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await sl<DioClient>().get(ApiConstants.produccion);
      if (!mounted) return;
      final body = response.data;
      final rawList = body is List
          ? body
          : (body is Map && body['producciones'] is List)
              ? body['producciones'] as List
              : [];
      final prods = (body is Map && body['productos'] is List)
          ? (body['productos'] as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList()
          : <Map<String, dynamic>>[];

      setState(() {
        _producciones = rawList.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _productos = prods;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudieron cargar las órdenes de producción.';
        _loading = false;
      });
    }
  }

  Future<void> _accionProduccion(int id, String endpoint, String successMsg) async {
    try {
      await sl<DioClient>().post(endpoint);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(successMsg), backgroundColor: AppTheme.successColor),
      );
      _loadProducciones();
    } on DioException catch (e) {
      if (!mounted) return;
      final msg = (e.response?.data is Map && e.response?.data['message'] != null)
          ? e.response!.data['message'].toString()
          : 'No se pudo actualizar la producción.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppTheme.errorColor),
      );
    }
  }

  Future<void> _showNuevaProduccionDialog() async {
    if (_productos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No hay productos activos para producir.')),
      );
      return;
    }
    int selectedProd = (_productos.first['id_producto'] as num).toInt();
    final cantCtrl = TextEditingController(text: '10');
    final obsCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Nueva Orden de Producción'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                initialValue: selectedProd,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Producto *'),
                items: _productos.map((p) {
                  return DropdownMenuItem(
                    value: (p['id_producto'] as num).toInt(),
                    child: Text((p['nombre'] ?? '').toString(), overflow: TextOverflow.ellipsis),
                  );
                }).toList(),
                onChanged: (v) => setDialogState(() => selectedProd = v ?? selectedProd),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: cantCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Cantidad a producir *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: obsCtrl,
                decoration: const InputDecoration(labelText: 'Observaciones (opcional)'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Iniciar')),
          ],
        ),
      ),
    );

    final cantidad = int.tryParse(cantCtrl.text) ?? 0;
    if (ok != true || cantidad <= 0) return;

    try {
      await sl<DioClient>().post(
        ApiConstants.produccion,
        data: {
          'id_producto': selectedProd,
          'cantidad_producida': cantidad,
          'modalidad': 'unidad',
          if (obsCtrl.text.trim().isNotEmpty) 'observaciones': obsCtrl.text.trim(),
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Producción iniciada correctamente.'),
          backgroundColor: AppTheme.successColor,
        ),
      );
      _loadProducciones();
    } on DioException catch (e) {
      if (!mounted) return;
      final msg = (e.response?.data is Map && e.response?.data['message'] != null)
          ? e.response!.data['message'].toString()
          : 'Error al iniciar producción.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppTheme.errorColor),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final isTrabajador = authState is AuthAuthenticated && authState.user.isTrabajador;

    return PanelScaffold(
      title: 'Producción',
      subtitle: 'Órdenes de purificación y envasado',
      currentRoute: AppRouter.produccion,
      actions: [
        IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadProducciones),
      ],
      floatingActionButton: isTrabajador
          ? FloatingActionButton.extended(
              onPressed: _showNuevaProduccionDialog,
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Nueva Orden'),
            )
          : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, style: const TextStyle(color: AppTheme.errorColor)),
                      const SizedBox(height: 8),
                      ElevatedButton(onPressed: _loadProducciones, child: const Text('Reintentar')),
                    ],
                  ),
                )
              : _producciones.isEmpty
                  ? const Center(child: Text('No hay órdenes de producción registradas.'))
                  : RefreshIndicator(
                      onRefresh: _loadProducciones,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                        itemCount: _producciones.length,
                        itemBuilder: (context, index) {
                          final p = _producciones[index];
                          final id = (p['id_produccion'] as num?)?.toInt() ?? 0;
                          final estado = (p['estado'] ?? 'En Proceso').toString();
                          final prodNombre = (p['producto'] is Map ? p['producto']['nombre'] : null)
                                  ?.toString() ??
                              'Producto #${p['id_producto'] ?? ''}';
                          final cantidad = p['cantidad_producida'] ?? p['cantidad'] ?? 0;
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
                                        '#$id • $prodNombre',
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                        ),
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
                                  'Cantidad: $cantidad uds • Fecha: ${p['fecha_inicio'] ?? p['created_at'] ?? '-'}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondaryColor,
                                  ),
                                ),
                                if (isTrabajador && estado == 'En Proceso') ...[
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          onPressed: () => _accionProduccion(
                                            id,
                                            ApiConstants.produccionFinalizar(id),
                                            'Producción #$id finalizada.',
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppTheme.secondaryColor,
                                          ),
                                          icon: const Icon(Icons.check, size: 16),
                                          label: const Text('Finalizar'),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          onPressed: () => _accionProduccion(
                                            id,
                                            ApiConstants.produccionCancelar(id),
                                            'Producción #$id cancelada.',
                                          ),
                                          icon: const Icon(Icons.close, size: 16, color: AppTheme.errorColor),
                                          label: const Text(
                                            'Cancelar',
                                            style: TextStyle(color: AppTheme.errorColor),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
