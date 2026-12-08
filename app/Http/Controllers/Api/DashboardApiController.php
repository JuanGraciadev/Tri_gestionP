<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\DevolucionRetornables;
use App\Models\Lote;
use App\Models\MateriaPrima;
use App\Models\Produccion;
use App\Models\Producto;
use App\Models\SolicitudDevolucion;
use App\Models\User;
use App\Models\Venta;
use App\Services\StockService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class DashboardApiController extends Controller
{
    /**
     * Retorna métricas y resumen del dashboard según el rol del usuario autenticado.
     */
    public function index(Request $request): JsonResponse
    {
        $user = $request->user();
        $rol = (int) $user->id_rol;

        if ($rol === 1) {
            $alertasProductos = StockService::alertas();
            $alertasMp = MateriaPrima::where('estado', true)
                ->whereColumn('stock', '<=', 'stock_minimo')
                ->count();

            return response()->json([
                'ok'   => true,
                'rol'  => 'admin',
                'data' => [
                    'total_usuarios'        => User::count(),
                    'usuarios_activos'      => User::where('estado', 1)->count(),
                    'total_productos'       => Producto::where('estado', true)->count(),
                    'ventas_totales'        => (float) Venta::where('estado', '!=', 'Cancelado')->sum('total'),
                    'pedidos_pendientes'    => Venta::where('estado', 'Pendiente')->count(),
                    'pedidos_en_camino'     => Venta::where('estado', 'En Camino')->count(),
                    'producciones_activas'  => Produccion::where('estado', 'En Proceso')->count(),
                    'alertas_stock_count'   => count($alertasProductos) + $alertasMp,
                    'solicitudes_pendientes'=> SolicitudDevolucion::where('estado', 'Pendiente')->count(),
                    'ultimos_pedidos'       => Venta::with('cliente.usuario')->orderByDesc('id_venta')->limit(5)->get(),
                ],
            ]);
        }

        if ($rol === 2) {
            return response()->json([
                'ok'   => true,
                'rol'  => 'trabajador',
                'data' => [
                    'producciones_en_proceso'  => Produccion::where('estado', 'En Proceso')->count(),
                    'producciones_finalizadas' => Produccion::where('estado', 'Finalizado')->count(),
                    'total_lotes'              => Lote::count(),
                    'alertas_materia_prima'    => MateriaPrima::where('estado', true)
                        ->whereColumn('stock', '<=', 'stock_minimo')
                        ->count(),
                    'alertas_productos'        => count(StockService::alertas()),
                    'solicitudes_devolucion'   => SolicitudDevolucion::where('estado', 'Pendiente')->count(),
                    'ultimas_producciones'     => Produccion::with('producto')->orderByDesc('id_produccion')->limit(5)->get(),
                ],
            ]);
        }

        // Rol 3: Cliente
        $balances = collect(DevolucionRetornables::obtenerBalancesClientes())
            ->where('id_usuario', $user->id_usuario)
            ->values();

        return response()->json([
            'ok'   => true,
            'rol'  => 'cliente',
            'data' => [
                'total_pedidos'       => Venta::where('id_usuario', $user->id_usuario)->count(),
                'pedidos_en_proceso'  => Venta::where('id_usuario', $user->id_usuario)->whereIn('estado', ['Pendiente', 'En Proceso', 'En Camino'])->count(),
                'pedidos_entregados'  => Venta::where('id_usuario', $user->id_usuario)->where('estado', 'Entregado')->count(),
                'envases_en_consumo'  => (int) $balances->sum('en_consumo'),
                'balances_envases'    => $balances,
                'ultimos_pedidos'     => Venta::with('detalles.producto')->where('id_usuario', $user->id_usuario)->orderByDesc('id_venta')->limit(5)->get(),
            ],
        ]);
    }
}
