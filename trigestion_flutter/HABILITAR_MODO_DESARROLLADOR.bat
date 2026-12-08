@echo off
echo ========================================
echo HABILITAR MODO DESARROLLADOR EN WINDOWS
echo ========================================
echo.
echo Este script abrira la configuracion de Windows
echo para que puedas habilitar el Modo Desarrollador.
echo.
echo PASOS A SEGUIR:
echo 1. Se abrira la ventana de Configuracion
echo 2. Busca la opcion "Modo de desarrollador"
echo 3. Activa el interruptor
echo 4. Cierra la ventana
echo 5. Vuelve aqui y ejecuta: flutter pub get
echo.
pause
echo.
echo Abriendo configuracion...
start ms-settings:developers
echo.
echo Una vez habilitado el Modo Desarrollador, ejecuta:
echo   flutter pub get
echo   flutter run
echo.
echo O para generar el APK:
echo   flutter build apk --release
echo.
pause
