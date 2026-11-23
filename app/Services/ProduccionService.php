<?php

namespace App\Services;

use App\Models\InventarioMateriaPrima;
use App\Models\InventarioProductos;
use App\Models\MateriaPrima;
use App\Models\MovimientoInventario;
use App\Models\Produccion;
use Illuminate\Support\Facades\DB;

class ProduccionService
{
    /**
     * Inicia una orden de producción descontando la materia prima en transacción atómica.
     *
     * @param array $data
     * @param int $idUsuario
     * @return Produccion
     * @throws \RuntimeException
     */
    public function iniciarProduccion(array $data, int $idUsuario): Produccion
    {
        return DB::transaction(function () use ($data, $idUsuario) {
            $modalidad = strtoupper($data['modalidad'] ?? 'UNIDADES');
            $idProducto = (int) $data['id_producto'];
            $producto = \App\Models\Producto::findOrFail($idProducto);

            $idPresentacion = !empty($data['id_presentacion']) ? (int) $data['id_presentacion'] : null;
            $presentacion = null;
            $nombrePresentacion = '';
            $cantidadPacas = null;
            $unidadesPorPaca = 1;
            $unidadesFabricadas = 0;

            if ($modalidad === 'PACAS') {
                if ($idPresentacion) {
                    $presentacion = \App\Models\PresentacionProducto::where('id_presentacion', $idPresentacion)
                        ->where('activo', true)
                        ->first();
                } else {
                    $presentacion = \App\Models\PresentacionProducto::where('id_producto', $idProducto)
                        ->where('activo', true)
                        ->first();
                }

                if (!$presentacion) {
                    throw new \RuntimeException("El producto \"{$producto->nombre}\" no tiene una presentación en pacas configurada.");
                }

                $cantidadPacas      = max(1, (int) ($data['cantidad_pacas'] ?? 1));
                $unidadesPorPaca    = max(1, (int) $presentacion->unidades_por_paca);
                $unidadesFabricadas = $cantidadPacas * $unidadesPorPaca;
                $nombrePresentacion = $presentacion->nombre;
            } else {
                $modalidad          = 'UNIDADES';
                $unidadesFabricadas = max(1, (int) $data['cantidad']);
            }

            // ── 1. Descontar inventario_materia_prima (envases/garrafones si fue seleccionado) ──────────
            if (!empty($data['id_inventario_materia'])) {
                /** @var InventarioMateriaPrima $mp */
                $mp = InventarioMateriaPrima::where('id_inventario_materia', $data['id_inventario_materia'])
                    ->lockForUpdate()
                    ->firstOrFail();

                if ((int) $mp->ingreso < $unidadesFabricadas) {
                    throw new \RuntimeException("Materia prima insuficiente en el lote seleccionado. Disponible: {$mp->ingreso}, requerido: {$unidadesFabricadas}.");
                }

                $stockAnterior = (int) $mp->ingreso;
                $mp->ingreso   = (int) $mp->ingreso - $unidadesFabricadas;
                $mp->save();

                MovimientoInventario::registrar(
                    MovimientoInventario::TIPO_RECURSO_MATERIA_PRIMA,
                    $mp->id_inventario_materia,
                    ($mp->detalle->tipo_envase ?? 'Materia Prima') . ' - Lote ' . ($mp->detalle->lote->codigo_lote ?? ''),
                    MovimientoInventario::TIPO_SALIDA,
                    (float) $unidadesFabricadas,
                    (float) $stockAnterior,
                    (float) $mp->ingreso,
                    'PRODUCCION',
                    $idUsuario,
                    null,
                    "Salida de envases en producción #{$data['lote_produccion']}: {$unidadesFabricadas} unidades"
                );
            }

            // ── 2. Consolidar insumos de la presentación y/o receta manual ───────
            $consumosPorMateria = []; // [ id_materia_prima => total_requerido ]

            if ($modalidad === 'PACAS' && $presentacion) {
                // Insumos por cada unidad (botella/bolsa, tapa, etiqueta)
                $materialesUnidad = $presentacion->materiales_por_unidad ?? [];
                foreach ($materialesUnidad as $m) {
                    $idMp     = (int) ($m['id_materia_prima'] ?? 0);
                    $cantUnit = (float) ($m['cantidad'] ?? 0);
                    if ($idMp > 0 && $cantUnit > 0) {
                        $consumosPorMateria[$idMp] = ($consumosPorMateria[$idMp] ?? 0) + ($cantUnit * $unidadesFabricadas);
                    }
                }

                // Insumos adicionales por cada paca (bolsa exterior, termoencogible, etc.)
                $materialesPaca = $presentacion->materiales_por_paca ?? [];
                foreach ($materialesPaca as $m) {
                    $idMp     = (int) ($m['id_materia_prima'] ?? 0);
                    $cantPaca = (float) ($m['cantidad'] ?? 0);
                    if ($idMp > 0 && $cantPaca > 0) {
                        $consumosPorMateria[$idMp] = ($consumosPorMateria[$idMp] ?? 0) + ($cantPaca * $cantidadPacas);
                    }
                }
            }

            // Receta manual o insumos especificados por el usuario desde el formulario
            $recetaManual = $data['receta'] ?? [];
            foreach ($recetaManual as $item) {
                $idInsumo = (int) ($item['id_materia_prima'] ?? 0);
                $cant     = (float) ($item['cantidad'] ?? $item['cantidad_por_unidad'] ?? 0);
                $tipo     = $item['tipo'] ?? ($modalidad === 'PACAS' ? 'por_paca' : 'total');

                if ($idInsumo > 0 && $cant > 0) {
                    $consumoItem = 0;
                    if ($tipo === 'por_paca' && $modalidad === 'PACAS') {
                        $consumoItem = $cant * $cantidadPacas;
                    } elseif ($tipo === 'por_unidad') {
                        $consumoItem = $cant * $unidadesFabricadas;
                    } else {
                        // Total directo
                        $consumoItem = $cant;
                    }

                    $consumosPorMateria[$idInsumo] = ($consumosPorMateria[$idInsumo] ?? 0) + $consumoItem;
                }
            }

            // Si es por unidades y el producto tiene receta_base configurada (ej. Garrafones consumen tapas, termoencogibles...)
            if ($modalidad === 'UNIDADES' && !empty($producto->receta_base)) {
                foreach ($producto->receta_base as $rb) {
                    $idMp = (int) ($rb['id_materia_prima'] ?? 0);
                    $cant = (float) ($rb['cantidad'] ?? 0);
                    if ($idMp > 0 && $cant > 0) {
                        $consumosPorMateria[$idMp] = ($consumosPorMateria[$idMp] ?? 0) + ($cant * $unidadesFabricadas);
                    }
                }
            }

            // ── 3. Validar y descontar stock de cada Materia Prima ───────
            $materialesConsumidos = [];
            foreach ($consumosPorMateria as $idInsumo => $totalConsumo) {
                if ($totalConsumo <= 0) continue;

                /** @var MateriaPrima|null $insumo */
                $insumo = MateriaPrima::where('id_materia_prima', $idInsumo)
                    ->where('estado', true)
                    ->lockForUpdate()
                    ->first();

                if (!$insumo) {
                    throw new \RuntimeException("Materia prima #{$idInsumo} no encontrada o inactiva.");
                }

                if ((float) $insumo->stock < $totalConsumo) {
                    throw new \RuntimeException(
                        "Stock insuficiente de materia prima \"{$insumo->nombre}\". Disponible: {$insumo->stock} {$insumo->unidad_medida}, requerido: {$totalConsumo} {$insumo->unidad_medida}."
                    );
                }

                $stockAnteriorInsumo = (float) $insumo->stock;
                $insumo->stock       = $stockAnteriorInsumo - $totalConsumo;
                $insumo->save();

                $descMov = $modalidad === 'PACAS'
                    ? "Consumo en producción #{$data['lote_produccion']} ({$cantidadPacas} pacas / {$unidadesFabricadas} u. de {$producto->nombre})"
                    : "Consumo en producción #{$data['lote_produccion']} ({$unidadesFabricadas} u. de {$producto->nombre})";

                MovimientoInventario::registrar(
                    MovimientoInventario::TIPO_RECURSO_MATERIA_PRIMA,
                    $insumo->id_materia_prima,
                    $insumo->nombre,
                    MovimientoInventario::TIPO_SALIDA,
                    $totalConsumo,
                    $stockAnteriorInsumo,
                    (float) $insumo->stock,
                    'PRODUCCION',
                    $idUsuario,
                    null,
                    $descMov
                );

                $materialesConsumidos[] = [
                    'id_materia_prima' => $idInsumo,
                    'nombre'           => $insumo->nombre,
                    'total_consumido'  => $totalConsumo,
                    'unidad_medida'    => $insumo->unidad_medida,
                ];
            }

            // ── 4. Crear la orden de producción ─────────────────────────────────────
            return Produccion::create([
                'lote_produccion'       => $data['lote_produccion'],
                'cantidad'              => $unidadesFabricadas,
                'descripcion'           => $data['descripcion'] ?? null,
                'id_usuario'            => $idUsuario,
                'id_producto'           => $idProducto,
                'id_inventario_materia' => $data['id_inventario_materia'] ?? null,
                'modalidad'             => $modalidad,
                'id_presentacion'       => $idPresentacion,
                'nombre_presentacion'   => $nombrePresentacion,
                'cantidad_pacas'        => $cantidadPacas,
                'unidades_por_paca'     => $unidadesPorPaca,
                'unidades_fabricadas'   => $unidadesFabricadas,
                'estado'                => 'En Producción',
                'materiales_consumidos' => !empty($materialesConsumidos) ? $materialesConsumidos : null,
            ]);
        });
    }

