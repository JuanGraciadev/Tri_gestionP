<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class SidebarConexionTest extends TestCase
{
    use RefreshDatabase;

    protected User $admin;
    protected User $trabajador;
    protected User $cliente;

    protected function setUp(): void
    {
        parent::setUp();

        $this->admin      = User::factory()->create(['id_rol' => 1, 'estado' => 1]);
        $this->trabajador = User::factory()->create(['id_rol' => 2, 'estado' => 1]);
        $this->cliente    = User::factory()->create(['id_rol' => 3, 'estado' => 1]);
    }

    public function test_sidebar_admin_conecta_con_todos_los_modulos(): void
    {
        $this->actingAs($this->admin);

        // Módulos del Administrador según HUD 1
        $rutas = [
            route('admin.dashboard'),
            route('inventario-mp.index'),
            route('materias-primas.index'),
            route('lotes.index'),
            route('categorias.index'),
            route('productos.index'),
            route('inventario-productos.index'),
            route('ventas.index'),
            route('devoluciones.index'),
            route('reportes.index'),
        ];

        foreach ($rutas as $ruta) {
            $response = $this->get($ruta);
            $response->assertStatus(200, "Error al conectar con la ruta: {$ruta}");
            // Verifica que el sidebar esté presente en el HTML
            $response->assertSee('sidebar-admin', false);
        }
    }

    public function test_sidebar_trabajador_conecta_con_todos_los_modulos(): void
    {
        $this->actingAs($this->trabajador);

        // Módulos del Trabajador según HUD 1
        $rutas = [
            route('trabajador.dashboard'),
            route('produccion.index'),
            route('inventario-mp.index'),
            route('materias-primas.index'),
            route('lotes.index'),
            route('inventario-productos.index'),
            route('devoluciones.index'),
        ];

        foreach ($rutas as $ruta) {
            $response = $this->get($ruta);
            $response->assertStatus(200, "Error al conectar con la ruta: {$ruta}");
            $response->assertSee('sidebar-trabajador', false);
        }
    }

    public function test_sidebar_cliente_conecta_con_todos_los_modulos(): void
    {
        $this->actingAs($this->cliente);

        // Módulos del sidebar del Cliente
        $rutas = [
            route('cliente.dashboard'),
            route('productos.catalogo'),
            route('cliente.misCompras'),
        ];

        foreach ($rutas as $ruta) {
            $response = $this->get($ruta);
            $response->assertStatus(200, "Error al conectar con la ruta: {$ruta}");
            $response->assertSee('sidebar-cliente', false);
        }
    }

    public function test_aislamiento_de_rutas_por_rol(): void
    {
        // 1. Administrador NO puede acceder a Producción (exclusivo de Trabajador)
        $this->actingAs($this->admin);
        $resAdmin = $this->get(route('produccion.index'));
        $resAdmin->assertRedirect(route('admin.dashboard'));

        // 2. Trabajador NO puede acceder a Categorías, Productos, Ventas, Reportes ni Usuarios
        $this->actingAs($this->trabajador);
        $resTrab1 = $this->get(route('categorias.index'));
        $resTrab1->assertRedirect(route('trabajador.dashboard'));

        $resTrab2 = $this->get(route('productos.index'));
        $resTrab2->assertRedirect(route('trabajador.dashboard'));

        $resTrab3 = $this->get(route('ventas.index'));
        $resTrab3->assertRedirect(route('trabajador.dashboard'));

        $resTrab4 = $this->get(route('reportes.index'));
        $resTrab4->assertRedirect(route('trabajador.dashboard'));

        $resTrab5 = $this->get(route('admin.dashboard'));
        $resTrab5->assertRedirect(route('trabajador.dashboard'));

        // 3. Cliente NO puede acceder a módulos de Admin ni de Trabajador
        $this->actingAs($this->cliente);
        $resCli1 = $this->get(route('produccion.index'));
        $resCli1->assertRedirect(route('cliente.dashboard'));

        $resCli2 = $this->get(route('ventas.index'));
        $resCli2->assertRedirect(route('cliente.dashboard'));

        $resCli3 = $this->get(route('inventario-mp.index'));
        $resCli3->assertRedirect(route('cliente.dashboard'));
    }
}

