import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../network/api_client_simple.dart';
import '../network/dio_client.dart';
import '../services/cart_service.dart';

final sl = GetIt.instance;

Future<void> initializeDependencies() async {
  // ═══════════════════════════════════════════════════════════════════════════
  // Core
  // ═══════════════════════════════════════════════════════════════════════════
  
  // Secure Storage
  sl.registerLazySingleton<FlutterSecureStorage>(
    () => const FlutterSecureStorage(),
  );

  // Shared Preferences
  final sharedPreferences = await SharedPreferences.getInstance();
  sl.registerLazySingleton<SharedPreferences>(() => sharedPreferences);

  // Dio Client
  sl.registerLazySingleton<DioClient>(
    () => DioClient(sl<FlutterSecureStorage>()),
  );

  // API Client (Simple)
  sl.registerLazySingleton<ApiClientSimple>(
    () => ApiClientSimple(sl<DioClient>().dio),
  );

  // Cart Service
  sl.registerLazySingleton<CartService>(() => CartService());

  // ═══════════════════════════════════════════════════════════════════════════
  // Data Sources
  // ═══════════════════════════════════════════════════════════════════════════
  
  // TODO: Registrar data sources aquí cuando se implementen los features

  // ═══════════════════════════════════════════════════════════════════════════
  // Repositories
  // ═══════════════════════════════════════════════════════════════════════════
  
  // TODO: Registrar repositories aquí

  // ═══════════════════════════════════════════════════════════════════════════
  // Use Cases
  // ═══════════════════════════════════════════════════════════════════════════
  
  // TODO: Registrar use cases aquí

  // ═══════════════════════════════════════════════════════════════════════════
  // BLoCs
  // ═══════════════════════════════════════════════════════════════════════════
  
  // TODO: Registrar BLoCs aquí
}
