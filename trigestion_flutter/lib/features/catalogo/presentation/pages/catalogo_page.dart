import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_router.dart';
import '../../../../core/config/injection_container.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/services/cart_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/panel_scaffold.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';

class CatalogoPage extends StatefulWidget {
  const CatalogoPage({super.key});

  @override
  State<CatalogoPage> createState() => _CatalogoPageState();
}

class _CatalogoPageState extends State<CatalogoPage> {
  final _searchController = TextEditingController();
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _productos = [];
  List<Map<String, dynamic>> _categorias = [];
  int? _selectedCategoriaId;

  @override
  void initState() {
    super.initState();
    _loadCatalogo();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCatalogo() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final params = <String, dynamic>{};
      if (_selectedCategoriaId != null) {
        params['cat'] = _selectedCategoriaId;
      }
      final q = _searchController.text.trim();
      if (q.isNotEmpty) {
        params['buscar'] = q;
      }
      final response = await sl<DioClient>().get(
        ApiConstants.catalogo,
        queryParameters: params,
      );
      if (!mounted) return;
      final body = response.data as Map? ?? {};
      final prods = (body['productos'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      final cats = (body['categorias'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      setState(() {
        _productos = prods;
        _categorias = cats;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudo cargar el catálogo.';
        _loading = false;
      });
    }
  }

  void _addToCart(Map<String, dynamic> producto, {Map<String, dynamic>? presentacion}) {
    final stock = (producto['stock_disponible'] as num?)?.toInt() ?? 0;
    final idProducto = (producto['id_producto'] as num).toInt();
    final nombre = (producto['nombre'] ?? 'Producto').toString();

    final isPaca = presentacion != null;
    final unidades = isPaca ? ((presentacion['unidades_por_paca'] as num?)?.toInt() ?? 1) : 1;
    final precioRaw = isPaca ? presentacion['precio_paca'] : producto['precio'];
    final precio = double.tryParse(precioRaw.toString()) ?? 0.0;

    if (stock < unidades) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Stock insuficiente para $nombre (disponible: $stock uds)'),
          backgroundColor: AppTheme.warningColor,
        ),
      );
      return;
    }

    sl<CartService>().addItem(
      CartItem(
        idProducto: idProducto,
        nombre: nombre,
        precioUnitario: precio,
        idPresentacion: isPaca ? (presentacion['id_presentacion'] as num).toInt() : null,
        presentacionNombre: isPaca ? (presentacion['nombre'] ?? 'Paca').toString() : null,
        unidadesPorPaca: unidades,
        stockDisponible: stock,
      ),
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Agregado: $nombre${isPaca ? ' (${presentacion['nombre']})' : ''}'),
        backgroundColor: AppTheme.successColor,
        action: SnackBarAction(
          label: 'Ver Carrito',
          textColor: Colors.white,
          onPressed: () => context.push(AppRouter.carrito),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final isCliente = authState is AuthAuthenticated && authState.user.isCliente;

    return PanelScaffold(
      title: 'Catálogo de Productos',
      subtitle: 'Agua purificada y presentaciones disponibles',
      currentRoute: AppRouter.catalogo,
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh_rounded),
          onPressed: _loadCatalogo,
        ),
      ],
      body: Column(
        children: [
          // Buscador y categorías estilo Laravel
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Buscar garrafones, bolsas, botellas...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              _loadCatalogo();
                            },
                          )
                        : null,
                  ),
                  onSubmitted: (_) => _loadCatalogo(),
                ),
                if (_categorias.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: const Text('Todos'),
                            selected: _selectedCategoriaId == null,
                            onSelected: (_) {
                              setState(() => _selectedCategoriaId = null);
                              _loadCatalogo();
                            },
                          ),
                        ),
                        ..._categorias.map((c) {
                          final id = (c['id_categoria'] as num).toInt();
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text((c['nombre'] ?? '').toString()),
                              selected: _selectedCategoriaId == id,
                              onSelected: (_) {
                                setState(() => _selectedCategoriaId = id);
                                _loadCatalogo();
                              },
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1),

          // Lista de productos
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
                            ElevatedButton(onPressed: _loadCatalogo, child: const Text('Reintentar')),
                          ],
                        ),
                      )
                    : _productos.isEmpty
                        ? const Center(child: Text('No hay productos disponibles.'))
                        : RefreshIndicator(
                            onRefresh: _loadCatalogo,
                            child: ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: _productos.length,
                              itemBuilder: (context, index) {
                                final p = _productos[index];
                                return _buildProductCard(p, isCliente);
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(Map<String, dynamic> p, bool isCliente) {
    final nombre = (p['nombre'] ?? 'Producto').toString();
    final precio = p['precio']?.toString() ?? '0';
    final stock = (p['stock_disponible'] as num?)?.toInt() ?? 0;
    final catNombre = (p['categoria'] is Map ? p['categoria']['nombre'] : null)?.toString() ?? '';
    final retornable = p['retornable'] == true || p['retornable'] == 1;
    final presentaciones = (p['presentaciones'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final rawImg = (p['img_url'] ?? p['img'])?.toString().trim();
    String? imgUrl;
    if (rawImg != null && rawImg.isNotEmpty) {
      if (rawImg.startsWith('http://tri-gestionp-jjgc710.wasmer.app')) {
        imgUrl = rawImg.replaceFirst('http://', 'https://');
      } else if (rawImg.startsWith('http')) {
        imgUrl = rawImg;
      } else {
        imgUrl = '${ApiConstants.baseUrl}/${rawImg.replaceFirst(RegExp(r'^/+'), '')}';
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Imagen o ícono
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: 72,
                  height: 72,
                  color: AppTheme.primaryColor.withValues(alpha: 0.08),
                  child: imgUrl != null && imgUrl.isNotEmpty
                      ? Image.network(
                          imgUrl,
                          key: ValueKey(imgUrl),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.water_drop,
                            color: AppTheme.primaryColor,
                            size: 32,
                          ),
                        )
                      : const Icon(Icons.water_drop, color: AppTheme.primaryColor, size: 32),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (catNombre.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              catNombre.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.primaryDarkColor,
                              ),
                            ),
                          ),
                        if (retornable) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppTheme.secondaryColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'RETORNABLE',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.secondaryColor,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      nombre,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimaryColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '\$$precio / ud',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.primaryDarkColor,
                          ),
                        ),
                        Text(
                          stock > 0 ? 'Stock: $stock uds' : 'Sin stock',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: stock > 0 ? AppTheme.secondaryColor : AppTheme.errorColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (isCliente) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: stock > 0 ? () => _addToCart(p) : null,
                  icon: const Icon(Icons.add_shopping_cart, size: 16),
                  label: const Text('Agregar Unidad'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                ),
                ...presentaciones.map((pres) {
                  final presNombre = (pres['nombre'] ?? 'Paca').toString();
                  final precioPaca = pres['precio_paca']?.toString() ?? '0';
                  return OutlinedButton.icon(
                    onPressed: stock > 0 ? () => _addToCart(p, presentacion: pres) : null,
                    icon: const Icon(Icons.inventory_2_outlined, size: 16),
                    label: Text('$presNombre (\$$precioPaca)'),
                  );
                }),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
