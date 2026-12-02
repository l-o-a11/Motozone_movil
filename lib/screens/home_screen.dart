import 'package:flutter/material.dart';
import '../data/moto_data.dart';
import '../state/moto_store.dart';
import '../theme/moto_theme.dart';

class HomeScreen extends StatefulWidget {
  final void Function(int tabIndex) onNavigateTab;

  const HomeScreen({super.key, required this.onNavigateTab});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _arrivalController;
  late final Animation<double> _slideAnim;
  late final Animation<double> _tiltAnim;
  late final Animation<double> _skidAnim;

  @override
  void initState() {
    super.initState();
    _arrivalController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1650),
    )..forward();

    _slideAnim = Tween<double>(begin: -1.15, end: 0.0).animate(
      CurvedAnimation(
        parent: _arrivalController,
        curve: const Interval(0.0, 0.7, curve: Curves.easeOutCubic),
      ),
    );
    _tiltAnim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: -0.04, end: 0.045), weight: 65),
      TweenSequenceItem(tween: Tween(begin: 0.045, end: 0.0), weight: 35),
    ]).animate(
      CurvedAnimation(parent: _arrivalController, curve: Curves.easeInOut),
    );
    _skidAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _arrivalController,
        curve: const Interval(0.45, 0.85, curve: Curves.easeOut),
      ),
    );
  }

  @override
  void dispose() {
    _arrivalController.dispose();
    super.dispose();
  }

  void _replayArrival() {
    _arrivalController.reset();
    _arrivalController.forward();
  }

  @override
  Widget build(BuildContext context) {
    final store = MotoStoreProvider.of(context);
    final brandModels =
        kMotorcycles.where((m) => m.brandId == store.selectedBrandId).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xAA1A1953), Color(0xEE080616)],
            ),
            border: Border.all(
              color: MotoColors.electricBlue.withOpacity(0.45),
            ),
          ),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: MotoColors.electricBlue.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: MotoColors.electricBlue.withOpacity(0.6),
                      ),
                    ),
                    child: const Text(
                      'AGUSTA BRAVO 1000 RR',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: Color(0xFFC7D2FE),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Repetir llegada',
                    onPressed: _replayArrival,
                    icon: const Icon(Icons.replay, size: 20, color: Color(0xFFA5B4FC)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'TU MOTO.\nTUS REPUESTOS.\nTU ESTILO.',
                style: TextStyle(
                  fontSize: 28,
                  height: 1.02,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Encuentra repuestos compatibles por marca, explora las 18 piezas y juega Moto Rush 3 Carriles.',
                style: TextStyle(fontSize: 13, color: Colors.white70),
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  color: MotoColors.voidBlack,
                  padding: const EdgeInsets.only(bottom: 14),
                  child: AnimatedBuilder(
                    animation: _arrivalController,
                    builder: (context, _) {
                      final w = MediaQuery.of(context).size.width;
                      return Stack(
                        alignment: Alignment.bottomLeft,
                        children: [
                          Positioned(
                            bottom: 6,
                            left: 14,
                            child: Container(
                              height: 6,
                              width: (w * 0.58) * _skidAnim.value,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(6),
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.transparent,
                                    MotoColors.electricBlue.withOpacity(0.85),
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: MotoColors.electricBlue.withOpacity(0.7),
                                    blurRadius: 12,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Transform.translate(
                            offset: Offset(_slideAnim.value * w, 0),
                            child: Transform.rotate(
                              angle: _tiltAnim.value,
                              child: Image.asset(
                                'assets/images/agusta-bravo-1000rr.jpg',
                                height: 175,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: MotoColors.electricBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => widget.onNavigateTab(1),
                      icon: const Icon(Icons.touch_app, size: 18),
                      label: const Text(
                        'Explorar Moto',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: MotoColors.electricBlue),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => widget.onNavigateTab(4),
                      icon: const Icon(Icons.sports_esports, size: 18),
                      label: const Text(
                        'Jugar 3 Carriles',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: MotoColors.cardSurface.withOpacity(0.9),
            border: Border.all(
              color: MotoColors.electricBlue.withOpacity(0.35),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tu Motocicleta Activa',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 4),
              Text(
                store.activeModel.modelLabel,
                style: const TextStyle(fontSize: 11, color: Color(0xFFA5B4FC)),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: store.selectedBrandId,
                dropdownColor: MotoColors.voidBlack,
                decoration: const InputDecoration(
                  labelText: '1. Fabricante',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: kBrands
                    .map((b) => DropdownMenuItem(value: b.id, child: Text(b.name)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) store.selectBrand(val);
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: store.selectedModelId,
                dropdownColor: MotoColors.voidBlack,
                decoration: const InputDecoration(
                  labelText: '2. Modelo',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: brandModels
                    .map((m) => DropdownMenuItem(value: m.id, child: Text(m.name)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) store.selectModel(val);
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: store.selectedDisplacement,
                      dropdownColor: MotoColors.voidBlack,
                      decoration: const InputDecoration(
                        labelText: '3. Cilindraje',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: store.activeModel.displacements
                          .map((cc) => DropdownMenuItem(value: cc, child: Text(cc)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) store.selectDisplacement(val);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      value: store.selectedYear,
                      dropdownColor: MotoColors.voidBlack,
                      decoration: const InputDecoration(
                        labelText: '4. Año',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: store.activeModel.years
                          .map((y) => DropdownMenuItem(value: y, child: Text('$y')))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) store.selectYear(val);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MotoColors.deepBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    store.setCatalogBrandFilter(store.selectedBrandId);
                    widget.onNavigateTab(2);
                  },
                  child: const Text(
                    'Filtrar Repuestos Compatibles',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _QuickModuleCard(
                icon: Icons.verified,
                title: '11 Marcas',
                subtitle: 'Logos & fotogramas',
                onTap: () => widget.onNavigateTab(3),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickModuleCard(
                icon: Icons.sports_esports,
                title: 'Moto Rush',
                subtitle: 'Récord: ${store.bestGameScore} pts',
                onTap: () => widget.onNavigateTab(4),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickModuleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickModuleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: MotoColors.darkBlue.withOpacity(0.45),
          border: Border.all(
            color: MotoColors.electricBlue.withOpacity(0.35),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: MotoColors.electricBlue.withOpacity(0.25),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 11, color: Colors.white60),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
