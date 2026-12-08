class ApiConstants {
  // Base URLs
  static const String baseUrl = 'https://tri-gestionp-jjgc710.wasmer.app';
  static const String apiBaseUrl = '$baseUrl/api/v1';
  
  // Auth Endpoints
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';
  static const String updateProfile = '/auth/profile';
  static const String updatePassword = '/auth/password';
  
  // Catálogo Endpoints
  static const String catalogo = '/catalogo';
  static String catalogoDetalle(int id) => '/catalogo/$id';
  static const String categorias = '/categorias';
  static const String productos = '/productos';
  
  // Dashboard Endpoints
  static const String dashboard = '/dashboard';
  
  // Carrito & Ventas Endpoints (Cliente)
  static const String misCompras = '/mis-compras';
  static const String checkout = '/checkout';
  static String ventaFactura(int id) => '/ventas/$id/factura';
  
  // Producción Endpoints (Trabajador)
  static const String produccion = '/produccion';
  static String produccionFinalizar(int id) => '/produccion/$id/finalizar';
  static String produccionCancelar(int id) => '/produccion/$id/cancelar';
  
  // Inventario Endpoints (Admin & Trabajador)
  static const String inventarioProductos = '/inventario/productos';
  static const String inventarioMateriasPrimas = '/inventario/materias-primas';
  static const String lotes = '/lotes';
  static String lotesDetalles(int id) => '/lotes/$id/detalles';
  
  // Materias Primas
  static const String materiasPrimas = '/materias-primas';
  static const String materiasPrimasAlertas = '/materias-primas/alertas';
  static const String materiasPrimasEntrada = '/materias-primas/entrada';
  
  // Devoluciones
  static const String devoluciones = '/devoluciones';
  static const String solicitudesDevolucion = '/solicitudes-devolucion';
  static const String misSolicitudesDevolucion = '/solicitudes-devolucion/mis-solicitudes';
  static String procesarSolicitudDevolucion(int id) => '/solicitudes-devolucion/$id/procesar';
  
  // Ventas Endpoints (Admin)
  static const String ventas = '/ventas';
  static String ventaDetalle(int id) => '/ventas/$id';
  static const String ventasPOS = '/ventas/pos';
  static String ventaCambiarEstado(int id) => '/ventas/$id/estado';
  static String ventaCambiarEstadoPago(int id) => '/ventas/$id/estado-pago';
  
  // Reportes Endpoints (Admin)
  static const String reportes = '/reportes';
  
  // Presentaciones
  static const String presentaciones = '/presentaciones';
  static String presentacionesPorProducto(int idProducto) => '/productos/$idProducto/presentaciones';
  
  // Usuarios Admin
  static const String adminUsuarios = '/admin/usuarios';
  static String adminUsuarioDetalle(int id) => '/admin/usuarios/$id';
  static String adminUsuarioToggleEstado(int id) => '/admin/usuarios/$id/toggle-estado';
  
  // IA Assistant
  static const String iaChat = '/ia/chat';
  static const String iaStatus = '/ia/status';
  
  // Alertas
  static const String productosAlertas = '/productos/alertas';
}