    /**
     * Finaliza la producción y suma al inventario de productos terminados.
     *
     * @param int $idProduccion
     * @param int $idUsuario
     * @return Produccion
     * @throws \RuntimeException
     */
    public function finalizarProduccion(int $idProduccion, int $idUsuario): Produccion
    {
        return DB::transaction(function () use ($idProduccion, $idUsuario) {
            /** @var Produccion|null $produccion */
            $produccion = Produccion::where('id_produccion', $idProduccion)->lockForUpdate()->firstOrFail();

            if ($produccion->estaFinalizada()) {
                throw new \RuntimeException('Esta producción ya fue finalizada anteriormente.');
            }

            if ($produccion->estado === 'Cancelada') {
                throw new \RuntimeException('Esta producción se encuentra cancelada y no puede ser finalizada.');
            }

            $produccion->estado = 'Finalizada';
            $produccion->save();

            $yaRegistrado = InventarioProductos::where('id_produccion', $produccion->id_produccion)->exists();
            if (!$yaRegistrado) {
                // Calcular stock anterior del producto
                $stockAnterior = (int) InventarioProductos::where('id_producto', $produccion->id_producto)->sum('cantidad');

                $inv = InventarioProductos::create([
                    'fecha'         => now(),
                    'bodega'        => 'Principal',
                    'id_produccion' => $produccion->id_produccion,
                    'id_producto'   => $produccion->id_producto,
                    'id_usuario'    => $idUsuario,
                    'cantidad'      => $produccion->cantidad,
                ]);

                // Registrar movimiento de auditoría (ENTRADA de producto terminado)
                $stockNuevo = $stockAnterior + (int) $produccion->cantidad;
                MovimientoInventario::registrar(
                    MovimientoInventario::TIPO_RECURSO_PRODUCTO_TERMINADO,
                    $produccion->id_producto,
                    $produccion->producto->nombre ?? 'Producto #' . $produccion->id_producto,
                    MovimientoInventario::TIPO_ENTRADA,
                    (float) $produccion->cantidad,
                    (float) $stockAnterior,
                    (float) $stockNuevo,
                    'PRODUCCION',
                    $idUsuario,
                    $produccion->id_produccion,
                    'Entrada de producto terminado al finalizar producción'
                );

                // Invalidar caché de stock del producto
                \App\Services\StockService::invalidarCache($produccion->id_producto);
            }

            return $produccion;
        });
    }

