# 🔗 Integración Flutter ↔️ Laravel (Wasmer)

## 📋 Resumen de la Integración

Este documento explica cómo el proyecto Flutter se conecta con el backend Laravel desplegado en Wasmer.

---

## 🏗️ Arquitectura General

```
┌─────────────────────────┐
│   FLUTTER APP           │
│   (Android/iOS/Web)     │
│                         │
│   ┌─────────────────┐   │
│   │  UI (Widgets)   │   │
│   └────────┬────────┘   │
│            │             │
│   ┌────────▼────────┐   │
│   │   BLoC/State    │   │
│   └────────┬────────┘   │
│            │             │
│   ┌────────▼────────┐   │
│   │   Use Cases     │   │
│   └────────┬────────┘   │
│            │             │
│   ┌────────▼────────┐   │
│   │  Repositories   │   │
│   └────────┬────────┘   │
│            │             │
│   ┌────────▼────────┐   │
│   │  Data Sources   │   │
│   │  (Remote/Local) │   │
│   └────────┬────────┘   │
└────────────┼────────────┘
             │
             │ HTTPS
             │ Bearer Token
             │
┌────────────▼────────────┐
│                         │
│  LARAVEL API (Wasmer)   │
│  https://tri-gestionp   │
│       .wasmer.app       │
│                         │
│  ┌──────────────────┐   │
│  │  API Routes      │   │
│  │  /api/v1/*       │   │
│  └────────┬─────────┘   │
│           │              │
│  ┌────────▼─────────┐   │
│  │  Controllers     │   │
│  └────────┬─────────┘   │
│           │              │
│  ┌────────▼─────────┐   │
│  │  Services        │   │
│  └────────┬─────────┘   │
│           │              │
│  ┌────────▼─────────┐   │
│  │  Models/DB       │   │
│  └──────────────────┘   │
│                         │
└─────────────────────────┘
             │
             │
┌────────────▼────────────┐
│   MySQL Database        │
│   (Wasmer Capability)   │
└─────────────────────────┘
```

---

## 🔐 Flujo de Autenticación

### 1. Login

```
Flutter App                    Laravel API (Wasmer)
    │                                │
    │  POST /api/v1/auth/login      │
    │  { email, password }           │
    ├──────────────────────────────► │
    │                                │
    │                         ┌──────▼──────┐
    │                         │  Validate   │
    │                         │  credentials│
    │                         └──────┬──────┘
    │                                │
    │                         ┌──────▼──────┐
    │                         │  Generate   │
    │                         │  Token      │
    │                         │  (Sanctum)  │
    │                         └──────┬──────┘
    │                                │
    │  { token, user, message }     │
    │ ◄──────────────────────────────┤
    │                                │
┌───▼────────┐
│  Save Token │
│  (Secure    │
│  Storage)   │
└─────────────┘
```

### 2. Requests Autenticados

```
Flutter App                    Laravel API
    │                                │
    │  GET /api/v1/catalogo         │
    │  Headers:                      │
    │    Authorization: Bearer {token}│
    ├──────────────────────────────► │
    │                                │
    │                         ┌──────▼──────┐
    │                         │  Verify     │
    │                         │  Token      │
    │                         └──────┬──────┘
    │                                │
    │                         ┌──────▼──────┐
    │                         │  Process    │
    │                         │  Request    │
    │                         └──────┬──────┘
    │                                │
    │  { data }                     │
    │ ◄──────────────────────────────┤
    │                                │
```

---

## 📡 Configuración de Endpoints

### En Flutter: `lib/core/constants/api_constants.dart`

```dart
class ApiConstants {
  // URLs de Wasmer
  static const String baseUrl = 'https://tri-gestionp.wasmer.app';
  static const String apiBaseUrl = '$baseUrl/api/v1';
  
  // Endpoints
  static const String login = '/auth/login';
  static const String catalogo = '/catalogo';
  // ... 100+ endpoints más
}
```

### En Laravel: `routes/api.php`

```php
Route::prefix('v1')->group(function () {
    // Auth público
    Route::post('/auth/login', [AuthApiController::class, 'login']);
    
    // Rutas autenticadas
    Route::middleware('auth:sanctum')->group(function () {
        Route::get('/catalogo', [CatalogoApiController::class, 'catalogo']);
        // ... más rutas
    });
});
```

---

## 🔄 Ejemplo Completo: Obtener Catálogo

### 1. Flutter - User Action

```dart
// Usuario presiona botón "Ver Catálogo"
onPressed: () {
  context.read<CatalogoBloc>().add(LoadProductos());
}
```

