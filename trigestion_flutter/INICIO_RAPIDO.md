# ⚡ Inicio Rápido - TRIGESTION Flutter

## 🎯 En 5 Minutos

### 1️⃣ Instalar (1 minuto)
```cmd
cd c:\laragon\www\Tri-gestionP\trigestion_flutter
setup.bat
```

### 2️⃣ Verificar URL (30 segundos)
Abre: `lib\core\constants\api_constants.dart`
```dart
static const String baseUrl = 'https://tri-gestionp.wasmer.app'; ✅
```

### 3️⃣ Ejecutar (1 minuto)
```cmd
flutter run
```

### 4️⃣ Login (30 segundos)
Usa credenciales del backend

### 5️⃣ Explorar (2 minutos)
- Dashboard ✅
- Navegación por rol ✅
- Logout ✅

---

## 🔥 Comandos Esenciales

```bash
# Ver ayuda
flutter --help

# Hot reload (mientras app corre)
Presiona 'r'

# Hot restart
Presiona 'R'

# Ver logs
flutter logs

# Regenerar código (después de modificar modelos)
flutter pub run build_runner build --delete-conflicting-outputs

# Limpiar y reinstalar
flutter clean
flutter pub get
flutter run
```

---

## 🎨 Crear Nuevo Feature (Ejemplo: Catálogo)

### Paso 1: Entidad
```dart
// lib/features/catalogo/domain/entities/producto_entity.dart
class ProductoEntity {
  final int id;
  final String nombre;
  final double precio;
  // ...
}
```

### Paso 2: Modelo
```dart
// lib/features/catalogo/data/models/producto_model.dart
@JsonSerializable()
class ProductoModel extends ProductoEntity {
  factory ProductoModel.fromJson(Map<String, dynamic> json) =>
      _$ProductoModelFromJson(json);
}
```

### Paso 3: Generar Código
```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

### Paso 4: BLoC
```dart
// lib/features/catalogo/presentation/bloc/catalogo_bloc.dart
class CatalogoBloc extends Bloc<CatalogoEvent, CatalogoState> {
  // ...
}
```

### Paso 5: UI
```dart
// lib/features/catalogo/presentation/pages/catalogo_page.dart
class CatalogoPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CatalogoBloc, CatalogoState>(
      builder: (context, state) {
        // ... UI
      },
    );
  }
}
```

---

## 🐛 Problemas Comunes

### Error: "Target of URI doesn't exist"
```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

### App no conecta al backend
1. Verifica URL en `api_constants.dart`
2. Verifica que backend esté corriendo en Wasmer
3. Verifica conexión a internet

### Error de compilación
```bash
flutter clean
flutter pub get
flutter run
```

---

## 📚 Documentación

- **README.md** - Documentación técnica
- **SETUP_INSTRUCTIONS.md** - Instalación detallada
- **PROYECTO_COMPLETO.md** - Overview completo
- **INTEGRACION_FLUTTER_LARAVEL.md** - Integración con backend

---

## ✅ Checklist

- [ ] Flutter instalado
- [ ] Dependencias instaladas
- [ ] Código generado
- [ ] App ejecuta
- [ ] Login funciona
- [ ] Dashboard carga

---

## 🚀 ¡Listo para programar!

El proyecto está completamente configurado y funcional.

**Happy Coding! 💻✨**
