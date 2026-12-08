import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../../../core/config/app_router.dart';
import '../../../../core/config/injection_container.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/panel_scaffold.dart';

class CategoriasPage extends StatefulWidget {
  const CategoriasPage({super.key});

  @override
  State<CategoriasPage> createState() => _CategoriasPageState();
}

class _CategoriasPageState extends State<CategoriasPage> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _categorias = [];

  @override
  void initState() {
    super.initState();
    _loadCategorias();
  }

  Future<void> _loadCategorias() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await sl<DioClient>().get(ApiConstants.categorias);
      if (!mounted) return;
      final body = response.data as Map? ?? {};
      final list = (body['categorias'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      setState(() {
        _categorias = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudieron cargar las categorías.';
        _loading = false;
      });
    }
  }

  Future<void> _showCategoriaDialog({Map<String, dynamic>? categoria}) async {
    final isEdit = categoria != null;
    final nombreCtrl = TextEditingController(text: categoria?['nombre']?.toString() ?? '');
    final descCtrl = TextEditingController(text: categoria?['descripcion']?.toString() ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isEdit ? 'Editar Categoría' : 'Nueva Categoría'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nombreCtrl,
              decoration: const InputDecoration(labelText: 'Nombre *'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(labelText: 'Descripción'),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Guardar')),
        ],
      ),
    );

    if (saved != true || nombreCtrl.text.trim().isEmpty) return;

    final payload = {
      'nombre': nombreCtrl.text.trim(),
      'descripcion': descCtrl.text.trim(),
    };

    try {
      if (isEdit) {
        final id = (categoria['id_categoria'] as num).toInt();
        await sl<DioClient>().put('${ApiConstants.categorias}/$id', data: payload);
      } else {
        await sl<DioClient>().post(ApiConstants.categorias, data: payload);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isEdit ? 'Categoría actualizada.' : 'Categoría creada.'),
          backgroundColor: AppTheme.successColor,
        ),
      );
      _loadCategorias();
    } on DioException catch (e) {
      if (!mounted) return;
      final msg = (e.response?.data is Map && e.response?.data['message'] != null)
          ? e.response!.data['message'].toString()
          : 'Error al guardar categoría.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppTheme.errorColor),
      );
    }
  }

  Future<void> _toggleEstado(int id) async {
    try {
      await sl<DioClient>().patch('${ApiConstants.categorias}/$id/toggle-estado');
      if (!mounted) return;
      _loadCategorias();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo cambiar el estado.'), backgroundColor: AppTheme.errorColor),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PanelScaffold(
      title: 'Categorías',
      subtitle: 'Clasificación de productos',
      currentRoute: AppRouter.categorias,
      actions: [
        IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadCategorias),
      ],
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCategoriaDialog(),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Nueva'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, style: const TextStyle(color: AppTheme.errorColor)),
                      const SizedBox(height: 8),
                      ElevatedButton(onPressed: _loadCategorias, child: const Text('Reintentar')),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadCategorias,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                    itemCount: _categorias.length,
                    itemBuilder: (context, index) {
                      final c = _categorias[index];
                      final id = (c['id_categoria'] as num).toInt();
                      final activo = c['estado'] == true || c['estado'] == 1;
                      final count = c['productos_count'] ?? 0;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppTheme.borderColor),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
                              child: const Icon(Icons.category_outlined, color: AppTheme.primaryDarkColor),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    (c['nombre'] ?? '').toString(),
                                    style: const TextStyle(fontWeight: FontWeight.w800),
                                  ),
                                  Text(
                                    '$count productos • ${activo ? 'Activa' : 'Inactiva'}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textSecondaryColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 20),
                              onPressed: () => _showCategoriaDialog(categoria: c),
                            ),
                            IconButton(
                              icon: Icon(
                                activo ? Icons.toggle_on : Icons.toggle_off,
                                color: activo ? AppTheme.secondaryColor : Colors.grey,
                                size: 28,
                              ),
                              onPressed: () => _toggleEstado(id),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
