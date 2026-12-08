<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\PresentacionProducto;
use App\Models\Producto;
use App\Models\Venta;
use App\Services\StockService;
use App\Services\VentaService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use RuntimeException;

class VentaApiController extends Controller
{
    public function __construct(
        protected VentaService $ventaService = new VentaService()
    ) {}

    /**
     * Lista paginada de ventas y pedidos (Admin).
     */
    public function index(Request $request): JsonResponse
    {
        $query = Venta::with(['cliente.usuario', 'detalles.producto'])
            ->orderByDesc('id_venta');

        if ($request->filled('estado')) {
            $query->where('estado', $request->query('estado'));
        }
        if ($request->filled('estado_pago')) {
            $query->where('estado_pago', $request->query('estado_pago'));
        }

        $ventas = $query->paginate((int) $request->query('per_page', 15));

        return response()->json([
            'ok'     => true,
            'ventas' => $ventas,
        ]);
    }

    /**
     * Detalle de una venta específica (Admin).
     */
    public function show(int $id): JsonResponse
    {
        $venta = Venta::with(['cliente.usuario', 'usuario', 'detalles.producto'])->find($id);
        if (!$venta) {
            return response()->json(['ok' => false, 'message' => 'Venta no encontrada.'], 404);
        }

        return response()->json([
            'ok'    => true,
            'venta' => $venta,
        ]);
    }

    /**
     * Registra una venta POS desde Flutter (Admin).
     */
    public function crearPOS(Request $request): JsonResponse
    {
        $data = $request->validate([
            'id_cliente'            => ['required', 'integer', 'exists:usuarios,id_usuario'],
            'metodo_pago'           => ['nullable', 'string', 'max:50'],
            'notas'                 => ['nullable', 'string', 'max:500'],
            'items'                 => ['required', 'array', 'min:1'],
            'items.*.id_producto'   => ['required', 'integer', 'exists:producto,id_producto'],
            'items.*.cantidad'      => ['required', 'integer', 'min:1'],
            'items.*.descuento'     => ['nullable', 'numeric', 'min:0'],
        ]);

        $productosMap = Producto::whereIn('id_producto', collect($data['items'])->pluck('id_producto'))
            ->get()
            ->keyBy('id_producto');

        $items = [];
        foreach ($data['items'] as $item) {
            $prod = $productosMap[$item['id_producto']];
            $items[] = [
                'id_producto'     => (int) $prod->id_producto,
                'cantidad'        => (int) $item['cantidad'],
                'precio_unitario' => (float) $prod->precio,
                'descuento'       => (float) ($item['descuento'] ?? 0),
            ];
        }

        try {
            $result = $this->ventaService->procesarVentaPOS(
                (int) $data['id_cliente'],
                $items,
                $data['notas'] ?? 'Venta en punto de venta',
                (int) $request->user()->id_usuario,
                $data['metodo_pago'] ?? 'Efectivo'
            );

            return response()->json([
                'ok'      => true,
                'message' => "Venta #{$result['id']} registrada correctamente.",
                'venta'   => $result,
            ], 201);
        } catch (RuntimeException $e) {
            return response()->json(['ok' => false, 'message' => $e->getMessage()], 422);
        }
    }

    /**
     * Cambia el estado de un pedido (Admin).
     */
    public function cambiarEstado(Request $request, int $id): JsonResponse
    {
        $data = $request->validate([
            'estado' => ['required', 'string', 'in:Pendiente,En Camino,Entregado,Cancelado'],
        ]);

        try {
            $venta = $this->ventaService->cambiarEstado($id, $data['estado']);

            return response()->json([
                'ok'      => true,
                'message' => 'Estado del pedido actualizado.',
                'venta'   => $venta,
            ]);
        } catch (RuntimeException $e) {
            return response()->json(['ok' => false, 'message' => $e->getMessage()], 422);
        }
    }

    /**
     * Cambia el estado de pago de un pedido (Admin).
     */
    public function cambiarEstadoPago(Request $request, int $id): JsonResponse
    {
        $data = $request->validate([
            'estado_pago' => ['required', 'string', 'in:Pendiente,Confirmado,Rechazado'],
        ]);

        try {
            $venta = $this->ventaService->cambiarEstadoPago($id, $data['estado_pago']);

            return response()->json([
                'ok'      => true,
                'message' => 'Estado de pago actualizado.',
                'venta'   => $venta,
            ]);
        } catch (RuntimeException $e) {
            return response()->json(['ok' => false, 'message' => $e->getMessage()], 422);
        }
    }

