import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../../../core/config/app_router.dart';
import '../../../../core/config/injection_container.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/panel_scaffold.dart';

class UsuariosPage extends StatefulWidget {
  const UsuariosPage({super.key});

  @override
  State<UsuariosPage> createState() => _UsuariosPageState();
}

class _UsuariosPageState extends State<UsuariosPage> {
  final _searchController = TextEditingController();
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _usuarios = [];

  @override
  void initState() {
    super.initState();
    _loadUsuarios();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsuarios() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await sl<DioClient>().get(ApiConstants.adminUsuarios);
      if (!mounted) return;
      final body = response.data as Map? ?? {};
      final list = (body['usuarios'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      setState(() {
        _usuarios = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudieron cargar los usuarios.';
        _loading = false;
      });
    }
  }

  String _extractDioMsg(Object e, String fallback) {
    if (e is DioException && e.response?.data is Map) {
      final d = e.response!.data as Map;
      if (d['errors'] is Map && (d['errors'] as Map).isNotEmpty) {
        final first = (d['errors'] as Map).values.first;
        if (first is List && first.isNotEmpty) return first.first.toString();
      }
      if (d['message'] != null) return d['message'].toString();
    }
    return fallback;
  }

  Future<void> _toggleEstado(int id) async {
    try {
      await sl<DioClient>().patch(ApiConstants.adminUsuarioToggleEstado(id));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Estado actualizado.'), backgroundColor: AppTheme.successColor),
      );
      _loadUsuarios();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_extractDioMsg(e, 'No se pudo cambiar el estado.')),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  Future<void> _showUsuarioDialog({Map<String, dynamic>? usuario}) async {
    final isEdit = usuario != null;
    final nombresCtrl = TextEditingController(text: usuario?['nombres']?.toString() ?? '');
    final emailCtrl = TextEditingController(text: usuario?['email']?.toString() ?? '');
    final docCtrl = TextEditingController(text: usuario?['documento_numero']?.toString() ?? '');
    final telCtrl = TextEditingController(text: usuario?['telefono']?.toString() ?? '');
    final dirCtrl = TextEditingController(text: usuario?['direccion']?.toString() ?? '');
    final passCtrl = TextEditingController();
    int idRol = (usuario?['id_rol'] as num?)?.toInt() ?? 3;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isEdit ? 'Editar Usuario' : 'Nuevo Usuario'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nombresCtrl,
                  decoration: const InputDecoration(labelText: 'Nombres *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Correo *'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  initialValue: idRol,
                  decoration: const InputDecoration(labelText: 'Rol *'),
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('Administrador')),
                    DropdownMenuItem(value: 2, child: Text('Trabajador')),
                    DropdownMenuItem(value: 3, child: Text('Cliente')),
                  ],
                  onChanged: (v) => setDialogState(() => idRol = v ?? 3),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: telCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Teléfono'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: docCtrl,
                  decoration: const InputDecoration(labelText: 'Documento'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: dirCtrl,
                  decoration: const InputDecoration(labelText: 'Dirección'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: isEdit ? 'Nueva contraseña (opcional)' : 'Contraseña *',
                  ),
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

    if (saved != true) return;
    if (nombresCtrl.text.trim().isEmpty || emailCtrl.text.trim().isEmpty) return;

    final payload = <String, dynamic>{
      'nombres': nombresCtrl.text.trim(),
      'email': emailCtrl.text.trim(),
      'id_rol': idRol,
      'telefono': telCtrl.text.trim(),
      'documento_numero': docCtrl.text.trim(),
      'direccion': dirCtrl.text.trim(),
      if (passCtrl.text.isNotEmpty) 'password': passCtrl.text,
    };

    try {
      if (isEdit) {
        final id = (usuario['id_usuario'] as num).toInt();
        await sl<DioClient>().put(ApiConstants.adminUsuarioDetalle(id), data: payload);
      } else {
        await sl<DioClient>().post(ApiConstants.adminUsuarios, data: payload);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isEdit ? 'Usuario actualizado.' : 'Usuario creado.'),
          backgroundColor: AppTheme.successColor,
        ),
      );
      _loadUsuarios();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_extractDioMsg(e, 'No se pudo guardar el usuario.')),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  String _roleLabel(int idRol) {
    switch (idRol) {
      case 1:
        return 'Administrador';
      case 2:
        return 'Trabajador';
      default:
        return 'Cliente';
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = _usuarios.where((u) {
      if (query.isEmpty) return true;
      final n = (u['nombres'] ?? '').toString().toLowerCase();
      final e = (u['email'] ?? '').toString().toLowerCase();
      return n.contains(query) || e.contains(query);
    }).toList();

    return PanelScaffold(
      title: 'Gestión de Usuarios',
      subtitle: '${_usuarios.length} usuarios registrados',
      currentRoute: AppRouter.usuarios,
      actions: [
        IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadUsuarios),
      ],
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showUsuarioDialog(),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Nuevo'),
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Buscar por nombre o correo...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_error!, style: const TextStyle(color: AppTheme.errorColor)),
                            const SizedBox(height: 8),
                            ElevatedButton(onPressed: _loadUsuarios, child: const Text('Reintentar')),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadUsuarios,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final u = filtered[index];
                            final id = (u['id_usuario'] as num).toInt();
                            final idRol = (u['id_rol'] as num?)?.toInt() ?? 3;
                            final activo = (u['estado'] as num?)?.toInt() == 1;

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
                                    backgroundColor: (activo ? AppTheme.primaryColor : Colors.grey)
                                        .withValues(alpha: 0.12),
                                    child: Text(
                                      (u['nombres'] ?? 'U').toString().isNotEmpty
                                          ? (u['nombres'] ?? 'U').toString()[0].toUpperCase()
                                          : 'U',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: activo ? AppTheme.primaryDarkColor : Colors.grey,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          (u['nombres'] ?? '').toString(),
                                          style: const TextStyle(fontWeight: FontWeight.w800),
                                        ),
                                        Text(
                                          (u['email'] ?? '').toString(),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.textSecondaryColor,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppTheme.indigoColor.withValues(alpha: 0.1),
                                                borderRadius: BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                _roleLabel(idRol),
                                                style: const TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                  color: AppTheme.indigoColor,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: (activo
                                                        ? AppTheme.secondaryColor
                                                        : AppTheme.errorColor)
                                                    .withValues(alpha: 0.12),
                                                borderRadius: BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                activo ? 'Activo' : 'Inactivo',
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                  color: activo
                                                      ? AppTheme.secondaryColor
                                                      : AppTheme.errorColor,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Editar',
                                    icon: const Icon(Icons.edit_outlined, size: 20),
                                    onPressed: () => _showUsuarioDialog(usuario: u),
                                  ),
                                  IconButton(
                                    tooltip: activo ? 'Desactivar' : 'Activar',
                                    icon: Icon(
                                      activo ? Icons.block : Icons.check_circle_outline,
                                      size: 20,
                                      color: activo ? AppTheme.errorColor : AppTheme.secondaryColor,
                                    ),
                                    onPressed: () => _toggleEstado(id),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
