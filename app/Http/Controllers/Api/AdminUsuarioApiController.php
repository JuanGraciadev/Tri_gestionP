<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\StoreUsuarioRequest;
use App\Http\Requests\UpdateUsuarioRequest;
use App\Models\Rol;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Hash;

class AdminUsuarioApiController extends Controller
{
    public function index(): JsonResponse
    {
        $usuarios = User::with('rol')->orderByDesc('id_usuario')->get();
        $roles    = Rol::all();

        return response()->json([
            'ok'       => true,
            'usuarios' => $usuarios,
            'roles'    => $roles,
        ]);
    }

    public function store(StoreUsuarioRequest $request): JsonResponse
    {
        $data = $request->validated();

        $usuario = User::create([
            'nombres'          => $data['nombres'],
            'email'            => $data['email'],
            'documento_numero' => $data['documento_numero'] ?? '',
            'telefono'         => $data['telefono'] ?? '',
            'direccion'        => $data['direccion'] ?? '',
            'password'         => Hash::make($data['password']),
            'id_rol'           => $data['id_rol'],
            'estado'           => 1,
        ]);

        return response()->json([
            'ok'      => true,
            'message' => 'Usuario creado correctamente.',
            'usuario' => $usuario->load('rol'),
        ], 201);
    }

    public function update(UpdateUsuarioRequest $request, User $usuario): JsonResponse
    {
        $data = $request->validated();

        $payload = [
            'nombres'          => $data['nombres'],
            'email'            => $data['email'],
            'documento_numero' => $data['documento_numero'] ?? $usuario->documento_numero,
            'telefono'         => $data['telefono'] ?? $usuario->telefono,
            'direccion'        => $data['direccion'] ?? $usuario->direccion,
            'id_rol'           => $data['id_rol'],
        ];

        if (!empty($data['password'])) {
            $payload['password'] = Hash::make($data['password']);
        }

        $usuario->update($payload);

        return response()->json([
            'ok'      => true,
            'message' => 'Usuario actualizado correctamente.',
            'usuario' => $usuario->fresh('rol'),
        ]);
    }

    public function toggleEstado(User $usuario): JsonResponse
    {
        $usuario->estado = ((int) $usuario->estado === 1) ? 0 : 1;
        if ((int) $usuario->estado === 1) {
            $usuario->intentos_fallidos = 0;
        }
        $usuario->save();

        return response()->json([
            'ok'      => true,
            'message' => 'Estado del usuario actualizado.',
            'usuario' => $usuario->load('rol'),
        ]);
    }
}
