import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/widgets/app_dialog.dart';
import '../cubit/profile_cubit.dart';
import '../../0_splash/view/onboarding_page.dart';
import '../../1_provisioning/view/provision_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ProfileCubit(
        context.read<StorageService>(),
        context.read<ApiService>(),
      ),
      child: const ProfileView(),
    );
  }
}

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _cityController;
  Future<List<dynamic>>? _subscriptionsFuture;
  Future<List<dynamic>>? _devicesFuture;
  Future<Map<String, bool>>? _deviceStatusFuture;

  @override
  void initState() {
    super.initState();
    final storage = context.read<StorageService>();
    _nameController = TextEditingController(text: storage.getUserName() ?? '');
    _phoneController = TextEditingController(
      text: storage.getUserPhone() ?? '',
    );
    _cityController = TextEditingController(text: storage.getUserCity() ?? '');

    final userId = storage.getUserIdFromDB();
    if (userId != null) {
      _loadData(userId);
    }
  }

  void _loadData(String userId) {
    final api = context.read<ApiService>();
    _subscriptionsFuture = api.getMySubscription(userId);
    _devicesFuture = api.getMyDevices(userId).then((devices) {
      final ids = devices
          .map((d) => d['device_id']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toList();
      if (ids.isNotEmpty) {
        _deviceStatusFuture = api.getDeviceStatus(ids);
      } else {
        _deviceStatusFuture = Future.value({});
      }
      return devices;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  void _openEditProfileSheet() {
    final nameCtrl = TextEditingController(text: _nameController.text);
    final cityCtrl = TextEditingController(text: _cityController.text);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Ubah Profil Pengguna',
                    style: GoogleFonts.poppins(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded,
                        size: 20, color: Color(0xFF64748B)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: nameCtrl,
                style: GoogleFonts.poppins(fontSize: 14),
                decoration: InputDecoration(
                  labelText: 'Nama Lengkap',
                  prefixIcon: const Icon(Icons.person_outline_rounded, size: 20),
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: cityCtrl,
                style: GoogleFonts.poppins(fontSize: 14),
                decoration: InputDecoration(
                  labelText: 'Kota / Lokasi',
                  prefixIcon: const Icon(Icons.location_on_outlined, size: 20),
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () async {
                    final newName = nameCtrl.text.trim();
                    final newCity = cityCtrl.text.trim();
                    if (newName.isNotEmpty) {
                      _nameController.text = newName;
                      context.read<ProfileCubit>().updateName(newName);
                    }
                    if (newCity.isNotEmpty) {
                      _cityController.text = newCity;
                      await context.read<StorageService>().setUserCity(newCity);
                    }
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (mounted) setState(() {});
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.forestGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'Simpan Profil',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _handleLogout() {
    showAppDialog(
      context: context,
      title: 'Logout',
      content: 'Apakah Anda yakin ingin keluar? Semua data lokal akan dihapus.',
      textConfirm: 'Keluar',
      confirmColor: Colors.red,
      onConfirm: () async {
        await context.read<ProfileCubit>().logout();
        if (mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const OnboardingPage()),
            (route) => false,
          );
        }
      },
    );
  }

  void _handleContactSupport() async {
    const phoneNumber = '6283197391127';
    final message = Uri.encodeComponent(
      'Halo, saya membutuhkan bantuan mengenai aplikasi IoTernak.',
    );
    final whatsappUrl = 'https://wa.me/$phoneNumber?text=$message';
    final uri = Uri.parse(whatsappUrl);

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tidak dapat membuka WhatsApp'),
            backgroundColor: AppColors.statusDanger,
          ),
        );
      }
    }
  }

  String _formatShortName(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length <= 2) return name.trim();
    return '${parts[0]} ${parts[1]}';
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    final bottomPad = MediaQuery.of(context).padding.bottom;
    final userName = _nameController.text.isNotEmpty ? _nameController.text : 'Peternak IoTernak';
    final userPhone = _phoneController.text.isNotEmpty ? _phoneController.text : '-';
    final userCity = _cityController.text.isNotEmpty ? _cityController.text : 'Purwokerto, Jawa Tengah';

    return Scaffold(
      backgroundColor: AppColors.warmCream,
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, topPad + 18, 20, bottomPad + 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── 1. HEADER ──
            Text(
              'Profil Pengguna',
              style: GoogleFonts.poppins(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: Colors.black,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 18),

            // ── 2. HERO IDENTITY CARD ──
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.cardBorder, width: 1.0),
              ),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFFF1F5F9),
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/icons/pp.png',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Center(
                          child: Text(
                            userName.isNotEmpty ? userName[0].toUpperCase() : 'P',
                            style: GoogleFonts.poppins(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: AppColors.forestGreen,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _formatShortName(userName),
                          style: GoogleFonts.poppins(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.black,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          userPhone,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: const Color(0xFF64748B),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(Icons.location_on_rounded,
                                size: 13, color: AppColors.forestGreen),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                userCity,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 11.5,
                                  color: const Color(0xFF64748B),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _openEditProfileSheet,
                    icon: const Icon(Icons.edit_outlined,
                        size: 19, color: Color(0xFF0F172A)),
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFFF1F5F9),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // ── 3. LIST PERANGKAT SAYA ──
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.cardBorder, width: 1.0),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Perangkat Saya',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.black,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const ProvisionPage()),
                          ).then((_) {
                            final uid = context
                                .read<StorageService>()
                                .getUserIdFromDB();
                            if (uid != null) {
                              setState(() => _loadData(uid));
                            }
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.add,
                                  size: 14, color: Color(0xFF16A34A)),
                              const SizedBox(width: 4),
                              Text(
                                'Tambah',
                                style: GoogleFonts.poppins(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF16A34A),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  FutureBuilder<List<dynamic>>(
                    future: Future.wait([
                      _devicesFuture ?? Future.value([]),
                      _subscriptionsFuture ?? Future.value([]),
                    ]),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: CircularProgressIndicator(
                                color: AppColors.forestGreen),
                          ),
                        );
                      }
                      final data = snapshot.data ?? [[], []];
                      final devices = data[0] as List<dynamic>;
                      final subscriptions = data[1] as List<dynamic>;

                      if (devices.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'Belum ada perangkat yang terhubung.',
                            style: GoogleFonts.poppins(
                              fontSize: 12.5,
                              color: const Color(0xFF94A3B8),
                            ),
                          ),
                        );
                      }

                      return FutureBuilder<Map<String, bool>>(
                        future: _deviceStatusFuture ?? Future.value({}),
                        builder: (context, statusSnap) {
                          final statusMap = statusSnap.data ?? {};
                          return Column(
                            children: devices.map((d) {
                              final type =
                                  d['type']?.toString().toLowerCase() ?? '';
                              final deviceId =
                                  d['device_id']?.toString() ?? '';
                              final customName = d['device_name']?.toString() ?? '';
                              final isOnline = statusMap[deviceId] ?? false;
                              final isPakan = type.contains('pakan') ||
                                  type.contains('feeder');
                              final defaultName =
                                  isPakan ? 'IoPakan Feeder' : 'IoPeka Sensor';
                              final displayName = customName.isNotEmpty
                                  ? customName
                                  : defaultName;

                              return Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      padding: const EdgeInsets.all(6),
                                      child: Image.asset(
                                        isPakan
                                            ? 'assets/icons/iopakan.png'
                                            : 'assets/icon/iopeka.png',
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, __, ___) => Icon(
                                          isPakan
                                              ? Icons.restaurant
                                              : Icons.sensors,
                                          size: 20,
                                          color: AppColors.forestGreen,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            displayName,
                                            style: GoogleFonts.poppins(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.black,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Row(
                                            children: [
                                              GestureDetector(
                                                onTap: () {
                                                  Clipboard.setData(ClipboardData(
                                                      text: deviceId));
                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                    SnackBar(
                                                      content: Text(
                                                          'ID $deviceId disalin!'),
                                                      duration: const Duration(
                                                          seconds: 1),
                                                    ),
                                                  );
                                                },
                                                child: Text(
                                                  deviceId,
                                                  style: GoogleFonts.poppins(
                                                    fontSize: 11,
                                                    color: const Color(0xFF64748B),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Container(
                                                width: 6,
                                                height: 6,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: isOnline
                                                      ? const Color(0xFF16A34A)
                                                      : const Color(0xFF94A3B8),
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                isOnline ? 'Online' : 'Offline',
                                                style: GoogleFonts.poppins(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w500,
                                                  color: isOnline
                                                      ? const Color(0xFF16A34A)
                                                      : const Color(0xFF94A3B8),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // ── 4. INFORMASI LANGGANAN ──
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.cardBorder, width: 1.0),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Langganan IoTernak',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FutureBuilder<List<dynamic>>(
                    future: _subscriptionsFuture ?? Future.value([]),
                    builder: (context, snapshot) {
                      final list = snapshot.data ?? [];
                      if (list.isEmpty) {
                        return Text(
                          'Paket Basic Gratis Aktif',
                          style: GoogleFonts.poppins(
                            fontSize: 12.5,
                            color: const Color(0xFF64748B),
                          ),
                        );
                      }
                      final sub = list.first as Map<String, dynamic>;
                      final exp = sub['expired_date']?.toString().split('T')[0] ?? '-';
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                sub['plan_name']?.toString() ?? 'Paket Premium IoTernak',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                'Berlaku s/d: $exp',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  color: const Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCFCE7),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Aktif',
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF16A34A),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // ── 5. BANTUAN & PENGATURAN ──
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.cardBorder, width: 1.0),
              ),
              child: Column(
                children: [
                  ListTile(
                    onTap: _handleContactSupport,
                    leading: const Icon(Icons.chat_bubble_outline_rounded,
                        color: Color(0xFF16A34A), size: 20),
                    title: Text(
                      'Bantuan WhatsApp',
                      style: GoogleFonts.poppins(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: Colors.black,
                      ),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded,
                        size: 13, color: Color(0xFF94A3B8)),
                  ),
                  const Divider(height: 1, indent: 18, endIndent: 18, color: Color(0xFFF1F5F9)),
                  ListTile(
                    onTap: _handleLogout,
                    leading: const Icon(Icons.logout_rounded,
                        color: AppColors.alertRed, size: 20),
                    title: Text(
                      'Keluar Akun',
                      style: GoogleFonts.poppins(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.alertRed,
                      ),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded,
                        size: 13, color: Color(0xFF94A3B8)),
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
