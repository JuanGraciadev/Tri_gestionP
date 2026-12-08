import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_router.dart';
import '../../../../core/config/injection_container.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/services/cart_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/panel_scaffold.dart';

class CarritoPage extends StatefulWidget {
  const CarritoPage({super.key});

  @override
  State<CarritoPage> createState() => _CarritoPageState();
}

class _CarritoPageState extends State<CarritoPage> {
  final _notasController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _notasController.dispose();
    super.dispose();
  }

  Future<void> _checkout() async {
    final cart = sl<CartService>();
    if (cart.isEmpty) return;

    setState(() => _submitting = true);
    try {
      final items = cart.items.map((item) {
        return <String, dynamic>{
          'id_producto': item.idProducto,
          'cantidad': item.cantidad,
          if (item.idPresentacion != null) 'id_presentacion': item.idPresentacion,
        };
      }).toList();

      final response = await sl<DioClient>().post(
        ApiConstants.checkout,
        data: {
          'notas': _notasController.text.trim(),
          'items': items,
        },
      );

      if (!mounted) return;
      final msg = (response.data is Map && response.data['message'] != null)
          ? response.data['message'].toString()
          : '¡Pedido realizado con éxito!';

      cart.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppTheme.successColor),
      );
      context.pushReplacement(AppRouter.misCompras);
    } on DioException catch (e) {
      if (!mounted) return;
      final msg = (e.response?.data is Map && e.response?.data['message'] != null)
          ? e.response!.data['message'].toString()
          : 'Error al procesar el pedido.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppTheme.errorColor),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = sl<CartService>();

    return PanelScaffold(
      title: 'Mi Carrito',
      subtitle: 'Revisa tu pedido antes de confirmar',
      currentRoute: AppRouter.carrito,
      body: ListenableBuilder(
        listenable: cart,
        builder: (context, _) {
          if (cart.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.shopping_cart_outlined, size: 72, color: Colors.grey.shade400),
                    const SizedBox(height: 14),
                    const Text(
                      'Tu carrito está vacío',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Explora el catálogo para agregar productos de agua purificada.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppTheme.textSecondaryColor),
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton.icon(
                      onPressed: () => context.push(AppRouter.catalogo),
                      icon: const Icon(Icons.storefront),
                      label: const Text('Ir al Catálogo'),
                    ),
                  ],
                ),
              ),
            );
          }

          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: cart.items.length,
                  itemBuilder: (context, index) {
                    final item = cart.items[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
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
                            child: const Icon(Icons.water_drop, color: AppTheme.primaryDarkColor),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.nombre,
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                                ),
                                if (item.presentacionNombre != null)
                                  Text(
                                    '${item.presentacionNombre} (${item.unidadesPorPaca} uds)',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.primaryDarkColor,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                Text(
                                  '\$${item.precioUnitario.toStringAsFixed(2)} c/u',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondaryColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline),
                                onPressed: _submitting ? null : () => cart.updateQuantity(item.key, -1),
                              ),
                              Text(
                                '${item.cantidad}',
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                              ),
                              IconButton(
                                icon: const Icon(Icons.add_circle_outline),
                                onPressed: _submitting ? null : () => cart.updateQuantity(item.key, 1),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppTheme.borderColor)),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _notasController,
                        enabled: !_submitting,
                        decoration: const InputDecoration(
                          labelText: 'Notas o dirección de entrega (opcional)',
                          prefixIcon: Icon(Icons.note_alt_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total del Pedido',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '\$${cart.totalAmount.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.primaryDarkColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: _submitting ? null : AppTheme.waterGradient,
                          color: _submitting ? Colors.grey.shade300 : null,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: ElevatedButton(
                          onPressed: _submitting ? null : _checkout,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: _submitting
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                  ),
                                )
                              : const Text('Confirmar Pedido', style: TextStyle(fontSize: 15)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
