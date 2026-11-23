<?php

namespace App\Http\Controllers;

use App\Models\InventarioProductos;
use App\Models\Producto;
use App\Services\StockService;
use Illuminate\View\View;

class InventarioProductosController extends Controller
{
    /**
     * Display the complete product inventory listing.
     *
     * Shows every inventario_productos entry with its related production,
     * product and user data — exactly as written by ProduccionController::finalizar().
     *
     * Stock available = total produced − total sold in confirmed sales.
     */
    public function index(): View
    {
        $inventario = InventarioProductos::with(['produccion', 'producto', 'usuario'])
            ->orderByDesc('id_inventario')
            ->paginate(15);

        // Stock REAL disponible por producto (producido − vendido) — solo 2 queries
        $productosIds    = InventarioProductos::pluck('id_producto')->unique()->values()->toArray();
        $stockDisponible = StockService::disponibleBulk($productosIds);

        // Ventas confirmadas por producto (Salidas de producto terminado)
        $ventasPorProducto = \Illuminate\Support\Facades\DB::table('detalle_venta as dv')
            ->selectRaw('dv.id_producto, SUM(dv.cantidad) as total')
            ->join('venta as v', 'dv.id_venta', '=', 'v.id_venta')
            ->whereIn('v.estado', ['En Proceso', 'Entregado'])
            ->whereIn('dv.id_producto', $productosIds)
            ->groupBy('dv.id_producto')
            ->pluck('total', 'id_producto')
            ->map(fn($v) => (int) $v)
            ->toArray();

        // KPIs históricos y en tiempo real
        $totalUnidadesProducidas  = (int) InventarioProductos::sum('cantidad');
        $totalUnidadesVendidas    = (int) array_sum($ventasPorProducto);
        $totalUnidadesDisponibles = (int) array_sum($stockDisponible);
        $totalEntradas            = InventarioProductos::count();
        $productosConStock        = count(array_filter($stockDisponible, fn($s) => $s > 0));
        $productosDistintos       = count($productosIds);

        return view('inventario.productos', compact(
            'inventario',
            'stockDisponible',
            'ventasPorProducto',
            'totalUnidadesProducidas',
            'totalUnidadesVendidas',
            'totalUnidadesDisponibles',
            'totalEntradas',
            'productosConStock',
            'productosDistintos'
        ));
    }
}
