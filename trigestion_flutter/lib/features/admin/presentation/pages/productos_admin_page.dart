import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/config/app_router.dart';
import '../../../../core/config/injection_container.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/panel_scaffold.dart';

class ProductosAdminPage extends StatefulWidget {
  const ProductosAdminPage({super.key});

  @override
  State<ProductosAdminPage> createState() => _ProductosAdminPageState();
}

class _ProductosAdminPageState extends State<ProductosAdminPage> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _productos = [];
  List<Map<String, dynamic>> _categorias = [];
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  String? _normalizeImgUrl(dynamic raw) {
    final s = raw?.toString().trim();
    if (s == null || s.isEmpty) return null;
    if (s.startsWith('http://tri-gestionp-jjgc710.wasmer.app')) {
      return s.replaceFirst('http://', 'https://');
    }
    if (s.startsWith('http')) return s;
    return '${ApiConstants.baseUrl}/${s.replaceFirst(RegExp(r'^/+'), '')}';
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await Future.wait([
        sl<DioClient>().get(ApiConstants.productos),
        sl<DioClient>().get(ApiConstants.categorias),
      ]);
      if (!mounted) return;
      final pBody = res[0].data as Map? ?? {};
      final cBody = res[1].data as Map? ?? {};
      setState(() {
        _productos = (pBody['productos'] as List? ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _categorias = (cBody['categorias'] as List? ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudieron cargar los productos.';
        _loading = false;
      });
    }
  }

  Future<void> _showProductoDialog({Map<String, dynamic>? producto}) async {
    final isEdit = producto != null;
    final nombreCtrl = TextEditingController(text: producto?['nombre']?.toString() ?? '');
    final precioCtrl = TextEditingController(text: producto?['precio']?.toString() ?? '');
    final stockMinCtrl = TextEditingController(
      text: (producto?['stock_minimo'] ?? 10).toString(),
    );
    bool retornable = producto?['retornable'] == true || producto?['retornable'] == 1;
    int? idCategoria = (producto?['id_categoria'] as num?)?.toInt() ??
        (_categorias.isNotEmpty ? (_categorias.first['id_categoria'] as num).toInt() : null);
    XFile? pickedImage;
    final currentImgUrl = _normalizeImgUrl(producto?['img_url'] ?? producto?['img']);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isEdit ? 'Editar Producto' : 'Nuevo Producto'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Selector de imagen
                GestureDetector(
                  onTap: () async {
                    final file = await _picker.pickImage(
                      source: ImageSource.gallery,
                      imageQuality: 85,
                      maxWidth: 1200,
                    );
                    if (file != null) {
                      setDialogState(() => pickedImage = file);
                    }
                  },
                  child: Container(
                    height: 110,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppTheme.backgroundColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.borderColor),
                    ),
                    child: pickedImage != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.file(File(pickedImage!.path), fit: BoxFit.cover),
                          )
                        : currentImgUrl != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: Image.network(
                                  currentImgUrl,
                                  key: ValueKey(currentImgUrl),
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const Center(
                                    child: Icon(Icons.add_a_photo_outlined, size: 32),
                                  ),
                                ),
                              )
                            : const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_a_photo_outlined, size: 30, color: AppTheme.primaryDarkColor),
                                  SizedBox(height: 6),
                                  Text(
                                    'Tocar para seleccionar foto',
                                    style: TextStyle(fontSize: 12, color: AppTheme.textSecondaryColor),
                                  ),
                                ],
                              ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nombreCtrl,
                  decoration: const InputDecoration(labelText: 'Nombre *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: precioCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Precio *'),
                ),
                const SizedBox(height: 10),
                if (_categorias.isNotEmpty)
                  DropdownButtonFormField<int>(
                    initialValue: idCategoria,
                    decoration: const InputDecoration(labelText: 'Categoría *'),
                    items: _categorias.map((c) {
                      final cid = (c['id_categoria'] as num).toInt();
                      return DropdownMenuItem(
                        value: cid,
                        child: Text((c['nombre'] ?? '').toString()),
                      );
                    }).toList(),
                    onChanged: (v) => setDialogState(() => idCategoria = v),
                  ),
                const SizedBox(height: 10),
                TextField(
                  controller: stockMinCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Stock mínimo'),
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Envase retornable'),
                  value: retornable,
                  onChanged: (v) => setDialogState(() => retornable = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Guardar')),
          ],
        ),
      ),
    );

    if (saved != true || nombreCtrl.text.trim().isEmpty || idCategoria == null) return;

    try {
      if (pickedImage != null) {
        final formData = FormData.fromMap({
          if (isEdit) '_method': 'PUT',
          'nombre': nombreCtrl.text.trim(),
          'precio': double.tryParse(precioCtrl.text) ?? 0,
          'id_categoria': idCategoria,
          'stock_minimo': int.tryParse(stockMinCtrl.text) ?? 10,
          'retornable': retornable ? '1' : '0',
          if (isEdit && producto['img'] != null) 'img_actual': producto['img'].toString(),
          'img_file': await MultipartFile.fromFile(
            pickedImage!.path,
            filename: pickedImage!.name,
          ),
        });

        final endpoint = isEdit
            ? '${ApiConstants.productos}/${(producto['id_producto'] as num).toInt()}'
            : ApiConstants.productos;

        await sl<DioClient>().post(
          endpoint,
          data: formData,
          options: Options(contentType: 'multipart/form-data'),
        );
      } else {
        final payload = {
          'nombre': nombreCtrl.text.trim(),
          'precio': double.tryParse(precioCtrl.text) ?? 0,
          'id_categoria': idCategoria,
          'stock_minimo': int.tryParse(stockMinCtrl.text) ?? 10,
          'retornable': retornable,
        };
        if (isEdit) {
          final id = (producto['id_producto'] as num).toInt();
          await sl<DioClient>().put('${ApiConstants.productos}/$id', data: payload);
        } else {
          await sl<DioClient>().post(ApiConstants.productos, data: payload);
        }
      }

      if (!mounted) return;
      imageCache.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isEdit ? 'Producto actualizado.' : 'Producto creado.'),
          backgroundColor: AppTheme.successColor,
        ),
      );
      _loadData();
    } on DioException catch (e) {
      if (!mounted) return;
      final msg = (e.response?.data is Map && e.response?.data['message'] != null)
          ? e.response!.data['message'].toString()
          : 'Error al guardar producto.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppTheme.errorColor),
      );
    }
  }

  Future<void> _toggleEstado(int id) async {
    try {
      await sl<DioClient>().patch('${ApiConstants.productos}/$id/toggle-estado');
      if (!mounted) return;
      _loadData();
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
      title: 'Productos (Admin)',
      subtitle: 'Gestión de productos, fotos y stock',
      currentRoute: AppRouter.productosAdmin,
      actions: [
        IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadData),
      ],
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showProductoDialog(),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Nuevo'),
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
                      ElevatedButton(onPressed: _loadData, child: const Text('Reintentar')),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadData,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                    itemCount: _productos.length,
                    itemBuilder: (context, index) {
                      final p = _productos[index];
                      final id = (p['id_producto'] as num).toInt();
                      final activo = p['estado'] == true || p['estado'] == 1;
                      final stock = p['stock_disponible'] ?? 0;
                      final imgUrl = _normalizeImgUrl(p['img_url'] ?? p['img']);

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
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                width: 48,
                                height: 48,
                                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                                child: imgUrl != null
                                    ? Image.network(
                                        imgUrl,
                                        key: ValueKey(imgUrl),
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => const Icon(
                                          Icons.water_drop,
                                          color: AppTheme.primaryDarkColor,
                                        ),
                                      )
                                    : const Icon(Icons.water_drop, color: AppTheme.primaryDarkColor),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    (p['nombre'] ?? '').toString(),
                                    style: const TextStyle(fontWeight: FontWeight.w800),
                                  ),
                                  Text(
                                    '\$${p['precio']} • Stock: $stock uds • ${activo ? 'Activo' : 'Inactivo'}',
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
                              onPressed: () => _showProductoDialog(producto: p),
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
