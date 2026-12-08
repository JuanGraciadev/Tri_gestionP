import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/injection_container.dart';
import '../constants/api_constants.dart';
import '../network/dio_client.dart';
import '../theme/app_theme.dart';

class FacturaPosDialog extends StatefulWidget {
  final int idVenta;

  const FacturaPosDialog({super.key, required this.idVenta});

  static Future<void> show(BuildContext context, int idVenta) {
    return showDialog(
      context: context,
      barrierColor: const Color(0xCC0F172A),
      builder: (_) => FacturaPosDialog(idVenta: idVenta),
    );
  }

  @override
  State<FacturaPosDialog> createState() => _FacturaPosDialogState();
}

class _FacturaPosDialogState extends State<FacturaPosDialog> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _factura = {};

  @override
  void initState() {
    super.initState();
    _loadFactura();
  }

  Future<void> _loadFactura() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await sl<DioClient>().get(ApiConstants.ventaFactura(widget.idVenta));
      if (!mounted) return;
      final f = (response.data as Map?)?['factura'];
      if (f is Map) {
        setState(() {
          _factura = Map<String, dynamic>.from(f);
          _loading = false;
        });
      } else {
        setState(() {
          _error = 'No se encontró la factura.';
          _loading = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudo cargar el ticket POS.';
        _loading = false;
      });
    }
  }

  String _padId(dynamic id) => id.toString().padLeft(6, '0');

  String _buildPlainTicket() {
    final items = (_factura['items'] as List? ?? []);
    final buf = StringBuffer()
      ..writeln('TRIGESTION - AGUA PURIFICADA')
      ..writeln('TICKET POS #${_padId(_factura['id_venta'] ?? widget.idVenta)}')
      ..writeln('Fecha: ${_factura['fecha'] ?? ''}')
      ..writeln('Cliente: ${_factura['cliente'] ?? 'Cliente'}')
      ..writeln('Pago: ${_factura['metodo_pago'] ?? 'Efectivo'} (${_factura['estado_pago'] ?? 'Pendiente'})')
      ..writeln('Estado: ${_factura['estado'] ?? ''}')
      ..writeln('--------------------------------');
    for (final it in items) {
      final m = it as Map;
      buf.writeln('${m['cantidad']}x ${m['producto']}  \$${m['subtotal']}');
    }
    buf
      ..writeln('--------------------------------')
      ..writeln('TOTAL: \$${_factura['total'] ?? 0}')
      ..writeln('¡Gracias por su compra!');
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Barra superior estilo factura-pos.blade.php
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: 0.12),
                  ),
                  icon: const Icon(Icons.close, size: 18),
                  label: const Text('Cerrar'),
                ),
                if (!_loading && _error == null)
                  ElevatedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: _buildPlainTicket()));
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Ticket copiado al portapapeles.'),
                          backgroundColor: AppTheme.successColor,
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0284C7),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Copiar Ticket'),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Tirilla térmica 80mm
            Flexible(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black38,
                      blurRadius: 24,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
                child: _loading
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    : _error != null
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_error!, style: const TextStyle(color: AppTheme.errorColor)),
                                const SizedBox(height: 8),
                                ElevatedButton(onPressed: _loadFactura, child: const Text('Reintentar')),
                              ],
                            ),
                          )
                        : _buildTicketBody(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTicketBody() {
    final items = (_factura['items'] as List? ?? []);
    final notas = (_factura['notas'] ?? '').toString().trim();
    const mono = TextStyle(fontFamily: 'monospace', fontSize: 12, color: Color(0xFF111827));

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'TRIGESTION',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: Color(0xFF0369A1),
              letterSpacing: -0.5,
            ),
          ),
          const Text(
            'AGUA PURIFICADA Y ENVASADA',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'COMPROBANTE DE VENTA POS\n#${_padId(_factura['id_venta'] ?? widget.idVenta)}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
          ),
          _dashedDivider(),
          _metaRow('Fecha:', '${_factura['fecha'] ?? '-'}', mono),
          _metaRow('Cliente:', '${_factura['cliente'] ?? 'Cliente Mostrador'}', mono),
          _metaRow('Método:', '${_factura['metodo_pago'] ?? 'Efectivo'}', mono),
          _metaRow('Pago:', '${_factura['estado_pago'] ?? 'Pendiente'}', mono),
          _metaRow('Estado:', '${_factura['estado'] ?? '-'}', mono),
          _dashedDivider(),
          Row(
            children: const [
              SizedBox(width: 36, child: Text('CANT', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
              Expanded(child: Text('DESCRIPCIÓN', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
              Text('TOTAL', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
            ],
          ),
          const SizedBox(height: 6),
          ...items.map((it) {
            final m = it as Map;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 36, child: Text('${m['cantidad']}x', style: mono)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${m['producto']}', style: mono.copyWith(fontWeight: FontWeight.bold)),
                        Text('\$${m['precio_unitario']} c/u', style: mono.copyWith(fontSize: 10, color: const Color(0xFF64748B))),
                      ],
                    ),
                  ),
                  Text('\$${m['subtotal']}', style: mono.copyWith(fontWeight: FontWeight.bold)),
                ],
              ),
            );
          }),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(thickness: 2, color: Color(0xFF0F172A)),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'TOTAL A PAGAR',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
              ),
              Text(
                '\$${_factura['total'] ?? 0}',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  color: Color(0xFF0369A1),
                ),
              ),
            ],
          ),
          if (notas.isNotEmpty) ...[
            _dashedDivider(),
            Text('Notas: $notas', style: mono.copyWith(fontSize: 11)),
          ],
          _dashedDivider(),
          const Text(
            '¡Gracias por su compra!\nTRIGESTION - Calidad Garantizada',
            textAlign: TextAlign.center,
            style: TextStyle(fontFamily: 'monospace', fontSize: 11, color: Color(0xFF475569)),
          ),
        ],
      ),
    );
  }

  Widget _metaRow(String label, String value, TextStyle style) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style.copyWith(color: const Color(0xFF64748B))),
          Flexible(child: Text(value, textAlign: TextAlign.right, style: style)),
        ],
      ),
    );
  }

  Widget _dashedDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final count = (constraints.maxWidth / 7).floor();
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(
              count,
              (_) => Container(width: 4, height: 1, color: const Color(0xFF94A3B8)),
            ),
          );
        },
      ),
    );
  }
}
