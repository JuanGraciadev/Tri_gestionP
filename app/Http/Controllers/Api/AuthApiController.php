<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Cliente;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rules\Password;

class AuthApiController extends Controller
{
    /**
     * Inicia sesión y devuelve un token Bearer de Sanctum para Flutter.
     */
    public function login(Request $request): JsonResponse
    {
        $credentials = $request->validate([
            'email'       => ['required', 'string', 'email'],
            'password'    => ['required', 'string'],
            'device_name' => ['nullable', 'string', 'max:100'],
        ]);

        $user = User::with('rol')->where('email', $credentials['email'])->first();

        if ($user && (int) $user->estado === 0) {
            return response()->json([
                'ok'      => false,
                'message' => 'Tu usuario está inhabilitado. Contacta al administrador.',
            ], 403);
        }

        if (!$user || !Hash::check($credentials['password'], $user->password)) {
            if ($user) {
                $intentos = (int) ($user->intentos_fallidos ?? 0) + 1;
                if ($intentos >= User::MAX_INTENTOS_LOGIN) {
                    $user->update(['intentos_fallidos' => $intentos, 'estado' => 0]);

                    return response()->json([
                        'ok'      => false,
                        'message' => 'Has superado el máximo de intentos fallidos. Tu cuenta ha sido bloqueada.',
                    ], 403);
                }
                $user->update(['intentos_fallidos' => $intentos]);
            }

            return response()->json([
                'ok'      => false,
                'message' => 'Las credenciales proporcionadas son incorrectas.',
            ], 401);
        }

        if ((int) ($user->intentos_fallidos ?? 0) > 0) {
            $user->update(['intentos_fallidos' => 0]);
        }

        $deviceName = $credentials['device_name'] ?? 'flutter_app';
        $token = $user->createToken($deviceName)->plainTextToken;

        return response()->json([
            'ok'         => true,
            'token'      => $token,
            'token_type' => 'Bearer',
            'user'       => $user,
        ]);
    }

    /**
     * Registra un nuevo cliente y devuelve su token Bearer de Sanctum.
     */
    public function register(Request $request): JsonResponse
    {
        $data = $request->validate([
            'nombres'          => ['required', 'string', 'max:100'],
            'direccion'        => ['nullable', 'string', 'max:150'],
            'email'            => ['required', 'string', 'lowercase', 'email', 'max:100', 'unique:usuarios,email'],
            'documento_numero' => ['nullable', 'string', 'max:50'],
            'telefono'         => ['nullable', 'string', 'max:50'],
            'password'         => ['required', 'confirmed', Password::defaults()],
            'device_name'      => ['nullable', 'string', 'max:100'],
        ]);

        $user = User::create([
            'nombres'          => $data['nombres'],
            'direccion'        => $data['direccion'] ?? '',
            'email'            => $data['email'],
            'documento_numero' => $data['documento_numero'] ?? '',
            'telefono'         => $data['telefono'] ?? '',
            'password'         => Hash::make($data['password']),
            'id_rol'           => 3,
            'estado'           => 1,
        ]);

        Cliente::firstOrCreateForUser($user->id_usuario);
        $user->load('rol');

        $token = $user->createToken($data['device_name'] ?? 'flutter_app')->plainTextToken;

        return response()->json([
            'ok'         => true,
            'message'    => 'Cuenta creada correctamente.',
            'token'      => $token,
            'token_type' => 'Bearer',
            'user'       => $user,
        ], 201);
    }

    /**
     * Cierra la sesión actual revocando el token utilizado.
     */
    public function logout(Request $request): JsonResponse
    {
        $request->user()?->currentAccessToken()?->delete();

        return response()->json([
            'ok'      => true,
            'message' => 'Sesión cerrada correctamente.',
        ]);
    }

    /**
     * Retorna el perfil del usuario autenticado.
     */
    public function me(Request $request): JsonResponse
    {
        $user = $request->user()->load('rol');

        return response()->json([
            'ok'   => true,
            'user' => $user,
        ]);
    }

    /**
     * Actualiza los datos básicos del perfil del usuario autenticado.
     */
    public function updateProfile(Request $request): JsonResponse
    {
        $user = $request->user();

        $data = $request->validate([
            'nombres'          => ['required', 'string', 'max:100'],
            'email'            => ['required', 'string', 'lowercase', 'email', 'max:100', 'unique:usuarios,email,' . $user->id_usuario . ',id_usuario'],
            'direccion'        => ['nullable', 'string', 'max:150'],
            'documento_numero' => ['nullable', 'string', 'max:50'],
            'telefono'         => ['nullable', 'string', 'max:50'],
        ]);

        $user->update([
            'nombres'          => $data['nombres'],
            'email'            => $data['email'],
            'direccion'        => $data['direccion'] ?? $user->direccion,
            'documento_numero' => $data['documento_numero'] ?? $user->documento_numero,
            'telefono'         => $data['telefono'] ?? $user->telefono,
        ]);

        return response()->json([
            'ok'      => true,
            'message' => 'Perfil actualizado correctamente.',
            'user'    => $user->fresh('rol'),
        ]);
    }

    /**
     * Cambia la contraseña del usuario autenticado.
     */
    public function updatePassword(Request $request): JsonResponse
    {
        $user = $request->user();

        $data = $request->validate([
            'current_password' => ['required', 'string'],
            'password'         => ['required', 'confirmed', Password::defaults()],
        ]);

        if (!Hash::check($data['current_password'], $user->password)) {
            return response()->json([
                'ok'      => false,
                'message' => 'La contraseña actual es incorrecta.',
            ], 422);
        }

        $user->update(['password' => Hash::make($data['password'])]);

        return response()->json([
            'ok'      => true,
            'message' => 'Contraseña actualizada correctamente.',
        ]);
    }
}
