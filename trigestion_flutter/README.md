# TRIGESTION Flutter App

Aplicación móvil Flutter para el sistema de gestión empresarial TRIGESTION, conectada a las APIs REST del backend Laravel desplegado en Wasmer.

## 📱 Características

- **Clean Architecture** con separación clara de capas (Domain, Data, Presentation)
- **BLoC** para manejo de estado
- **Retrofit + Dio** para consumo de APIs REST
- **Go Router** para navegación
- **Flutter Secure Storage** para almacenamiento seguro de tokens
- **Inyección de dependencias** con GetIt
- **Soporte para 3 roles:** Administrador, Trabajador y Cliente

## 🏗️ Arquitectura del Proyecto

```
lib/
├── core/
│   ├── config/           # Configuración de DI y routing
│   ├── constants/        # Constantes de la app y API
│   ├── errors/           # Manejo de errores y excepciones
│   ├── network/          # Cliente HTTP (Dio/Retrofit)
│   ├── theme/            # Temas y estilos
│   └── utils/            # Utilidades (formatters, validators)
│
└── features/
    ├── auth/             # Autenticación
    ├── dashboard/        # Dashboard principal
    ├── catalogo/         # Catálogo de productos
    ├── carrito/          # Carrito de compras
    ├── ventas/           # Ventas y compras
    ├── produccion/       # Producción (Trabajador)
    └── ...
    
    Cada feature sigue Clean Architecture:
    ├── data/
    │   ├── datasources/  # Remote & Local data sources
    │   ├── models/       # DTOs con JSON serialization
    │   └── repositories/ # Repository implementations
    ├── domain/
    │   ├── entities/     # Entidades de negocio
    │   ├── repositories/ # Contratos de repositories
    │   └── usecases/     # Casos de uso
    └── presentation/
        ├── bloc/         # BLoC (State Management)
        ├── pages/        # Páginas/Pantallas
        └── widgets/      # Widgets reutilizables
```

## 🚀 Instalación y Configuración

### Prerequisitos

- Flutter SDK ^3.13.7
- Dart SDK ^3.13.7
- Android Studio / VS Code con extensión de Flutter
- Dispositivo físico o emulador Android/iOS

### Paso 1: Instalar Dependencias

```bash
cd trigestion_flutter
flutter pub get
```

### Paso 2: Generar Código (Retrofit, JSON Serializable)

Antes de ejecutar la aplicación, necesitas generar el código para los modelos y el API client:

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

Este comando generará los archivos `.g.dart` necesarios para:
- Serialización JSON de modelos
- Cliente API de Retrofit

### Paso 3: Configurar la URL del Backend

La URL del backend está configurada en:
`lib/core/constants/api_constants.dart`

```dart
class ApiConstants {
  static const String baseUrl = 'https://tri-gestionp.wasmer.app';
  static const String apiBaseUrl = '$baseUrl/api/v1';
  // ...
}
```

Si tu backend está desplegado en otra URL, actualízala aquí.

### Paso 4: Ejecutar la Aplicación

```bash
# Para Android
flutter run

# Para iOS (requiere Mac)
flutter run -d ios

# Para Web (desarrollo)
flutter run -d chrome
```

## 🔑 Autenticación

La app utiliza **Laravel Sanctum** para autenticación por tokens Bearer.

### Flujo de Autenticación:

1. Usuario ingresa email y contraseña
2. App envía `POST /api/v1/auth/login`
3. Backend responde con token y datos de usuario
4. Token se guarda en **Flutter Secure Storage**
5. Todas las requests posteriores incluyen el token en headers

### Almacenamiento:

- **Token:** Flutter Secure Storage (encriptado)
- **Datos de usuario:** Shared Preferences (caché)

## 📡 Endpoints API Implementados

### Auth
- `POST /api/v1/auth/login` - Login
- `POST /api/v1/auth/register` - Registro
- `POST /api/v1/auth/logout` - Logout
- `GET /api/v1/auth/me` - Obtener usuario actual

### Catálogo
- `GET /api/v1/catalogo` - Listar productos
- `GET /api/v1/catalogo/{id}` - Detalle de producto
- `GET /api/v1/categorias` - Listar categorías

### Ventas (Cliente)
- `GET /api/v1/mis-compras` - Historial de compras
- `POST /api/v1/checkout` - Finalizar compra

### Producción (Trabajador)
- `GET /api/v1/produccion` - Listar producciones
- `POST /api/v1/produccion` - Crear producción
- `POST /api/v1/produccion/{id}/finalizar` - Finalizar producción

### Dashboard
- `GET /api/v1/dashboard` - Datos del dashboard (según rol)

### Inventario (Admin & Trabajador)
- `GET /api/v1/inventario/productos` - Inventario de productos
- `GET /api/v1/inventario/materias-primas` - Inventario de MP

### Ventas (Admin)
- `GET /api/v1/ventas` - Listar todas las ventas
- `GET /api/v1/ventas/{id}` - Detalle de venta
- `PATCH /api/v1/ventas/{id}/estado` - Cambiar estado

