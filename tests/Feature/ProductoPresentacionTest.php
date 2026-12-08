<?php

namespace Tests\Feature;

use App\Models\Categoria;
use App\Models\PresentacionProducto;
use App\Models\Producto;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ProductoPresentacionTest extends TestCase
{
    use RefreshDatabase;

    protected User $admin;
    protected Categoria $categoria;

    protected function setUp(): void
    {
        parent::setUp();

        $this->admin = User::factory()->create(['id_rol' => 1, 'estado' => 1]);
        $this->categoria = Categoria::create(['nombre' => 'Bebidas', 'estado' => 1]);
    }

    public function test_crear_producto_sin_checkbox_no_crea_presentacion_por_pacas(): void
    {
        $response = $this->actingAs($this->admin)->post(route('productos.store'), [
            'nombre'                => 'Agua 600ml',
            'precio'                => 1200,
            'id_categoria'          => $this->categoria->id_categoria,
            'presentacion_unidades' => 18,
            'presentacion_nombre'   => 'Paca x 18 de Agua 600ml',
            'presentacion_precio'   => 21600,
        ]);

        $response->assertRedirect(route('productos.index'));

        $producto = Producto::where('nombre', 'Agua 600ml')->firstOrFail();
        $this->assertDatabaseMissing('presentaciones_producto', [
            'id_producto' => $producto->id_producto,
        ]);
    }

    public function test_editar_producto_sin_seleccionar_presentacion_por_pacas_no_la_activa(): void
    {
        $producto = Producto::create([
            'nombre'       => 'Botellón 20L',
            'precio'       => 5000,
            'id_usuario'   => $this->admin->id_usuario,
            'id_categoria' => $this->categoria->id_categoria,
            'estado'       => true,
            'stock_minimo' => 10,
        ]);

        $response = $this->actingAs($this->admin)->put(route('productos.update', $producto), [
            'nombre'                => 'Botellón 20L Editado',
            'precio'                => 5500,
            'id_categoria'          => $this->categoria->id_categoria,
            'presentacion_unidades' => 18,
            'presentacion_nombre'   => 'Paca x 18 de Botellón 20L',
            'presentacion_precio'   => 90000,
        ]);

        $response->assertRedirect(route('productos.index'));

        $this->assertDatabaseHas('producto', [
            'id_producto' => $producto->id_producto,
            'nombre'      => 'Botellón 20L Editado',
            'precio'      => 5500,
        ]);
        $this->assertDatabaseMissing('presentaciones_producto', [
            'id_producto' => $producto->id_producto,
        ]);
    }

    public function test_editar_producto_con_presentacion_activada_y_luego_desactivada(): void
    {
        $producto = Producto::create([
            'nombre'       => 'Agua 1L',
            'precio'       => 2000,
            'id_usuario'   => $this->admin->id_usuario,
            'id_categoria' => $this->categoria->id_categoria,
            'estado'       => true,
            'stock_minimo' => 10,
        ]);

        $this->actingAs($this->admin)->put(route('productos.update', $producto), [
            'nombre'                => 'Agua 1L',
            'precio'                => 2000,
            'id_categoria'          => $this->categoria->id_categoria,
            'tiene_presentacion'    => '1',
            'presentacion_unidades' => 12,
            'presentacion_nombre'   => 'Paca x 12 Agua 1L',
            'presentacion_precio'   => 22000,
        ])->assertRedirect(route('productos.index'));

        $this->assertDatabaseHas('presentaciones_producto', [
            'id_producto'       => $producto->id_producto,
            'unidades_por_paca' => 12,
            'activo'            => true,
        ]);

        // Ahora se edita sin marcar la opción de presentación por pacas
        $this->actingAs($this->admin)->put(route('productos.update', $producto), [
            'nombre'       => 'Agua 1L Actualizada',
            'precio'       => 2100,
            'id_categoria' => $this->categoria->id_categoria,
        ])->assertRedirect(route('productos.index'));

        $pres = PresentacionProducto::where('id_producto', $producto->id_producto)->firstOrFail();
        $this->assertFalse((bool) $pres->activo);
    }
}
