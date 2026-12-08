<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\StoreCategoriaRequest;
use App\Http\Requests\StoreProductoRequest;
use App\Http\Requests\UpdateCategoriaRequest;
use App\Http\Requests\UpdateProductoRequest;
use App\Models\Categoria;
use App\Models\PresentacionProducto;
use App\Models\Producto;
use App\Services\StockService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class CatalogoApiController extends Controller
{
    /**
     * Catálogo público/cliente de productos activos con stock y presentaciones.
     */
    public function catalogo(Request $request): JsonResponse
    {
        $filtroCat = $request->query('cat');
        $buscar    = trim((string) $request->query('buscar', ''));
        $precioMin = $request->query('precio_min');
        $precioMax = $request->query('precio_max');

        $query = Producto::with([
            'categoria',
            'presentaciones' => fn ($q) => $q->where('activo', true)->orderBy('unidades_por_paca'),
        ])->where('estado', true);

        if ($filtroCat) {
            $query->where('id_categoria', $filtroCat);
        }

        if ($buscar !== '') {
            $query->where(function ($q) use ($buscar) {
                $q->where('nombre', 'like', "%{$buscar}%");
                if (is_numeric($buscar)) {
                    $q->orWhere('id_producto', (int) $buscar);
                }
            });
        }

        if ($precioMin !== null && is_numeric($precioMin)) {
            $query->where('precio', '>=', (float) $precioMin);
        }
        if ($precioMax !== null && is_numeric($precioMax)) {
            $query->where('precio', '<=', (float) $precioMax);
        }

        $productos = $query->orderByDesc('id_producto')->get();
        $stocks    = StockService::disponibleBulk($productos->pluck('id_producto')->all());

        $data = $productos->map(function ($p) use ($stocks) {
            $arr = $p->toArray();
            $arr['stock_disponible'] = $stocks[$p->id_producto] ?? 0;
            $arr['img_url'] = $p->img ? asset($p->img) : null;
            return $arr;
        });

        return response()->json([
            'ok'         => true,
            'productos'  => $data,
            'categorias' => Categoria::where('estado', true)->orderBy('nombre')->get(),
        ]);
    }

    /**
     * Detalle de un producto específico.
     */
    public function showProducto(Producto $producto): JsonResponse
    {
        $producto->load([
            'categoria',
            'presentaciones' => fn ($q) => $q->where('activo', true)->orderBy('unidades_por_paca'),
        ]);

        $arr = $producto->toArray();
        $arr['stock_disponible'] = StockService::disponible($producto->id_producto);
        $arr['img_url'] = $producto->img ? asset($producto->img) : null;

        return response()->json([
            'ok'       => true,
            'producto' => $arr,
        ]);
    }

    // ── Categorías (Admin / Trabajador) ──────────────────────────────────────

    public function categorias(): JsonResponse
    {
        $categorias = Categoria::withCount('productos')
            ->orderByDesc('id_categoria')
            ->get();

        return response()->json([
            'ok'         => true,
            'categorias' => $categorias,
        ]);
    }

    public function storeCategoria(StoreCategoriaRequest $request): JsonResponse
    {
        $categoria = Categoria::create([
            'nombre'      => $request->validated('nombre'),
            'descripcion' => $request->validated('descripcion'),
            'imagen'      => $request->input('imagen', ''),
            'estado'      => true,
        ]);

        return response()->json([
            'ok'        => true,
            'message'   => 'Categoría creada correctamente.',
            'categoria' => $categoria,
        ], 201);
    }

    public function updateCategoria(UpdateCategoriaRequest $request, Categoria $categoria): JsonResponse
    {
        $categoria->update([
            'nombre'      => $request->validated('nombre'),
            'descripcion' => $request->validated('descripcion'),
            'imagen'      => $request->input('imagen', $categoria->imagen ?? ''),
        ]);

        return response()->json([
            'ok'        => true,
            'message'   => 'Categoría actualizada correctamente.',
            'categoria' => $categoria->fresh(),
        ]);
    }

    public function destroyCategoria(Categoria $categoria): JsonResponse
    {
        $categoria->delete();

        return response()->json([
            'ok'      => true,
            'message' => 'Categoría eliminada correctamente.',
        ]);
    }

    public function toggleEstadoCategoria(Categoria $categoria): JsonResponse
    {
        $categoria->estado = !$categoria->estado;
        $categoria->save();

        return response()->json([
            'ok'        => true,
            'message'   => 'Estado de categoría actualizado.',
            'categoria' => $categoria,
        ]);
    }

    // ── Productos (Admin / Trabajador) ───────────────────────────────────────

    public function productos(): JsonResponse
    {
        $productos = Producto::with([
            'categoria',
            'presentaciones' => fn ($q) => $q->where('activo', true),
        ])->orderByDesc('id_producto')->get();

        $stocks = StockService::disponibleBulk($productos->pluck('id_producto')->all());

        $data = $productos->map(function ($p) use ($stocks) {
            $arr = $p->toArray();
            $arr['stock_disponible'] = $stocks[$p->id_producto] ?? 0;
            $arr['img_url'] = $p->img ? asset($p->img) : null;
            return $arr;
        });

        return response()->json([
            'ok'        => true,
            'productos' => $data,
        ]);
    }

    public function storeProducto(StoreProductoRequest $request): JsonResponse
    {
        $imagenPath = $this->guardarImagen($request);
        $user = $request->user();

        $producto = Producto::create([
            'nombre'       => $request->validated('nombre'),
            'precio'       => $request->validated('precio'),
            'img'          => $imagenPath ?? '',
            'id_usuario'   => $user->id_usuario ?? $user->id,
            'id_categoria' => $request->validated('id_categoria'),
            'retornable'   => $request->boolean('retornable'),
            'receta_base'  => null,
            'stock_minimo' => $request->filled('stock_minimo') ? (int) $request->input('stock_minimo') : 10,
            'estado'       => true,
        ]);

        $this->sincronizarPresentacion($producto, $request);
        $producto->load(['categoria', 'presentaciones' => fn ($q) => $q->where('activo', true)]);

        return response()->json([
            'ok'       => true,
            'message'  => 'Producto creado correctamente.',
            'producto' => $producto,
        ], 201);
    }

    public function updateProducto(UpdateProductoRequest $request, Producto $producto): JsonResponse
    {
        $imagenPath = $this->guardarImagen($request);

        $producto->update([
            'nombre'       => $request->validated('nombre'),
            'precio'       => $request->validated('precio'),
            'img'          => $imagenPath ?? ($request->input('img_actual') ?? $producto->img ?? ''),
            'id_categoria' => $request->validated('id_categoria'),
            'retornable'   => $request->boolean('retornable'),
            'stock_minimo' => $request->filled('stock_minimo') ? (int) $request->input('stock_minimo') : ($producto->stock_minimo ?? 10),
        ]);

        $this->sincronizarPresentacion($producto, $request);
        $producto->load(['categoria', 'presentaciones' => fn ($q) => $q->where('activo', true)]);

        return response()->json([
            'ok'       => true,
            'message'  => 'Producto actualizado correctamente.',
            'producto' => $producto,
        ]);
    }

    public function destroyProducto(Producto $producto): JsonResponse
    {
        if ($producto->img && file_exists(public_path($producto->img))) {
            @unlink(public_path($producto->img));
        }
        $producto->delete();

        return response()->json([
            'ok'      => true,
            'message' => 'Producto eliminado correctamente.',
        ]);
    }

    public function toggleEstadoProducto(Producto $producto): JsonResponse
    {
        $producto->estado = !$producto->estado;
        $producto->save();

        return response()->json([
            'ok'       => true,
            'message'  => 'Estado del producto actualizado.',
            'producto' => $producto,
        ]);
    }

    public function alertasProductos(): JsonResponse
    {
        $alertas = StockService::alertas();

        return response()->json([
            'ok'      => true,
            'total'   => count($alertas),
            'alertas' => $alertas,
        ]);
    }

    private function sincronizarPresentacion(Producto $producto, Request $request): void
    {
        if ($request->boolean('tiene_presentacion')) {
            $unidades   = max(1, (int) $request->input('presentacion_unidades', 18));
            $precioPaca = $request->filled('presentacion_precio') && (float) $request->input('presentacion_precio') > 0
                ? (float) $request->input('presentacion_precio')
                : round((float) $producto->precio * $unidades, 2);

            $nombrePres = trim($request->input('presentacion_nombre') ?: '') ?: "Paca x {$unidades} de {$producto->nombre}";

            $pres = PresentacionProducto::where('id_producto', $producto->id_producto)->first();
            if ($pres) {
                $pres->update([
                    'nombre'            => $nombrePres,
                    'unidades_por_paca' => $unidades,
                    'precio_paca'       => $precioPaca,
                    'activo'            => true,
                ]);
            } else {
                PresentacionProducto::create([
                    'id_producto'       => $producto->id_producto,
                    'nombre'            => $nombrePres,
                    'unidades_por_paca' => $unidades,
                    'precio_paca'       => $precioPaca,
                    'activo'            => true,
                ]);
            }
        } else {
            PresentacionProducto::where('id_producto', $producto->id_producto)
                ->where('activo', true)
                ->update(['activo' => false]);
        }
    }

    private function guardarImagen(Request $request): ?string
    {
        if (!$request->hasFile('img_file') || !$request->file('img_file')->isValid()) {
            return null;
        }

        $file = $request->file('img_file');
        $uploadDir = public_path('img/productos');
        if (!is_dir($uploadDir)) {
            mkdir($uploadDir, 0775, true);
        }

        $filename = 'prod_' . uniqid() . '.' . $file->getClientOriginalExtension();
        $file->move($uploadDir, $filename);

        return 'img/productos/' . $filename;
    }
}
