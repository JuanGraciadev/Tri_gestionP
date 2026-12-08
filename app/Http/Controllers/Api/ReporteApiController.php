<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\ReportService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ReporteApiController extends Controller
{
    public function __construct(
        protected ReportService $reportService = new ReportService()
    ) {}

    public function index(Request $request): JsonResponse
    {
        $filtroKey   = $request->query('filtro', '30dias');
        $fechaInicio = $request->query('fecha_inicio');
        $fechaFin    = $request->query('fecha_fin');

        $dateRange = $this->reportService->resolveDateRange($filtroKey, $fechaInicio, $fechaFin);
        $start     = $dateRange['start'];
        $end       = $dateRange['end'];

        return response()->json([
            'ok'   => true,
            'rango'=> [
                'filtro' => $filtroKey,
                'inicio' => $start->toDateString(),
                'fin'    => $end->toDateString(),
            ],
            'kpis'                     => $this->reportService->getKPIs($start, $end),
            'ventas_por_dia'           => $this->reportService->getVentasPorDia($start, $end),
            'ventas_por_estado'        => $this->reportService->getVentasPorEstado($start, $end),
            'ventas_por_metodo_pago'   => $this->reportService->getVentasPorMetodoPago($start, $end),
            'top_productos'            => $this->reportService->getTopProductos($start, $end),
            'ventas_por_categoria'     => $this->reportService->getVentasPorCategoria($start, $end),
            'estado_inventario'        => $this->reportService->getEstadoInventario(),
            'disponibilidad_categoria' => $this->reportService->getDisponibilidadPorCategoria(),
            'produccion'               => $this->reportService->getReporteProduccion(),
            'lotes'                    => $this->reportService->getReporteLotes(),
        ]);
    }
}