### 2. Flutter - BLoC

```dart
class CatalogoBloc extends Bloc<CatalogoEvent, CatalogoState> {
  Future<void> _onLoadProductos(event, emit) async {
    emit(CatalogoLoading());
    
    final result = await getProductosUseCase();
    
    result.fold(
      onSuccess: (productos) => emit(CatalogoLoaded(productos)),
      onError: (failure) => emit(CatalogoError(failure.message)),
    );
  }
}
```

### 3. Flutter - Use Case

```dart
class GetProductosUseCase {
  final CatalogoRepository repository;
  
  Future<Result<List<Producto>>> call() async {
    return await repository.getProductos();
  }
}
```

### 4. Flutter - Repository

```dart
class CatalogoRepositoryImpl implements CatalogoRepository {
  final CatalogoRemoteDataSource remoteDataSource;
  
  Future<Result<List<Producto>>> getProductos() async {
    try {
      final productos = await remoteDataSource.getProductos();
      return Result.success(productos);
    } catch (e) {
      return Result.error(ServerFailure(message: e.toString()));
    }
  }
}
```

### 5. Flutter - Data Source

```dart
class CatalogoRemoteDataSourceImpl {
  final ApiClient apiClient;
  
  Future<List<ProductoModel>> getProductos() async {
    final response = await apiClient.getCatalogo(null);
    
    if (response.response.statusCode == 200) {
      final List<dynamic> data = response.data['productos'];
      return data.map((json) => ProductoModel.fromJson(json)).toList();
    } else {
      throw ServerException(message: 'Error al obtener productos');
    }
  }
}
```

### 6. Flutter - API Client (Retrofit)

```dart
@RestApi(baseUrl: ApiConstants.apiBaseUrl)
abstract class ApiClient {
  factory ApiClient(Dio dio) = _ApiClient;
  
  @GET(ApiConstants.catalogo)
  Future<HttpResponse<Map<String, dynamic>>> getCatalogo(
    @Queries() Map<String, dynamic>? filters,
  );
}
```

### 7. Network Request

```
GET https://tri-gestionp.wasmer.app/api/v1/catalogo
Headers:
  Authorization: Bearer eyJ0eXAiOiJKV1QiLCJhbGc...
  Content-Type: application/json
  Accept: application/json
```

### 8. Laravel - API Route

```php
Route::get('/catalogo', [CatalogoApiController::class, 'catalogo']);
```

### 9. Laravel - Controller

```php
class CatalogoApiController extends Controller
{
    public function catalogo(Request $request)
    {
        $productos = Producto::with('categoria')
            ->where('estado', 1)
            ->get();
        
        $productosConStock = $productos->map(function ($producto) {
            return [
                'id_producto' => $producto->id_producto,
                'nombre' => $producto->nombre,
                'precio' => $producto->precio,
                'img' => $producto->img,
                'categoria' => $producto->categoria->nombre,
                'stock' => StockService::disponible($producto->id_producto),
            ];
        });
        
        return response()->json([
            'ok' => true,
            'productos' => $productosConStock,
        ]);
    }
}
```

### 10. Laravel Response

```json
{
  "ok": true,
  "productos": [
    {
      "id_producto": 1,
      "nombre": "Garrafón 20L",
      "precio": 15.00,
      "img": "img/productos/garrafon.jpg",
      "categoria": "Agua Purificada",
      "stock": 150
    },
    {
      "id_producto": 2,
      "nombre": "Botella 500ml",
      "precio": 2.50,
      "img": "img/productos/botella.jpg",
      "categoria": "Agua Embotellada",
      "stock": 500
    }
  ]
}
```

### 11. Flutter - Parse Response

```dart
// En ProductoModel
factory ProductoModel.fromJson(Map<String, dynamic> json) => ProductoModel(
  idProducto: json['id_producto'],
  nombre: json['nombre'],
  precio: json['precio'].toDouble(),
  img: json['img'],
  categoria: json['categoria'],
  stock: json['stock'],
);
```

### 12. Flutter - Update UI

```dart
BlocBuilder<CatalogoBloc, CatalogoState>(
  builder: (context, state) {
    if (state is CatalogoLoaded) {
      return GridView.builder(
        itemCount: state.productos.length,
        itemBuilder: (context, index) {
          final producto = state.productos[index];
          return ProductoCard(producto: producto);
        },
      );
    }
    return CircularProgressIndicator();
  },
)
```

---

## 🔒 Seguridad

### Token Storage

