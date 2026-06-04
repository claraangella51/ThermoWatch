// ============================================================
// ThermoWatch - Indonesian Strings (Bahasa Indonesia)
// ============================================================

const Map<String, String> appId = {
  // General
  'app_name': 'ThermoWatch',
  'app_tagline': 'Pemantauan Suhu Berkelanjutan',

  // Auth
  'login': 'Masuk',
  'register': 'Buat Akun',
  'logout': 'Keluar',
  'email': 'Email',
  'password': 'Kata Sandi',
  'confirm_password': 'Konfirmasi Kata Sandi',
  'full_name': 'Nama Lengkap',
  'welcome_back': 'Selamat Datang Kembali',
  'sign_in_subtitle': 'Masuk untuk melanjutkan pemantauan',
  'create_account': 'Buat Akun',
  'create_account_subtitle': 'Mulai pantau suhu tubuh Anda hari ini',
  'already_have_account': 'Sudah punya akun?',
  'dont_have_account': 'Belum punya akun?',
  'enter_email': 'Masukkan email Anda',
  'enter_password': 'Masukkan kata sandi Anda',
  'min_8_chars': 'Minimal 8 karakter',
  'enter_full_name': 'Masukkan nama lengkap Anda',
  'reenter_password': 'Ulangi kata sandi Anda',
  'email_required': 'Email wajib diisi',
  'email_invalid': 'Masukkan email yang valid',
  'password_required': 'Kata sandi wajib diisi',
  'password_min': 'Kata sandi minimal 8 karakter',
  'name_required': 'Nama lengkap wajib diisi',
  'passwords_no_match': 'Kata sandi tidak cocok',

  // Navigation
  'home': 'Beranda',
  'history': 'Riwayat',
  'devices': 'Perangkat',
  'notifications': 'Notifikasi',
  'profile': 'Profil',

  // Home
  'device_status': 'Status Perangkat',
  'current_temperature': 'Suhu Saat Ini',
  'live': 'LANGSUNG',
  'updated': 'Diperbarui',
  'no_data_yet': 'Belum ada data',
  'connect_device_hint': 'Hubungkan perangkat ESP32 Anda',

  // Greetings
  'good_morning': 'Selamat Pagi',
  'good_afternoon': 'Selamat Siang',
  'good_evening': 'Selamat Malam',

  // Temperature status
  'normal': 'Normal',
  'fever': 'Demam',
  'hypothermia': 'Hipotermia',
  'unknown': 'Tidak Diketahui',

  // History
  'temperature_history': 'Riwayat Suhu',
  'period_daily': 'Harian',
  'period_weekly': 'Mingguan',
  'period_monthly': 'Bulanan',
  'stat_avg': 'Rata-rata',
  'stat_min': 'Min',
  'stat_max': 'Maks',
  'stat_total': 'Total',
  'stat_fever': 'Demam',
  'stat_normal': 'Normal',
  'stat_hypothermia': 'Hipo',
  'trend_title': 'Tren Suhu',
  'distribution_title': 'Distribusi Status',
  'analytics_title': 'Analitik',
  'no_data_period': 'Tidak ada data untuk periode ini',
  'no_records_found': 'Tidak ada catatan ditemukan',
  'search_hint': 'Cari berdasarkan status atau suhu...',
  'records_count': '{count} catatan',
  'records_count_plural': '{count} catatan',
  'delete_record': 'Hapus Catatan',
  'delete_record_confirm':
      'Apakah Anda yakin ingin menghapus catatan suhu ini?',
  'delete': 'Hapus',
  'cancel': 'Batal',
  'filter_all': 'Semua',
  'filter_fever': 'Demam',
  'filter_normal': 'Normal',
  'filter_hypothermia': 'Hipotermia',
  'trend_analysis': 'Analisis Tren',
  'trend_stable': 'Suhu stabil',
  'trend_rising': 'Suhu meningkat',
  'trend_falling': 'Suhu menurun',
  'highest_today': 'Tertinggi hari ini',
  'lowest_today': 'Terendah hari ini',
  'readings_today': 'Pembacaan hari ini',
  'fever_episodes': 'Episode demam',

  // Devices
  'ble_devices': 'Perangkat BLE',
  'start_scanning': 'Mulai Pemindaian',
  'stop_scan': 'Hentikan Pemindaian',
  'connect': 'Hubungkan',
  'disconnect': 'Putuskan',
  'connected': 'Terhubung',
  'not_connected': 'Tidak Terhubung',
  'scanning': 'Memindai...',
  'bluetooth_status': 'Status Bluetooth',
  'signal_quality': 'Kualitas Sinyal',
  'no_devices_found': 'Tidak ada perangkat terhubung',
  'scan_hint': 'Pindai untuk menemukan perangkat ESP32 Anda',

  // Notifications
  'notifications_title': 'Notifikasi',
  'no_notifications': 'Belum ada notifikasi',
  'notifications_hint': 'Peringatan kesehatan akan muncul di sini',
  'clear_all': 'Hapus Semua',
  'clear_all_confirm':
      'Semua notifikasi Anda akan dihapus. Tindakan ini tidak dapat dibatalkan.',
  'mark_read': 'Tandai Dibaca',

  // Profile & Settings
  'profile_settings': 'Profil & Pengaturan',
  'appearance': 'Tampilan',
  'language': 'Bahasa',
  'monitoring': 'Pemantauan',
  'account': 'Akun',
  'settings': 'Pengaturan',
  'theme': 'Tema',
  'light': 'Terang',
  'dark': 'Gelap',
  'system': 'Sistem',
  'background_monitoring': 'Pemantauan Latar Belakang',
  'background_monitoring_sub':
      'Lanjutkan pemantauan saat aplikasi diminimalkan',
  'push_notifications': 'Notifikasi Push',
  'push_notifications_sub': 'Terima peringatan kesehatan',
  'edit_name': 'Ubah Nama',
  'logout_confirm': 'Apakah Anda yakin ingin keluar?',
  'version': 'ThermoWatch v1.0.0\nPemantauan Suhu Berkelanjutan',

  // Terms
  'terms_title': 'Syarat & Ketentuan',
  'terms_updated': 'Terakhir diperbarui: Januari 2025',
  'terms_accept': 'Saya telah membaca dan menyetujui Syarat & Ketentuan',
  'continue': 'Lanjutkan',
  'scroll_hint': 'Gulir ke bawah untuk membaca semua syarat',

  // Errors
  'error_generic': 'Terjadi kesalahan. Silakan coba lagi.',
  'error_network': 'Kesalahan jaringan. Periksa koneksi Anda.',
  'error_ble': 'Kesalahan Bluetooth. Periksa izin aplikasi.',
};
