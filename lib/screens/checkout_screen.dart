import 'package:flutter/material.dart';
import '../data/moto_data.dart';
import '../state/moto_store.dart';
import '../theme/moto_theme.dart';
import '../widgets/fluid_background.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _docCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  String _department = kColombiaDepartments.first.name;
  String _city = kColombiaDepartments.first.cities.first;
  String _paymentMethod = 'Reserva Contra Entrega / Transferencia';
  String? _confirmedOrderId;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _docCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = MotoStoreProvider.of(context);
    final subtotal = store.cartSubtotal;
    final dept = kColombiaDepartments.firstWhere((d) => d.name == _department);
    final shippingCost = subtotal >= kFreeShippingThreshold ? 0 : dept.baseCost;
    final total = subtotal + shippingCost;

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout Motozone')),
      body: FluidBackground(
        child: _confirmedOrderId != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      color: MotoColors.cardSurface,
                      border: Border.all(color: Colors.greenAccent),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check_circle, color: Colors.greenAccent, size: 54),
                        const SizedBox(height: 12),
                        const Text(
                          'Orden Generada (Modo Demo)',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 8),
                        Text('Referencia: $_confirmedOrderId'),
                        const SizedBox(height: 4),
                        Text('Destino: $_city, $_department'),
                        const SizedBox(height: 18),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: MotoColors.electricBlue,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Volver a la tienda'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _field(_nameCtrl, 'Nombre completo'),
                    _field(_docCtrl, 'Número de documento'),
                    _field(_phoneCtrl, 'Teléfono'),
                    _field(_emailCtrl, 'Correo electrónico'),
                    DropdownButtonFormField<String>(
                      value: _department,
                      dropdownColor: MotoColors.voidBlack,
                      decoration: const InputDecoration(
                        labelText: 'Departamento',
                        border: OutlineInputBorder(),
                      ),
                      items: kColombiaDepartments
                          .map((d) => DropdownMenuItem(value: d.name, child: Text(d.name)))
                          .toList(),
                      onChanged: (val) {
                        if (val == null) return;
                        final nextDept = kColombiaDepartments.firstWhere((d) => d.name == val);
                        setState(() {
                          _department = val;
                          _city = nextDept.cities.first;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: _city,
                      dropdownColor: MotoColors.voidBlack,
                      decoration: const InputDecoration(
                        labelText: 'Ciudad',
                        border: OutlineInputBorder(),
                      ),
                      items: dept.cities
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _city = val);
                      },
                    ),
                    const SizedBox(height: 12),
                    _field(_addressCtrl, 'Dirección de entrega'),
                    DropdownButtonFormField<String>(
                      value: _paymentMethod,
                      dropdownColor: MotoColors.voidBlack,
                      decoration: const InputDecoration(
                        labelText: 'Método de pago (Sin cobro real)',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Reserva Contra Entrega / Transferencia',
                          child: Text('Reserva Contra Entrega / Transferencia'),
                        ),
                        DropdownMenuItem(
                          value: 'Wompi (Integración API requerida)',
                          child: Text('Wompi (Integración API requerida)'),
                        ),
                        DropdownMenuItem(
                          value: 'Mercado Pago (Integración API requerida)',
                          child: Text('Mercado Pago (Integración API requerida)'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _paymentMethod = val);
                      },
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: MotoColors.darkBlue.withOpacity(0.45),
                        border: Border.all(color: MotoColors.electricBlue),
                      ),
                      child: Column(
                        children: [
                          _summaryRow('Subtotal', formatCOP(subtotal)),
                          _summaryRow(
                            'Envío ($_city)',
                            shippingCost == 0 ? 'GRATIS' : formatCOP(shippingCost),
                          ),
                          const Divider(color: Color(0x442F2FE4)),
                          _summaryRow('Total', formatCOP(total), bold: true),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: MotoColors.electricBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        if (_formKey.currentState?.validate() ?? false) {
                          final orderId =
                              'MZ-${DateTime.now().millisecondsSinceEpoch.toRadixString(36).toUpperCase()}';
                          store.clearCart();
                          setState(() => _confirmedOrderId = orderId);
                        }
                      },
                      child: const Text(
                        'GENERAR ORDEN DEMO',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _field(TextEditingController ctrl, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: ctrl,
        validator: (v) => (v == null || v.trim().isEmpty) ? 'Campo requerido' : null,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w900 : FontWeight.w500,
              fontSize: bold ? 16 : 13,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: bold ? 17 : 13,
              color: const Color(0xFFC7D2FE),
            ),
          ),
        ],
      ),
    );
  }
}