**Flutter (Seguro):**
```dart
// Guardado encriptado
await secureStorage.write(
  key: 'access_token',
  value: token,
);

// Lectura
final token = await secureStorage.read(key: 'access_token');
```

**NO usar SharedPreferences para tokens!** (no está encriptado)

### Headers Automáticos

```dart
// En DioClient
_dio.interceptors.add(
  InterceptorsWrapper(
    onRequest: (options, handler) async {
      final token = await _secureStorage.read(key: 'access_token');
      if (token != null) {
        options.headers['Authorization'] = 'Bearer $token';
      }
      return handler.next(options);
    },
  ),
);
```

### Manejo de Token Expirado

```dart
onError: (error, handler) async {
  if (error.response?.statusCode == 401) {
    // Token expirado o inválido
    await _secureStorage.deleteAll();
    // Redirigir a login
  }
  return handler.next(error);
}
```

---

## 🌐 URLs y Configuración

### Wasmer (Producción)
```
Base URL: https://tri-gestionp.wasmer.app
API Base: https://tri-gestionp.wasmer.app/api/v1
```

### Local (Desarrollo Backend)
Si estás desarrollando el backend localmente:

```dart
// En api_constants.dart
static const String baseUrl = 'http://10.0.2.2:8000'; // Android Emulator
// O
static const String baseUrl = 'http://localhost:8000'; // iOS Simulator
```

**Nota:** `10.0.2.2` es la IP especial del emulador Android que apunta al localhost de la máquina host.

---

## 📊 Formato de Respuestas API

### Respuesta Exitosa
```json
{
  "ok": true,
  "data": { ... },
  "message": "Operación exitosa"
}
```

### Respuesta con Error
```json
{
  "ok": false,
  "message": "Descripción del error",
  "errors": {
    "field": ["Error específico del campo"]
  }
}
```

### Respuesta de Login
```json
{
  "message": "Login exitoso",
  "token": "1|abc123...",
  "user": {
    "id_usuario": 1,
    "nombres": "Juan Pérez",
    "email": "juan@example.com",
    "id_rol": 3,
    "estado": 1
  }
}
```

---

## 🧪 Testing de Integración

### Con Postman

1. Importar colección desde `.postman/resources.yaml`
2. Configurar variable `base_url`: `https://tri-gestionp.wasmer.app`
3. Login para obtener token
4. Usar token en requests siguientes

### Con Flutter

```dart
// En un test de integración
testWidgets('Login flow', (tester) async {
  await tester.pumpWidget(MyApp());
  
  // Ingresar credenciales
  await tester.enterText(emailField, 'test@test.com');
  await tester.enterText(passwordField, 'password');
  
  // Submit
  await tester.tap(loginButton);
  await tester.pumpAndSettle();
  
  // Verificar que se redirige al dashboard
  expect(find.text('Dashboard'), findsOneWidget);
});
```

---

## 🐛 Debugging

### Ver Requests en Flutter

```dart
// En DioClient, ya configurado:
_dio.interceptors.add(LogInterceptor(
  requestBody: true,
  responseBody: true,
  error: true,
));
```

Output en consola:
```
REQUEST[POST] => /auth/login
Headers: {Content-Type: application/json, ...}
Data: {email: test@test.com, password: ••••••}

RESPONSE[200] => /auth/login
Data: {message: Login exitoso, token: 1|abc123..., ...}
```

### Ver Logs del Backend

```bash
# Logs de Wasmer
wasmer app logs tri-gestionp --follow

# O en Laravel local
tail -f storage/logs/laravel.log
```

---

## ✅ Checklist de Integración

Verifica que todo esté configurado:

- [ ] URL del backend correcta en `api_constants.dart`
- [ ] Dependencias instaladas (`flutter pub get`)
- [ ] Código generado (archivos `.g.dart`)
- [ ] Backend corriendo en Wasmer
- [ ] Base de datos MySQL configurada en Wasmer
- [ ] Tokens Sanctum habilitados en Laravel
- [ ] CORS configurado (ya está en Laravel)
- [ ] SSL/HTTPS funcionando (Wasmer lo maneja)

---

## 🚀 Próximos Pasos

1. **Verificar conexión:**
   ```bash
   curl https://tri-gestionp.wasmer.app/api/v1/catalogo
   ```

2. **Ejecutar app Flutter:**
   ```bash
   cd trigestion_flutter
   flutter run
   ```

3. **Probar login con usuarios del backend**

4. **Implementar features adicionales siguiendo el patrón de Auth**

---

¡La integración está lista! 🎉

Flutter ↔️ Laravel (Wasmer) conectados y funcionando.
