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

class DevolucionesPage extends StatefulWidget {
  const DevolucionesPage({super.key});

  @override
  State<DevolucionesPage> createState() => _DevolucionesPageState();
}

class _DevolucionesPageState extends State<DevolucionesPage> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _solicitudes = [];
  List<Map<String, dynamic>> _balances = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  List<Map<String, dynamic>> _extractList(dynamic body, List<String> keys) {
    if (body is List) {
      return body.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    if (body is Map) {
      for (final k in keys) {
        if (body[k] is List) {
          return (body[k] as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
        }
      }
    }
    return [];
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final authState = context.read<AuthBloc>().state;
      final isCliente = authState is AuthAuthenticated && authState.user.isCliente;

      if (isCliente) {
        final response = await sl<DioClient>().get(ApiConstants.misSolicitudesDevolucion);
        if (!mounted) return;
        setState(() {
          _solicitudes = _extractList(response.data, ['solicitudes', 'data']);
          _balances = [];
          _loading = false;
        });
      } else {
        final results = await Future.wait([
          sl<DioClient>().get(ApiConstants.solicitudesDevolucion),
          sl<DioClient>().get(ApiConstants.devoluciones),
        ]);
        if (!mounted) return;
        setState(() {
          _solicitudes = _extractList(results[0].data, ['solicitudes', 'data']);
          _balances = _extractList(results[1].data, ['balances', 'historial']);
          _loading = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudieron cargar las devoluciones.';
        _loading = false;
      });
    }
  }

  Future<void> _procesarSolicitud(int id, String accion) async {
    try {
      await sl<DioClient>().post(
        ApiConstants.procesarSolicitudDevolucion(id),
        data: {'accion': accion},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Solicitud #$id $accion.'),
          backgroundColor: AppTheme.successColor,
        ),
      );
      _loadData();
    } on DioException catch (e) {
      if (!mounted) return;
      final msg = (e.response?.data is Map && e.response?.data['message'] != null)
          ? e.response!.data['message'].toString()
          : 'Error al procesar solicitud.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppTheme.errorColor),
      );
    }
  }

  Future<void> _showSolicitarDialog() async {
    final cantCtrl = TextEditingController(text: '1');
    final obsCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Solicitar Devolución de Envases'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: cantCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Cantidad de envases *'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: obsCtrl,
              decoration: const InputDecoration(labelText: 'Dirección / Observaciones'),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Enviar')),
        ],
      ),
    );

    final cantidad = int.tryParse(cantCtrl.text) ?? 0;
    if (ok != true || cantidad <= 0) return;

    try {
      await sl<DioClient>().post(
        ApiConstants.solicitudesDevolucion,
        data: {
          'cantidad': cantidad,
          'observaciones': obsCtrl.text.trim(),
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Solicitud enviada correctamente.'),
          backgroundColor: AppTheme.successColor,
        ),
      );
      _loadData();
    } on DioException catch (e) {
      if (!mounted) return;
      final msg = (e.response?.data is Map && e.response?.data['message'] != null)
          ? e.response!.data['message'].toString()
          : 'No se pudo enviar la solicitud.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppTheme.errorColor),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final isCliente = authState is AuthAuthenticated && authState.user.isCliente;

    return PanelScaffold(
      title: 'Devoluciones',
      subtitle: 'Control de envases retornables y solicitudes',
      currentRoute: AppRouter.devoluciones,
      actions: [
        IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadData),
      ],
      floatingActionButton: isCliente
          ? FloatingActionButton.extended(
              onPressed: _showSolicitarDialog,
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.recycling),
              label: const Text('Solicitar'),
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
                      ElevatedButton(onPressed: _loadData, child: const Text('Reintentar')),
                    ],
                  ),
                )
              : (_solicitudes.isEmpty && _balances.isEmpty)
                  ? const Center(child: Text('No hay devoluciones ni envases pendientes.'))
                  : RefreshIndicator(
                      onRefresh: _loadData,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                        children: [
                          if (_balances.isNotEmpty) ...[
                            const Text(
                              'Envases en Consumo por Cliente',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 8),
                            ..._balances.map((b) {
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
                                      backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
                                      child: const Icon(Icons.recycling, color: AppTheme.primaryDarkColor),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            (b['cliente'] ?? b['nombres'] ?? 'Cliente').toString(),
                                            style: const TextStyle(fontWeight: FontWeight.w800),
                                          ),
                                          Text(
                                            '${b['producto'] ?? 'Producto'} • Entregados: ${b['total_entregado'] ?? 0}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppTheme.textSecondaryColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      '${b['en_consumo'] ?? 0} pend.',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        color: AppTheme.warningColor,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                            const SizedBox(height: 12),
                          ],
                          if (_solicitudes.isNotEmpty) ...[
                            const Text(
                              'Solicitudes de Devolución',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 8),
                            ..._solicitudes.map((item) {
                              final id = (item['id_solicitud'] ?? item['id'] ?? 0) as num;
                              final estado = (item['estado'] ?? 'Pendiente').toString();
                              final color = AppTheme.getEstadoVentaColor(estado);

                              return Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: AppTheme.borderColor),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Solicitud #$id',
                                                style: const TextStyle(fontWeight: FontWeight.w800),
                                              ),
                                              Text(
                                                'Cantidad: ${item['cantidad'] ?? 1} • ${item['observaciones'] ?? item['motivo'] ?? ''}',
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: AppTheme.textSecondaryColor,
                                                ),
                                              ),
                                            ],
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
                                            style: TextStyle(
                                              color: color,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (!isCliente && estado == 'Pendiente') ...[
                                      const SizedBox(height: 10),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: ElevatedButton(
                                              onPressed: () => _procesarSolicitud(id.toInt(), 'aprobar'),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: AppTheme.secondaryColor,
                                              ),
                                              child: const Text('Aprobar'),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: OutlinedButton(
                                              onPressed: () => _procesarSolicitud(id.toInt(), 'rechazar'),
                                              child: const Text(
                                                'Rechazar',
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
                            }),
                          ],
                        ],
                      ),
                    ),
    );
  }
}
