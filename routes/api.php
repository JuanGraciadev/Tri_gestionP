<?php

use App\Http\Controllers\Api\AdminUsuarioApiController;
use App\Http\Controllers\Api\AuthApiController;
use App\Http\Controllers\Api\CatalogoApiController;
use App\Http\Controllers\Api\DashboardApiController;
use App\Http\Controllers\Api\DevolucionApiController;
use App\Http\Controllers\Api\InventarioApiController;
use App\Http\Controllers\Api\ProduccionApiController;
use App\Http\Controllers\Api\ReporteApiController;
use App\Http\Controllers\Api\VentaApiController;
use App\Http\Controllers\ChatIAController;
use App\Http\Controllers\MateriaPrimaController;
use App\Http\Controllers\PresentacionProductoController;
use App\Http\Controllers\SolicitudDevolucionController;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| API Routes v1 (Flutter / Mobile App — Laravel Sanctum Bearer Token)
|--------------------------------------------------------------------------
*/

Route::prefix('v1')->group(function () {

    // ── Autenticación Pública ────────────────────────────────────────────────
    Route::prefix('auth')->group(function () {
        Route::post('/login', [AuthApiController::class, 'login']);
        Route::post('/register', [AuthApiController::class, 'register']);
    });

    // ── Catálogo Público (lectura) ───────────────────────────────────────────
    Route::get('/catalogo', [CatalogoApiController::class, 'catalogo']);
    Route::get('/catalogo/{producto}', [CatalogoApiController::class, 'showProducto']);

    // ── Rutas Autenticadas (Sanctum) ─────────────────────────────────────────
    Route::middleware('auth:sanctum')->group(function () {

        // Perfil y sesión
        Route::prefix('auth')->group(function () {
            Route::post('/logout', [AuthApiController::class, 'logout']);
            Route::get('/me', [AuthApiController::class, 'me']);
            Route::put('/profile', [AuthApiController::class, 'updateProfile']);
            Route::put('/password', [AuthApiController::class, 'updatePassword']);
        });

        // Dashboard unificado por rol
        Route::get('/dashboard', [DashboardApiController::class, 'index']);

        // Factura / Comprobante (Admin y Cliente propietario)
        Route::get('/ventas/{id}/factura', [VentaApiController::class, 'factura']);

        // Solicitudes de devolución (Cliente)
        Route::post('/solicitudes-devolucion', [SolicitudDevolucionController::class, 'solicitar']);
        Route::get('/solicitudes-devolucion/mis-solicitudes', [SolicitudDevolucionController::class, 'misSolicitudes']);

        // Asistente IA
        Route::post('/ia/chat', [ChatIAController::class, 'chat']);
        Route::get('/ia/status', [ChatIAController::class, 'status']);

        // ── ROL 3: Cliente ───────────────────────────────────────────────────
        Route::middleware('role:3')->group(function () {
            Route::get('/mis-compras', [VentaApiController::class, 'misCompras']);
            Route::post('/checkout', [VentaApiController::class, 'checkout']);
        });

        // ── ROL 2: Trabajador (Producción) ───────────────────────────────────
        Route::middleware('role:2')->group(function () {
            Route::post('/produccion', [ProduccionApiController::class, 'store']);
            Route::post('/produccion/{id}/finalizar', [ProduccionApiController::class, 'finalizar']);
            Route::post('/produccion/{id}/cancelar', [ProduccionApiController::class, 'cancelar']);
        });

        // ── ROLES 1 y 2: Admin y Trabajador (Planta, Inventario, Devoluciones) ─
        Route::middleware('role:1,2')->group(function () {
            // Lectura de catálogo administrativo y producción
            Route::get('/categorias', [CatalogoApiController::class, 'categorias']);
            Route::get('/productos', [CatalogoApiController::class, 'productos']);
            Route::get('/productos/alertas', [CatalogoApiController::class, 'alertasProductos']);
            Route::get('/produccion', [ProduccionApiController::class, 'index']);

            // Presentaciones (Pacas)
            Route::get('/presentaciones', [PresentacionProductoController::class, 'index']);
            Route::post('/presentaciones', [PresentacionProductoController::class, 'store']);
            Route::put('/presentaciones/{presentacion}', [PresentacionProductoController::class, 'update']);
            Route::delete('/presentaciones/{presentacion}', [PresentacionProductoController::class, 'destroy']);
            Route::get('/productos/{producto}/presentaciones', [PresentacionProductoController::class, 'porProducto']);

            // Inventarios
            Route::get('/inventario/productos', [InventarioApiController::class, 'productos']);
            Route::get('/inventario/materias-primas', [InventarioApiController::class, 'materiasPrimasInventario']);

            // Materias Primas e Insumos
            Route::get('/materias-primas', [MateriaPrimaController::class, 'index']);
            Route::post('/materias-primas', [MateriaPrimaController::class, 'store']);
            Route::put('/materias-primas/{materiaPrima}', [MateriaPrimaController::class, 'update']);
            Route::delete('/materias-primas/{materiaPrima}', [MateriaPrimaController::class, 'destroy']);
            Route::post('/materias-primas/entrada', [MateriaPrimaController::class, 'registrarEntrada']);
            Route::get('/materias-primas/alertas', [MateriaPrimaController::class, 'alertas']);
            Route::patch('/materias-primas/{materiaPrima}/toggle-estado', [MateriaPrimaController::class, 'toggleEstado']);

            // Lotes y Detalles de Lote
            Route::get('/lotes', [InventarioApiController::class, 'lotes']);
            Route::post('/lotes', [InventarioApiController::class, 'storeLote']);
            Route::put('/lotes/{lote}', [InventarioApiController::class, 'updateLote']);
            Route::delete('/lotes/{lote}', [InventarioApiController::class, 'destroyLote']);
            Route::get('/lotes/{lote}/detalles', [InventarioApiController::class, 'detallesLote']);
            Route::post('/lotes/detalles', [InventarioApiController::class, 'storeDetalleLote']);
            Route::put('/lotes/detalles/{detalle}', [InventarioApiController::class, 'updateDetalleLote']);

            // Devoluciones y Solicitudes de Devolución
            Route::get('/devoluciones', [DevolucionApiController::class, 'index']);
            Route::post('/devoluciones', [DevolucionApiController::class, 'store']);
            Route::get('/solicitudes-devolucion', [SolicitudDevolucionController::class, 'index']);
            Route::post('/solicitudes-devolucion/{solicitud}/procesar', [SolicitudDevolucionController::class, 'procesar']);
            Route::post('/solicitudes-devolucion/marcar-leidas', [SolicitudDevolucionController::class, 'marcarLeidas']);
        });

        // ── ROL 1: Administrador ─────────────────────────────────────────────
        Route::middleware('role:1')->group(function () {
            // Usuarios
            Route::get('/admin/usuarios', [AdminUsuarioApiController::class, 'index']);
            Route::post('/admin/usuarios', [AdminUsuarioApiController::class, 'store']);
            Route::put('/admin/usuarios/{usuario}', [AdminUsuarioApiController::class, 'update']);
            Route::patch('/admin/usuarios/{usuario}/toggle-estado', [AdminUsuarioApiController::class, 'toggleEstado']);

            // Categorías CRUD
            Route::post('/categorias', [CatalogoApiController::class, 'storeCategoria']);
            Route::put('/categorias/{categoria}', [CatalogoApiController::class, 'updateCategoria']);
            Route::delete('/categorias/{categoria}', [CatalogoApiController::class, 'destroyCategoria']);
            Route::patch('/categorias/{categoria}/toggle-estado', [CatalogoApiController::class, 'toggleEstadoCategoria']);

            // Productos CRUD
            Route::post('/productos', [CatalogoApiController::class, 'storeProducto']);
            Route::put('/productos/{producto}', [CatalogoApiController::class, 'updateProducto']);
            Route::delete('/productos/{producto}', [CatalogoApiController::class, 'destroyProducto']);
            Route::patch('/productos/{producto}/toggle-estado', [CatalogoApiController::class, 'toggleEstadoProducto']);

            // Ventas y POS
            Route::get('/ventas', [VentaApiController::class, 'index']);
            Route::get('/ventas/{id}', [VentaApiController::class, 'show']);
            Route::post('/ventas/pos', [VentaApiController::class, 'crearPOS']);
            Route::patch('/ventas/{id}/estado', [VentaApiController::class, 'cambiarEstado']);
            Route::patch('/ventas/{id}/estado-pago', [VentaApiController::class, 'cambiarEstadoPago']);

            // Reportes
            Route::get('/reportes', [ReporteApiController::class, 'index']);
        });
    });
});