    /**
     * Cancela la producción y devuelve la materia prima descontada al inventario.
     *
     * @param int $idProduccion
     * @return Produccion
     * @throws \RuntimeException
     */
    public function cancelarProduccion(int $idProduccion): Produccion
    {
        return DB::transaction(function () use ($idProduccion) {
            /** @var Produccion|null $produccion */
            $produccion = Produccion::where('id_produccion', $idProduccion)->lockForUpdate()->firstOrFail();

            if ($produccion->estado !== 'En Producción') {
                throw new \RuntimeException("Solo se pueden cancelar producciones en estado \"En Producción\". Estado actual: {$produccion->estado}.");
            }

            // ── 1. Devolver inventario_materia_prima (envases/garrafones) ────────────
            if ($produccion->id_inventario_materia) {
                $mp = InventarioMateriaPrima::where('id_inventario_materia', $produccion->id_inventario_materia)
                    ->lockForUpdate()
                    ->first();

                if ($mp) {
                    $stockAnterior = (int) $mp->ingreso;
                    $mp->ingreso   = (int) $mp->ingreso + (int) $produccion->cantidad;
                    $mp->save();

                    MovimientoInventario::registrar(
                        MovimientoInventario::TIPO_RECURSO_MATERIA_PRIMA,
                        $mp->id_inventario_materia,
                        ($mp->detalle->tipo_envase ?? 'Materia Prima') . ' - Lote ' . ($mp->detalle->lote->codigo_lote ?? ''),
                        MovimientoInventario::TIPO_ENTRADA,
                        (float) $produccion->cantidad,
                        (float) $stockAnterior,
                        (float) $mp->ingreso,
                        'PRODUCCION',
                        $produccion->id_usuario,
                        $produccion->id_produccion,
                        'Devolución de materia prima por cancelación de producción'
                    );
                }
            }

            // ── 2. Devolver insumos (etiquetas, tapas, bolsas) si se consumieron ────
            $materiales = $produccion->materiales_consumidos ?? [];
            foreach ($materiales as $mat) {
                $idInsumo       = (int) ($mat['id_materia_prima'] ?? 0);
                $totalConsumido = (float) ($mat['total_consumido'] ?? 0);

                if ($idInsumo <= 0 || $totalConsumido <= 0) continue;

                $insumo = MateriaPrima::where('id_materia_prima', $idInsumo)->lockForUpdate()->first();
                if (!$insumo) continue;

                $stockAnterioInsumo = (float) $insumo->stock;
                $insumo->stock      = $stockAnterioInsumo + $totalConsumido;
                $insumo->save();

                MovimientoInventario::registrar(
                    MovimientoInventario::TIPO_RECURSO_MATERIA_PRIMA,
                    $insumo->id_materia_prima,
                    $insumo->nombre,
                    MovimientoInventario::TIPO_ENTRADA,
                    $totalConsumido,
                    $stockAnterioInsumo,
                    (float) $insumo->stock,
                    'PRODUCCION',
                    $produccion->id_usuario,
                    $produccion->id_produccion,
                    'Devolución de insumo por cancelación de producción'
                );
            }

            $produccion->estado = 'Cancelada';
            $produccion->save();

            return $produccion;
        });
    }
}

