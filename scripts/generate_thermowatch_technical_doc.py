from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.style import WD_STYLE_TYPE
from docx.enum.table import WD_ALIGN_VERTICAL, WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_BREAK
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Inches, Pt, RGBColor


TITLE = "Dokumentasi Teknis Sistem IoT Kesehatan ThermoWatch"
SUBTITLE = (
    "Laporan teknis implementasi wearable body temperature monitoring system "
    "berbasis ESP32-C3, Flutter, BLE, dan Firebase"
)
OUTFILE = "docs/ThermoWatch_Dokumentasi_Teknis.docx"


def set_cell_text(cell, text, bold=False, font_size=10.5, color=None, align=WD_ALIGN_PARAGRAPH.LEFT):
    cell.text = ""
    p = cell.paragraphs[0]
    p.alignment = align
    p.paragraph_format.space_before = Pt(0)
    p.paragraph_format.space_after = Pt(2)
    run = p.add_run(text)
    run.bold = bold
    run.font.name = "Calibri"
    run._element.rPr.rFonts.set(qn("w:ascii"), "Calibri")
    run._element.rPr.rFonts.set(qn("w:hAnsi"), "Calibri")
    run.font.size = Pt(font_size)
    if color:
        run.font.color.rgb = color
    cell.vertical_alignment = WD_ALIGN_VERTICAL.CENTER


def shade_cell(cell, fill):
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:fill"), fill)
    tc_pr.append(shd)


def set_table_borders(table):
    tbl = table._tbl
    tbl_pr = tbl.tblPr
    borders = tbl_pr.first_child_found_in("w:tblBorders")
    if borders is None:
        borders = OxmlElement("w:tblBorders")
        tbl_pr.append(borders)
    for edge in ("top", "left", "bottom", "right", "insideH", "insideV"):
        element = borders.find(qn(f"w:{edge}"))
        if element is None:
            element = OxmlElement(f"w:{edge}")
            borders.append(element)
        element.set(qn("w:val"), "single")
        element.set(qn("w:sz"), "8")
        element.set(qn("w:space"), "0")
        element.set(qn("w:color"), "D0D7DE")


def set_cell_margin(cell, top=80, start=120, bottom=80, end=120):
    tc = cell._tc
    tc_pr = tc.get_or_add_tcPr()
    tc_mar = tc_pr.first_child_found_in("w:tcMar")
    if tc_mar is None:
        tc_mar = OxmlElement("w:tcMar")
        tc_pr.append(tc_mar)
    for name, value in (("top", top), ("start", start), ("bottom", bottom), ("end", end)):
        node = tc_mar.find(qn(f"w:{name}"))
        if node is None:
            node = OxmlElement(f"w:{name}")
            tc_mar.append(node)
        node.set(qn("w:w"), str(value))
        node.set(qn("w:type"), "dxa")


def add_paragraph(doc, text="", style=None, bold=False, italic=False, size=11, color=None, align=None, after=6, before=0):
    p = doc.add_paragraph(style=style)
    if align is not None:
        p.alignment = align
    p.paragraph_format.space_before = Pt(before)
    p.paragraph_format.space_after = Pt(after)
    p.paragraph_format.line_spacing = 1.1
    run = p.add_run(text)
    run.bold = bold
    run.italic = italic
    run.font.name = "Calibri"
    run._element.rPr.rFonts.set(qn("w:ascii"), "Calibri")
    run._element.rPr.rFonts.set(qn("w:hAnsi"), "Calibri")
    run.font.size = Pt(size)
    if color:
        run.font.color.rgb = color
    return p


def add_mono_block(doc, lines):
    for idx, line in enumerate(lines):
        p = doc.add_paragraph()
        p.paragraph_format.space_before = Pt(0 if idx else 4)
        p.paragraph_format.space_after = Pt(0)
        p.paragraph_format.line_spacing = 1.0
        run = p.add_run(line)
        run.font.name = "Courier New"
        run._element.rPr.rFonts.set(qn("w:ascii"), "Courier New")
        run._element.rPr.rFonts.set(qn("w:hAnsi"), "Courier New")
        run.font.size = Pt(9.5)


def add_bullet(doc, text, level=0):
    p = doc.add_paragraph(style="List Bullet")
    p.paragraph_format.left_indent = Inches(0.25 + 0.25 * level)
    p.paragraph_format.first_line_indent = Inches(-0.2)
    p.paragraph_format.space_before = Pt(0)
    p.paragraph_format.space_after = Pt(4)
    run = p.add_run(text)
    run.font.size = Pt(11)
    return p


def add_number(doc, text, level=0):
    p = doc.add_paragraph(style="List Number")
    p.paragraph_format.left_indent = Inches(0.25 + 0.25 * level)
    p.paragraph_format.first_line_indent = Inches(-0.2)
    p.paragraph_format.space_before = Pt(0)
    p.paragraph_format.space_after = Pt(4)
    run = p.add_run(text)
    run.font.size = Pt(11)
    return p


def add_heading(doc, text, level):
    p = doc.add_paragraph(style=f"Heading {level}")
    p.paragraph_format.keep_with_next = True
    run = p.add_run(text)
    return p


def add_table(doc, headers, rows, widths):
    table = doc.add_table(rows=1, cols=len(headers))
    table.style = "Table Grid"
    table.alignment = WD_TABLE_ALIGNMENT.LEFT
    table.autofit = False
    hdr = table.rows[0].cells
    for i, header in enumerate(headers):
        hdr[i].width = Inches(widths[i])
        set_cell_text(hdr[i], header, bold=True, font_size=10.5, color=RGBColor(0x0B, 0x25, 0x45))
        shade_cell(hdr[i], "EAF1F8")
        set_cell_margin(hdr[i])
    for row in rows:
        cells = table.add_row().cells
        for i, value in enumerate(row):
            cells[i].width = Inches(widths[i])
            set_cell_text(cells[i], value, font_size=10.3)
            set_cell_margin(cells[i])
    set_table_borders(table)
    return table


