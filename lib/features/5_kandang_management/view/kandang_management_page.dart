import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/services/storage_service.dart';
import '../widgets/kandang_management_guide_overlay.dart';

// ── MODEL AGENDA DINAMIS (MAKS 5 ITEM) ───────────────────────────────────────
class FarmAgendaItem {
  String id;
  String time; // Contoh: "06:00" atau "H-28"
  String title; // Contoh: "Pakan Pagi", "Cek Suhu"
  bool isDaily; // true = Tiap Hari, false = Hari/Tanggal Tertentu
  String? specificDate; // Contoh: "05 Nov" atau "Hari ke-28"
  bool isDone;

  FarmAgendaItem({
    required this.id,
    required this.time,
    required this.title,
    this.isDaily = true,
    this.specificDate,
    this.isDone = false,
  });
}

// ── MODEL TRANSAKSI KEUANGAN EDITABLE ─────────────────────────────────────────
class FarmTransaction {
  String id;
  String title;
  int amount;
  bool isIncome;
  String category;

  FarmTransaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.isIncome,
    required this.category,
  });
}

class KandangManagementPage extends StatefulWidget {
  final StorageService? storageService;
  final VoidCallback? onNavigateToAiGuide;

  const KandangManagementPage({
    super.key,
    this.storageService,
    this.onNavigateToAiGuide,
  });

  @override
  State<KandangManagementPage> createState() => _KandangManagementPageState();
}

class _KandangManagementPageState extends State<KandangManagementPage> {
  StorageService? _storageInstance;
  StorageService get _storage {
    final explicit = widget.storageService;
    if (explicit != null) return explicit;
    if (_storageInstance != null) return _storageInstance!;
    try {
      _storageInstance = context.read<StorageService>();
      return _storageInstance!;
    } catch (_) {
      return StorageService();
    }
  }
  // Navigation state: null = Overview utama, otherwise aspect ID ('agenda', 'populasi', 'pakan', 'kesehatan', 'keuangan')
  String? _activeAspect;

  // ── LIST AGENDA DINAMIS (JADWAL RIIL IOPAKAN) ─────────────────────────────
  final List<FarmAgendaItem> _agendas = [
    FarmAgendaItem(id: '1', time: '01:47', title: 'Pakan Dini Hari ioPakan', isDaily: true, isDone: true),
    FarmAgendaItem(id: '06:00', time: '06:00', title: 'Pakan Pagi ioPakan', isDaily: true, isDone: true),
    FarmAgendaItem(id: '12:00', time: '12:00', title: 'Pakan Siang ioPakan', isDaily: true, isDone: true),
    FarmAgendaItem(id: '15:57', time: '15:57', title: 'Pakan Sore ioPakan', isDaily: true, isDone: false),
  ];

  // ── STATE EDITABLE PAKAN ───────────────────────────────────────────────────
  int _feedPerDispenseGram = 800; // Porsi per pemberian
  int _feedFrequencyPerDay = 6; // Sesuai 6 jadwal riil ioPakan
  double _siloStorageKg = 14.5;
  final double _siloCapacityKg = 18.0;
  bool _isDispensingPakan = false;
  int _eggCount = 0; // Broiler fokus bobot daging
  double _pakanStockKg = 50.0;

  bool _showGuide = false;
  final GlobalKey _kuantitasKey = GlobalKey();
  final GlobalKey _siklusKey = GlobalKey();
  final GlobalKey _agendaKey = GlobalKey();

  Rect? _getRectForKey(GlobalKey key) {
    final renderBox = key.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox != null && renderBox.hasSize) {
      final position = renderBox.localToGlobal(Offset.zero);
      return position & renderBox.size;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    if (_storage != null) {
      _eggCount = _storage!.eggCount;
      _pakanStockKg = _storage!.feedStockKg;
      _showGuide = !_storage!.hasSeenKandangGuide;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_storage == null && _storageInstance == null) {
      try {
        _storageInstance = context.read<StorageService>();
        _eggCount = _storage.eggCount;
        _pakanStockKg = _storage.feedStockKg;
        _showGuide = !_storage.hasSeenKandangGuide;
      } catch (_) {}
    }
  }

  // ── STATE EDITABLE KESEHATAN & VAKSINASI ────────────────────────────────────
  String _flockHealthStatus = 'Prima'; // Prima, Observasi, Butuh Vitamin
  final List<Map<String, dynamic>> _vaccines = [
    {'id': 'v1', 'name': 'ND Hitchner B1', 'day': 'Hari 4', 'method': 'Tetes Mata', 'isDone': true},
    {'id': 'v2', 'name': 'Gumboro A', 'day': 'Hari 14', 'method': 'Air Minum', 'isDone': true},
    {'id': 'v3', 'name': 'ND / AI Booster', 'day': 'Hari 28', 'method': 'Suntik Dada', 'isDone': true},
    {'id': 'v4', 'name': 'Vitamin & Probiotik Panen', 'day': 'Hari 31', 'method': 'Air Minum', 'isDone': true},
  ];

  // ── STATE EDITABLE KEUANGAN (DATA RIIL DB BARN_FINANCES) ───────────────────
  final List<FarmTransaction> _transactions = [
    FarmTransaction(id: 't1', title: 'Pakan 50Kg', amount: 300000, isIncome: false, category: 'Pakan'),
    FarmTransaction(id: 't2', title: 'Listrik 300watt', amount: 250000, isIncome: false, category: 'Operasional'),
    FarmTransaction(id: 't3', title: 'Pakan Crumble', amount: 75000, isIncome: false, category: 'Pakan'),
    FarmTransaction(id: 't4', title: 'Pakan 50 kg', amount: 300000, isIncome: false, category: 'Pakan'),
    FarmTransaction(id: 't5', title: 'Bibit DOC Broiler (50 ekor)', amount: 400000, isIncome: false, category: 'Bibit'),
    FarmTransaction(id: 't6', title: 'Estimasi Hasil Panen Broiler', amount: 2250000, isIncome: true, category: 'Panen'),
  ];

  // ── INLINE FORMS STATE ─────────────────────────────────────────────────────
  bool _isAddingAgenda = false;
  final TextEditingController _newAgendaTitleCtrl = TextEditingController();
  final TextEditingController _newAgendaTimeCtrl = TextEditingController(text: '08:00');
  bool _newAgendaIsDaily = true;

  bool _isAddingTransaction = false;
  final TextEditingController _newTransTitleCtrl = TextEditingController();
  final TextEditingController _newTransAmountCtrl = TextEditingController();
  bool _newTransIsIncome = false;

  bool _isAddingVaccine = false;
  final TextEditingController _newVaccineNameCtrl = TextEditingController();
  final TextEditingController _newVaccineDayCtrl = TextEditingController(text: 'Hari 21');
  final TextEditingController _newVaccineMethodCtrl = TextEditingController(text: 'Air Minum');

  // ── FILTER & SIMULATOR DETAIL STATES ───────────────────────────────────────
  String _selectedCategoryFilter = 'Semua';
  double _simulatedHarvestWeightKg = 1.85;
  final int _simulatedMarketPricePerKg = 22500;
  String _agendaFilter = 'Semua'; // Semua, Tiap Hari, Khusus
  final List<bool> _biosecurityChecks = [true, true, false];

  // ── STATE POPULASI ─────────────────────────────────────────────────────────
  int _mortalityToday = 0;
  final double _avgWeightKg = 1.25;

  void _recordMortality(int delta) {
    setState(() {
      _mortalityToday = (_mortalityToday + delta).clamp(0, 10);
      final currentCount = _storage.birdCount;
      if (delta > 0 && currentCount > 0) {
        _storage.setBirdCount(currentCount - delta);
      } else if (delta < 0) {
        _storage.setBirdCount(currentCount + 1);
      }
    });
  }

  void _toggleAgenda(int index) {
    setState(() {
      _agendas[index].isDone = !_agendas[index].isDone;
    });
  }

  String _truncateTitle(String title) {
    if (title.length > 9) {
      return '${title.substring(0, 8)}…';
    }
    return title;
  }

  // Hitung Arus Kas
  int get _totalIncome => _transactions.where((t) => t.isIncome).fold(0, (sum, t) => sum + t.amount);
  int get _totalExpense => _transactions.where((t) => !t.isIncome).fold(0, (sum, t) => sum + t.amount);
  int get _netSurplus => _totalIncome - _totalExpense;

