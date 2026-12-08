<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\StoreDevolucionRequest;
use App\Models\DevolucionRetornables;
use Illuminate\Http\JsonResponse;

class DevolucionApiController extends Controller
{
    public function index(): JsonResponse
    {
        $balances  = DevolucionRetornables::obtenerBalancesClientes();
        $historial = DevolucionRetornables::with(['producto', 'usuario'])
            ->orderByDesc('fecha')
            ->get();

        return response()->json([
            'ok'        => true,
            'balances'  => $balances,
            'historial' => $historial,
            'resumen'   => [
                'total_entregados' => array_sum(array_column($balances, 'total_entregado')),
                'total_devueltos'  => array_sum(array_column($balances, 'total_devuelto')),
                'total_en_consumo' => array_sum(array_column($balances, 'en_consumo')),
            ],
        ]);
    }

    public function store(StoreDevolucionRequest $request): JsonResponse
    {
        $idUsuario  = (int) $request->id_usuario;
        $idProducto = (int) $request->id_producto;
        $cantidad   = (int) $request->cantidad;
        $bodega     = $request->input('bodega', 'Bodega Principal');
        $danado     = $request->input('estado_envase') === 'danado';

        $balances = DevolucionRetornables::obtenerBalancesClientes();
        $match = null;
        foreach ($balances as $b) {
            if ($b['id_usuario'] == $idUsuario && $b['id_producto'] == $idProducto) {
                $match = $b;
                break;
            }
        }

        $enConsumo = $match ? $match['en_consumo'] : 0;
        if ($cantidad > $enConsumo) {
            return response()->json([
                'ok'      => false,
                'message' => "El cliente solo tiene {$enConsumo} envase(s) en consumo pendientes de devolución.",
            ], 422);
        }

        $exito = DevolucionRetornables::registrarDevolucion($idUsuario, $idProducto, $cantidad, $bodega, $danado);

        if (!$exito) {
            return response()->json([
                'ok'      => false,
                'message' => 'No se pudo procesar la devolución.',
            ], 500);
        }

        return response()->json([
            'ok'      => true,
            'message' => $danado
                ? "Se registraron {$cantidad} envase(s) como dañados."
                : "Se recibieron {$cantidad} envase(s) y reingresaron a materia prima.",
        ], 201);
    }
}