## 🎨 Temas y Estilos

La app usa Material Design 3 con una paleta de colores personalizada:

- **Primary:** Azul (#3B82F6)
- **Secondary:** Verde (#10B981)
- **Accent:** Naranja (#F59E0B)
- **Error:** Rojo (#EF4444)

Configuración en: `lib/core/theme/app_theme.dart`

## 🧪 Testing

```bash
# Ejecutar todos los tests
flutter test

# Ejecutar tests con cobertura
flutter test --coverage

# Ver reporte de cobertura
genhtml coverage/lcov.info -o coverage/html
open coverage/html/index.html
```

## 📦 Build para Producción

### Android (APK)

```bash
flutter build apk --release
```

El APK se generará en: `build/app/outputs/flutter-apk/app-release.apk`

### Android (App Bundle)

```bash
flutter build appbundle --release
```

El bundle se generará en: `build/app/outputs/bundle/release/app-release.aab`

### iOS (requiere Mac con Xcode)

```bash
flutter build ios --release
```

## 🛠️ Comandos Útiles

### Limpiar cache y rebuild

```bash
flutter clean
flutter pub get
flutter pub run build_runner build --delete-conflicting-outputs
flutter run
```

### Verificar problemas

```bash
flutter doctor -v
```

### Analizar código

```bash
flutter analyze
```

### Formatear código

```bash
dart format lib/ -l 120
```

## 🔐 Seguridad

### Tokens
- Los tokens se almacenan en **Flutter Secure Storage**
- Nunca se almacenan en memoria persistente no encriptada
- Se eliminan al cerrar sesión

### HTTPS
- Todas las comunicaciones con el backend usan HTTPS
- Certificados SSL validados automáticamente

### Validaciones
- Validación de inputs en cliente
- Validación adicional en servidor (backend)

## 📱 Funcionalidades por Rol

### 👤 Cliente (Rol 3)
- Ver catálogo de productos
- Agregar productos al carrito
- Finalizar compra
- Ver historial de compras
- Solicitar devoluciones

### 👷 Trabajador (Rol 2)
- Iniciar producción
- Finalizar producción
- Ver inventario de productos
- Ver inventario de materia prima
- Registrar devoluciones
- Ver lotes

### 👨‍💼 Administrador (Rol 1)
- Todo lo del Trabajador +
- Gestionar usuarios
- Gestionar productos y categorías
- Ver todas las ventas
- Cambiar estados de ventas
- Ver reportes y KPIs
- Gestionar inventarios

## 🐛 Debugging

### Ver logs en tiempo real

```bash
flutter logs
```

### Usar DevTools

```bash
flutter pub global activate devtools
flutter pub global run devtools
```

### Hot Reload
Presiona `r` en la terminal mientras la app corre para hot reload.
Presiona `R` para hot restart completo.

## 📚 Documentación Adicional

- [Flutter Docs](https://docs.flutter.dev/)
- [BLoC Pattern](https://bloclibrary.dev/)
- [Retrofit for Dart](https://pub.dev/packages/retrofit)
- [Go Router](https://pub.dev/packages/go_router)
- [Clean Architecture](https://blog.cleancoder.com/uncle-bob/2012/08/13/the-clean-architecture.html)

## 🤝 Contribuir

1. Crear una nueva rama desde `main`
2. Implementar feature siguiendo Clean Architecture
3. Escribir tests
4. Crear Pull Request

## 📝 Notas Importantes

### Generación de Código
Cada vez que modifiques un modelo con `@JsonSerializable` o agregues endpoints en `ApiClient`, debes ejecutar:

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

### Estado del Proyecto
La app actualmente tiene implementado:
- ✅ Autenticación completa (Login/Logout)
- ✅ Dashboard con navegación por roles
- ⚠️ Features adicionales están en desarrollo (placeholders)

### Próximos Pasos
1. Implementar feature completo de Catálogo
2. Implementar Carrito de compras
3. Implementar Producción para Trabajador
4. Implementar Gestión de Ventas para Admin
5. Agregar tests unitarios y de integración

## 🆘 Troubleshooting

### Error: "Null check operator used on a null value"
Ejecuta: `flutter pub run build_runner build --delete-conflicting-outputs`

### Error: "MissingPluginException"
Ejecuta: `flutter clean && flutter pub get && flutter run`

### Error de certificados SSL en Android
Agrega en `android/app/src/main/AndroidManifest.xml`:
```xml
<application
    android:usesCleartextTraffic="true"
    ...>
```

## 📞 Soporte

Para problemas o preguntas:
- Revisar la documentación del backend Laravel
- Verificar que el backend esté corriendo en Wasmer
- Comprobar la conectividad a internet
- Revisar logs de Flutter: `flutter logs`

---

**Versión:** 1.0.0  
**Última actualización:** Diciembre 2026  
**Backend:** https://tri-gestionp.wasmer.app  
**API Base:** https://tri-gestionp.wasmer.app/api/v1
