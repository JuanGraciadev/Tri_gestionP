@echo off
echo ==========================================
echo TRIGESTION Flutter - Script de Instalacion
echo ==========================================
echo.

echo [1/4] Verificando Flutter...
flutter --version
if errorlevel 1 (
    echo ERROR: Flutter no esta instalado o no esta en el PATH
    pause
    exit /b 1
)
echo.

echo [2/4] Instalando dependencias...
flutter pub get
if errorlevel 1 (
    echo ERROR: Fallo la instalacion de dependencias
    pause
    exit /b 1
)
echo.

echo [3/4] Generando codigo (Retrofit y JSON)...
flutter pub run build_runner build --delete-conflicting-outputs
if errorlevel 1 (
    echo ERROR: Fallo la generacion de codigo
    pause
    exit /b 1
)
echo.

echo [4/4] Verificando instalacion...
flutter analyze
echo.

echo ==========================================
echo Instalacion completada exitosamente!
echo ==========================================
echo.
echo Ahora puedes ejecutar:
echo   flutter run
echo.
echo O abrir el proyecto en tu IDE favorito.
echo.
pause