def configure_styles(doc):
    normal = doc.styles["Normal"]
    normal.font.name = "Calibri"
    normal._element.rPr.rFonts.set(qn("w:ascii"), "Calibri")
    normal._element.rPr.rFonts.set(qn("w:hAnsi"), "Calibri")
    normal.font.size = Pt(11)

    for style_name, size, color, before, after in [
        ("Heading 1", 16, RGBColor(0x2E, 0x74, 0xB5), 16, 8),
        ("Heading 2", 13, RGBColor(0x2E, 0x74, 0xB5), 12, 6),
        ("Heading 3", 12, RGBColor(0x1F, 0x4D, 0x78), 8, 4),
    ]:
        style = doc.styles[style_name]
        style.font.name = "Calibri"
        style._element.rPr.rFonts.set(qn("w:ascii"), "Calibri")
        style._element.rPr.rFonts.set(qn("w:hAnsi"), "Calibri")
        style.font.size = Pt(size)
        style.font.bold = True
        style.font.color.rgb = color
        style.paragraph_format.space_before = Pt(before)
        style.paragraph_format.space_after = Pt(after)
        style.paragraph_format.line_spacing = 1.1

    if "CodeBlock" not in [s.name for s in doc.styles]:
        style = doc.styles.add_style("CodeBlock", WD_STYLE_TYPE.PARAGRAPH)
        style.font.name = "Courier New"
        style._element.rPr.rFonts.set(qn("w:ascii"), "Courier New")
        style._element.rPr.rFonts.set(qn("w:hAnsi"), "Courier New")
        style.font.size = Pt(9.5)


def cover_page(doc):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_before = Pt(110)
    p.paragraph_format.space_after = Pt(18)
    run = p.add_run(TITLE)
    run.font.name = "Calibri"
    run._element.rPr.rFonts.set(qn("w:ascii"), "Calibri")
    run._element.rPr.rFonts.set(qn("w:hAnsi"), "Calibri")
    run.font.size = Pt(24)
    run.bold = True
    run.font.color.rgb = RGBColor(0x0B, 0x25, 0x45)

    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_after = Pt(30)
    run = p.add_run(SUBTITLE)
    run.font.name = "Calibri"
    run._element.rPr.rFonts.set(qn("w:ascii"), "Calibri")
    run._element.rPr.rFonts.set(qn("w:hAnsi"), "Calibri")
    run.font.size = Pt(13)
    run.italic = True
    run.font.color.rgb = RGBColor(0x55, 0x55, 0x55)

    add_table(
        doc,
        ["Metadata", "Keterangan"],
        [
            ("Nama Sistem", "ThermoWatch"),
            ("Jenis Sistem", "Wearable IoT Body Temperature Monitoring System"),
            ("Platform Utama", "Flutter Mobile, Firebase, ESP32-C3, BLE"),
            ("Bahasa Dokumen", "Bahasa Indonesia"),
            ("Tujuan Dokumen", "Dokumentasi teknis untuk laporan skripsi atau proyek"),
        ],
        [2.0, 4.3],
    )

    add_paragraph(
        doc,
        "Dokumen ini disusun berdasarkan implementasi aktual pada codebase ThermoWatch, termasuk file Flutter, firmware ESP32, konfigurasi Firebase, Cloud Functions, dan permission Android.",
        after=8,
        before=14,
        align=WD_ALIGN_PARAGRAPH.JUSTIFY,
    )
    doc.add_page_break()


