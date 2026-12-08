<?php

namespace App\Http\Controllers;

use App\Http\Requests\StoreProductoRequest;
use App\Http\Requests\UpdateProductoRequest;
use App\Models\Categoria;
use App\Models\PresentacionProducto;
use App\Models\Producto;
use App\Services\StockService;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\View\View;

class ProductoController extends Controller
{
    /**
     * Display a listing of products for Admin management.
     */
    public function index(): View
    {
        $productos = Producto::with(['categoria', 'presentaciones' => fn($q) => $q->where('activo', true)])
            ->orderBy('id_producto', 'desc')
            ->paginate(16);

        $categorias      = Categoria::all();
        $totalProductos  = Producto::count();
        $activos         = Producto::where('estado', true)->count();
        $inactivos       = $totalProductos - $activos;
        $totalCategorias = $categorias->count();
        $materiasPrimas  = \App\Models\MateriaPrima::where('estado', true)->orderBy('nombre')->get();

        return view('catalogo.productos', compact(
            'productos',
            'categorias',
            'totalProductos',
            'activos',
            'inactivos',
            'totalCategorias',
            'materiasPrimas'
        ));
    }

    /**
     * Store a newly created product in storage.
     */
    public function store(StoreProductoRequest $request): RedirectResponse
    {
        $imagenPath = $this->procesarImagen($request);

        if ($imagenPath === false) {
            session()->flash('alert', [
                'icon' => 'error',
                'title' => 'Error de imagen',
                'text' => 'La imagen no es válida. Usa JPG, PNG, WEBP o GIF (máx 5MB).',
            ]);
            return redirect()->route('productos.index');
        }

        $user = auth()->user();
        $idUsuario = $user->id_usuario ?? $user->id;

        $created = Producto::create([
            'nombre'       => $request->validated('nombre'),
            'precio'       => $request->validated('precio'),
            'img'          => $imagenPath ?? '',
            'id_usuario'   => $idUsuario,
            'id_categoria' => $request->validated('id_categoria'),
            'retornable'   => $request->boolean('retornable'),
            'receta_base'  => null,
            'stock_minimo' => $request->filled('stock_minimo') ? (int) $request->input('stock_minimo') : 10,
            'estado'       => true,
        ]);

        if ($created) {
            $this->sincronizarPresentacion($created, $request);

            session()->flash('alert', [
                'icon' => 'success',
                'title' => '¡Éxito!',
                'text' => 'Producto creado correctamente.',
            ]);
        } else {
            session()->flash('alert', [
                'icon' => 'error',
                'title' => 'Error',
                'text' => 'No se pudo crear el producto.',
            ]);
        }

        return redirect()->route('productos.index');
    }

    /**
     * Update the specified product in storage.
     */
    public function update(UpdateProductoRequest $request, Producto $producto): RedirectResponse
    {
        $imagenPath = $this->procesarImagen($request);

        if ($imagenPath === false) {
            session()->flash('alert', [
                'icon' => 'error',
                'title' => 'Error de imagen',
                'text' => 'La imagen no es válida. Usa JPG, PNG, WEBP o GIF (máx 5MB).',
            ]);
            return redirect()->route('productos.index');
        }

        $updated = $producto->update([
            'nombre'       => $request->validated('nombre'),
            'precio'       => $request->validated('precio'),
            'img'          => $imagenPath ?? ($request->input('img_actual') ?? ''),
            'id_categoria' => $request->validated('id_categoria'),
            'retornable'   => $request->boolean('retornable'),
            'stock_minimo' => $request->filled('stock_minimo') ? (int) $request->input('stock_minimo') : ($producto->stock_minimo ?? 10),
        ]);

        if ($updated) {
            $this->sincronizarPresentacion($producto, $request);

            session()->flash('alert', [
                'icon' => 'success',
                'title' => '¡Actualizado!',
                'text' => 'Producto actualizado correctamente.',
            ]);
        } else {
            session()->flash('alert', [
                'icon' => 'error',
                'title' => 'Error',
                'text' => 'No se pudo actualizar el producto.',
            ]);
        }

        return redirect()->route('productos.index');
    }

    /**
     * Sincroniza la presentación (paca) del producto — solo nombre, unidades y precio.
     * Los insumos se seleccionan libremente en el módulo de producción.
     */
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

