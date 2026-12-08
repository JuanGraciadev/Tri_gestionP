<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\StoreProduccionRequest;
use App\Models\MateriaPrima;
use App\Models\Produccion;
use App\Models\Producto;
use App\Services\ProduccionService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use RuntimeException;

class ProduccionApiController extends Controller
{
    public function __construct(
        protected ProduccionService $produccionService = new ProduccionService()
    ) {}

    public function index(): JsonResponse
    {
        $producciones = Produccion::with(['producto', 'usuario'])
            ->orderByDesc('id_produccion')
            ->get();

        $productos = Producto::with(['presentaciones' => fn ($q) => $q->where('activo', true)])
            ->where('estado', true)
            ->orderBy('nombre')
            ->get();

        $insumos = MateriaPrima::where('estado', true)
            ->orderBy('nombre')
            ->get(['id_materia_prima', 'nombre', 'stock', 'unidad_medida', 'stock_minimo']);

        return response()->json([
            'ok'           => true,
            'producciones' => $producciones,
            'productos'    => $productos,
            'insumos'      => $insumos,
        ]);
    }

    public function store(StoreProduccionRequest $request): JsonResponse
    {
        $data = $request->validated();

        try {
            $produccion = $this->produccionService->iniciarProduccion(
                $data,
                (int) $request->user()->id_usuario
            );

            return response()->json([
                'ok'         => true,
                'message'    => 'Producción iniciada correctamente.',
                'produccion' => $produccion->load(['producto', 'usuario']),
            ], 201);
        } catch (RuntimeException $e) {
            return response()->json(['ok' => false, 'message' => $e->getMessage()], 422);
        }
    }

    public function finalizar(Request $request, int $id): JsonResponse
    {
        try {
            $produccion = $this->produccionService->finalizarProduccion(
                $id,
                (int) $request->user()->id_usuario
            );

            return response()->json([
                'ok'         => true,
                'message'    => 'Producción finalizada e ingresada al inventario.',
                'produccion' => $produccion->load(['producto', 'usuario']),
            ]);
        } catch (RuntimeException $e) {
            return response()->json(['ok' => false, 'message' => $e->getMessage()], 422);
        }
    }

    public function cancelar(int $id): JsonResponse
    {
        try {
            $produccion = $this->produccionService->cancelarProduccion($id);

            return response()->json([
                'ok'         => true,
                'message'    => 'Producción cancelada y materia prima reintegrada.',
                'produccion' => $produccion->load(['producto', 'usuario']),
            ]);
        } catch (RuntimeException $e) {
            return response()->json(['ok' => false, 'message' => $e->getMessage()], 422);
        }
    }
}
