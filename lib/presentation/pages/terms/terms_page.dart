import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/app_localizations.dart';
import '../auth/login_page.dart';

class TermsPage extends StatefulWidget {
  const TermsPage({super.key});
  @override
  State<TermsPage> createState() => _TermsPageState();
}

class _TermsPageState extends State<TermsPage> {
  bool _accepted = false;
  final _scrollCtrl = ScrollController();

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _accept() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.keyTermsAccepted, true);
    if (mounted) {
      Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LoginPage()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.loc;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.t('terms_title')),
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollCtrl,
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.medicalBlue.withValues(alpha: 0.1),
                      ),
                      child: const Icon(Icons.description_outlined,
                          color: AppColors.medicalBlue, size: 32),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('ThermoWatch — ${l.t('terms_title')}',
                      style: Theme.of(context).textTheme.headlineSmall,
                      textAlign: TextAlign.center),
                  const SizedBox(height: 6),
                  Center(
                    child: Text(l.t('terms_updated'),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.45),
                            )),
                  ),
                  const SizedBox(height: 28),
                  _section(context, '1. Penafian Medis',
                      'ThermoWatch dirancang hanya untuk pemantauan kesehatan umum. Ini BUKAN perangkat medis dan TIDAK boleh digunakan sebagai pengganti saran, diagnosis, atau pengobatan medis profesional. Selalu konsultasikan dengan profesional kesehatan untuk masalah medis.'),
                  _section(context, '2. Pengumpulan Data',
                      'Kami mengumpulkan pembacaan suhu, pengidentifikasi perangkat, dan data penggunaan untuk menyediakan layanan pemantauan kami. Semua data dienkripsi saat transit dan saat istirahat di infrastruktur Firebase.'),
                  _section(context, '3. Privasi & Keamanan',
                      'Data kesehatan Anda bersifat pribadi dan hanya dapat diakses oleh Anda. Kami menerapkan Firebase Authentication untuk verifikasi identitas. Kami tidak menjual data pribadi Anda kepada pihak ketiga.'),
                  _section(context, '4. Bluetooth & Lokasi',
                      'Aplikasi ini menggunakan Bluetooth Low Energy untuk berkomunikasi dengan perangkat wearable ESP32 Anda. Izin lokasi diperlukan oleh Android untuk pemindaian BLE. Kami tidak mengumpulkan atau menyimpan lokasi GPS Anda.'),
                  _section(context, '5. Pemantauan Latar Belakang',
                      'ThermoWatch dapat menjalankan foreground service untuk menjaga pemantauan suhu yang berkelanjutan. Layanan ini menampilkan notifikasi persisten dan dapat memengaruhi masa pakai baterai.'),
                  _section(context, '6. Notifikasi',
                      'Kami mengirim notifikasi push untuk peringatan kesehatan (demam, hipotermia) dan status perangkat.'),
                  _section(context, '7. Keterbatasan Akurasi',
                      'Pembacaan suhu bergantung pada akurasi perangkat keras sensor ESP32 Anda. Pembacaan di bawah 20°C atau di atas 50°C secara otomatis ditolak sebagai tidak valid.'),
                  _section(context, '8. Tanggung Jawab Pengguna',
                      'Anda bertanggung jawab untuk memastikan perangkat Anda dikalibrasi dengan benar. Jangan hanya mengandalkan aplikasi ini untuk keputusan kesehatan yang kritis. Hubungi layanan darurat segera untuk situasi medis mendesak.'),
                  _section(context, '9. Perubahan Ketentuan',
                      'Kami dapat memperbarui ketentuan ini dari waktu ke waktu. Penggunaan aplikasi yang berkelanjutan setelah perubahan merupakan penerimaan atas ketentuan baru.'),
                  _section(context, '10. Kontak',
                      'Untuk pertanyaan tentang ketentuan ini atau data Anda, hubungi kami di claraangella0226@gmail.com'),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          _buildBottom(context, l),
        ],
      ),
    );
  }

  Widget _section(BuildContext context, String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.medicalBlue,
                  )),
          const SizedBox(height: 6),
          Text(content,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(height: 1.6)),
        ],
      ),
    );
  }

  Widget _buildBottom(BuildContext context, AppLocalizations l) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.07),
              blurRadius: 10,
              offset: const Offset(0, -4)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Checkbox(
                value: _accepted,
                onChanged: (v) => setState(() => _accepted = v ?? false),
                activeColor: AppColors.medicalBlue,
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _accepted = !_accepted),
                  child: Text(l.t('terms_accept'),
                      style: const TextStyle(fontSize: 13)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _accepted ? _accept : null,
              child: Text(l.t('continue')),
            ),
          ),
        ],
      ),
    );
  }
}
