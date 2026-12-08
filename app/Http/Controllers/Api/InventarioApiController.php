<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\StoreLoteDetalleRequest;
use App\Http\Requests\StoreLoteRequest;
use App\Http\Requests\UpdateLoteDetalleRequest;
use App\Http\Requests\UpdateLoteRequest;
use App\Models\InventarioMateriaPrima;
use App\Models\InventarioProductos;
use App\Models\Lote;
use App\Models\LoteDetalle;
use App\Models\MovimientoInventario;
use App\Models\Producto;
use App\Services\StockService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;

class InventarioApiController extends Controller
{
    public function productos(): JsonResponse
    {
        $registros = InventarioProductos::with(['producto', 'produccion'])
            ->orderByDesc('id_inventario_producto')
            ->get();

        $productos = Producto::with('categoria')->where('estado', true)->get();
        $stocks    = StockService::disponibleBulk($productos->pluck('id_producto')->all());

        $resumen = $productos->map(fn ($p) => [
            'id_producto'      => $p->id_producto,
            'nombre'           => $p->nombre,
            'categoria'        => $p->categoria->nombre ?? null,
            'stock_disponible' => $stocks[$p->id_producto] ?? 0,
            'stock_minimo'     => (int) ($p->stock_minimo ?? 10),
        ]);

        return response()->json([
            'ok'        => true,
            'resumen'   => $resumen,
            'registros' => $registros,
        ]);
    }

    public function materiasPrimasInventario(): JsonResponse
    {
        $registros = InventarioMateriaPrima::with(['detalle.lote', 'retornable'])
            ->orderByDesc('id_inventario_materia')
            ->get();

        return response()->json([
            'ok'        => true,
            'registros' => $registros,
        ]);
    }

    // ── Lotes ────────────────────────────────────────────────────────────────

    public function lotes(): JsonResponse
    {
        $lotes = Lote::with('usuario')
            ->withCount('detalles')
            ->orderByDesc('id_lote')
            ->get();

        return response()->json([
            'ok'    => true,
            'lotes' => $lotes,
        ]);
    }

    public function storeLote(StoreLoteRequest $request): JsonResponse
    {
        $user = $request->user();
        $lote = Lote::create([
            'codigo_lote' => $request->validated('codigo_lote'),
            'id_usuario'  => $user->id_usuario ?? $user->id,
        ]);

        return response()->json([
            'ok'      => true,
            'message' => 'Lote creado con éxito.',
            'lote'    => $lote,
        ], 201);
    }

    public function updateLote(UpdateLoteRequest $request, Lote $lote): JsonResponse
    {
        $lote->update([
            'codigo_lote' => $request->validated('codigo_lote'),
        ]);

        return response()->json([
            'ok'      => true,
            'message' => 'Lote actualizado.',
            'lote'    => $lote->fresh(),
        ]);
    }

    public function destroyLote(Lote $lote): JsonResponse
    {
        $lote->delete();

        return response()->json([
            'ok'      => true,
            'message' => 'Lote eliminado.',
        ]);
    }

    public function detallesLote(Lote $lote): JsonResponse
    {
        $detalles = $lote->detalles()->orderByDesc('id_detalles')->get();

        return response()->json([
            'ok'       => true,
            'lote'     => $lote,
            'detalles' => $detalles,
        ]);
    }

    public function storeDetalleLote(StoreLoteDetalleRequest $request): JsonResponse
    {
        $data = $request->validated();

        $detalle = LoteDetalle::create([
            'id_lote'     => $data['id_lote'],
            'unidades'    => $data['unidades'],
            'tipo_envase' => $data['tipo_envase'],
            'capacidad'   => $data['capacidad'],
            'proveedor'   => $data['proveedor'],
        ]);

        try {
            $inventario = InventarioMateriaPrima::create([
                'ingreso'        => $detalle->unidades,
                'fecha'          => now()->toDateString(),
                'bodega'         => 'Bodega Principal',
                'id_detalles'    => $detalle->id_detalles,
                'id_retornables' => null,
            ]);

            MovimientoInventario::registrar(
                MovimientoInventario::TIPO_RECURSO_MATERIA_PRIMA,
                $inventario->id_inventario_materia,
                ($detalle->tipo_envase ?? 'Materia Prima') . ' - Lote ' . ($detalle->lote->codigo_lote ?? ''),
                MovimientoInventario::TIPO_ENTRADA,
                (float) $detalle->unidades,
                0,
                (float) $detalle->unidades,
                'LOTE',
                $request->user()->id_usuario,
                $detalle->id_detalles,
                'Ingreso de materia prima por creación de detalle de lote'
            );
        } catch (\Throwable $e) {
            Log::warning('InventarioMateriaPrima insert failed: ' . $e->getMessage());
        }

        return response()->json([
            'ok'      => true,
            'message' => 'Detalle de lote registrado exitosamente.',
            'detalle' => $detalle,
        ], 201);
    }

    public function updateDetalleLote(UpdateLoteDetalleRequest $request, LoteDetalle $detalle): JsonResponse
    {
        $data = $request->validated();

        $detalle->update([
            'unidades'    => $data['unidades'],
            'tipo_envase' => $data['tipo_envase'],
            'capacidad'   => $data['capacidad'],
            'proveedor'   => $data['proveedor'],
        ]);

        InventarioMateriaPrima::where('id_detalles', $detalle->id_detalles)
            ->update(['ingreso' => $detalle->unidades]);

        return response()->json([
            'ok'      => true,
            'message' => 'Detalle de lote actualizado.',
            'detalle' => $detalle->fresh(),
        ]);
    }
}