    /**
     * Comprobante / factura en JSON para Flutter.
     */
    public function factura(Request $request, int $id): JsonResponse
    {
        $venta = Venta::with(['detalles.producto', 'cliente.usuario', 'usuario'])->find($id);
        if (!$venta) {
            return response()->json(['ok' => false, 'message' => 'Venta no encontrada.'], 404);
        }

        $user = $request->user();
        if ((int) $user->id_rol === 2) {
            return response()->json(['ok' => false, 'message' => 'No autorizado para el rol trabajador.'], 403);
        }

        if ((int) $user->id_rol === 3) {
            $esPropia = ((int) $venta->id_usuario === (int) $user->id_usuario)
                || ((int) ($venta->cliente?->id_usuario ?? 0) === (int) $user->id_usuario);
            if (!$esPropia) {
                return response()->json(['ok' => false, 'message' => 'No autorizado para ver esta factura.'], 403);
            }
        }

        $items = $venta->detalles->map(fn ($d) => [
            'id_producto'     => $d->id_producto,
            'producto'        => $d->producto->nombre ?? 'Producto',
            'cantidad'        => $d->cantidad,
            'precio_unitario' => (float) $d->precio_unitario,
            'subtotal'        => (float) ($d->cantidad * $d->precio_unitario),
        ]);

        return response()->json([
            'ok'      => true,
            'factura' => [
                'id_venta'    => $venta->id_venta,
                'fecha'       => $venta->fecha ? \Carbon\Carbon::parse($venta->fecha)->format('d/m/Y H:i') : '',
                'total'       => (float) $venta->total,
                'estado'      => $venta->estado,
                'estado_pago' => $venta->estado_pago ?? 'Pendiente',
                'metodo_pago' => $venta->metodo_pago ?? 'Efectivo',
                'cliente'     => $venta->cliente?->usuario?->nombres ?? 'Cliente Mostrador',
                'notas'       => $venta->notas,
                'items'       => $items,
            ],
        ]);
    }

    /**
     * Historial de compras del cliente autenticado.
     */
    public function misCompras(Request $request): JsonResponse
    {
        $compras = Venta::with(['detalles.producto'])
            ->where('id_usuario', $request->user()->id_usuario)
            ->orderByDesc('id_venta')
            ->get();

        return response()->json([
            'ok'      => true,
            'compras' => $compras,
        ]);
    }

    /**
     * Checkout stateless para Flutter (Cliente): recibe ítems por unidad o paca.
     */
    public function checkout(Request $request): JsonResponse
    {
        $data = $request->validate([
            'notas'                     => ['nullable', 'string', 'max:500'],
            'items'                     => ['required', 'array', 'min:1'],
            'items.*.id_producto'       => ['required', 'integer', 'exists:producto,id_producto'],
            'items.*.cantidad'          => ['required', 'integer', 'min:1'],
            'items.*.id_presentacion'   => ['nullable', 'integer', 'exists:presentaciones_producto,id_presentacion'],
        ]);

        $carrito = [];
        foreach ($data['items'] as $idx => $item) {
            $producto = Producto::where('estado', true)->find($item['id_producto']);
            if (!$producto) {
                return response()->json([
                    'ok'      => false,
                    'message' => "El producto #{$item['id_producto']} no está disponible.",
                ], 422);
            }

            $stock = StockService::disponible($producto->id_producto);
            $cantidad = (int) $item['cantidad'];

            if (!empty($item['id_presentacion'])) {
                $pres = PresentacionProducto::where('id_presentacion', $item['id_presentacion'])
                    ->where('id_producto', $producto->id_producto)
                    ->where('activo', true)
                    ->first();

                if (!$pres) {
                    return response()->json([
                        'ok'      => false,
                        'message' => "Presentación de paca no válida para {$producto->nombre}.",
                    ], 422);
                }

                $unidadesPorPaca = (int) $pres->unidades_por_paca;
                $unidadesTotales = $cantidad * $unidadesPorPaca;

                if ($unidadesTotales > $stock) {
                    return response()->json([
                        'ok'      => false,
                        'message' => "Stock insuficiente para {$producto->nombre} (solicitado: {$unidadesTotales} uds, disponible: {$stock} uds).",
                    ], 422);
                }

                $carrito['paca_' . $idx] = [
                    'id_producto'       => $producto->id_producto,
                    'nombre'            => $producto->nombre,
                    'precio_unitario'   => round((float) $pres->precio_paca / $unidadesPorPaca, 4),
                    'cantidad'          => $unidadesTotales,
                    'es_paca'           => true,
                    'id_presentacion'   => $pres->id_presentacion,
                    'unidades_por_paca' => $unidadesPorPaca,
                    'precio_paca'       => (float) $pres->precio_paca,
                    'etiqueta'          => $pres->nombre,
                ];
            } else {
                if ($cantidad > $stock) {
                    return response()->json([
                        'ok'      => false,
                        'message' => "Stock insuficiente para {$producto->nombre} (disponible: {$stock} uds).",
                    ], 422);
                }

                $carrito['unit_' . $idx] = [
                    'id_producto'       => $producto->id_producto,
                    'nombre'            => $producto->nombre,
                    'precio_unitario'   => (float) $producto->precio,
                    'cantidad'          => $cantidad,
                    'es_paca'           => false,
                    'unidades_por_paca' => 1,
                ];
            }
        }

        try {
            $result = $this->ventaService->procesarCompraOnline(
                $carrito,
                $data['notas'] ?? null,
                (int) $request->user()->id_usuario
            );

            return response()->json([
                'ok'      => true,
                'message' => "¡Pedido #{$result['id']} realizado con éxito!",
                'venta'   => $result,
            ], 201);
        } catch (RuntimeException $e) {
            return response()->json(['ok' => false, 'message' => $e->getMessage()], 422);
        }
    }
}
