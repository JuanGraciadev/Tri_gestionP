import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../config/app_router.dart';
import '../config/injection_container.dart';
import '../constants/app_constants.dart';
import '../services/cart_service.dart';
import '../theme/app_theme.dart';
import '../../features/auth/domain/entities/user_entity.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';

class PanelScaffold extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String currentRoute;
  final Widget body;
  final List<Widget>? actions;
  final Widget? floatingActionButton;

  const PanelScaffold({
    super.key,
    required this.title,
    this.subtitle,
    required this.currentRoute,
    required this.body,
    this.actions,
    this.floatingActionButton,
  });

  bool get _isDashboard => currentRoute == AppRouter.dashboard;

  void _handleBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else if (!_isDashboard) {
      context.go(AppRouter.dashboard);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        final user = state is AuthAuthenticated ? state.user : null;

        return PopScope(
          canPop: _isDashboard || context.canPop(),
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && !_isDashboard) {
              _handleBack(context);
            }
          },
          child: GestureDetector(
            onTap: () => FocusScope.of(context).unfocus(),
            child: Scaffold(
              backgroundColor: AppTheme.backgroundColor,
              appBar: AppBar(
                backgroundColor: Colors.white,
                surfaceTintColor: Colors.transparent,
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimaryColor,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty)
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textSecondaryColor,
                        ),
                      ),
                  ],
                ),
                actions: [
                  ...?actions,
                  if (user != null && user.isCliente && currentRoute != AppRouter.carrito)
                    _buildCartAction(context),
                ],
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(1),
                  child: Container(height: 1, color: AppTheme.borderColor),
                ),
              ),
              drawer: _buildDrawer(context, user),
              body: body,
              floatingActionButton: floatingActionButton,
            ),
          ),
        );
      },
    );
  }

  Widget _buildCartAction(BuildContext context) {
    final cart = sl<CartService>();
    return ListenableBuilder(
      listenable: cart,
      builder: (context, _) {
        final count = cart.totalItems;
        return IconButton(
          tooltip: 'Mi Carrito',
          onPressed: () => context.push(AppRouter.carrito),
          icon: Badge(
            isLabelVisible: count > 0,
            label: Text('$count'),
            backgroundColor: AppTheme.primaryDarkColor,
            child: const Icon(
              Icons.shopping_cart_outlined,
              color: AppTheme.primaryDarkColor,
            ),
          ),
        );
      },
    );
  }

  Widget _buildDrawer(BuildContext context, UserEntity? user) {
    final roleId = user?.idRol ?? AppConstants.roleCliente;
    final items = _menuItemsForRole(roleId);

    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: Column(
          children: [
            // Header estilo Laravel Sidebar
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: roleId == AppConstants.roleAdmin
                    ? AppTheme.adminGradient
                    : roleId == AppConstants.roleTrabajador
                        ? AppTheme.workerGradient
                        : AppTheme.waterGradient,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                        ),
                        child: const Icon(Icons.water_drop, color: Colors.white, size: 24),
                      ),
                      const SizedBox(width: 12),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'TRIGESTION',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.3,
                            ),
                          ),
                          Text(
                            'Sistema de Gestión',
                            style: TextStyle(color: Colors.white70, fontSize: 11),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (user != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: Colors.white.withValues(alpha: 0.25),
                            child: Text(
                              user.nombres.isNotEmpty ? user.nombres[0].toUpperCase() : 'U',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.nombres,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  user.roleName,
                                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Menu items
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                children: [
                  for (final item in items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        selected: currentRoute == item.route,
                        selectedTileColor: AppTheme.primaryColor.withValues(alpha: 0.10),
                        leading: Icon(
                          item.icon,
                          color: currentRoute == item.route
                              ? AppTheme.primaryDarkColor
                              : AppTheme.textSecondaryColor,
                        ),
                        title: Text(
                          item.label,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: currentRoute == item.route ? FontWeight.w700 : FontWeight.w600,
                            color: currentRoute == item.route
                                ? AppTheme.primaryDarkColor
                                : AppTheme.textPrimaryColor,
                          ),
                        ),
                        onTap: () {
                          Navigator.pop(context);
                          if (currentRoute == item.route) return;
                          context.go(item.route);
                        },
                      ),
                    ),
                ],
              ),
            ),

            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(12),
              child: ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                leading: const Icon(Icons.logout, color: AppTheme.errorColor),
                title: const Text(
                  'Cerrar Sesión',
                  style: TextStyle(
                    color: AppTheme.errorColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  sl<CartService>().clear();
                  context.read<AuthBloc>().add(const LogoutRequested());
                  context.go(AppRouter.login);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<_MenuItem> _menuItemsForRole(int roleId) {
    if (roleId == AppConstants.roleAdmin) {
      return const [
        _MenuItem('Dashboard', Icons.dashboard_rounded, AppRouter.dashboard),
        _MenuItem('Ventas y POS', Icons.point_of_sale_rounded, AppRouter.ventas),
        _MenuItem('Productos (Admin)', Icons.inventory_2_rounded, AppRouter.productosAdmin),
        _MenuItem('Categorías', Icons.category_rounded, AppRouter.categorias),
        _MenuItem('Catálogo Público', Icons.storefront_rounded, AppRouter.catalogo),
        _MenuItem('Inventario y Lotes', Icons.warehouse_rounded, AppRouter.inventario),
        _MenuItem('Producción', Icons.factory_rounded, AppRouter.produccion),
        _MenuItem('Devoluciones', Icons.assignment_return_rounded, AppRouter.devoluciones),
        _MenuItem('Reportes', Icons.assessment_rounded, AppRouter.reportes),
        _MenuItem('Usuarios', Icons.people_alt_rounded, AppRouter.usuarios),
        _MenuItem('Asistente IA', Icons.smart_toy_outlined, AppRouter.asistenteIa),
        _MenuItem('Mi Perfil', Icons.person_rounded, AppRouter.perfil),
      ];
    }
    if (roleId == AppConstants.roleTrabajador) {
      return const [
        _MenuItem('Dashboard Planta', Icons.dashboard_rounded, AppRouter.dashboard),
        _MenuItem('Producción', Icons.factory_rounded, AppRouter.produccion),
        _MenuItem('Inventario y Lotes', Icons.warehouse_rounded, AppRouter.inventario),
        _MenuItem('Devoluciones', Icons.assignment_return_rounded, AppRouter.devoluciones),
        _MenuItem('Asistente IA', Icons.smart_toy_outlined, AppRouter.asistenteIa),
        _MenuItem('Mi Perfil', Icons.person_rounded, AppRouter.perfil),
      ];
    }
    return const [
      _MenuItem('Mi Dashboard', Icons.dashboard_rounded, AppRouter.dashboard),
      _MenuItem('Catálogo de Agua', Icons.storefront_rounded, AppRouter.catalogo),
      _MenuItem('Mi Carrito', Icons.shopping_cart_rounded, AppRouter.carrito),
      _MenuItem('Mis Compras', Icons.receipt_long_rounded, AppRouter.misCompras),
      _MenuItem('Devoluciones', Icons.assignment_return_rounded, AppRouter.devoluciones),
      _MenuItem('Asistente IA', Icons.smart_toy_outlined, AppRouter.asistenteIa),
      _MenuItem('Mi Perfil', Icons.person_rounded, AppRouter.perfil),
    ];
  }
}

class _MenuItem {
  final String label;
  final IconData icon;
  final String route;

  const _MenuItem(this.label, this.icon, this.route);
}
