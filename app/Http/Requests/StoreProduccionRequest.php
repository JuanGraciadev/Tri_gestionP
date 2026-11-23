<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class StoreProduccionRequest extends FormRequest
{
    public function authorize(): bool
    {
        return auth()->check();
    }

    protected function prepareForValidation(): void
    {
        if ($this->input('modalidad') === 'PACAS') {
            $pacas = max(1, (int) ($this->input('cantidad_pacas') ?: 1));
            $unidadesPorPaca = 1;

            if ($this->filled('id_presentacion')) {
                $pres = \App\Models\PresentacionProducto::find($this->input('id_presentacion'));
                if ($pres) {
                    $unidadesPorPaca = (int) $pres->unidades_por_paca;
                }
            }
            $this->merge([
                'cantidad' => $pacas * $unidadesPorPaca,
            ]);
        }
    }

    public function rules(): array
    {
        return [
            'lote_produccion'                    => ['required', 'string', 'max:100'],
            'cantidad'                           => ['required', 'integer', 'min:1'],
            'id_producto'                        => ['required', 'integer', 'exists:producto,id_producto'],
            'modalidad'                          => ['nullable', 'string', 'in:UNIDADES,PACAS'],
            'id_presentacion'                    => ['nullable', 'integer', 'exists:presentaciones_producto,id_presentacion'],
            'cantidad_pacas'                     => ['nullable', 'integer', 'min:1'],
            'id_inventario_materia'              => ['nullable', 'integer', 'exists:inventario_materia_prima,id_inventario_materia'],
            'descripcion'                        => ['nullable', 'string', 'max:1000'],
            'receta'                             => ['nullable', 'array'],
            'receta.*.id_materia_prima'          => ['required_with:receta', 'integer', 'exists:materias_primas,id_materia_prima'],
            'receta.*.cantidad'                  => ['nullable', 'numeric', 'min:0.001'],
            'receta.*.cantidad_por_unidad'       => ['nullable', 'numeric', 'min:0.001'],
            'receta.*.tipo'                      => ['nullable', 'string', 'in:por_paca,por_unidad,total'],
        ];
    }

    public function messages(): array
    {
        return [
            'lote_produccion.required' => 'El código de lote es obligatorio.',
            'cantidad.required'        => 'La cantidad es obligatoria.',
            'cantidad.min'             => 'La cantidad debe ser al menos 1.',
            'id_producto.required'     => 'Debes seleccionar un producto.',
            'id_producto.exists'       => 'El producto seleccionado no existe.',
        ];
    }
}