def build_document():
    doc = Document()
    section = doc.sections[0]
    section.page_width = Inches(8.5)
    section.page_height = Inches(11)
    section.top_margin = Inches(1)
    section.bottom_margin = Inches(1)
    section.left_margin = Inches(1)
    section.right_margin = Inches(1)
    section.header_distance = Inches(0.492)
    section.footer_distance = Inches(0.492)

    configure_styles(doc)
    cover_page(doc)

    add_heading(doc, "1. Gambaran Umum Sistem", 1)
    add_paragraph(
        doc,
        "ThermoWatch merupakan sistem wearable Internet of Things (IoT) untuk pemantauan suhu tubuh secara kontinu. Sistem ini dirancang untuk menggabungkan sensor temperatur non-kontak, mikrokontroler berdaya rendah, konektivitas Bluetooth Low Energy (BLE), aplikasi mobile Flutter, dan layanan backend Firebase sehingga proses akuisisi data, pemantauan, klasifikasi, dan peringatan kesehatan dapat berlangsung secara terintegrasi.",
        align=WD_ALIGN_PARAGRAPH.JUSTIFY,
    )
    add_paragraph(
        doc,
        "Secara fungsional, ThermoWatch bertujuan mendeteksi perubahan suhu tubuh sejak dini, mengirimkan data suhu ke aplikasi mobile, menyimpan rekaman suhu ke backend, mengklasifikasikan suhu melalui Cloud Functions, dan menghasilkan notifikasi serta perintah kontrol buzzer berdasarkan kondisi suhu pengguna. Sistem ini cocok digunakan pada skenario pemantauan kesehatan personal, pemantauan pasien, maupun penelitian perangkat wearable berbasis BLE.",
        align=WD_ALIGN_PARAGRAPH.JUSTIFY,
    )
    add_heading(doc, "1.1 Komponen Utama Sistem", 2)
    add_table(
        doc,
        ["Komponen", "Peran Teknis dalam Sistem"],
        [
            ("ESP32-C3 Dev Module", "Bertindak sebagai node edge IoT yang membaca sensor MLX90614, menampilkan data ke OLED, beriklan sebagai perangkat BLE, mengirim data suhu ke aplikasi, dan menerima command BUZZER_ON/BUZZER_OFF."),
            ("MLX90614", "Sensor temperatur inframerah yang membaca suhu objek/tubuh secara periodik dan mengirimkan nilai temperatur ke ESP32."),
            ("OLED SSD1306", "Menampilkan status koneksi BLE dan nilai suhu terbaru secara lokal pada perangkat wearable."),
            ("Buzzer", "Aktuator suara yang diaktifkan ketika aplikasi mengirim perintah BLE berdasarkan hasil klasifikasi abnormal."),
            ("Flutter Mobile Application", "Aplikasi klien yang melakukan autentikasi, pemindaian BLE, koneksi perangkat, parsing data suhu, tampilan dashboard, penyimpanan data ke Firebase, dan penerimaan notifikasi."),
            ("Firebase Authentication", "Mengelola identitas pengguna agar setiap data suhu terkait ke akun yang benar."),
            ("Firebase Realtime Database", "Menjadi titik masuk data suhu mentah dari aplikasi sebelum diproses Cloud Functions."),
            ("Firebase Cloud Functions", "Melakukan klasifikasi suhu, pembuatan alert, sinkronisasi data kanonis ke Firestore, dan pengiriman push notification."),
            ("Firebase Cloud Messaging", "Mengirim pesan push ke perangkat mobile ketika suhu terdeteksi abnormal."),
            ("Bluetooth Low Energy (BLE)", "Media komunikasi lokal antara ESP32-C3 dan aplikasi Flutter dengan konsumsi daya rendah."),
        ],
        [1.55, 4.75],
    )
    add_heading(doc, "1.2 Diagram Arsitektur Sistem", 2)
    add_mono_block(
        doc,
        [
            "MLX90614",
            "   |",
            "   v",
            "ESP32-C3 + OLED + Buzzer",
            "   |",
            "   | BLE (Notify / Read / Write)",
            "   v",
            "Flutter Mobile Application",
            "   |",
            "   v",
            "Firebase Realtime Database",
            "   |",
            "   v",
            "Firebase Cloud Functions",
            "   |",
            "   v",
            "Firebase Cloud Messaging",
            "   |",
            "   v",
            "Flutter Notification / Background Handler",
            "   |",
            "   v",
            "BLE Command (BUZZER_ON / BUZZER_OFF)",
            "   |",
            "   v",
            "ESP32 Buzzer",
        ],
    )
    add_paragraph(
        doc,
        'Pada implementasi aktual, firmware ESP32 berada pada file "firmware/thermowatch_esp32_c3/thermowatch.ino", aplikasi Flutter berpusat pada folder "lib/", sedangkan proses klasifikasi backend dijalankan oleh "functions/src/index.ts". Arsitektur ini memisahkan akuisisi data, logika presentasi, dan logika klasifikasi agar sistem lebih aman, terukur, serta mudah dikembangkan.',
        align=WD_ALIGN_PARAGRAPH.LEFT,
    )

    add_heading(doc, "2. User Interface (UI) Aplikasi", 1)
    add_paragraph(
        doc,
        "Lapisan antarmuka ThermoWatch dibangun dengan Flutter berbasis paradigma widget tree dan state management BLoC/Cubit. Navigasi utama mengarahkan pengguna dari halaman splash ke autentikasi, kemudian ke shell utama yang berisi tab dashboard, history, devices, notifications, dan profile. Sebagian nama halaman pada permintaan pengguna dipetakan ke file aktual di repository ThermoWatch agar dokumentasi ini konsisten dengan implementasi kode.",
        align=WD_ALIGN_PARAGRAPH.JUSTIFY,
    )
    ui_rows = [
        ("Splash Screen", "lib/presentation/pages/splash/splash_page.dart", "Menampilkan branding awal, animasi pembuka, dan memutuskan rute ke Terms, Login, atau MainShellPage.", "Scaffold, Container gradient, SafeArea, AnimationController, ScaleTransition, FadeTransition, CircularProgressIndicator", "Logo aplikasi, nama aplikasi, tagline, status loading", "Tidak ada input langsung; navigasi otomatis berdasarkan SharedPreferences dan AuthCubit."),
        ("Login Screen", "lib/presentation/pages/auth/login_page.dart", "Menyediakan form masuk untuk pengguna terdaftar.", "Form, TwTextField, TwButton, BlocListener, SnackBar, SingleChildScrollView", "Email, password, status autentikasi", "Pengguna mengisi kredensial, menekan tombol login, atau berpindah ke register."),
        ("Register Screen", "lib/presentation/pages/auth/register_page.dart", "Mendaftarkan akun baru menggunakan email, password, dan nama.", "Form, TwTextField, TwButton, BlocListener, AppBar, TextButton", "Nama, email, password, konfirmasi password", "Pengguna membuat akun baru dan setelah berhasil diarahkan ke halaman utama."),
        ("Dashboard", "lib/presentation/pages/home/home_tab.dart", "Menampilkan suhu terkini, status suhu, waktu sistem, dan status koneksi.", "Scaffold, RefreshIndicator, ListView, StreamBuilder, BlocBuilder, TwCard, TwStatusBadge", "Nama pengguna, waktu berjalan, suhu live, status suhu, petunjuk koneksi", "Pull-to-refresh, melihat pembaruan suhu real-time, membaca status live device."),
        ("Temperature Monitoring Screen", "Dipadankan dengan HomeTab + background monitoring service", "Memonitor suhu secara kontinu, termasuk saat BLE aktif dan background service berjalan.", "BlocBuilder, StreamBuilder, Notification badge, Foreground service notification", "Suhu terbaru, mode live, status koneksi BLE", "Tidak berupa halaman terpisah; fungsi monitoring berjalan dari dashboard dan service background."),
        ("History Screen", "lib/presentation/pages/history/history_tab.dart", "Menampilkan tren suhu, analitik, filter, pencarian, grafik garis, grafik batang, distribusi status, dan daftar rekaman.", "TabBar, TabBarView, fl_chart, TextField, ChoiceChip, FilterChip, ListView, TwCard", "Daftar rekaman suhu, statistik, distribusi fever/normal/hypothermia", "Mengganti periode harian/mingguan/bulanan, mencari data, memfilter status, dan menghapus rekaman."),
        ("Notification Screen", "lib/presentation/pages/notifications/notifications_tab.dart", "Menyajikan riwayat notifikasi kesehatan dari backend.", "Scaffold, ListView, BlocBuilder, AppBar, action buttons", "Daftar alert, unread count, timestamp, tipe alert", "Pengguna dapat menandai notifikasi telah dibaca atau menghapus notifikasi."),
        ("BLE Scan Screen", "Dipadankan dengan DevicesTab", "Melakukan scanning perangkat BLE yang tersedia di sekitar pengguna.", "AppBar, IconButton, BlocBuilder, ListView, TwCard, Permission dialog", "Daftar device, nama perangkat, MAC address, RSSI", "Pengguna meminta permission Bluetooth, memulai scan, dan memilih device."),
        ("Device Connection Screen", "Dipadankan dengan DevicesTab state BleConnected", "Menampilkan status koneksi, kualitas sinyal, dan kontrol perangkat saat ESP32 sudah tersambung.", "TwCard, LinearProgressIndicator, TwButton, Icon status", "Nama perangkat, MAC, RSSI, kualitas sinyal, tombol disconnect, tombol test buzzer", "Pengguna dapat memutus koneksi atau menguji buzzer."),
        ("Settings Screen", "Dipadankan dengan ProfileTab", "Mengelola profil, tema, bahasa, dan akun pengguna.", "Scaffold, ListView, DropdownButton, ListTile, AlertDialog, BlocBuilder", "Nama user, email, tema, bahasa, versi aplikasi", "Pengguna mengubah tema, bahasa, nama, dan logout. Opsi background monitoring tersedia pada SettingsCubit namun sebagian kontrol UI masih dikomentari pada ProfileTab."),
    ]
    add_table(
        doc,
        ["Halaman", "File Aktual", "Tujuan Halaman", "Widget Utama", "Data yang Ditampilkan", "Interaksi Pengguna"],
        ui_rows,
        [1.0, 1.55, 1.25, 1.1, 1.0, 1.0],
    )
    add_paragraph(
        doc,
        "Shell navigasi utama dikelola oleh `lib/presentation/pages/home/main_shell_page.dart` melalui `NavigationBar`. Tab ini menyatukan pengalaman penggunaan aplikasi sehingga dashboard, riwayat, perangkat BLE, notifikasi, dan pengaturan dapat diakses dalam satu alur kerja. Strategi ini mendukung kebutuhan wearable monitoring yang mengutamakan navigasi cepat dan minim friksi.",
        align=WD_ALIGN_PARAGRAPH.JUSTIFY,
    )

    add_heading(doc, "3. Android Permissions", 1)
    add_paragraph(
        doc,
        'Aplikasi ThermoWatch membutuhkan sejumlah permission Android karena memanfaatkan konektivitas BLE, layanan latar belakang, notifikasi, dan konektivitas internet. Permission dideklarasikan pada "android/app/src/main/AndroidManifest.xml" dan sebagian diminta secara runtime melalui "lib/core/services/permission_service.dart".',
        align=WD_ALIGN_PARAGRAPH.LEFT,
    )
    perm_rows = [
        ("BLUETOOTH", "Akses dasar komunikasi Bluetooth pada Android lama (maksimal SDK 30).", "Diperlukan untuk kompatibilitas perangkat Android sebelum model permission Android 12.", "Scanning dan koneksi BLE dasar tidak berjalan pada perangkat lama."),
        ("BLUETOOTH_ADMIN", "Administrasi Bluetooth pada Android lama.", "Digunakan untuk operasi BLE lanjutan pada API level lama.", "Koneksi BLE dapat gagal atau tidak stabil pada perangkat lama."),
        ("BLUETOOTH_SCAN", "Mengizinkan aplikasi memindai perangkat BLE di sekitar.", "Mutlak diperlukan agar DevicesTab dapat menemukan ESP32-C3.", "Aplikasi tidak dapat menemukan perangkat wearable."),
        ("BLUETOOTH_CONNECT", "Mengizinkan aplikasi membuat koneksi aktif ke perangkat BLE.", "Diperlukan untuk membaca suhu dan mengirim command buzzer.", "Perangkat terdeteksi namun tidak bisa tersambung atau mengirim command."),
        ("BLUETOOTH_ADVERTISE", "Izin terkait fitur advertising Bluetooth.", "Dicantumkan untuk kompatibilitas BLE dan skenario perluasan fitur.", "Fitur iklan Bluetooth tertentu tidak dapat dipakai jika suatu saat diperlukan."),
        ("ACCESS_FINE_LOCATION", "Akses lokasi presisi pada Android.", "Pada banyak versi Android, scan BLE tetap bergantung pada permission lokasi.", "Pemindaian BLE dapat selalu kosong walaupun Bluetooth aktif."),
        ("ACCESS_COARSE_LOCATION", "Akses lokasi kasar.", "Menjaga kompatibilitas perangkat Android tertentu.", "Perangkat tertentu dapat menolak operasi BLE scanning."),
        ("POST_NOTIFICATIONS", "Mengizinkan aplikasi menampilkan notifikasi lokal/push.", "Diperlukan untuk alert kesehatan dari FCM dan foreground service.", "Pengguna tidak menerima peringatan suhu abnormal."),
        ("FOREGROUND_SERVICE", "Mengizinkan service berjalan di latar depan.", "Diperlukan agar monitoring BLE dapat dipertahankan saat aplikasi tidak aktif.", "Monitoring kontinu mudah dihentikan oleh sistem."),
        ("FOREGROUND_SERVICE_CONNECTED_DEVICE", "Menandai foreground service untuk perangkat terhubung.", "Menyesuaikan service dengan karakteristik monitoring BLE.", "Sistem Android dapat membatasi perilaku service koneksi perangkat."),
        ("WAKE_LOCK", "Menjaga CPU tetap aktif pada kondisi tertentu.", "Membantu monitoring berkelanjutan dan task latar belakang.", "Proses monitoring dapat tertunda saat perangkat sleep."),
        ("INTERNET", "Akses jaringan internet.", "Dibutuhkan untuk Firebase Auth, RTDB, Firestore, dan FCM.", "Data suhu tidak tersinkron dan notifikasi backend tidak dapat dikirim."),
        ("ACCESS_NETWORK_STATE", "Membaca status jaringan aktif.", "Digunakan untuk pengelolaan sinkronisasi dan task yang tergantung konektivitas.", "Aplikasi sulit mengelola fallback dan task sinkron secara benar."),
        ("RECEIVE_BOOT_COMPLETED", "Menerima event perangkat selesai booting.", "Diperlukan untuk fitur auto-run foreground task setelah restart.", "Background monitoring tidak dapat dipulihkan otomatis setelah reboot."),
    ]
    add_table(doc, ["Permission", "Fungsi Permission", "Mengapa Diperlukan", "Risiko Jika Tidak Diberikan"], perm_rows, [1.3, 1.8, 1.8, 1.6])

    add_heading(doc, "4. Dependency Injection dan Injection Container", 1)
    add_paragraph(
        doc,
        "ThermoWatch menerapkan konsep Dependency Injection (DI) untuk memisahkan pembuatan objek dari penggunaan objek tersebut. Dengan DI, komponen pada lapisan presentasi tidak membuat sendiri repository atau service yang dibutuhkan, melainkan menerimanya dari sebuah container pusat. Implementasi ini mengurangi coupling, meningkatkan testability, dan memudahkan substitusi implementasi di masa depan.",
        align=WD_ALIGN_PARAGRAPH.JUSTIFY,
    )
    add_paragraph(
        doc,
        'File utama yang menangani DI adalah "lib/core/di/injection_container.dart". Pada file tersebut, aplikasi menginisialisasi SharedPreferences, mendaftarkan AuthRepositoryImpl, TemperatureRepositoryImpl, BleRepositoryImpl, NotificationRepositoryImpl, dan menyediakan factory method untuk pembuatan AuthCubit, HomeCubit, HistoryCubit, NotificationsCubit, SettingsCubit, ThemeCubit, serta BleCubit.',
        align=WD_ALIGN_PARAGRAPH.LEFT,
    )
    add_table(
        doc,
        ["Aspek DI", "Implementasi pada ThermoWatch"],
        [
            ("Service registration", "BackgroundService dan SharedPreferences dipakai sebagai dependensi lintas fitur. SharedPreferences diinisialisasi sekali melalui `InjectionContainer.init()`."),
            ("Repository registration", "AuthRepository, TemperatureRepository, BleRepository, dan NotificationRepository didaftarkan sebagai static instance agar dapat dipakai ulang oleh banyak Cubit."),
            ("Use Case registration", "Proyek ini tidak menggunakan kelas use case terpisah. Fungsi domain secara praktis diwujudkan melalui repository interface dan Cubit."),
            ("Singleton pattern", "InjectionContainer sendiri bersifat utility class statik. Instance repository yang dipegang static berperilaku seperti singleton aplikasi."),
            ("Lazy singleton", "Pendekatan full lazy singleton berbasis service locator belum digunakan. Inisialisasi dilakukan melalui `init()` sebelum `runApp()` sehingga dependensi tersedia saat MultiBlocProvider dibuat."),
        ],
        [1.8, 4.5],
    )
    add_mono_block(
        doc,
        [
            "Injection Container",
            "        |",
            "        v",
            "      Service",
            "        |",
            "        v",
            "    Repository",
            "        |",
            "        v",
            "     Use Case",
            "        |",
            "        v",
            "Presentation Layer",
        ],
    )
    add_paragraph(
        doc,
        "Walaupun diagram konseptual di atas memuat use case, implementasi nyata ThermoWatch menyederhanakan lapisan domain dengan repository interface dan Cubit. Oleh karena itu, aliran kerja aktual dapat dibaca sebagai `InjectionContainer -> Repository -> Cubit -> Widget`. Pilihan ini cukup umum pada proyek Flutter berskala kecil hingga menengah karena mengurangi boilerplate namun tetap mempertahankan pemisahan tanggung jawab.",
        align=WD_ALIGN_PARAGRAPH.JUSTIFY,
    )

    add_heading(doc, "5. Alur Penerimaan Data Suhu", 1)
    add_paragraph(
        doc,
        "Alur penerimaan data suhu dalam ThermoWatch dimulai dari perangkat wearable hingga data tampil pada antarmuka dan tersimpan di backend. Implementasi ini tersebar pada firmware ESP32 dan repository BLE/temperature di aplikasi Flutter.",
        align=WD_ALIGN_PARAGRAPH.JUSTIFY,
    )
    steps = [
        "MLX90614 membaca suhu tubuh melalui antarmuka I2C pada firmware `thermowatch.ino` dengan fungsi `readObjectTempC()`.",
        "ESP32-C3 menerima nilai sensor, melakukan validasi rentang 20.0–50.0°C, lalu menyusunnya menjadi payload JSON seperti `{\"temperature\": 36.7}`.",
        "ESP32 mengirim nilai tersebut melalui BLE characteristic suhu (`READ | NOTIFY`) yang berada pada service UUID ThermoWatch.",
        "Flutter menerima notification BLE melalui `BleRepositoryImpl`, khususnya pada subscription `char.onValueReceived.listen(_onData)`.",
        "Data raw BLE diproses pada fungsi `_parse(List<int> data)` untuk mendukung format JSON, plain string, float biner, fixed-point, maupun single byte.",
        "Setelah parsing berhasil, `BleCubit` menerima suhu dari stream dan memperbarui UI dashboard secara real-time.",
        "Pada tahap berikutnya, `BleCubit` memanggil `TemperatureRepository.uploadTemperature()` untuk mengirim data suhu ke Firebase Realtime Database.",
    ]
    for idx, item in enumerate(steps, start=1):
        add_number(doc, f"{idx}. {item}")
    add_heading(doc, "5.1 Contoh Payload BLE", 2)
    add_mono_block(doc, ['{', '  "temperature": 36.7', '}'])
    add_heading(doc, "5.2 File yang Terlibat", 2)
    add_table(
        doc,
        ["Peran", "File Aktual pada Proyek", "Keterangan"],
        [
            ("BLE service/repository", "lib/data/repositories/ble_repository_impl.dart", "Menangani scan, connect, subscribe, parse data, read, write command, dan reconnect."),
            ("Repository suhu", "lib/domain/repositories/temperature_repository.dart", "Mendefinisikan kontrak domain untuk upload dan pembacaan riwayat."),
            ("Implementasi repository suhu", "lib/data/repositories/temperature_repository_impl.dart", "Mengirim data suhu ke RTDB dan menyinkronkan history pending ke Firestore."),
            ("State management suhu live", "lib/presentation/blocs/ble/ble_cubit.dart", "Menerima suhu live, memicu buzzer lokal, dan mengunggah suhu ke backend."),
            ("Dashboard screen", "lib/presentation/pages/home/home_tab.dart", "Menampilkan suhu terkini, status, dan informasi live monitoring."),
            ("Firebase entry point", "lib/main.dart", "Menginisialisasi Firebase, notifikasi, dan background monitoring."),
        ],
        [1.4, 2.1, 2.5],
    )
    add_paragraph(
        doc,
        'Pada beberapa referensi umum, peran BLE atau Firebase kadang disebut "ble_service.dart" atau "firebase_service.dart". Namun, dalam implementasi ThermoWatch, tanggung jawab tersebut diwujudkan oleh "ble_repository_impl.dart", "temperature_repository_impl.dart", "main.dart", dan "notification_service.dart".',
        align=WD_ALIGN_PARAGRAPH.LEFT,
    )

    add_heading(doc, "6. Penyimpanan Data ke Firebase", 1)
    add_paragraph(
        doc,
        'Data suhu yang diterima Flutter tidak langsung diklasifikasikan di sisi klien. Aplikasi terlebih dahulu menulis data mentah ke Firebase Realtime Database pada path "users/{uid}/temperature/{recordId}". Implementasi upload dilakukan di "lib/data/repositories/temperature_repository_impl.dart" melalui objek FirebaseDatabase.ref(...).push().',
        align=WD_ALIGN_PARAGRAPH.LEFT,
    )
    add_heading(doc, "6.1 Struktur Path RTDB", 2)
    add_mono_block(
        doc,
        [
            "users/",
            "  {uid}/",
            "    temperature/",
            "      {recordId}/",
            "        temperature: 36.7",
            "        timestamp: 1710000000",
            "        deviceId: \"AA:BB:CC:DD:EE:FF\"",
            "        status: \"fever\"   # ditambahkan oleh Cloud Function pada RTDB",
            "        classifiedAt: 1710000012",
        ],
    )
    add_heading(doc, "6.2 Struktur Rekaman Riwayat di Firestore", 2)
    add_mono_block(
        doc,
        [
            "temperature_records/{recordId}",
            "  userId: \"uid_pengguna\"",
            "  temperature: 36.7",
            "  status: \"fever\" | \"normal\" | \"hypothermia\" | \"pending\"",
            "  timestamp: Timestamp(...)",
            "  deviceId: \"AA:BB:CC:DD:EE:FF\"",
            "  source: \"rtdb_trigger\" | \"client_pending\"",
        ],
    )
    add_paragraph(
        doc,
        'Agar riwayat tidak kosong ketika trigger backend tertunda, repository suhu pada Flutter juga membuat dokumen pending di koleksi "temperature_records". Strategi ini menjaga pengalaman pengguna, namun hasil klasifikasi final tetap ditentukan oleh Cloud Functions. File yang bertanggung jawab atas upload dan sinkronisasi ini adalah "temperature_repository_impl.dart".',
        align=WD_ALIGN_PARAGRAPH.LEFT,
    )

    add_heading(doc, "7. Cloud Functions", 1)
    add_paragraph(
        doc,
        'Klasifikasi suhu pada ThermoWatch tidak dilakukan di ESP32 maupun Flutter sebagai sumber kebenaran utama. Keputusan klasifikasi hanya dijalankan oleh Firebase Cloud Functions pada file "functions/src/index.ts". Desain ini dipilih untuk menjaga konsistensi threshold, keamanan, auditability, dan sentralisasi logika.',
        align=WD_ALIGN_PARAGRAPH.LEFT,
    )
    add_heading(doc, "7.1 Trigger Utama", 2)
    add_paragraph(
        doc,
        "Fungsi `onTemperatureRecordCreated` dipicu setiap kali node baru dibuat pada RTDB path `/users/{uid}/temperature/{recordId}`. Fungsi ini membaca data mentah, memvalidasi nilai, menentukan status suhu, menyimpan dokumen kanonis ke Firestore, menuliskan status kembali ke RTDB, membuat notifikasi, dan mengirim push notification melalui FCM.",
        align=WD_ALIGN_PARAGRAPH.JUSTIFY,
    )
    add_heading(doc, "7.2 Fungsi classifyTemperature()", 2)
    add_mono_block(
        doc,
        [
            "if (temp < 35.0) return \"hypothermia\";",
            "if (temp <= 37.5) return \"normal\";",
            "return \"fever\";",
        ],
    )
    add_paragraph(
        doc,
        "Logika threshold tersebut mengacu pada tiga kondisi suhu tubuh yang lazim dipakai pada pemantauan kesehatan dasar. Batas 35.0°C dipakai untuk mengindikasikan risiko hipotermia, rentang 35.0°C–37.5°C dipakai sebagai rentang aman/normal, dan nilai di atas 37.5°C dipakai sebagai indikator awal fever. Cloud Functions juga memeriksa validitas suhu dalam rentang 20.0°C–50.0°C untuk menolak data sensor yang jelas tidak realistis.",
        align=WD_ALIGN_PARAGRAPH.JUSTIFY,
    )

    add_heading(doc, "8. Tiga Kondisi Suhu Tubuh", 1)
    add_heading(doc, "8.1 Hypothermia", 2)
    add_paragraph(doc, "Definisi: temperature < 35.0°C", bold=True)
    add_paragraph(
        doc,
        "Hipotermia merupakan kondisi saat suhu tubuh turun di bawah ambang normal, yang dapat menandakan kehilangan panas tubuh berlebih atau gangguan termoregulasi.",
        align=WD_ALIGN_PARAGRAPH.JUSTIFY,
    )
    add_bullet(doc, "Kehilangan panas tubuh.")
    add_bullet(doc, "Penurunan fungsi organ.")
    add_bullet(doc, "Pada sistem: membuat alert, mengirim notifikasi, dan mengaktifkan buzzer melalui command BLE.")
    add_heading(doc, "8.2 Normal", 2)
    add_paragraph(doc, "Definisi: 35.0°C – 37.5°C", bold=True)
    add_paragraph(
        doc,
        "Kondisi normal menunjukkan temperatur tubuh berada dalam rentang fisiologis yang diharapkan sehingga sistem hanya perlu menyimpan data sebagai rekaman dan tidak perlu memicu alarm.",
        align=WD_ALIGN_PARAGRAPH.JUSTIFY,
    )
    add_bullet(doc, "Menyimpan data suhu ke backend.")
    add_bullet(doc, "Tidak mengirim alert abnormal.")
    add_bullet(doc, "Buzzer berada pada kondisi mati atau dikirim command BUZZER_OFF bila sebelumnya aktif.")
    add_heading(doc, "8.3 Fever", 2)
    add_paragraph(doc, "Definisi: temperature > 37.5°C", bold=True)
    add_paragraph(
        doc,
        "Fever adalah indikasi adanya peningkatan suhu tubuh yang bisa berkaitan dengan infeksi, inflamasi, atau kondisi medis lain yang perlu diperhatikan.",
        align=WD_ALIGN_PARAGRAPH.JUSTIFY,
    )
    add_bullet(doc, "Indikasi infeksi atau demam.")
    add_bullet(doc, "Sistem membuat alert dan push notification.")
    add_bullet(doc, "Flutter mengirim command BLE untuk menyalakan buzzer pada ESP32.")

    add_heading(doc, "9. Mekanisme Notifikasi", 1)
    add_mono_block(
        doc,
        [
            "Realtime Database",
            "      |",
            "      v",
            "Cloud Function Trigger",
            "      |",
            "      v",
            "FCM Notification",
            "      |",
            "      v",
            "Flutter Receives Notification",
            "      |",
            "      v",
            "Local Notification Displayed",
        ],
    )
    add_paragraph(
        doc,
        "Setelah Cloud Function mendeteksi kondisi abnormal, fungsi `_createNotification()` membuat dokumen notifikasi di Firestore, sedangkan `_sendPushNotification()` mengirim payload FCM ke perangkat pengguna. Di sisi Flutter, `lib/main.dart` menerima pesan foreground maupun background. Layanan `lib/core/services/notification_service.dart` kemudian menampilkan local notification agar pengguna memperoleh peringatan visual dan auditori.",
        align=WD_ALIGN_PARAGRAPH.JUSTIFY,
    )
    add_table(
        doc,
        ["File", "Peran pada Mekanisme Notifikasi"],
        [
            ("functions/src/index.ts", "Membuat notifikasi server-side, menyusun payload status dan command, lalu mengirim FCM."),
            ("lib/main.dart", "Mendaftarkan `FirebaseMessaging.onBackgroundMessage` dan `FirebaseMessaging.onMessage`, lalu menindaklanjuti pesan masuk."),
            ("lib/core/services/notification_service.dart", "Membuat channel notifikasi dan menampilkan alert lokal fever/hypothermia."),
            ("lib/presentation/blocs/notifications/notifications_cubit.dart", "Membaca stream notifikasi untuk ditampilkan pada tab notifikasi."),
        ],
        [2.1, 4.2],
    )

    add_heading(doc, "10. Mekanisme Buzzer", 1)
    add_paragraph(
        doc,
        "Cloud Function berada di server, sehingga tidak dapat mengakses buzzer ESP32 secara langsung melalui BLE. Oleh karena itu, arsitektur ThermoWatch menggunakan aplikasi Flutter sebagai jembatan eksekusi command. Dengan kata lain, server hanya mengirim sinyal logis melalui FCM, sedangkan Flutter menerjemahkan sinyal tersebut menjadi command BLE yang dikirim ke perangkat wearable.",
        align=WD_ALIGN_PARAGRAPH.JUSTIFY,
    )
    add_mono_block(
        doc,
        [
            "Cloud Function",
            "      |",
            "      v",
            "FCM Notification",
            "      |",
            "      v",
            "Flutter Receives Message",
            "      |",
            "      v",
            "Flutter Sends BLE Command",
            "      |",
            "      v",
            "BUZZER_ON / BUZZER_OFF",
            "      |",
            "      v",
            "ESP32 Receives Command",
            "      |",
            "      v",
            "Buzzer ON/OFF",
        ],
    )
    add_paragraph(
        doc,
        "Perintah `BUZZER_ON` dan `BUZZER_OFF` diproses oleh firmware `thermowatch.ino` pada callback karakteristik command. Di sisi Flutter, `BleCubit` mengirim command tersebut lewat `BleRepositoryImpl.sendCommand()`. Selain jalur local alert ketika suhu live diterima, `main.dart` juga menangani pesan FCM background/foreground dan mencoba mengirim command ke perangkat preferensi pengguna.",
        align=WD_ALIGN_PARAGRAPH.JUSTIFY,
    )
    add_table(
        doc,
        ["Artefak", "Tanggung Jawab"],
        [
            ("lib/data/repositories/ble_repository_impl.dart", "Menemukan write characteristic command dan menulis string command ke ESP32."),
            ("lib/presentation/blocs/ble/ble_cubit.dart", "Mengaktifkan buzzer lokal saat suhu abnormal live terdeteksi dan mematikan kembali setelah cooldown."),
            ("lib/main.dart", "Menangani push notification untuk mengirim command buzzer saat app menerima pesan FCM."),
            ("firmware/thermowatch_esp32_c3/thermowatch.ino", "Menerima string command pada characteristic `COMMAND_CHAR_UUID` dan mengubah status buzzer fisik."),
        ],
        [2.15, 4.15],
    )

    add_heading(doc, "11. Background Monitoring", 1)
    add_paragraph(
        doc,
        "Android secara agresif dapat menghentikan proses aplikasi di latar belakang untuk menghemat baterai. Karena ThermoWatch harus tetap memantau BLE dan menerima peringatan, aplikasi menggunakan Foreground Service melalui `flutter_foreground_task`. Implementasi ini terdapat pada `lib/core/services/background_service.dart`.",
        align=WD_ALIGN_PARAGRAPH.JUSTIFY,
    )
    add_bullet(doc, "Mengapa diperlukan: agar koneksi BLE dan monitoring kontinu tidak segera dihentikan ketika aplikasi diminimalkan.")
    add_bullet(doc, "Cara kerja: service menampilkan notifikasi persisten, mengaktifkan wake lock, dan menjaga proses monitoring tetap aktif.")
    add_bullet(doc, "Keuntungan: monitoring lebih stabil, auto-run setelah boot, dan respons notifikasi lebih baik.")
    add_bullet(doc, "Dampak baterai: konsumsi daya meningkat karena BLE dan foreground service aktif terus-menerus.")
    add_paragraph(
        doc,
        "Selain foreground service, proyek juga memuat integrasi WorkManager untuk task sinkron periodik. Namun, karena BLE membutuhkan koneksi yang lebih real-time, WorkManager tidak menjadi mekanisme utama untuk membaca suhu. File `background_service.dart` adalah referensi utama, sedangkan kontrol preferensi pengguna berada di `SettingsCubit` dan sebagian antarmukanya sudah disiapkan pada `ProfileTab`.",
        align=WD_ALIGN_PARAGRAPH.JUSTIFY,
    )

    add_heading(doc, "12. Keamanan Sistem", 1)
    add_paragraph(
        doc,
        "Keamanan pada ThermoWatch disusun berlapis, meliputi otentikasi pengguna, validasi suhu, aturan akses Firestore, isolasi command server-side, dan pengelolaan token notifikasi. Tujuannya adalah memastikan data suhu bersifat privat, tidak dapat diakses silang oleh pengguna lain, serta tidak dapat dimanipulasi secara tidak sah.",
        align=WD_ALIGN_PARAGRAPH.JUSTIFY,
    )
    sec_rows = [
        ("Firebase Authentication", "Setiap pengguna harus login dengan email/password sehingga setiap data suhu terikat pada `uid` spesifik."),
        ("Firebase Rules", "Aturan pada `firestore.rules` memastikan user hanya dapat membaca atau menghapus data miliknya sendiri."),
        ("BLE Communication", "BLE dipakai sebagai kanal lokal antara device dan ponsel; command buzzer hanya dapat dikirim setelah koneksi perangkat berhasil dibuat."),
        ("FCM Token Management", "Token FCM disimpan pada dokumen user oleh `AuthCubit` agar Cloud Functions dapat mengirim push ke perangkat yang benar."),
        ("Cloud Function Validation", "Cloud Functions memvalidasi range suhu dan melakukan klasifikasi server-side agar threshold tidak bisa diubah secara lokal."),
        ("RTDB + Firestore separation", "RTDB dipakai sebagai ingress data mentah, sedangkan Firestore menampung riwayat dan notifikasi yang lebih terstruktur."),
    ]
    add_table(doc, ["Lapisan Keamanan", "Penjelasan"], sec_rows, [2.0, 4.3])

    add_heading(doc, "13. Ringkasan Alur Sistem", 1)
    add_paragraph(
        doc,
        "Secara menyeluruh, ThermoWatch bekerja sebagai rantai proses terintegrasi dari sensor, edge device, aplikasi mobile, hingga backend cloud. Alur teknis lengkapnya dapat diringkas sebagai berikut.",
        align=WD_ALIGN_PARAGRAPH.JUSTIFY,
    )
    add_mono_block(
        doc,
        [
            "Sensor membaca suhu",
            "        |",
            "        v",
            "ESP32 mengirim BLE",
            "        |",
            "        v",
            "Flutter menerima data",
            "        |",
            "        v",
            "Data ditampilkan pada UI",
            "        |",
            "        v",
            "Data disimpan ke Firebase Realtime Database",
            "        |",
            "        v",
            "Cloud Function melakukan klasifikasi",
            "        |",
            "        v",
            "FCM dikirim ke perangkat",
            "        |",
            "        v",
            "Flutter menerima notifikasi",
            "        |",
            "        v",
            "Flutter mengirim command BLE",
            "        |",
            "        v",
            "Buzzer menyala",
        ],
    )
    add_paragraph(
        doc,
        "Urutan tersebut menunjukkan bahwa ThermoWatch bukan hanya aplikasi monitoring pasif, melainkan sebuah sistem siber-fisik yang menggabungkan sensing, networking, cloud processing, push messaging, dan actuation. ESP32 bertugas sebagai edge node, Flutter sebagai gateway dan antarmuka pengguna, sedangkan Firebase menyediakan lapisan identitas, penyimpanan, klasifikasi, serta notifikasi. Dengan desain ini, ThermoWatch dapat dijadikan contoh implementasi akademik untuk sistem wearable IoT kesehatan berbasis BLE dan cloud.",
        align=WD_ALIGN_PARAGRAPH.JUSTIFY,
    )
    add_heading(doc, "Lampiran Referensi File Proyek", 1)
    add_table(
        doc,
        ["Kelompok File", "Lokasi Penting"],
        [
            ("Entry point Flutter", "lib/main.dart"),
            ("Dependency Injection", "lib/core/di/injection_container.dart"),
            ("BLE repository", "lib/data/repositories/ble_repository_impl.dart"),
            ("Temperature repository", "lib/data/repositories/temperature_repository_impl.dart"),
            ("BLE state management", "lib/presentation/blocs/ble/ble_cubit.dart"),
            ("History state management", "lib/presentation/blocs/history/history_cubit.dart"),
            ("Foreground/background service", "lib/core/services/background_service.dart"),
            ("Notification service", "lib/core/services/notification_service.dart"),
            ("Firebase rules", "firestore.rules dan database.rules.json"),
            ("Cloud Functions", "functions/src/index.ts"),
            ("Firmware ESP32", "firmware/thermowatch_esp32_c3/thermowatch.ino"),
            ("Android permission", "android/app/src/main/AndroidManifest.xml"),
        ],
        [2.0, 4.3],
    )
    return doc


if __name__ == "__main__":
    document = build_document()
    document.save(OUTFILE)
    print(OUTFILE)
