<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class CheckRole
{
    /**
     * Handle an incoming request.
     * Usage: middleware('role:1') or middleware('role:1,2')
     */
    public function handle(Request $request, Closure $next, string ...$roles): Response
    {
        $user = $request->user();

        if ($user && (int) $user->estado === 0) {
            if ($request->expectsJson() || $request->is('api/*')) {
                return response()->json([
                    'message' => 'Tu usuario está inhabilitado. Contacta al administrador.',
                ], 403);
            }

            \Illuminate\Support\Facades\Auth::guard('web')->logout();
            $request->session()->invalidate();
            $request->session()->regenerateToken();

            return redirect()->route('login')->withErrors([
                'email' => 'Tu usuario está inhabilitado. Contacta al administrador.',
            ]);
        }

        if (!$user || !in_array((string) $user->id_rol, $roles, true)) {
            if ($request->expectsJson()) {
                return response()->json(['message' => 'No autorizado para esta acción.'], 403);
            }

            // Redirect to the correct dashboard based on their actual role
            return match ((int) $user?->id_rol) {
                1 => redirect()->route('admin.dashboard'),
                2 => redirect()->route('trabajador.dashboard'),
                3 => redirect()->route('cliente.dashboard'),
                default => redirect('/'),
            };
        }

        return $next($request);
    }
}
