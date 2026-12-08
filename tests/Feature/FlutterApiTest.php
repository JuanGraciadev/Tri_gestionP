<?php

namespace Tests\Feature;

use App\Models\Categoria;
use App\Models\InventarioProductos;
use App\Models\Produccion;
use App\Models\Producto;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class FlutterApiTest extends TestCase
{
    use RefreshDatabase;

    protected User $admin;
    protected User $trabajador;
    protected User $cliente;
    protected Categoria $categoria;

    protected function setUp(): void
    {
        parent::setUp();

        $this->admin = User::factory()->create([
            'id_rol'   => 1,
            'estado'   => 1,
            'password' => Hash::make('secret123'),
        ]);
        $this->trabajador = User::factory()->create([
            'id_rol'   => 2,
            'estado'   => 1,
            'password' => Hash::make('secret123'),
        ]);
        $this->cliente = User::factory()->create([
            'id_rol'   => 3,
            'estado'   => 1,
            'password' => Hash::make('secret123'),
        ]);
        $this->categoria = Categoria::create([
            'nombre' => 'Agua Purificada',
            'estado' => true,
        ]);
    }

    public function test_auth_login_me_and_logout(): void
    {
        $login = $this->postJson('/api/v1/auth/login', [
            'email'       => $this->admin->email,
            'password'    => 'secret123',
            'device_name' => 'flutter_test',
        ]);

        $login->assertOk()
            ->assertJsonPath('ok', true)
            ->assertJsonStructure(['token', 'token_type', 'user' => ['id_usuario', 'email', 'id_rol']]);

        $token = $login->json('token');

        $this->withToken($token)
            ->getJson('/api/v1/auth/me')
            ->assertOk()
            ->assertJsonPath('user.id_usuario', $this->admin->id_usuario);

        $this->withToken($token)
            ->postJson('/api/v1/auth/logout')
            ->assertOk()
            ->assertJsonPath('ok', true);
    }

    public function test_register_creates_cliente_and_returns_token(): void
    {
        $res = $this->postJson('/api/v1/auth/register', [
            'nombres'               => 'Cliente Flutter',
            'email'                 => 'flutter@example.com',
            'password'              => 'Password123!',
            'password_confirmation' => 'Password123!',
        ]);

        $res->assertCreated()
            ->assertJsonPath('ok', true)
            ->assertJsonPath('user.id_rol', 3);

        $this->assertDatabaseHas('usuarios', ['email' => 'flutter@example.com', 'id_rol' => 3]);
    }

    public function test_role_authorization_blocks_cliente_from_admin_routes(): void
    {
        $this->actingAs($this->cliente, 'sanctum')
            ->getJson('/api/v1/admin/usuarios')
            ->assertForbidden();
    }

    public function test_catalogo_publico_y_productos_admin_crud(): void
    {
        $create = $this->actingAs($this->admin, 'sanctum')
            ->postJson('/api/v1/productos', [
                'nombre'       => 'Garrafón 20L',
                'precio'       => 8000,
                'id_categoria' => $this->categoria->id_categoria,
                'retornable'   => true,
                'stock_minimo' => 5,
            ]);

        $create->assertCreated()
            ->assertJsonPath('ok', true)
            ->assertJsonPath('producto.nombre', 'Garrafón 20L');

        $idProducto = $create->json('producto.id_producto');
        $this->assertDatabaseMissing('presentaciones_producto', ['id_producto' => $idProducto]);

        $this->getJson('/api/v1/catalogo')
            ->assertOk()
            ->assertJsonPath('ok', true)
            ->assertJsonFragment(['nombre' => 'Garrafón 20L']);
    }

    public function test_cliente_checkout_y_factura_json(): void
    {
        $producto = Producto::create([
            'nombre'       => 'Botella 1L',
            'precio'       => 2500,
            'id_usuario'   => $this->admin->id_usuario,
            'id_categoria' => $this->categoria->id_categoria,
            'estado'       => true,
            'stock_minimo' => 5,
        ]);

        $prod = Produccion::create([
            'cantidad_producida' => 50,
            'fecha'              => now()->toDateString(),
            'estado'             => 'Finalizado',
            'id_producto'        => $producto->id_producto,
            'id_usuario'         => $this->trabajador->id_usuario,
        ]);

        InventarioProductos::create([
            'cantidad'      => 50,
            'fecha'         => now()->toDateString(),
            'id_producto'   => $producto->id_producto,
            'id_produccion' => $prod->id_produccion,
        ]);

        $checkout = $this->actingAs($this->cliente, 'sanctum')
            ->postJson('/api/v1/checkout', [
                'notas' => 'Entrega en portería',
                'items' => [
                    ['id_producto' => $producto->id_producto, 'cantidad' => 2],
                ],
            ]);

        $checkout->assertCreated()
            ->assertJsonPath('ok', true)
            ->assertJsonPath('venta.total', 5000);

        $idVenta = $checkout->json('venta.id');

        $this->actingAs($this->cliente, 'sanctum')
            ->getJson('/api/v1/mis-compras')
            ->assertOk()
            ->assertJsonPath('ok', true);

        $this->actingAs($this->cliente, 'sanctum')
            ->getJson("/api/v1/ventas/{$idVenta}/factura")
            ->assertOk()
            ->assertJsonPath('factura.id_venta', $idVenta);
    }

    public function test_dashboard_y_reportes_admin(): void
    {
        $this->actingAs($this->admin, 'sanctum')
            ->getJson('/api/v1/dashboard')
            ->assertOk()
            ->assertJsonPath('rol', 'admin');

        $this->actingAs($this->admin, 'sanctum')
            ->getJson('/api/v1/reportes')
            ->assertOk()
            ->assertJsonPath('ok', true)
            ->assertJsonStructure(['kpis', 'ventas_por_dia', 'top_productos', 'estado_inventario']);
    }
}
