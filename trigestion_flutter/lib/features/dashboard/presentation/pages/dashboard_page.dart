import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_router.dart';
import '../../../../core/config/injection_container.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/panel_scaffold.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _data = {};

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await sl<DioClient>().get(ApiConstants.dashboard);
      if (!mounted) return;
      final body = response.data;
      setState(() {
        _data = (body is Map && body['data'] is Map)
            ? Map<String, dynamic>.from(body['data'] as Map)
            : {};
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudo cargar el resumen del dashboard.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        if (state is! AuthAuthenticated) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = state.user;
        final title = user.isAdmin
            ? 'Panel de Administración'
            : user.isTrabajador
                ? 'Panel de Producción'
                : 'Mi Dashboard';

        return PanelScaffold(
          title: title,
          subtitle: 'TRIGESTION • ${user.roleName}',
          currentRoute: AppRouter.dashboard,
          actions: [
            IconButton(
              tooltip: 'Actualizar',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _loadDashboard,
            ),
          ],
          body: RefreshIndicator(
            onRefresh: _loadDashboard,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildHeroBanner(context, user),
                const SizedBox(height: 18),
                if (_error != null) _buildErrorBanner(),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else ...[
                  _buildKpiGrid(context, user),
                  const SizedBox(height: 20),
                  _buildQuickActions(context, user),
                  const SizedBox(height: 20),
                  _buildRecentSection(context, user),
                ],
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeroBanner(BuildContext context, UserEntity user) {
    final firstName = user.nombres.trim().split(' ').first;
    final gradient = user.isAdmin
        ? AppTheme.adminGradient
        : user.isTrabajador
            ? AppTheme.workerGradient
            : AppTheme.waterGradient;

    final badge = user.isAdmin
        ? 'Panel Maestro • Administrador General'
        : user.isTrabajador
            ? 'Planta Purificadora • Operaciones'
            : 'Agua Purificada de Máxima Calidad';

    final description = user.isAdmin
        ? 'Control central de todas las operaciones: planta, stock, ventas, clientes y usuarios.'
        : user.isTrabajador
            ? 'Gestiona las órdenes de producción, lotes de inventario y devoluciones de envases.'
            : 'Monitorea el estado de tus pedidos y solicita nuevos garrafones o botellas cuando lo desees.';

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: (user.isAdmin ? AppTheme.darkSlateColor : AppTheme.primaryColor)
                .withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  user.isAdmin
                      ? Icons.shield_outlined
                      : user.isTrabajador
                          ? Icons.factory_outlined
                          : Icons.water_drop,
                  color: Colors.white,
                  size: 14,
                ),
                const SizedBox(width: 6),
                Text(
                  badge,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            user.isCliente ? '¡Hola, $firstName!' : 'Bienvenido, $firstName',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.88),
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              if (user.isAdmin) {
                context.push(AppRouter.ventas);
              } else if (user.isTrabajador) {
                context.push(AppRouter.produccion);
              } else {
                context.push(AppRouter.catalogo);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: user.isAdmin ? AppTheme.darkSlateColor : AppTheme.indigoColor,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            icon: Icon(
              user.isAdmin
                  ? Icons.point_of_sale
                  : user.isTrabajador
                      ? Icons.precision_manufacturing
                      : Icons.shopping_cart_outlined,
              size: 18,
            ),
            label: Text(
              user.isAdmin
                  ? 'Gestionar Ventas'
                  : user.isTrabajador
                      ? 'Ir a Producción'
                      : 'Comprar Ahora',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.errorColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.errorColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppTheme.errorColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _error!,
              style: const TextStyle(color: AppTheme.errorColor, fontWeight: FontWeight.w600),
            ),
          ),
          TextButton(onPressed: _loadDashboard, child: const Text('Reintentar')),
        ],
      ),
    );
  }

  Widget _buildKpiGrid(BuildContext context, UserEntity user) {
    final List<_KpiItem> kpis;

    if (user.isAdmin) {
      final ventasTotales = (_data['ventas_totales'] ?? 0).toString();
      kpis = [
        _KpiItem(
          'Ventas Totales',
          '\$$ventasTotales',
          'INGRESOS',
          Icons.attach_money_rounded,
          [const Color(0xFF0EA5E9), const Color(0xFF0284C7)],
        ),
        _KpiItem(
          'Pedidos Pendientes',
          '${_data['pedidos_pendientes'] ?? 0}',
          'POR ATENDER',
          Icons.pending_actions_rounded,
          [const Color(0xFFF59E0B), const Color(0xFFD97706)],
        ),
        _KpiItem(
          'Alertas de Stock',
          '${_data['alertas_stock_count'] ?? 0}',
          'INVENTARIO',
          Icons.warning_amber_rounded,
          [const Color(0xFFEF4444), const Color(0xFFDC2626)],
        ),
        _KpiItem(
          'Usuarios Activos',
          '${_data['usuarios_activos'] ?? 0}/${_data['total_usuarios'] ?? 0}',
          'SISTEMA',
          Icons.people_alt_rounded,
          [const Color(0xFF6366F1), const Color(0xFF4F46E5)],
        ),
      ];
    } else if (user.isTrabajador) {
      kpis = [
        _KpiItem(
          'En Proceso',
          '${_data['producciones_en_proceso'] ?? 0}',
          'PRODUCCIÓN',
          Icons.autorenew_rounded,
          [const Color(0xFF0EA5E9), const Color(0xFF0284C7)],
        ),
        _KpiItem(
          'Finalizadas',
          '${_data['producciones_finalizadas'] ?? 0}',
          'COMPLETADAS',
          Icons.check_circle_outline_rounded,
          [const Color(0xFF10B981), const Color(0xFF059669)],
        ),
        _KpiItem(
          'Total Lotes',
          '${_data['total_lotes'] ?? 0}',
          'INVENTARIO',
          Icons.warehouse_rounded,
          [const Color(0xFF6366F1), const Color(0xFF4F46E5)],
        ),
        _KpiItem(
          'Alertas Stock',
          '${(_data['alertas_productos'] ?? 0) + (_data['alertas_materia_prima'] ?? 0)}',
          'ATENCIÓN',
          Icons.warning_amber_rounded,
          [const Color(0xFFF59E0B), const Color(0xFFD97706)],
        ),
      ];
    } else {
      kpis = [
        _KpiItem(
          'Pedidos Realizados',
          '${_data['total_pedidos'] ?? 0}',
          'HISTORIAL',
          Icons.shopping_bag_outlined,
          [const Color(0xFF0EA5E9), const Color(0xFF0284C7)],
        ),
        _KpiItem(
          'En Proceso',
          '${_data['pedidos_en_proceso'] ?? 0}',
          'EN CAMINO',
          Icons.local_shipping_outlined,
          [const Color(0xFFF59E0B), const Color(0xFFD97706)],
        ),
        _KpiItem(
          'Entregados',
          '${_data['pedidos_entregados'] ?? 0}',
          'COMPLETADOS',
          Icons.check_circle_outline,
          [const Color(0xFF10B981), const Color(0xFF059669)],
        ),
        _KpiItem(
          'Envases en Uso',
          '${_data['envases_en_consumo'] ?? 0}',
          'RETORNABLES',
          Icons.recycling_rounded,
          [const Color(0xFF6366F1), const Color(0xFF4F46E5)],
        ),
      ];
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: kpis.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.25,
      ),
      itemBuilder: (context, index) {
        final item = kpis[index];
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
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
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: item.colors),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(item.icon, color: Colors.white, size: 20),
                  ),
                  Text(
                    item.tag,
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textSecondaryColor,
                      letterSpacing: 0.7,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.textPrimaryColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondaryColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildQuickActions(BuildContext context, UserEntity user) {
    final List<_QuickAction> actions;

    if (user.idRol == AppConstants.roleAdmin) {
      actions = [
        _QuickAction('Ventas / POS', Icons.point_of_sale, AppTheme.primaryColor, AppRouter.ventas),
        _QuickAction('Usuarios', Icons.people_alt, AppTheme.indigoColor, AppRouter.usuarios),
        _QuickAction('Inventario', Icons.warehouse, AppTheme.secondaryColor, AppRouter.inventario),
        _QuickAction('Reportes', Icons.assessment, AppTheme.accentColor, AppRouter.reportes),
      ];
    } else if (user.idRol == AppConstants.roleTrabajador) {
      actions = [
        _QuickAction('Producción', Icons.factory, AppTheme.primaryColor, AppRouter.produccion),
        _QuickAction('Inventario', Icons.warehouse, AppTheme.secondaryColor, AppRouter.inventario),
        _QuickAction('Devoluciones', Icons.assignment_return, AppTheme.accentColor, AppRouter.devoluciones),
        _QuickAction('Mi Perfil', Icons.person, AppTheme.indigoColor, AppRouter.perfil),
      ];
    } else {
      actions = [
        _QuickAction('Catálogo', Icons.storefront, AppTheme.primaryColor, AppRouter.catalogo),
        _QuickAction('Mi Carrito', Icons.shopping_cart, AppTheme.indigoColor, AppRouter.carrito),
        _QuickAction('Mis Compras', Icons.receipt_long, AppTheme.secondaryColor, AppRouter.misCompras),
        _QuickAction('Devoluciones', Icons.assignment_return, AppTheme.accentColor, AppRouter.devoluciones),
      ];
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Accesos Rápidos',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimaryColor,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: actions.map((a) {
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: InkWell(
                  onTap: () => context.push(a.route),
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppTheme.borderColor),
                    ),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: a.color.withValues(alpha: 0.12),
                          child: Icon(a.icon, color: a.color, size: 18),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          a.label,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildRecentSection(BuildContext context, UserEntity user) {
    final listKey = user.isTrabajador ? 'ultimas_producciones' : 'ultimos_pedidos';
    final rawList = _data[listKey];
    final items = rawList is List ? rawList : [];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                user.isTrabajador ? 'Producciones Recientes' : 'Pedidos Recientes',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimaryColor,
                ),
              ),
              TextButton(
                onPressed: () {
                  if (user.isTrabajador) {
                    context.push(AppRouter.produccion);
                  } else if (user.isAdmin) {
                    context.push(AppRouter.ventas);
                  } else {
                    context.push(AppRouter.misCompras);
                  }
                },
                child: const Text('Ver todos'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.inbox_outlined, size: 40, color: Colors.grey.shade400),
                    const SizedBox(height: 8),
                    Text(
                      user.isTrabajador
                          ? 'No hay producciones recientes'
                          : 'Aún no hay pedidos registrados',
                      style: const TextStyle(color: AppTheme.textSecondaryColor),
                    ),
                  ],
                ),
              ),
            )
          else
            ...items.take(5).map((raw) {
              final m = raw is Map ? raw : {};
              final estado = (m['estado'] ?? 'Pendiente').toString();
              final badgeColor = AppTheme.getEstadoVentaColor(estado);

              if (user.isTrabajador) {
                final prodNombre = (m['producto'] is Map ? m['producto']['nombre'] : null) ??
                    'Producción #${m['id_produccion'] ?? ''}';
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
                    child: const Icon(Icons.factory, color: AppTheme.primaryDarkColor, size: 18),
                  ),
                  title: Text(
                    prodNombre.toString(),
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  subtitle: Text('Cantidad: ${m['cantidad_producida'] ?? m['cantidad'] ?? '-'}'),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      estado,
                      style: TextStyle(color: badgeColor, fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                  ),
                );
              }

              final idVenta = m['id_venta'] ?? '';
              final total = m['total'] ?? '0';
              final fecha = (m['fecha'] ?? m['created_at'] ?? '').toString();
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
                  child: const Icon(Icons.receipt_long, color: AppTheme.primaryDarkColor, size: 18),
                ),
                title: Text(
                  'Pedido #$idVenta',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                subtitle: Text(fecha.isNotEmpty ? fecha : 'Total: \$$total'),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '\$$total',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        estado,
                        style: TextStyle(color: badgeColor, fontSize: 10, fontWeight: FontWeight.w700),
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
}

class _KpiItem {
  final String title;
  final String value;
  final String tag;
  final IconData icon;
  final List<Color> colors;

  const _KpiItem(this.title, this.value, this.tag, this.icon, this.colors);
}

class _QuickAction {
  final String label;
  final IconData icon;
  final Color color;
  final String route;

  const _QuickAction(this.label, this.icon, this.color, this.route);
}
