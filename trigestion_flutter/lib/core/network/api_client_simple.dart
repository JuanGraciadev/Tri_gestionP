import 'package:dio/dio.dart';

/// Cliente API simplificado sin Retrofit
/// Usar este hasta que retrofit_generator se arregle
class ApiClientSimple {
  final Dio dio;

  ApiClientSimple(this.dio);

  // ══════════════════════════════════════════════════════════════════════════
  // AUTH
  // ══════════════════════════════════════════════════════════════════════════

  Future<Response<Map<String, dynamic>>> login(Map<String, dynamic> credentials) async {
    return await dio.post('/auth/login', data: credentials);
  }

  Future<Response<Map<String, dynamic>>> register(Map<String, dynamic> userData) async {
    return await dio.post('/auth/register', data: userData);
  }

  Future<Response<Map<String, dynamic>>> logout() async {
    return await dio.post('/auth/logout');
  }

  Future<Response<Map<String, dynamic>>> getCurrentUser() async {
    return await dio.get('/auth/me');
  }

  Future<Response<Map<String, dynamic>>> updateProfile(Map<String, dynamic> profileData) async {
    return await dio.put('/auth/profile', data: profileData);
  }

  Future<Response<Map<String, dynamic>>> updatePassword(Map<String, dynamic> passwordData) async {
    return await dio.put('/auth/password', data: passwordData);
  }

  // ══════════════════════════════════════════════════════════════════════════
  // CATÁLOGO
  // ══════════════════════════════════════════════════════════════════════════

  Future<Response<Map<String, dynamic>>> getCatalogo([Map<String, dynamic>? filters]) async {
    return await dio.get('/catalogo', queryParameters: filters);
  }

  Future<Response<Map<String, dynamic>>> getProductoDetalle(int id) async {
    return await dio.get('/catalogo/$id');
  }

  Future<Response<List<dynamic>>> getCategorias() async {
    return await dio.get('/categorias');
  }

  Future<Response<List<dynamic>>> getProductos() async {
    return await dio.get('/productos');
  }

  // ══════════════════════════════════════════════════════════════════════════
  // DASHBOARD
  // ══════════════════════════════════════════════════════════════════════════

  Future<Response<Map<String, dynamic>>> getDashboard() async {
    return await dio.get('/dashboard');
  }

  // ══════════════════════════════════════════════════════════════════════════
  // VENTAS (Cliente)
  // ══════════════════════════════════════════════════════════════════════════

  Future<Response<Map<String, dynamic>>> getMisCompras([Map<String, dynamic>? params]) async {
    return await dio.get('/mis-compras', queryParameters: params);
  }

  Future<Response<Map<String, dynamic>>> checkout(Map<String, dynamic> checkoutData) async {
    return await dio.post('/checkout', data: checkoutData);
  }

  Future<Response<Map<String, dynamic>>> getFactura(int id) async {
    return await dio.get('/ventas/$id/factura');
  }

  // ══════════════════════════════════════════════════════════════════════════
  // PRODUCCIÓN (Trabajador)
  // ══════════════════════════════════════════════════════════════════════════

  Future<Response<List<dynamic>>> getProducciones() async {
    return await dio.get('/produccion');
  }

  Future<Response<Map<String, dynamic>>> crearProduccion(Map<String, dynamic> produccionData) async {
    return await dio.post('/produccion', data: produccionData);
  }

  Future<Response<Map<String, dynamic>>> finalizarProduccion(int id) async {
    return await dio.post('/produccion/$id/finalizar');
  }

  Future<Response<Map<String, dynamic>>> cancelarProduccion(int id) async {
    return await dio.post('/produccion/$id/cancelar');
  }

  // Agregar más métodos según se necesiten...
}
