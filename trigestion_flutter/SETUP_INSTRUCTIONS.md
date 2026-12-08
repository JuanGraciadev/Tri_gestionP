# 🚀 Instrucciones de Configuración - TRIGESTION Flutter

## 📋 Prerequisitos

Antes de comenzar, asegúrate de tener instalado:

- **Flutter SDK:** ^3.13.7 o superior
- **Android Studio** o **VS Code** con extensión de Flutter
- **Git**
- Un dispositivo Android/iOS o emulador configurado

## 🛠️ Instalación Paso a Paso

### 1. Verificar Flutter

```bash
flutter doctor -v
```

Asegúrate de que todo esté en verde ✅. Si hay problemas, sigue las instrucciones de Flutter.

### 2. Instalar Dependencias

```bash
cd trigestion_flutter
flutter pub get
```

Este comando descargará todas las dependencias definidas en `pubspec.yaml`.

### 3. Generar Código

**IMPORTANTE:** Este paso es obligatorio antes de ejecutar la app por primera vez.

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

Este comando generará:
- `*.g.dart` para serialización JSON de modelos
- `api_client.g.dart` para el cliente Retrofit

Verás algo como:
```
[INFO] Generating build script completed, took 342ms
[INFO] Reading cached asset graph completed, took 56ms
[INFO] Checking for updates since last build completed, took 523ms
[INFO] Running build completed, took 12.3s
[INFO] Caching finalized dependency graph completed, took 32ms
[INFO] Succeeded after 13.2s with 42 outputs
```

### 4. Verificar Configuración del Backend

Abre el archivo: `lib/core/constants/api_constants.dart`

```dart
class ApiConstants {
  static const String baseUrl = 'https://tri-gestionp.wasmer.app';
  static const String apiBaseUrl = '$baseUrl/api/v1';
  // ...
}
```

**Verifica que la URL apunte a tu backend en Wasmer.**

### 5. Ejecutar la Aplicación

#### En Android:

```bash
flutter run
```

#### En iOS (requiere Mac):

```bash
flutter run -d ios
```

#### En Web (solo desarrollo):

```bash
flutter run -d chrome
```

### 6. Probar el Login

Usa las credenciales de un usuario de prueba del backend:

**Administrador:**
- Email: `admin@trigestion.com`
- Password: (consultar backend)

**Trabajador:**
- Email: `trabajador@trigestion.com`
- Password: (consultar backend)

**Cliente:**
- Email: `cliente@trigestion.com`
- Password: (consultar backend)

## 🔧 Configuración de IDE

### VS Code

Instala las siguientes extensiones:
- Flutter
- Dart
- Error Lens (opcional, pero recomendado)

### Android Studio

Instala los plugins:
- Flutter
- Dart

## 📱 Configuración de Emulador

### Android Emulator

```bash
# Listar emuladores disponibles
flutter emulators

# Crear un nuevo emulador
flutter emulators --create

# Iniciar un emulador
flutter emulators --launch <emulator_id>
```

### iOS Simulator (Solo Mac)

```bash
open -a Simulator
```

## 🧪 Verificar que Todo Funciona

### 1. Ejecutar Análisis de Código

```bash
flutter analyze
```

No deberías ver errores críticos.

### 2. Ejecutar Tests (cuando estén disponibles)

```bash
flutter test
```

### 3. Hot Reload

Una vez la app esté corriendo:
- Presiona `r` para hot reload
- Presiona `R` para hot restart
- Presiona `q` para salir

## 🐛 Solución de Problemas Comunes

### Error: "Target of URI doesn't exist"

**Solución:**
```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

### Error: "MissingPluginException"

**Solución:**
```bash
flutter clean
flutter pub get
flutter run
```

### Error: "Gradle build failed"

**Solución:**
```bash
cd android
./gradlew clean
cd ..
flutter run
```

### Error: "CocoaPods not installed" (iOS)

**Solución:**
```bash
sudo gem install cocoapods
cd ios
pod install
cd ..
flutter run
```

### La app no se conecta al backend

**Verificar:**
1. ¿El backend está corriendo en Wasmer?
2. ¿La URL en `api_constants.dart` es correcta?
3. ¿Tienes conexión a internet?
4. ¿Estás en un emulador o dispositivo físico?

**Para emulador Android:**
- Si el backend está en `localhost`, usa `10.0.2.2` en lugar de `localhost`

### Error: "Null check operator used on a null value"

**Solución:**
1. Asegúrate de haber ejecutado el build_runner
2. Verifica que todos los modelos tienen los archivos `.g.dart`

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

## 📚 Siguiente Paso: Desarrollo

Una vez que la app esté corriendo correctamente, puedes empezar a desarrollar:

1. **Implementar Catálogo:** `lib/features/catalogo/`
2. **Implementar Carrito:** `lib/features/carrito/`
3. **Implementar Producción:** `lib/features/produccion/`
4. **Agregar Tests:** `test/`

## 📞 Ayuda

Si encuentras problemas:

1. Revisa los logs: `flutter logs`
2. Consulta Flutter Doctor: `flutter doctor -v`
3. Revisa la documentación del backend
4. Verifica que el backend en Wasmer esté activo

## ✅ Checklist de Verificación

Antes de considerar la configuración completa:

- [ ] `flutter doctor` sin errores
- [ ] Dependencias instaladas (`flutter pub get`)
- [ ] Código generado (`build_runner`)
- [ ] URL del backend configurada
- [ ] App corriendo sin errores
- [ ] Login funcional
- [ ] Dashboard carga correctamente
- [ ] Navegación entre pantallas funciona

---

**¡Listo!** Ahora tienes el proyecto Flutter configurado y conectado al backend TRIGESTION en Wasmer. 🎉
