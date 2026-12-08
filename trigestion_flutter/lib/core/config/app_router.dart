import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/admin/presentation/pages/categorias_page.dart';
import '../../features/admin/presentation/pages/productos_admin_page.dart';
import '../../features/admin/presentation/pages/usuarios_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/carrito/presentation/pages/carrito_page.dart';
import '../../features/catalogo/presentation/pages/catalogo_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/devoluciones/presentation/pages/devoluciones_page.dart';
import '../../features/ia/presentation/pages/asistente_ia_page.dart';
import '../../features/inventario/presentation/pages/inventario_page.dart';
import '../../features/perfil/presentation/pages/perfil_page.dart';
import '../../features/produccion/presentation/pages/produccion_page.dart';
import '../../features/reportes/presentation/pages/reportes_page.dart';
import '../../features/ventas/presentation/pages/mis_compras_page.dart';
import '../../features/ventas/presentation/pages/ventas_page.dart';

class AppRouter {
  static const String login = '/login';
  static const String register = '/register';
  static const String dashboard = '/dashboard';
  static const String catalogo = '/catalogo';
  static const String carrito = '/carrito';
  static const String misCompras = '/mis-compras';
  static const String produccion = '/produccion';
  static const String inventario = '/inventario';
  static const String ventas = '/ventas';
  static const String devoluciones = '/devoluciones';
  static const String reportes = '/reportes';
  static const String perfil = '/perfil';
  static const String usuarios = '/admin/usuarios';
  static const String categorias = '/admin/categorias';
  static const String productosAdmin = '/admin/productos';
  static const String asistenteIa = '/asistente-ia';

  static GoRouter router = GoRouter(
    initialLocation: login,
    routes: [
      GoRoute(
        path: login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: register,
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: dashboard,
        builder: (context, state) => const DashboardPage(),
      ),
      GoRoute(
        path: catalogo,
        builder: (context, state) => const CatalogoPage(),
      ),
      GoRoute(
        path: carrito,
        builder: (context, state) => const CarritoPage(),
      ),
      GoRoute(
        path: misCompras,
        builder: (context, state) => const MisComprasPage(),
      ),
      GoRoute(
        path: produccion,
        builder: (context, state) => const ProduccionPage(),
      ),
      GoRoute(
        path: inventario,
        builder: (context, state) => const InventarioPage(),
      ),
      GoRoute(
        path: ventas,
        builder: (context, state) => const VentasPage(),
      ),
      GoRoute(
        path: devoluciones,
        builder: (context, state) => const DevolucionesPage(),
      ),
      GoRoute(
        path: reportes,
        builder: (context, state) => const ReportesPage(),
      ),
      GoRoute(
        path: perfil,
        builder: (context, state) => const PerfilPage(),
      ),
      GoRoute(
        path: usuarios,
        builder: (context, state) => const UsuariosPage(),
      ),
      GoRoute(
        path: categorias,
        builder: (context, state) => const CategoriasPage(),
      ),
      GoRoute(
        path: productosAdmin,
        builder: (context, state) => const ProductosAdminPage(),
      ),
      GoRoute(
        path: asistenteIa,
        builder: (context, state) => const AsistenteIAPage(),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text('Página no encontrada: ${state.matchedLocation}'),
      ),
    ),
  );
}