  @override
  Widget build(BuildContext context) {
    final birdCount = _storage.birdCount;
    final birdAgeDays = _storage.birdAgeDays;
    final birdType = _storage.birdType;

    return Scaffold(
      backgroundColor: const Color(0xFFFAF7F0), // Organic warm cream background
      body: Stack(
        children: [
          SafeArea(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: _activeAspect == null
                  ? _buildOverviewDashboard(birdCount, birdAgeDays, birdType)
                  : _buildAspectDetail(birdCount, birdAgeDays, birdType),
            ),
          ),
          if (_showGuide)
            KandangManagementGuideOverlay(
              getTargetRect: (step) {
                if (step == 0) return _getRectForKey(_kuantitasKey);
                if (step == 1) return _getRectForKey(_siklusKey);
                if (step == 2) return _getRectForKey(_agendaKey);
                return null;
              },
              onFinish: () {
                setState(() => _showGuide = false);
                _storage.setHasSeenKandangGuide(true);
                widget.onNavigateToAiGuide?.call();
              },
            ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════════════════
  // ── 1. MAIN OVERVIEW DASHBOARD (NO SHADOWS, CLEAN & MINIMAL) ───────────────
  // ════════════════════════════════════════════════════════════════════════════
  Widget _buildOverviewDashboard(int birdCount, int birdAgeDays, String birdType) {
    return SingleChildScrollView(
      key: const ValueKey('overview_view'),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 130),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── A. CLEAN HEADER (SEMIBOLD) ────────────────────────────────────
          _StaggeredRevealItem(
            index: 0,
            child: Text(
              'Manajemen Kandang',
              style: GoogleFonts.poppins(
                fontSize: 22,
                fontWeight: FontWeight.w600, // Semibold as requested
                color: Colors.black,
                letterSpacing: -0.4,
              ),
            ),
          ),

          const SizedBox(height: 18),

          // ── 1. KUANTITAS BARANG (AYAM, TELUR, PAKAN) ───────────────────────
          _StaggeredRevealItem(
            index: 1,
            child: KeyedSubtree(
              key: _kuantitasKey,
              child: _buildKuantitasBarangRow(birdCount, birdType),
            ),
          ),

          const SizedBox(height: 14),

          // ── 2. HARI SIKLUS & FASE AYAM ─────────────────────────────────────
          _StaggeredRevealItem(
            index: 2,
            child: KeyedSubtree(
              key: _siklusKey,
              child: _buildFaseSiklusCard(birdAgeDays, birdType),
            ),
          ),

          const SizedBox(height: 14),

          // ── 3. CARD AGENDA HARI INI ─────────────────────────────────────────
          _StaggeredRevealItem(
            index: 3,
            child: KeyedSubtree(
              key: _agendaKey,
              child: _buildAgendaCard(),
            ),
          ),

          const SizedBox(height: 14),

          // ── 4. CARD FINANSIAL / SURPLUS KAS ────────────────────────────────
          _StaggeredRevealItem(
            index: 4,
            child: _buildFinansialCard(),
          ),

          const SizedBox(height: 14),

          // ── 5. PAKAN & KESEHATAN (1 ROW 2 KOTAKAN) ──────────────────────────
          _StaggeredRevealItem(
            index: 5,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _buildPakanSummaryCard()),
                const SizedBox(width: 12),
                Expanded(child: _buildKesehatanSummaryCard()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ────────────────────────────────────────────────────────────────────────────
  // ── WIDGET KUANTITAS BARANG (GAMBAR 1: PERSIS REFERENSI) ────────────────────
  // ────────────────────────────────────────────────────────────────────────────
  Widget _buildKuantitasBarangRow(int birdCount, String birdType) {
    final bool isBroiler = birdType.toLowerCase().contains('broiler') || birdType.toLowerCase().contains('pedaging');
    final String chickenAsset = isBroiler
        ? 'assets/images/manajemenkandang/ayambroiler.png'
        : 'assets/images/manajemenkandang/ayampetelur.png';

    return Row(
      children: [
        // 1. AYAM CARD
        Expanded(
          child: _buildQuantityCard(
            title: 'Ayam',
            value: '$birdCount',
            hasMinusBadge: false,
            trendText: '↓ 8%',
            isTrendPositive: false,
            imageAsset: chickenAsset,
            imageWidth: 62,
            imageHeight: 62,
            imageRight: -6,
            imageBottom: -4,
            onTap: () => _openQuantityAdjustSheet('Ayam'),
          ),
        ),
        const SizedBox(width: 8),

        // 2. TELUR CARD
        Expanded(
          child: _buildQuantityCard(
            title: 'Telur',
            value: '$_eggCount',
            hasMinusBadge: false,
            trendText: '↑ 8%',
            isTrendPositive: true,
            imageAsset: 'assets/images/manajemenkandang/telur.png',
            imageWidth: 64,
            imageHeight: 54,
            imageRight: -6,
            imageBottom: -4,
            onTap: () => _openQuantityAdjustSheet('Telur'),
          ),
        ),
        const SizedBox(width: 8),

        // 3. PAKAN CARD
        Expanded(
          child: _buildQuantityCard(
            title: 'Pakan',
            value: '${_pakanStockKg.toStringAsFixed(0)}KG',
            hasMinusBadge: false,
            trendText: '↓ 8%',
            isTrendPositive: false,
            imageAsset: 'assets/images/manajemenkandang/pakan.png',
            imageWidth: 58,
            imageHeight: 68,
            imageRight: -6,
            imageBottom: -4,
            onTap: () => _openQuantityAdjustSheet('Pakan'),
          ),
        ),
      ],
    );
  }

  Widget _buildQuantityCard({
    required String title,
    required String value,
    required bool hasMinusBadge,
    required String trendText,
    required bool isTrendPositive,
    required String imageAsset,
    required double imageWidth,
    required double imageHeight,
    required double imageRight,
    required double imageBottom,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 130, // Sedikit lebih lapang untuk teks 10%-20% lebih besar
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
        ),
        child: Stack(
          children: [
            // Gambar produk terpotong di sudut kanan bawah
            Positioned(
              right: imageRight,
              bottom: imageBottom,
              width: imageWidth,
              height: imageHeight,
              child: Image.asset(
                imageAsset,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const SizedBox(),
              ),
            ),
            // Teks konten
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 8, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Judul Ayam dll 10% lebih besar (13.5 -> 15.0)
                      Text(
                        title,
                        style: GoogleFonts.poppins(
                          fontSize: 15.0,
                          fontWeight: FontWeight.w500, // Medium
                          color: const Color(0xFF334155),
                        ),
                      ),
                      // Padding antara judul dan kuantitas ditambah 20% (2 -> 5)
                      const SizedBox(height: 5),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                value,
                                // Angka kuantitas 20% lebih besar (21.0 -> 25.2)
                                style: GoogleFonts.poppins(
                                  fontSize: 25.2,
                                  fontWeight: FontWeight.w600, // Semibold
                                  color: Colors.black,
                                  height: 1.1,
                                ),
                              ),
                            ),
                          ),
                          if (hasMinusBadge) ...[
                            const SizedBox(width: 3),
                            Container(
                              width: 13,
                              height: 13,
                              decoration: const BoxDecoration(
                                color: Color(0xFFE53935),
                                shape: BoxShape.circle,
                              ),
                              child: const Center(
                                child: Text(
                                  '-',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    height: 0.8,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.85),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    // Naik turun persen 20% lebih besar (8.5 -> 10.2)
                    child: Text(
                      trendText,
                      style: GoogleFonts.poppins(
                        fontSize: 10.2,
                        fontWeight: FontWeight.w700,
                        color: isTrendPositive ? const Color(0xFF16A34A) : const Color(0xFFE53935),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ────────────────────────────────────────────────────────────────────────────
  // ── WIDGET HARI SIKLUS & FASE AYAM (GAMBAR 2: PERSIS REFERENSI) ─────────────
  // ────────────────────────────────────────────────────────────────────────────
  Widget _buildFaseSiklusCard(int birdAgeDays, String birdType) {
    final bool isBroiler = birdType.toLowerCase().contains('broiler') || birdType.toLowerCase().contains('pedaging');

    String phaseName;
    String phaseImage;
    double progress;
    int maxCycleDays;

    if (isBroiler) {
      maxCycleDays = 35;
      if (birdAgeDays <= 7) {
        phaseName = 'Fase Brooding';
        phaseImage = 'assets/images/manajemenkandang/fasebrooding.png';
      } else if (birdAgeDays <= 21) {
        phaseName = 'Fase Starter';
        phaseImage = 'assets/images/manajemenkandang/fasestarter.png';
      } else {
        phaseName = 'Fase Finisher';
        phaseImage = 'assets/images/manajemenkandang/fasefinisher.png';
      }
      progress = (birdAgeDays / maxCycleDays).clamp(0.05, 1.0);
    } else {
      maxCycleDays = 150;
      if (birdAgeDays <= 35) {
        phaseName = 'Fase Starter';
        phaseImage = 'assets/images/manajemenkandang/fasestarterpetelur.png';
      } else if (birdAgeDays <= 126) {
        phaseName = 'Fase Grower';
        phaseImage = 'assets/images/manajemenkandang/fasegrower.png';
      } else {
        phaseName = 'Fase Layer (Produksi)';
        phaseImage = 'assets/images/manajemenkandang/faselayer.png';
      }
      progress = (birdAgeDays / maxCycleDays).clamp(0.05, 1.0);
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _activeAspect = 'populasi'),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          color: const Color(0xFF0B6E34),
          borderRadius: BorderRadius.circular(26),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Image.asset(
                  phaseImage,
                  height: 60,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(Icons.egg, color: Colors.white, size: 40),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hari $birdAgeDays',
                        style: GoogleFonts.poppins(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        phaseName,
                        style: GoogleFonts.poppins(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withOpacity(0.95),
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(Icons.arrow_outward_rounded, size: 15, color: Colors.white),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 16),
          // Progress Bar (Track putih, fill hijau gradient dengan animasi mengisi dari kiri)
          Container(
            height: 12,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
            ),
            child: _AnimatedProgressSweep(targetProgress: progress),
          ),
        ],
      ),
    ),
  );
}

  // ────────────────────────────────────────────────────────────────────────────
  // ── WIDGET FINANSIAL / SURPLUS KAS (GAMBAR 3: PERSIS REFERENSI) ─────────────
  // ────────────────────────────────────────────────────────────────────────────
  Widget _buildFinansialCard() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _activeAspect = 'keuangan'),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'Surplus Kas',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF64748B),
                  ),
                ),
                const Icon(
                  Icons.arrow_outward_rounded,
                  size: 16,
                  color: Color(0xFF94A3B8),
                ),
              ],
            ),
          const SizedBox(height: 4),
          _AnimatedCountUpCurrency(
            targetValue: 18230000,
            style: GoogleFonts.poppins(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          Builder(
            builder: (context) {
              const double surplusGrowth = 4.73;
              const bool isGrowthUp = surplusGrowth >= 0;
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isGrowthUp ? const Color(0xFF86EFAC) : const Color(0xFFFECACA),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      isGrowthUp
                          ? 'assets/images/manajemenkandang/chartnaik.png'
                          : 'assets/images/manajemenkandang/chartturun.png',
                      width: 14,
                      height: 11,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${isGrowthUp ? '+' : ''}${surplusGrowth.toStringAsFixed(2)}%',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.black,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _buildFinansialSubCard(
                  icon: Icons.local_mall_rounded,
                  label: 'Omset',
                  value: 'Rp25.1 Jt',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildFinansialSubCard(
                  icon: Icons.paid_rounded,
                  label: 'Biaya',
                  value: 'Rp6.9 Jt',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildFinansialSubCard(
                  icon: Icons.store_rounded,
                  label: 'Harga Pasar',
                  value: 'Rp22.5 Rb',
                ),
              ),
            ],
          ),
        ],
      ),
    ),
    );
  }

  Widget _buildFinansialSubCard({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Icon 10% lebih bold dan besar (15 -> 17)
              Icon(icon, size: 17, color: Colors.black),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  void _openQuantityAdjustSheet(String type) {
    int tempCount = type == 'Ayam' ? _storage.birdCount : (type == 'Telur' ? _eggCount : _pakanStockKg.toInt());
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Kelola Kuantitas $type',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Sesuaikan catatan stok aktual barang di kandang',
                    style: GoogleFonts.poppins(fontSize: 13, color: const Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton.filledTonal(
                        onPressed: () {
                          if (tempCount > 0) {
                            setModalState(() => tempCount--);
                          }
                        },
                        icon: const Icon(Icons.remove, size: 24),
                      ),
                      const SizedBox(width: 28),
                      Text(
                        type == 'Pakan' ? '$tempCount KG' : '$tempCount',
                        style: GoogleFonts.poppins(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(width: 28),
                      IconButton.filledTonal(
                        onPressed: () {
                          setModalState(() => tempCount++);
                        },
                        icon: const Icon(Icons.add, size: 24),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () async {
                        if (type == 'Ayam') {
                          await _storage.setBirdCount(tempCount);
                        } else if (type == 'Telur') {
                          await _storage.setEggCount(tempCount);
                          setState(() => _eggCount = tempCount);
                        } else if (type == 'Pakan') {
                          await _storage.setFeedStockKg(tempCount.toDouble());
                          setState(() => _pakanStockKg = tempCount.toDouble());
                        }
                        setState(() {});
                        if (context.mounted) Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0B6E34),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(
                        'Simpan Kuantitas',
                        style: GoogleFonts.poppins(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ────────────────────────────────────────────────────────────────────────────
  // ── WIDGET AGENDA HARI INI (GAMBAR 2 BAWAH: CLEAN TITLE, NO ICON/2/3/ARROW) ─
  // ────────────────────────────────────────────────────────────────────────────
  Widget _buildAgendaCard() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _activeAspect = 'agenda'),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Clean Title without icon, without 2/3, without arrow (Semibold)
            Text(
              'Agenda Hari Ini',
              style: GoogleFonts.poppins(
                fontSize: 16.5,
                fontWeight: FontWeight.w600, // Semibold as requested
                color: Colors.black,
              ),
            ),

            const SizedBox(height: 16),

            // ── HORIZONTAL STEPPER DINAMIS DENGAN ANIMASI FILL DARI KIRI ──
            _AnimatedAgendaStepper(agendas: _agendas),
          ],
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════════════════
  // ── 2. SUMMARY CARDS UNIK & MINIMALIS (NO SHADOWS) ─────────────────────────
  // ════════════════════════════════════════════════════════════════════════════

  // ── CARD 1: POPULASI & PERTUMBUHAN (FULL-WIDTH CLEAN GRAPH) ────────────────
  // ignore: unused_element
  Widget _buildPopulasiSummaryCard(int birdCount, int birdAgeDays, String birdType) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _activeAspect = 'populasi'),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.egg_rounded, color: Color(0xFF16A34A), size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Populasi Broiler',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Colors.black,
                        ),
                      ),
                      Text(
                        'Hari ke-$birdAgeDays · $birdType',
                        style: GoogleFonts.poppins(
                          fontSize: 10.5,
                          color: Colors.black,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '$birdCount Ekor',
                  style: GoogleFonts.poppins(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(width: 8),
                _buildCornerArrowButton(),
              ],
            ),

            const SizedBox(height: 14),

            // Clean Minimalist Weight Growth Graph
            SizedBox(
              height: 60,
              width: double.infinity,
              child: CustomPaint(
                painter: _CleanGrowthCurvePainter(
                  currentDay: birdAgeDays,
                  maxDay: 35,
                  currentWeightKg: _avgWeightKg,
                  targetWeightKg: 2.10,
                ),
              ),
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Mortalitas 0%',
                    style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.black),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Text(
                    'Target 2.1 kg',
                    style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.black),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── CARD 2: PAKAN & FCR (KOTAKAN KIRI DARI 1 ROW 2 KOTAKAN) ────────────────
  Widget _buildPakanSummaryCard() {
    final dailyFeedKg = (_feedPerDispenseGram * _feedFrequencyPerDay) / 1000.0;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _activeAspect = 'pakan'),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.grain_rounded, color: Color(0xFFEA580C), size: 17),
                ),
                _buildCornerArrowButton(),
              ],
            ),

            const SizedBox(height: 10),

            Text(
              'Pakan',
              style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w800, color: Colors.black),
            ),

            const SizedBox(height: 4),

            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '1.45',
                  style: GoogleFonts.poppins(fontSize: 21, fontWeight: FontWeight.w900, color: Colors.black),
                ),
                const SizedBox(width: 4),
                Text(
                  'FCR',
                  style: GoogleFonts.poppins(fontSize: 9.5, fontWeight: FontWeight.w700, color: Colors.black),
                ),
              ],
            ),

            const SizedBox(height: 8),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Silo ioPakan', style: GoogleFonts.poppins(fontSize: 9.5, color: Colors.black)),
                Text('${_siloStorageKg.toStringAsFixed(1)} kg', style: GoogleFonts.poppins(fontSize: 9.5, fontWeight: FontWeight.w700, color: Colors.black)),
              ],
            ),
            const SizedBox(height: 3),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: (_siloStorageKg / _siloCapacityKg).clamp(0.0, 1.0),
                minHeight: 4.5,
                backgroundColor: const Color(0xFFFFEDD5),
                valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFEA580C)),
              ),
            ),

            const SizedBox(height: 8),

            Text(
              '${dailyFeedKg.toStringAsFixed(1)} kg/hr',
              style: GoogleFonts.poppins(fontSize: 9.5, color: Colors.black, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  // ── CARD 3: KESEHATAN KAWANAN (KOTAKAN KANAN DARI 1 ROW 2 KOTAKAN) ─────────
  Widget _buildKesehatanSummaryCard() {
    final pendingVaccine = _vaccines.firstWhere((v) => !(v['isDone'] as bool), orElse: () => _vaccines.first);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _activeAspect = 'kesehatan'),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F3FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.shield_rounded, color: Color(0xFF7C3AED), size: 17),
                ),
                _buildCornerArrowButton(),
              ],
            ),

            const SizedBox(height: 10),

            Text(
              'Kesehatan',
              style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w800, color: Colors.black),
            ),

            const SizedBox(height: 4),

            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  _flockHealthStatus,
                  style: GoogleFonts.poppins(fontSize: 21, fontWeight: FontWeight.w900, color: Colors.black),
                ),
                const SizedBox(width: 4),
                Text(
                  'Kondisi',
                  style: GoogleFonts.poppins(fontSize: 9.5, fontWeight: FontWeight.w700, color: Colors.black),
                ),
              ],
            ),

            const SizedBox(height: 8),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
              decoration: BoxDecoration(
                color: const Color(0xFFF3E8FF),
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                '${pendingVaccine['name']}',
                style: GoogleFonts.poppins(fontSize: 9, fontWeight: FontWeight.w700, color: Colors.black),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Sanitasi 100%',
              style: GoogleFonts.poppins(fontSize: 9.5, color: Colors.black, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  // ── CARD 4: FINANSIAL & ARUS KAS (FULL-WIDTH HORIZONTAL BANNER) ─────────────
  // ignore: unused_element
  Widget _buildKeuanganSummaryCard() {
    final marginPercent = _totalIncome > 0 ? ((_netSurplus / _totalIncome) * 100).round() : 0;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _activeAspect = 'keuangan'),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF059669), size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Finansial',
                    style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.black),
                  ),
                ),
                _buildCornerArrowButton(),
              ],
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                // Left Column: Surplus Kas & Margin
                Expanded(
                  flex: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Surplus Kas',
                        style: GoogleFonts.poppins(fontSize: 10, color: Colors.black, fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '+ Rp ${(_netSurplus / 1000000).toStringAsFixed(1)} Jt',
                        style: GoogleFonts.poppins(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: Colors.black,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '+$marginPercent%',
                          style: GoogleFonts.poppins(fontSize: 9.5, fontWeight: FontWeight.w800, color: Colors.black),
                        ),
                      ),
                    ],
                  ),
                ),

                Container(
                  width: 1,
                  height: 54,
                  color: const Color(0xFFF1F5F9),
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                ),

                // Right Column: Omset & Pengeluaran
                Expanded(
                  flex: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Omset', style: GoogleFonts.poppins(fontSize: 10, color: Colors.black)),
                          Text('Rp ${(_totalIncome / 1000000).toStringAsFixed(1)} Jt', style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.black)),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Biaya', style: GoogleFonts.poppins(fontSize: 10, color: Colors.black)),
                          Text('Rp ${(_totalExpense / 1000000).toStringAsFixed(1)} Jt', style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.black)),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Harga Pasar', style: GoogleFonts.poppins(fontSize: 10, color: Colors.black)),
                          Text('Rp 22.5k/kg', style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.black)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCornerArrowButton() {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: const Center(
        child: Icon(Icons.arrow_outward_rounded, size: 13, color: Colors.black),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════════════════
  // ── 3. DEDICATED DETAIL DRILL-DOWN VIEWS (CLEAN HEADERS, NO SHADOWS) ───────
  // ════════════════════════════════════════════════════════════════════════════
  Widget _buildAspectDetail(int birdCount, int birdAgeDays, String birdType) {
    return Column(
      key: ValueKey('detail_view_${_activeAspect ?? ''}'),
      children: [
        // Clean Header (Tanpa background putih & tanpa kotakan tombol back)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => setState(() => _activeAspect = null),
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                  child: Icon(Icons.arrow_back_rounded, size: 24, color: Colors.black),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  _getAspectDetailTitle(),
                  style: GoogleFonts.poppins(
                    fontSize: 22,
                    fontWeight: FontWeight.w600, // Semibold matching overview & profile
                    color: Colors.black,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              _buildAspectHeaderBadge(birdAgeDays),
            ],
          ),
        ),

        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 160),
            child: _buildActiveDetailBody(birdCount, birdAgeDays, birdType),
          ),
        ),
      ],
    );
  }

  Widget _buildAspectHeaderBadge(int birdAgeDays) {
    String text = '';
    Color bg = const Color(0xFFF1F5F9);
    Color fg = Colors.black;

    switch (_activeAspect) {
      case 'keuangan':
        text = 'Batch #04';
        bg = const Color(0xFFDCFCE7);
        fg = const Color(0xFF16A34A);
        break;
      case 'agenda':
        final done = _agendas.where((a) => a.isDone).length;
        text = '$done/${_agendas.length} Selesai';
        bg = const Color(0xFFDCFCE7);
        fg = const Color(0xFF16A34A);
        break;
      case 'pakan':
        text = 'ioPakan Online';
        bg = const Color(0xFFDCFCE7);
        fg = const Color(0xFF16A34A);
        break;
      case 'kesehatan':
        text = _flockHealthStatus;
        bg = _flockHealthStatus == 'Prima' ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7);
        fg = _flockHealthStatus == 'Prima' ? const Color(0xFF16A34A) : const Color(0xFFD97706);
        break;
      case 'populasi':
        text = 'Hari ke-$birdAgeDays';
        bg = const Color(0xFFF1F5F9);
        fg = Colors.black;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 0.8),
      ),
      child: Text(
        text,
        style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }

  String _getAspectDetailTitle() {
    switch (_activeAspect) {
      case 'agenda':
        return 'Manajemen Agenda';
      case 'populasi':
        return 'Populasi & Pertumbuhan';
      case 'pakan':
        return 'Manajemen Pakan & Silo';
      case 'kesehatan':
        return 'Kesehatan & Vaksin';
      case 'keuangan':
      default:
        return 'Keuangan & Arus Kas';
    }
  }

  Widget _buildActiveDetailBody(int birdCount, int birdAgeDays, String birdType) {
    switch (_activeAspect) {
      case 'agenda':
        return _buildAgendaManagementBody();
      case 'populasi':
        return _buildPopulasiDetailBody(birdCount, birdAgeDays, birdType);
      case 'pakan':
        return _buildPakanDetailBody();
      case 'kesehatan':
        return _buildKesehatanDetailBody();
      case 'keuangan':
      default:
        return _buildKeuanganDetailBody();
    }
  }

  // ────────────────────────────────────────────────────────────────────────────
  // ── DETAIL BODY: MANAJEMEN AGENDA (INTERAKTIF & PRESET CEPAT) ────────────
  // ────────────────────────────────────────────────────────────────────────────
  Widget _buildAgendaManagementBody() {
    final filteredAgendas = _agendas.where((a) {
      if (_agendaFilter == 'Tiap Hari') return a.isDaily;
      if (_agendaFilter == 'Jadwal Khusus') return !a.isDaily;
      return true;
    }).toList();

    final doneCount = _agendas.where((a) => a.isDone).length;
    final double completionRatio = _agendas.isEmpty ? 0.0 : doneCount / _agendas.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── ITEM 0: HERO PROGRESS CARD ──
        _StaggeredRevealItem(
          index: 0,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Kelengkapan Agenda Hari Ini', style: GoogleFonts.poppins(fontSize: 11, color: const Color(0xFF64748B))),
                        Text('$doneCount / ${_agendas.length} Selesai (${(completionRatio * 100).toStringAsFixed(0)}%)',
                            style: GoogleFonts.poppins(fontSize: 16.5, fontWeight: FontWeight.w600, color: Colors.black)),
                      ],
                    ),
                    ElevatedButton.icon(
                      onPressed: _agendas.length >= 5
                          ? null
                          : () {
                              setState(() => _isAddingAgenda = !_isAddingAgenda);
                            },
                      icon: Icon(_isAddingAgenda ? Icons.close_rounded : Icons.add_rounded, size: 15, color: Colors.white),
                      label: Text(
                        _isAddingAgenda ? 'Tutup' : 'Tambah',
                        style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isAddingAgenda ? const Color(0xFF64748B) : const Color(0xFF0B6E34),
                        elevation: 0,
                        disabledBackgroundColor: const Color(0xFFCBD5E1),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: completionRatio,
                    minHeight: 6,
                    backgroundColor: const Color(0xFFF1F5F9),
                    valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF0B6E34)),
                  ),
                ),
              ],
            ),
          ),
        ),

        if (_isAddingAgenda) ...[
          const SizedBox(height: 12),
          _StaggeredRevealItem(index: 1, child: _buildAddAgendaInlineCard()),
        ],

        const SizedBox(height: 14),

        // ── ITEM 1: FILTER CHIPS ──
        _StaggeredRevealItem(
          index: 1,
          child: Row(
            children: ['Semua', 'Tiap Hari', 'Jadwal Khusus'].map((filter) {
              final isSel = _agendaFilter == filter;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: FilterChip(
                  label: Text(filter, style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: isSel ? Colors.white : Colors.black)),
                  selected: isSel,
                  selectedColor: const Color(0xFF0B6E34),
                  backgroundColor: Colors.white,
                  side: BorderSide(color: isSel ? const Color(0xFF0B6E34) : const Color(0xFFE2E8F0)),
                  onSelected: (v) => setState(() => _agendaFilter = filter),
                ),
              );
            }).toList(),
          ),
        ),

        const SizedBox(height: 10),

        // ── ITEM 2: DAFTAR AGENDA INTERAKTIF ──
        _StaggeredRevealItem(
          index: 2,
          child: Column(
            children: [
              for (int i = 0; i < filteredAgendas.length; i++) ...[
                _buildAgendaManageCard(filteredAgendas[i]),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),

        if (_agendas.length >= 5) ...[
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Batas maksimal 5 agenda aktif tercapai.',
              style: GoogleFonts.poppins(fontSize: 10.5, color: const Color(0xFF94A3B8)),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildAddAgendaInlineCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF0B6E34), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Tambah Tugas Kandang', style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w600, color: Colors.black)),
              IconButton(
                onPressed: () => setState(() => _isAddingAgenda = false),
                icon: const Icon(Icons.close_rounded, size: 17, color: Color(0xFF94A3B8)),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('Preset Tugas Cepat (1-Sentuh):', style: GoogleFonts.poppins(fontSize: 10.5, color: const Color(0xFF64748B), fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                {'title': 'Pakan Pagi', 'time': '06:00', 'daily': true},
                {'title': 'Cek Suhu Siang', 'time': '12:00', 'daily': true},
                {'title': 'Pakan Sore', 'time': '17:00', 'daily': true},
                {'title': 'Vaksin Minum', 'time': 'H-14', 'daily': false},
                {'title': 'Sanitasi Sekam', 'time': 'H-20', 'daily': false},
              ].map((p) {
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ActionChip(
                    label: Text('${p['title']} (${p['time']})', style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.w600)),
                    backgroundColor: const Color(0xFFF1F5F9),
                    side: BorderSide.none,
                    onPressed: () {
                      _newAgendaTitleCtrl.text = p['title'] as String;
                      _newAgendaTimeCtrl.text = p['time'] as String;
                      setState(() => _newAgendaIsDaily = p['daily'] as bool);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              ChoiceChip(
                label: Text('Tiap Hari (Rutin)', style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w600)),
                selected: _newAgendaIsDaily,
                selectedColor: const Color(0xFFDCFCE7),
                onSelected: (v) => setState(() => _newAgendaIsDaily = true),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: Text('Jadwal Khusus', style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w600)),
                selected: !_newAgendaIsDaily,
                selectedColor: const Color(0xFFF1F5F9),
                onSelected: (v) => setState(() => _newAgendaIsDaily = false),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _newAgendaTitleCtrl,
            style: GoogleFonts.poppins(fontSize: 13),
            decoration: InputDecoration(
              labelText: 'Nama Kegiatan',
              labelStyle: GoogleFonts.poppins(fontSize: 11),
              hintText: 'Cth: Pakan Siang / Bersihkan Piring',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _newAgendaTimeCtrl,
            style: GoogleFonts.poppins(fontSize: 13),
            decoration: InputDecoration(
              labelText: _newAgendaIsDaily ? 'Jam (Format JJ:MM)' : 'Hari / Tanggal (Cth: H-28)',
              labelStyle: GoogleFonts.poppins(fontSize: 11),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() => _isAddingAgenda = false),
                  style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                  child: Text('Batal', style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600, color: const Color(0xFF64748B))),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () {
                    final title = _newAgendaTitleCtrl.text.trim();
                    final time = _newAgendaTimeCtrl.text.trim();
                    if (title.isNotEmpty && time.isNotEmpty && _agendas.length < 5) {
                      setState(() {
                        _agendas.add(FarmAgendaItem(
                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                          time: time,
                          title: title,
                          isDaily: _newAgendaIsDaily,
                          specificDate: _newAgendaIsDaily ? null : time,
                          isDone: false,
                        ));
                        _isAddingAgenda = false;
                        _newAgendaTitleCtrl.clear();
                      });
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0B6E34),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: Text('Simpan Agenda', style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.white)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAgendaManageCard(FarmAgendaItem item) {
    return InkWell(
      onTap: () {
        setState(() {
          item.isDone = !item.isDone;
        });
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: item.isDone ? const Color(0xFF86EFAC) : const Color(0xFFE2E8F0), width: 1.0),
        ),
        child: Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: item.isDone ? const Color(0xFF16A34A) : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(color: item.isDone ? const Color(0xFF16A34A) : const Color(0xFFCBD5E1), width: 1.5),
              ),
              child: item.isDone ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        item.time,
                        style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600, color: Colors.black),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          item.isDaily ? 'Tiap Hari' : (item.specificDate ?? 'Khusus'),
                          style: GoogleFonts.poppins(fontSize: 9.5, fontWeight: FontWeight.w600, color: const Color(0xFF64748B)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.title,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: item.isDone ? const Color(0xFF94A3B8) : Colors.black,
                      decoration: item.isDone ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () {
                setState(() => _agendas.remove(item));
              },
              icon: const Icon(Icons.close_rounded, size: 16, color: Color(0xFF94A3B8)),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }

  // ────────────────────────────────────────────────────────────────────────────
  // ── DETAIL BODY: MANAJEMEN PAKAN & SILO (TACTILE FEEDER CONTROLLER) ──────
  // ────────────────────────────────────────────────────────────────────────────
  Widget _buildPakanDetailBody() {
    final dailyTotalKg = ((_feedPerDispenseGram * _feedFrequencyPerDay) / 1000.0);
    final daysRemaining = (_siloStorageKg / (dailyTotalKg > 0 ? dailyTotalKg : 1.0)).clamp(0, 30).toInt();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── ITEM 0: SILO STATUS & ESTIMASI CADANGAN ──
        _StaggeredRevealItem(
          index: 0,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Kapasitas Silo Pakan Fisik', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w500, color: const Color(0xFF64748B))),
                    InkWell(
                      onTap: () {
                        setState(() {
                          _siloStorageKg = (_siloStorageKg + 3.5).clamp(0.0, _siloCapacityKg);
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Silo berhasil diisi ulang (+3.5 kg)! Total: ${_siloStorageKg.toStringAsFixed(1)} kg'),
                            backgroundColor: const Color(0xFF0B6E34),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text('+ Isi Silo', style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF16A34A))),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${_siloStorageKg.toStringAsFixed(1)} / ${_siloCapacityKg.toStringAsFixed(0)} kg',
                      style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.black),
                    ),
                    Text('Cukup ~$daysRemaining hari', style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600, color: const Color(0xFF0B6E34))),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: (_siloStorageKg / _siloCapacityKg).clamp(0.0, 1.0),
                    minHeight: 7,
                    backgroundColor: const Color(0xFFF1F5F9),
                    valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF0B6E34)),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // ── ITEM 1: KONTROL MANUAL DISPENSER IOPAKAN ──
        _StaggeredRevealItem(
          index: 1,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Pemberian Pakan Manual', style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(6)),
                      child: Text('Hardware ESP32', style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.w500, color: const Color(0xFF64748B))),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text('Keluarkan porsi pakan seketika ke piringan pakan kandang:', style: GoogleFonts.poppins(fontSize: 11, color: const Color(0xFF64748B))),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton.icon(
                    onPressed: _isDispensingPakan
                        ? null
                        : () async {
                            setState(() => _isDispensingPakan = true);
                            await Future.delayed(const Duration(milliseconds: 600));
                            if (!mounted) return;
                            setState(() {
                              _isDispensingPakan = false;
                              _siloStorageKg = (_siloStorageKg - (_feedPerDispenseGram / 1000.0)).clamp(0.0, _siloCapacityKg);
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('ioPakan berhasil mendistribusikan $_feedPerDispenseGram gram pakan!'),
                                backgroundColor: const Color(0xFF0B6E34),
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                    icon: _isDispensingPakan
                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.scatter_plot_rounded, size: 16, color: Colors.white),
                    label: Text(
                      _isDispensingPakan ? 'Mendistribusikan...' : 'Beri Pakan Sekarang ($_feedPerDispenseGram g)',
                      style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600, color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0B6E34),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // ── ITEM 2: KALIBRASI TAKARAN & FREKUENSI ──
        _StaggeredRevealItem(
          index: 2,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Kalibrasi Takaran Porsi', style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black)),
                    Text('$_feedPerDispenseGram Gram', style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700, color: const Color(0xFF0B6E34))),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [400, 600, 800, 1000].map((gram) {
                    final bool isSel = _feedPerDispenseGram == gram;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _feedPerDispenseGram = gram),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 2.5),
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          decoration: BoxDecoration(
                            color: isSel ? const Color(0xFF0B6E34) : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Text(
                              '${gram}g',
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: isSel ? Colors.white : Colors.black,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Frekuensi Harian', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w500, color: const Color(0xFF334155))),
                    Row(
                      children: [2, 3, 4].map((f) {
                        final isSel = _feedFrequencyPerDay == f;
                        return Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: InkWell(
                            onTap: () => setState(() => _feedFrequencyPerDay = f),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: isSel ? const Color(0xFF0B6E34) : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${f}x',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: isSel ? Colors.white : Colors.black,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total Konsumsi Pakan Harian', style: GoogleFonts.poppins(fontSize: 11, color: const Color(0xFF64748B))),
                      Text('${dailyTotalKg.toStringAsFixed(2)} kg / hari', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.black)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ────────────────────────────────────────────────────────────────────────────
  // ── DETAIL BODY: KESEHATAN & VAKSIN (CHECKLIST INTERAKTIF & STATUS EDIT) ───
  // ────────────────────────────────────────────────────────────────────────────
  // ────────────────────────────────────────────────────────────────────────────
  // ── DETAIL BODY: KESEHATAN & JADWAL VAKSINASI ────────────────────────────
  // ────────────────────────────────────────────────────────────────────────────
  Widget _buildKesehatanDetailBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── ITEM 0: STATUS KLINIS KAWANAN ──
        _StaggeredRevealItem(
          index: 0,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Kondisi Klinis Kawanan', style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: _flockHealthStatus == 'Prima' ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _flockHealthStatus,
                        style: GoogleFonts.poppins(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: _flockHealthStatus == 'Prima' ? const Color(0xFF16A34A) : const Color(0xFFD97706),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: ['Prima', 'Observasi', 'Perlu Vitamin'].map((status) {
                    final bool isSel = _flockHealthStatus == status;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _flockHealthStatus = status),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          decoration: BoxDecoration(
                            color: isSel ? const Color(0xFF0B6E34) : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Text(
                              status,
                              style: GoogleFonts.poppins(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: isSel ? Colors.white : Colors.black,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(10)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Suhu Kandang', style: GoogleFonts.poppins(fontSize: 10.5, color: const Color(0xFF64748B))),
                            Text('29.4°C · Normal', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF16A34A))),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(10)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Gas Amonia (MQ-135)', style: GoogleFonts.poppins(fontSize: 10.5, color: const Color(0xFF64748B))),
                            Text('8.2 ppm · Aman', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF16A34A))),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // ── ITEM 1: JADWAL & REKAM MEDIS VAKSIN ──
        _StaggeredRevealItem(
          index: 1,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Jadwal & Rekam Medis Vaksin', style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black)),
                    InkWell(
                      onTap: () => setState(() => _isAddingVaccine = !_isAddingVaccine),
                      child: Text(_isAddingVaccine ? 'Tutup' : '+ Tambah', style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600, color: const Color(0xFF0B6E34))),
                    ),
                  ],
                ),
                if (_isAddingVaccine) ...[
                  const SizedBox(height: 10),
                  _buildAddVaccineInlineCard(),
                ],
                const SizedBox(height: 10),
                for (int i = 0; i < _vaccines.length; i++) ...[
                  _buildVaccineItemRow(i),
                  if (i < _vaccines.length - 1) const Divider(height: 12, color: Color(0xFFF1F5F9)),
                ],
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // ── ITEM 2: CHECKLIST BIOSEKURITI KANDANG ──
        _StaggeredRevealItem(
          index: 2,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Protokol Biosekuriti Harian', style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black)),
                const SizedBox(height: 10),
                _buildBiosecurityCheckRow(0, 'Semprot desinfektan alas & tirai'),
                const Divider(height: 10, color: Color(0xFFF1F5F9)),
                _buildBiosecurityCheckRow(1, 'Balik dan tabur sekam kering'),
                const Divider(height: 10, color: Color(0xFFF1F5F9)),
                _buildBiosecurityCheckRow(2, 'Sanitasi talang & saluran minum'),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBiosecurityCheckRow(int index, String title) {
    final bool checked = _biosecurityChecks[index];
    return InkWell(
      onTap: () {
        setState(() {
          _biosecurityChecks[index] = !checked;
        });
      },
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: checked ? const Color(0xFF0B6E34) : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: checked ? const Color(0xFF0B6E34) : const Color(0xFFCBD5E1), width: 1.5),
              ),
              child: checked ? const Icon(Icons.check, size: 13, color: Colors.white) : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.poppins(fontSize: 11.5, color: checked ? const Color(0xFF64748B) : Colors.black, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddVaccineInlineCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _newVaccineNameCtrl,
            style: GoogleFonts.poppins(fontSize: 12.5),
            decoration: InputDecoration(
              labelText: 'Nama Vaksin / Obat',
              labelStyle: GoogleFonts.poppins(fontSize: 11),
              hintText: 'Cth: Coryza Booster',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _newVaccineDayCtrl,
                  style: GoogleFonts.poppins(fontSize: 12),
                  decoration: InputDecoration(
                    labelText: 'Hari (Cth: Hari 21)',
                    labelStyle: GoogleFonts.poppins(fontSize: 11),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: TextField(
                  controller: _newVaccineMethodCtrl,
                  style: GoogleFonts.poppins(fontSize: 12),
                  decoration: InputDecoration(
                    labelText: 'Metode',
                    labelStyle: GoogleFonts.poppins(fontSize: 11),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 36,
            child: ElevatedButton(
              onPressed: () {
                final name = _newVaccineNameCtrl.text.trim();
                final day = _newVaccineDayCtrl.text.trim();
                final method = _newVaccineMethodCtrl.text.trim();
                if (name.isNotEmpty && day.isNotEmpty) {
                  setState(() {
                    _vaccines.add({
                      'id': 'v_${DateTime.now().millisecondsSinceEpoch}',
                      'name': name,
                      'day': day,
                      'method': method.isNotEmpty ? method : 'Air Minum',
                      'isDone': false,
                    });
                    _isAddingVaccine = false;
                    _newVaccineNameCtrl.clear();
                  });
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0B6E34),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: Text('Simpan Vaksin', style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVaccineItemRow(int index) {
    final v = _vaccines[index];
    final isDone = v['isDone'] as bool;

    return InkWell(
      onTap: () {
        setState(() {
          _vaccines[index]['isDone'] = !isDone;
        });
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: isDone ? const Color(0xFF16A34A) : Colors.transparent,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: isDone ? const Color(0xFF16A34A) : const Color(0xFFCBD5E1), width: 1.5),
              ),
              child: isDone ? const Icon(Icons.check, size: 12, color: Colors.white) : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    v['name'] as String,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isDone ? const Color(0xFF94A3B8) : Colors.black,
                      decoration: isDone ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  Text(
                    '${v['day']} · Metode: ${v['method']}',
                    style: GoogleFonts.poppins(fontSize: 10, color: const Color(0xFF64748B)),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: isDone ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                isDone ? 'Selesai' : 'Mendatang',
                style: GoogleFonts.poppins(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  color: isDone ? const Color(0xFF16A34A) : const Color(0xFFD97706),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ────────────────────────────────────────────────────────────────────────────
  // ── DETAIL BODY: KEUANGAN (CATAT TRANSAKSI, SIMULATOR MARGIN, REKAP) ─────────
  // ────────────────────────────────────────────────────────────────────────────
  Widget _buildKeuanganDetailBody() {
    final filteredTransactions = _selectedCategoryFilter == 'Semua'
        ? _transactions
        : _transactions.where((t) => t.category == _selectedCategoryFilter).toList();

    final birdCount = _storage.birdCount;
    final projectedHarvestGross = (birdCount * _simulatedHarvestWeightKg * _simulatedMarketPricePerKg).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── ITEM 0: HERO SURPLUS KAS & ASYMMETRIC METRICS ──
        _StaggeredRevealItem(
          index: 0,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Surplus Kas Operasional',
                      style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w500, color: const Color(0xFF64748B)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Batch #04 Aktif',
                        style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.w600, color: const Color(0xFF16A34A)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '+ Rp ${(_netSurplus / 1000000).toStringAsFixed(2)} Jt',
                  style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.w700, color: const Color(0xFF065F46), letterSpacing: -0.5),
                ),
                const SizedBox(height: 14),
                // Asymmetric 2 Mini Stat Split
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Omset Penjualan', style: GoogleFonts.poppins(fontSize: 10.5, color: const Color(0xFF64748B))),
                            const SizedBox(height: 2),
                            Text('Rp ${(_totalIncome / 1000000).toStringAsFixed(2)} Jt', style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.black)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Total Pengeluaran', style: GoogleFonts.poppins(fontSize: 10.5, color: const Color(0xFF64748B))),
                            const SizedBox(height: 2),
                            Text('Rp ${(_totalExpense / 1000000).toStringAsFixed(2)} Jt', style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFFDC2626))),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // ── ITEM 1: VISUAL ALOKASI BIAYA & RASIO ──
        _StaggeredRevealItem(
          index: 1,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Alokasi Anggaran Batch', style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black)),
                    Text('Pakan 78%', style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF0B6E34))),
                  ],
                ),
                const SizedBox(height: 10),
                // Stacked Visual Progress Bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: Row(
                    children: [
                      Expanded(flex: 78, child: Container(height: 7, color: const Color(0xFF0B6E34))),
                      const SizedBox(width: 2),
                      Expanded(flex: 9, child: Container(height: 7, color: const Color(0xFF3B82F6))),
                      const SizedBox(width: 2),
                      Expanded(flex: 7, child: Container(height: 7, color: const Color(0xFFF59E0B))),
                      const SizedBox(width: 2),
                      Expanded(flex: 6, child: Container(height: 7, color: const Color(0xFF94A3B8))),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildLegendDot(const Color(0xFF0B6E34), 'Pakan'),
                    _buildLegendDot(const Color(0xFF3B82F6), 'OVK/Vaksin'),
                    _buildLegendDot(const Color(0xFFF59E0B), 'Operasional'),
                    _buildLegendDot(const Color(0xFF94A3B8), 'Bibit DOC'),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // ── ITEM 2: SIMULATOR MARGIN PANEN INTERAKTIF ──
        _StaggeredRevealItem(
          index: 2,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Simulasi Nilai Panen', style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black)),
                    const Icon(Icons.calculate_outlined, size: 16, color: Color(0xFF64748B)),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Estimasi nilai jual pada $birdCount ekor broiler siap panen:',
                  style: GoogleFonts.poppins(fontSize: 10.5, color: const Color(0xFF64748B)),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Target Bobot Panen:', style: GoogleFonts.poppins(fontSize: 11, color: const Color(0xFF334155))),
                    Text('${_simulatedHarvestWeightKg.toStringAsFixed(2)} kg / ekor', style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w700, color: const Color(0xFF0B6E34))),
                  ],
                ),
                SliderTheme(
                  data: SliderThemeData(
                    activeTrackColor: const Color(0xFF0B6E34),
                    inactiveTrackColor: const Color(0xFFF1F5F9),
                    thumbColor: const Color(0xFF0B6E34),
                    overlayColor: const Color(0xFF0B6E34).withValues(alpha: 0.12),
                    trackHeight: 4,
                  ),
                  child: Slider(
                    value: _simulatedHarvestWeightKg,
                    min: 1.2,
                    max: 2.4,
                    divisions: 12,
                    onChanged: (v) => setState(() => _simulatedHarvestWeightKg = v),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Proyeksi Nilai Jual Total', style: GoogleFonts.poppins(fontSize: 11, color: const Color(0xFF64748B))),
                      Text('Rp ${(projectedHarvestGross / 1000).toStringAsFixed(0)} Rb', style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.black)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),

        // ── ITEM 3: FORM CATAT TRANSAKSI & FILTER ──
        _StaggeredRevealItem(
          index: 3,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Riwayat Transaksi', style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black)),
              ElevatedButton.icon(
                onPressed: () => setState(() => _isAddingTransaction = !_isAddingTransaction),
                icon: Icon(_isAddingTransaction ? Icons.close_rounded : Icons.add_rounded, size: 15, color: Colors.white),
                label: Text(_isAddingTransaction ? 'Tutup' : 'Catat Kas', style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isAddingTransaction ? const Color(0xFF64748B) : const Color(0xFF0B6E34),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
        ),

        if (_isAddingTransaction) ...[
          const SizedBox(height: 10),
          _StaggeredRevealItem(index: 3, child: _buildAddTransactionInlineCard()),
        ],

        const SizedBox(height: 8),

        // Filter chips row
        _StaggeredRevealItem(
          index: 4,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['Semua', 'Pakan', 'Bibit', 'OVK', 'Operasional', 'Panen'].map((cat) {
                final bool isSel = _selectedCategoryFilter == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilterChip(
                    label: Text(cat, style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: isSel ? Colors.white : Colors.black)),
                    selected: isSel,
                    selectedColor: const Color(0xFF0B6E34),
                    backgroundColor: Colors.white,
                    side: BorderSide(color: isSel ? const Color(0xFF0B6E34) : const Color(0xFFE2E8F0)),
                    onSelected: (v) => setState(() => _selectedCategoryFilter = cat),
                  ),
                );
              }).toList(),
            ),
          ),
        ),

        const SizedBox(height: 10),

        // List Transactions
        _StaggeredRevealItem(
          index: 5,
          child: Column(
            children: [
              for (int i = 0; i < filteredTransactions.length; i++) ...[
                _buildTransactionRow(i, filteredTransactions[i]),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLegendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: GoogleFonts.poppins(fontSize: 9.5, color: const Color(0xFF64748B), fontWeight: FontWeight.w500)),
      ],
    );
  }

  Widget _buildAddTransactionInlineCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF0B6E34), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Catat Transaksi Kas', style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w600, color: Colors.black)),
              IconButton(
                onPressed: () => setState(() => _isAddingTransaction = false),
                icon: const Icon(Icons.close_rounded, size: 17, color: Color(0xFF94A3B8)),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              ChoiceChip(
                label: Text('Pengeluaran (-)', style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w600)),
                selected: !_newTransIsIncome,
                selectedColor: const Color(0xFFFEE2E2),
                onSelected: (v) => setState(() => _newTransIsIncome = false),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: Text('Pemasukan (+)', style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w600)),
                selected: _newTransIsIncome,
                selectedColor: const Color(0xFFDCFCE7),
                onSelected: (v) => setState(() => _newTransIsIncome = true),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _newTransTitleCtrl,
            style: GoogleFonts.poppins(fontSize: 13),
            decoration: InputDecoration(
              labelText: 'Deskripsi Transaksi',
              labelStyle: GoogleFonts.poppins(fontSize: 11),
              hintText: 'Cth: Beli Sekam 5 Karung',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _newTransAmountCtrl,
            keyboardType: TextInputType.number,
            style: GoogleFonts.poppins(fontSize: 13),
            decoration: InputDecoration(
              labelText: 'Nominal Rupiah (Cth: 150000)',
              labelStyle: GoogleFonts.poppins(fontSize: 11),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
          const SizedBox(height: 8),
          // Preset quick buttons
          Row(
            children: [50000, 100000, 500000, 1000000].map((amt) {
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: InkWell(
                  onTap: () {
                    _newTransAmountCtrl.text = amt.toString();
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '+${amt >= 1000000 ? "${(amt / 1000000).toStringAsFixed(0)}Jt" : "${(amt / 1000).toStringAsFixed(0)}k"}',
                      style: GoogleFonts.poppins(fontSize: 9.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() => _isAddingTransaction = false),
                  style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                  child: Text('Batal', style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600, color: const Color(0xFF64748B))),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () {
                    final title = _newTransTitleCtrl.text.trim();
                    final amount = int.tryParse(_newTransAmountCtrl.text.trim()) ?? 0;
                    if (title.isNotEmpty && amount > 0) {
                      setState(() {
                        _transactions.add(FarmTransaction(
                          id: 't_${DateTime.now().millisecondsSinceEpoch}',
                          title: title,
                          amount: amount,
                          isIncome: _newTransIsIncome,
                          category: _newTransIsIncome ? 'Panen' : 'Operasional',
                        ));
                        _isAddingTransaction = false;
                        _newTransTitleCtrl.clear();
                        _newTransAmountCtrl.clear();
                      });
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0B6E34),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: Text('Simpan Transaksi', style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.white)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionRow(int index, FarmTransaction t) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: t.isIncome ? const Color(0xFFDCFCE7) : const Color(0xFFF1F5F9),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  t.isIncome ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                  size: 13,
                  color: t.isIncome ? const Color(0xFF16A34A) : const Color(0xFF64748B),
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.title, style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black)),
                  Text(t.category, style: GoogleFonts.poppins(fontSize: 10, color: const Color(0xFF64748B))),
                ],
              ),
            ],
          ),
          Row(
            children: [
              Text(
                '${t.isIncome ? '+' : '-'} Rp ${(t.amount / 1000).toStringAsFixed(0)}k',
                style: GoogleFonts.poppins(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: t.isIncome ? const Color(0xFF16A34A) : Colors.black,
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                onPressed: () {
                  final realIndex = _transactions.indexOf(t);
                  if (realIndex != -1) setState(() => _transactions.removeAt(realIndex));
                },
                icon: const Icon(Icons.close_rounded, size: 15, color: Color(0xFF94A3B8)),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ────────────────────────────────────────────────────────────────────────────
  // ── 5. DETAIL BODY: POPULASI & KURVA PERTUMBUHAN BROILER ────────────────────
  // ────────────────────────────────────────────────────────────────────────────
  Widget _buildPopulasiDetailBody(int birdCount, int birdAgeDays, String birdType) {
    const int initialBatchCount = 21;
    final double survivalRate = initialBatchCount > 0 ? (birdCount / initialBatchCount * 100).clamp(0, 100) : 100.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── ITEM 0: LOG MORTALITAS & SURVIVAL RATE ──
        _StaggeredRevealItem(
          index: 0,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Pencatatan Mortalitas Hari Ini',
                        style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(6)),
                      child: Text('Survival ${survivalRate.toStringAsFixed(1)}%', style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.w600, color: const Color(0xFF16A34A))),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Ternak Gugur Hari Ini', style: GoogleFonts.poppins(fontSize: 11, color: const Color(0xFF64748B))),
                        Text('$_mortalityToday Ekor', style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.w700, color: _mortalityToday > 0 ? const Color(0xFFDC2626) : Colors.black)),
                      ],
                    ),
                    Row(
                      children: [
                        InkWell(
                          onTap: () => _recordMortality(-1),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(8)),
                            child: const Center(child: Icon(Icons.remove, size: 16, color: Colors.black)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () => _recordMortality(1),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(color: const Color(0xFFEF4444), borderRadius: BorderRadius.circular(8)),
                            child: const Center(child: Icon(Icons.add, size: 16, color: Colors.white)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(8)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Populasi Aktif Saat Ini', style: GoogleFonts.poppins(fontSize: 11, color: const Color(0xFF64748B))),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          '$birdCount Ekor ($birdType)',
                          style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.black),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // ── ITEM 1: KURVA PERTUMBUHAN BOBOT ──
        _StaggeredRevealItem(
          index: 1,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Kurva Pertumbuhan Bobot', style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black)),
                    Text('Fase Grower', style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF0B6E34))),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildWeightStageColumn('DOC (H-1)', '45 gr', 0.15),
                    _buildWeightStageColumn('Starter (H-10)', '320 gr', 0.35),
                    _buildWeightStageColumn('Grower (H-24)', '1.25 kg', 0.65, isCurrent: true),
                    _buildWeightStageColumn('Finisher (H-35)', '2.10 kg', 1.0),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // ── ITEM 2: ESTIMASI EFISIENSI FCR ──
        _StaggeredRevealItem(
          index: 2,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Estimasi FCR (Feed Conversion)', style: GoogleFonts.poppins(fontSize: 11, color: const Color(0xFF64748B))),
                    Text('1.52 · Efisiensi Prima', style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700, color: const Color(0xFF0B6E34))),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(8)),
                  child: Text('Standar Cobb-500', style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w600, color: const Color(0xFF16A34A))),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWeightStageColumn(String label, String weight, double progress, {bool isCurrent = false}) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(
            color: isCurrent ? const Color(0xFF0B6E34) : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            weight,
            style: GoogleFonts.poppins(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: isCurrent ? Colors.white : const Color(0xFF475569),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: 8,
          height: 46,
          decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(4)),
          alignment: Alignment.bottomCenter,
          child: Container(
            width: 8,
            height: 46 * progress,
            decoration: BoxDecoration(
              color: isCurrent ? const Color(0xFF0B6E34) : const Color(0xFF94A3B8),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(label, style: GoogleFonts.poppins(fontSize: 8.5, color: const Color(0xFF64748B), fontWeight: FontWeight.w500)),
      ],
    );
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// ── MINIMALIST UNIQUE ENTRANCE ANIMATION: STAGGERED REVEAL (FADE + SLIDE) ─────
// ──────────────────────────────────────────────────────────────────────────────
class _StaggeredRevealItem extends StatefulWidget {
  final int index;
  final Widget child;

  const _StaggeredRevealItem({
    required this.index,
    required this.child,
  });

  @override
  State<_StaggeredRevealItem> createState() => _StaggeredRevealItemState();
}

class _StaggeredRevealItemState extends State<_StaggeredRevealItem> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));

    final delay = Duration(milliseconds: 30 + widget.index * 60);
    _timer = Timer(delay, () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: widget.child,
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// ── CUSTOM PAINTER: CLEAN MINIMALIST WEIGHT GROWTH CURVE ──────────────────────
// ──────────────────────────────────────────────────────────────────────────────
class _CleanGrowthCurvePainter extends CustomPainter {
  final int currentDay;
  final int maxDay;
  final double currentWeightKg;
  final double targetWeightKg;

  _CleanGrowthCurvePainter({
    required this.currentDay,
    required this.maxDay,
    required this.currentWeightKg,
    required this.targetWeightKg,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final baselinePaint = Paint()
      ..color = const Color(0xFFF1F5F9)
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(0, h - 6), Offset(w, h - 6), baselinePaint);

    final double startX = 6.0;
    final double startY = h - 8.0;
    final double curX = (w * (currentDay / maxDay)).clamp(startX, w - 30.0);
    final double curY = h - 8.0 - ((h - 22.0) * (currentWeightKg / targetWeightKg)).clamp(8.0, h - 16.0);
    final double endX = w - 8.0;
    final double endY = 8.0;

    final areaPath = Path()
      ..moveTo(startX, startY)
      ..quadraticBezierTo(curX * 0.45, startY - 4, curX, curY)
      ..lineTo(curX, h - 6)
      ..lineTo(startX, h - 6)
      ..close();

    final areaPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          const Color(0xFF16A34A).withOpacity(0.18),
          const Color(0xFF16A34A).withOpacity(0.01),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(areaPath, areaPaint);

    final curvePath = Path()
      ..moveTo(startX, startY)
      ..quadraticBezierTo(curX * 0.45, startY - 4, curX, curY);

    final curvePaint = Paint()
      ..color = const Color(0xFF16A34A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(curvePath, curvePaint);

    final dashPaint = Paint()
      ..color = const Color(0xFF94A3B8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final double dx = endX - curX;
    final double dy = endY - curY;
    const double dashLen = 5.0;
    const double spaceLen = 4.0;
    double dist = 0.0;
    final totalDist = (Offset(endX, endY) - Offset(curX, curY)).distance;

    while (dist < totalDist) {
      final double t1 = dist / totalDist;
      final double t2 = ((dist + dashLen) / totalDist).clamp(0.0, 1.0);
      canvas.drawLine(Offset(curX + dx * t1, curY + dy * t1), Offset(curX + dx * t2, curY + dy * t2), dashPaint);
      dist += dashLen + spaceLen;
    }

    final outerGlowPaint = Paint()..color = const Color(0xFF16A34A).withOpacity(0.25);
    canvas.drawCircle(Offset(curX, curY), 8.0, outerGlowPaint);

    final nodePaint = Paint()..color = const Color(0xFF16A34A);
    canvas.drawCircle(Offset(curX, curY), 4.5, nodePaint);

    final innerDot = Paint()..color = Colors.white;
    canvas.drawCircle(Offset(curX, curY), 2.0, innerDot);

    final endNodePaint = Paint()
      ..color = const Color(0xFF94A3B8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(Offset(endX, endY), 4.0, endNodePaint);

    final TextPainter textPainter = TextPainter(
      text: TextSpan(
        text: '${currentWeightKg.toStringAsFixed(2)} kg',
        style: GoogleFonts.poppins(fontSize: 9.5, fontWeight: FontWeight.w800, color: const Color(0xFF16A34A)),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(canvas, Offset(curX - (textPainter.width / 2), curY - 17));

    final TextPainter targetTextPainter = TextPainter(
      text: TextSpan(
        text: 'Target ${targetWeightKg.toStringAsFixed(1)} kg',
        style: GoogleFonts.poppins(fontSize: 9.0, fontWeight: FontWeight.w700, color: const Color(0xFF64748B)),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    targetTextPainter.paint(canvas, Offset(endX - targetTextPainter.width, endY + 7));
  }

  @override
  bool shouldRepaint(covariant _CleanGrowthCurvePainter oldDelegate) {
    return oldDelegate.currentDay != currentDay || oldDelegate.currentWeightKg != currentWeightKg;
  }
}

// ════════════════════════════════════════════════════════════════════════════
// ── WIDGET ANIMASI MINIMALIS UNIK (PROGRESS, AGENDA FILL, COUNT UP) ─────────
// ════════════════════════════════════════════════════════════════════════════

class _AnimatedProgressSweep extends StatefulWidget {
  final double targetProgress;
  const _AnimatedProgressSweep({required this.targetProgress});

  @override
  State<_AnimatedProgressSweep> createState() => _AnimatedProgressSweepState();
}

class _AnimatedProgressSweepState extends State<_AnimatedProgressSweep> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    _timer = Timer(const Duration(milliseconds: 150), () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        final currentWidth = (widget.targetProgress * _anim.value).clamp(0.01, 1.0);
        return FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: currentWidth,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF00FF2A),
                  Color(0xFF00FFCC),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AnimatedCountUpCurrency extends StatefulWidget {
  final int targetValue;
  final TextStyle style;

  const _AnimatedCountUpCurrency({
    required this.targetValue,
    required this.style,
  });

  @override
  State<_AnimatedCountUpCurrency> createState() => _AnimatedCountUpCurrencyState();
}

class _AnimatedCountUpCurrencyState extends State<_AnimatedCountUpCurrency> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    _timer = Timer(const Duration(milliseconds: 200), () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  String _formatCurrency(int val) {
    final s = val.toString();
    final buffer = StringBuffer();
    int count = 0;
    for (int i = s.length - 1; i >= 0; i--) {
      buffer.write(s[i]);
      count++;
      if (count % 3 == 0 && i != 0) {
        buffer.write('.');
      }
    }
    return 'Rp${buffer.toString().split('').reversed.join('')}';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        final currentVal = (widget.targetValue * _anim.value).round();
        return Text(
          _formatCurrency(currentVal),
          style: widget.style,
        );
      },
    );
  }
}

class _AnimatedAgendaStepper extends StatefulWidget {
  final List<FarmAgendaItem> agendas;

  const _AnimatedAgendaStepper({required this.agendas});

  @override
  State<_AnimatedAgendaStepper> createState() => _AnimatedAgendaStepperState();
}

class _AnimatedAgendaStepperState extends State<_AnimatedAgendaStepper> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 950));
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    _timer = Timer(const Duration(milliseconds: 200), () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.agendas.length;
    const double nodeSize = 29.0;

    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        final animVal = _anim.value;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List.generate(count, (index) {
            final item = widget.agendas[index];
            final bool prevDone = index > 0 && widget.agendas[index - 1].isDone && item.isDone;
            final bool nextDone = index < count - 1 && item.isDone && widget.agendas[index + 1].isDone;

            // Threshold for fill from left
            final double itemThreshold = count > 1 ? (index / (count - 1)) : 0.0;
            final double itemFillProgress = ((animVal - (itemThreshold * 0.4)) / 0.5).clamp(0.0, 1.0);
            final bool isItemAnimatedDone = item.isDone && itemFillProgress >= 0.5;

            return Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    height: nodeSize,
                    child: Row(
                      children: [
                        // Garis Kiri
                        Expanded(
                          child: index == 0
                              ? const SizedBox()
                              : Container(
                                  height: 3.0,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE2E8F0),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                  alignment: Alignment.centerLeft,
                                  child: prevDone
                                      ? FractionallySizedBox(
                                          widthFactor: itemFillProgress,
                                          child: Container(
                                            height: 3.0,
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF1C4E3D),
                                              borderRadius: BorderRadius.circular(2),
                                            ),
                                          ),
                                        )
                                      : null,
                                ),
                        ),
                        // Lingkaran Centang
                        item.isDone
                            ? Transform.scale(
                                scale: 0.85 + 0.15 * itemFillProgress,
                                child: Container(
                                  width: nodeSize,
                                  height: nodeSize,
                                  decoration: BoxDecoration(
                                    color: isItemAnimatedDone ? const Color(0xFF1C4E3D) : const Color(0xFFE2E8F0),
                                    shape: BoxShape.circle,
                                  ),
                                  child: isItemAnimatedDone
                                      ? const Center(
                                          child: Icon(Icons.check_rounded, size: 17, color: Colors.white),
                                        )
                                      : null,
                                ),
                              )
                            : Container(
                                width: nodeSize,
                                height: nodeSize,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: const Color(0xFF94A3B8), width: 2.2),
                                ),
                              ),
                        // Garis Kanan
                        Expanded(
                          child: index == count - 1
                              ? const SizedBox()
                              : Container(
                                  height: 3.0,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE2E8F0),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                  alignment: Alignment.centerLeft,
                                  child: nextDone
                                      ? FractionallySizedBox(
                                          widthFactor: ((animVal - ((index + 0.5) / (count - 1) * 0.4)) / 0.5).clamp(0.0, 1.0),
                                          child: Container(
                                            height: 3.0,
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF1C4E3D),
                                              borderRadius: BorderRadius.circular(2),
                                            ),
                                          ),
                                        )
                                      : null,
                                ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Jam (06:00 / H-28)
                  Text(
                    item.time,
                    style: GoogleFonts.poppins(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 2),

                  // Judul Agenda
                  Text(
                    item.title,
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: item.isDone ? const Color(0xFF64748B) : Colors.black,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            );
          }),
        );
      },
    );
  }
}