    /**
     * Toggle the active status of a product.
     */
    public function toggleEstado(Producto $producto): RedirectResponse
    {
        $nuevoEstado = !$producto->estado;
        $producto->estado = $nuevoEstado;
        $saved = $producto->save();

        if ($saved) {
            $nuevoEstadoStr = $nuevoEstado ? 'habilitado' : 'inhabilitado';
            session()->flash('alert', [
                'icon' => 'success',
                'title' => 'Estado Actualizado',
                'text' => "El producto ha sido {$nuevoEstadoStr}.",
            ]);
        } else {
            session()->flash('alert', [
                'icon' => 'error',
                'title' => 'Error',
                'text' => 'No se pudo cambiar el estado del producto.',
            ]);
        }

        return redirect()->route('productos.index');
    }

    /**
     * Remove the specified product from storage.
     */
    public function destroy(Producto $producto): RedirectResponse
    {
        if ($producto->img && file_exists(public_path($producto->img))) {
            @unlink(public_path($producto->img));
        }

        $deleted = $producto->delete();

        if ($deleted) {
            session()->flash('alert', [
                'icon' => 'success',
                'title' => '¡Eliminado!',
                'text' => 'Producto eliminado correctamente.',
            ]);
        } else {
            session()->flash('alert', [
                'icon' => 'error',
                'title' => 'Error',
                'text' => 'No se pudo eliminar el producto.',
            ]);
        }

        return redirect()->route('productos.index');
    }

    /**
     * Display client public/client product catalog.
     */
    public function catalogo(Request $request): View
    {
        $filtroCat = $request->query('cat');
        $buscar    = trim((string) $request->query('buscar'));
        $precioMin = $request->query('precio_min');
        $precioMax = $request->query('precio_max');

        $query = Producto::with(['categoria', 'presentaciones' => fn ($q) => $q->where('activo', true)->orderBy('unidades_por_paca')])->where('estado', true);

        $categoriaExiste = true;
        if ($filtroCat) {
            $categoriaExiste = Categoria::where('id_categoria', $filtroCat)->exists();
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

        if ($precioMin !== null && $precioMin !== '') {
            $query->where('precio', '>=', (float) $precioMin);
        }

        if ($precioMax !== null && $precioMax !== '') {
            $query->where('precio', '<=', (float) $precioMax);
        }

        $productos = $query->orderBy('id_producto', 'desc')->get()->map(function ($p) {
            $p->stock = StockService::disponible($p->id_producto);
            return $p;
        });

        $mensajeVacio = null;
        if ($productos->isEmpty()) {
            if ($filtroCat && !$categoriaExiste) {
                $mensajeVacio = 'La categoría ingresada no existe';
            } elseif ($buscar !== '') {
                $mensajeVacio = 'El producto ingresado no existe';
            } elseif ($filtroCat) {
                $mensajeVacio = 'La categoría ingresada no existe';
            } else {
                $mensajeVacio = 'No hay productos disponibles.';
            }
        }

        $categorias = Categoria::where('estado', true)->get();

        return view('catalogo.catalogo-cliente', compact(
            'productos',
            'categorias',
            'filtroCat',
            'buscar',
            'precioMin',
            'precioMax',
            'mensajeVacio'
        ));
    }

    /**
     * Helper: Process uploaded product image file.
     */
    private function procesarImagen(Request $request): string|null|bool
    {
        if (!$request->hasFile('img_file')) {
            return null; // No file uploaded
        }

        $file = $request->file('img_file');

        if (!$file->isValid()) {
            return false;
        }

        $allowedMimes = ['image/jpeg', 'image/png', 'image/webp', 'image/gif'];
        if (!in_array($file->getMimeType(), $allowedMimes)) {
            return false;
        }

        if ($file->getSize() > 5 * 1024 * 1024) {
            return false;
        }

        $uploadDir = public_path('img/productos');
        if (!file_exists($uploadDir)) {
            mkdir($uploadDir, 0755, true);
        }

        $ext = $file->getClientOriginalExtension() ?: 'png';
        $newName = 'prod_' . uniqid() . '.' . $ext;

        $file->move($uploadDir, $newName);

        return 'img/productos/' . $newName;
    }

    /**
     * API: Alertas de bajo stock de productos terminados.
     */
    public function alertas()
    {
        $alertas = StockService::alertas();

        return response()->json([
            'ok'         => true,
            'hayAlertas' => $alertas['hayAlertas'],
            'agotados'   => $alertas['agotados'],
            'stockBajo'  => $alertas['stockBajo'],
            'total'      => $alertas['total'],
        ]);
    }
}
