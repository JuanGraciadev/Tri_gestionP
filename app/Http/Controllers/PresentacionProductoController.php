<?php

namespace App\Http\Controllers;

use App\Models\MateriaPrima;
use App\Models\PresentacionProducto;
use App\Models\Producto;
use Illuminate\Http\Request;

class PresentacionProductoController extends Controller
{
    /**
     * Helper para enriquecer las presentaciones con nombres, stocks y unidades de materia prima.
     */
    private function enriquecerPresentaciones($presentaciones)
    {
        $mpMap    = MateriaPrima::pluck('nombre', 'id_materia_prima')->toArray();
        $mpStock  = MateriaPrima::pluck('stock', 'id_materia_prima')->toArray();
        $mpUnidad = MateriaPrima::pluck('unidad_medida', 'id_materia_prima')->toArray();

        return $presentaciones->map(function ($p) use ($mpMap, $mpStock, $mpUnidad) {
            $p->materiales_por_unidad = collect($p->materiales_por_unidad ?? [])->map(function ($m) use ($mpMap, $mpStock, $mpUnidad) {
                $id = (int) ($m['id_materia_prima'] ?? 0);
                return [
                    'id_materia_prima' => $id,
                    'nombre'           => $mpMap[$id] ?? ($m['nombre'] ?? 'Materia Prima #' . $id),
                    'cantidad'         => (float) ($m['cantidad'] ?? 1),
                    'unidad_medida'    => $mpUnidad[$id] ?? ($m['unidad_medida'] ?? 'uds'),
                    'stock'            => (float) ($mpStock[$id] ?? 0),
                ];
            })->values()->all();

            $p->materiales_por_paca = collect($p->materiales_por_paca ?? [])->map(function ($m) use ($mpMap, $mpStock, $mpUnidad) {
                $id = (int) ($m['id_materia_prima'] ?? 0);
                return [
                    'id_materia_prima' => $id,
                    'nombre'           => $mpMap[$id] ?? ($m['nombre'] ?? 'Materia Prima #' . $id),
                    'cantidad'         => (float) ($m['cantidad'] ?? 1),
                    'unidad_medida'    => $mpUnidad[$id] ?? ($m['unidad_medida'] ?? 'uds'),
                    'stock'            => (float) ($mpStock[$id] ?? 0),
                ];
            })->values()->all();

            return $p;
        });
    }

    /**
     * Listar presentaciones de un producto o todas.
     */
    public function index(Request $request, ?int $idProducto = null)
    {
        $query = PresentacionProducto::with('producto')->where('activo', true);

        if ($idProducto) {
            $query->where('id_producto', $idProducto);
        } elseif ($request->filled('id_producto')) {
            $query->where('id_producto', (int) $request->id_producto);
        }

        $presentaciones = $query->orderBy('unidades_por_paca')->get();
        $enriquecidas   = $this->enriquecerPresentaciones($presentaciones);

        return response()->json([
            'ok'   => true,
            'data' => $enriquecidas,
        ]);
    }

    /**
     * Almacenar una nueva presentación (paca).
     */
    public function store(Request $request)
    {
        $data = $request->validate([
            'id_producto'           => 'required|exists:producto,id_producto',
            'nombre'                => 'required|string|max:120',
            'unidades_por_paca'     => 'required|integer|min:1',
            'precio_paca'           => 'nullable|numeric|min:0',
            'materiales_por_unidad' => 'nullable|array',
            'materiales_por_paca'   => 'nullable|array',
            'activo'                => 'nullable|boolean',
        ]);

        if (empty($data['precio_paca']) || (float)$data['precio_paca'] <= 0) {
            $prod = Producto::find($data['id_producto']);
            $data['precio_paca'] = $prod ? round((float)$prod->precio * (int)$data['unidades_por_paca'], 2) : 0;
        }

        // Limpiar filas vacías de materiales
        if (!empty($data['materiales_por_unidad'])) {
            $data['materiales_por_unidad'] = array_values(array_filter($data['materiales_por_unidad'], function ($m) {
                return !empty($m['id_materia_prima']) && (float)($m['cantidad'] ?? 0) > 0;
            }));
        }

        if (!empty($data['materiales_por_paca'])) {
            $data['materiales_por_paca'] = array_values(array_filter($data['materiales_por_paca'], function ($m) {
                return !empty($m['id_materia_prima']) && (float)($m['cantidad'] ?? 0) > 0;
            }));
        }

        $pres = PresentacionProducto::create($data);

        return response()->json([
            'ok'      => true,
            'message' => "Presentación \"{$pres->nombre}\" configurada correctamente.",
            'data'    => $pres,
        ], 201);
    }

    /**
     * Actualizar una presentación existente.
     */
    public function update(Request $request, PresentacionProducto $presentacion)
    {
        $data = $request->validate([
            'nombre'                => 'sometimes|string|max:120',
            'unidades_por_paca'     => 'sometimes|integer|min:1',
            'precio_paca'           => 'sometimes|nullable|numeric|min:0',
            'materiales_por_unidad' => 'sometimes|nullable|array',
            'materiales_por_paca'   => 'sometimes|nullable|array',
            'activo'                => 'sometimes|boolean',
        ]);

        if (isset($data['materiales_por_unidad']) && is_array($data['materiales_por_unidad'])) {
            $data['materiales_por_unidad'] = array_values(array_filter($data['materiales_por_unidad'], function ($m) {
                return !empty($m['id_materia_prima']) && (float)($m['cantidad'] ?? 0) > 0;
            }));
        }

        if (isset($data['materiales_por_paca']) && is_array($data['materiales_por_paca'])) {
            $data['materiales_por_paca'] = array_values(array_filter($data['materiales_por_paca'], function ($m) {
                return !empty($m['id_materia_prima']) && (float)($m['cantidad'] ?? 0) > 0;
            }));
        }

        $presentacion->update($data);

        return response()->json([
            'ok'      => true,
            'message' => 'Presentación actualizada correctamente.',
            'data'    => $presentacion->fresh(),
        ]);
    }

    /**
     * Eliminar (o desactivar) una presentación.
     */
    public function destroy(PresentacionProducto $presentacion)
    {
        $nombre = $presentacion->nombre;
        $presentacion->delete();

        return response()->json([
            'ok'      => true,
            'message' => "La presentación \"{$nombre}\" ha sido eliminada.",
        ]);
    }

    /**
     * Listar presentaciones de un producto específico.
     */
    public function porProducto(Producto $producto)
    {
        $presentaciones = $producto->presentaciones()->where('activo', true)->orderBy('unidades_por_paca')->get();
        $enriquecidas   = $this->enriquecerPresentaciones($presentaciones);

        return response()->json([
            'ok'   => true,
            'data' => $enriquecidas,
        ]);
    }
}

