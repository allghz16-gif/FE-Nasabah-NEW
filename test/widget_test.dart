import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nasabah_resik/main.dart';
import 'package:nasabah_resik/services/api_service.dart';

void main() {
  test('Alamat server dinormalisasi dan menolak skema yang tidak aman', () {
    expect(
      ApiService.normalizeBaseUrl('192.168.1.25:5000'),
      'http://192.168.1.25:5000/api',
    );
    expect(
      ApiService.normalizeBaseUrl('https://resik.example.com/api/'),
      'https://resik.example.com/api',
    );
    expect(
      () => ApiService.normalizeBaseUrl('ftp://192.168.1.25:5000'),
      throwsFormatException,
    );
  });

  test('URL foto relatif diarahkan ke endpoint uploads backend', () {
    expect(
      ApiService.profilePhotoUrl('foto-nasabah/profil.jpg'),
      endsWith('/uploads/foto-nasabah/profil.jpg'),
    );
    expect(
      ApiService.profilePhotoUrl('/uploads/foto-nasabah/profil.jpg'),
      endsWith('/uploads/foto-nasabah/profil.jpg'),
    );
    expect(ApiService.profilePhotoUrl(null), isNull);
  });

  testWidgets('Alamat backend bisa disimpan dari layar login', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await ApiService.resetBaseUrl();
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('login-server-settings')));
    await tester.tap(find.byKey(const Key('login-server-settings')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('api-base-url-field')),
      '192.168.1.25:5000',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(ApiService.baseUrl, 'http://192.168.1.25:5000/api');
    expect(
      prefs.getString('resik_api_base_url'),
      'http://192.168.1.25:5000/api',
    );
  });

  testWidgets('Layar login tampil', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Selamat Datang'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Lupa Password?'), findsOneWidget);
    expect(find.text('Lanjut dengan Google'), findsOneWidget);
  });

  testWidgets('Ikon daun membuka chatbot dan tombol kembali menutupnya', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: MainShell()));
    await tester.pump();

    await tester.tap(find.byKey(const Key('dashboard-chatbot-button')));
    await tester.pump();
    expect(find.text('Asisten DaurUang'), findsOneWidget);
    expect(find.text('Harga sampah hari ini?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('chatbot-back-button')));
    await tester.pump();
    expect(find.byKey(const Key('dashboard-chatbot-button')), findsOneWidget);
  });

  testWidgets('Ikon daun membuka AI dari Tukar, Setor, dan Riwayat', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(500, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: MainShell()));
    await tester.pump();

    expect(find.text('AI'), findsNothing);

    Future<void> openChatFrom(int tab, Key button) async {
      await tester.tap(find.byKey(Key('main-nav-tab-$tab')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(button), findsOneWidget);
      expect(find.text('Chat AI'), findsOneWidget);
      await tester.tap(find.byKey(button));
      await tester.pump();

      expect(find.text('Asisten DaurUang'), findsOneWidget);
      await tester.tap(find.byKey(const Key('chatbot-back-button')));
      await tester.pump();
    }

    await openChatFrom(1, const Key('tukar-chatbot-button'));
    await openChatFrom(2, const Key('setor-chatbot-button'));
    await openChatFrom(3, const Key('history-chatbot-button'));

    await tester.tap(find.byKey(const Key('main-nav-tab-0')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('dashboard-notifications-button')));
    await tester.pump();
    expect(
      find.byKey(const Key('notifications-chatbot-button')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('notifications-chatbot-button')));
    await tester.pump();
    expect(find.text('Asisten DaurUang'), findsOneWidget);
  });

  testWidgets('Beranda memakai profil dan jumlah notifikasi dari server', (
    WidgetTester tester,
  ) async {
    final launchedUrls = <Uri>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomePage(
            launchExternalUrl: (uri) async {
              launchedUrls.add(uri);
              return true;
            },
            loadDashboard: () async => {
              'data': {
                'profile': {
                  'nama': 'Aldo',
                  'foto': 'foto-nasabah/profil.jpg',
                  'saldo': 12500,
                  'total_setoran': 2.5,
                },
                'summary': <String, dynamic>{'notifikasi_belum_dibaca': 3},
                'monthly_deposits': <dynamic>[],
                'recent_deposits': <dynamic>[],
                'recent_transactions': <dynamic>[],
                'prices': <dynamic>[],
                'drop_points': <Map<String, dynamic>>[
                  {
                    'nama': 'Universitas Brawijaya',
                    'alamat': 'Jl. Veteran No. 1, Ketawanggede, Kota Malang',
                    'maps_url': 'https://maps.app.goo.gl/example',
                    'latitude': -7.952465,
                    'longitude': 112.613677,
                    'jam_buka': '08:00:00',
                    'jam_tutup': '16:00:00',
                    'status': 'buka',
                  },
                  {
                    'nama': 'Titik Setor Tambahan',
                    'alamat': 'Jl. Contoh, Kota Malang',
                    'maps_url': null,
                    'latitude': null,
                    'longitude': null,
                    'jam_buka': null,
                    'jam_tutup': null,
                    'status': 'tutup',
                  },
                ],
              },
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('dashboard-unread-notifications-count')),
      findsOneWidget,
    );
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Universitas Brawijaya'), findsOneWidget);
    expect(find.text('Titik Setor Tambahan'), findsOneWidget);
    expect(find.text('Buka di Google Maps'), findsOneWidget);
    expect(find.text('Lihat rute'), findsOneWidget);

    final routePreview = find.byKey(const Key('dashboard-drop-point-route'));
    await tester.ensureVisible(routePreview);
    await tester.pumpAndSettle();
    await tester.tap(routePreview);
    await tester.pumpAndSettle();
    expect(launchedUrls.single.path, '/maps/dir/');
    expect(
      launchedUrls.single.queryParameters['destination'],
      '-7.952465,112.613677',
    );

    final openMapsButton = find.byKey(
      const Key('active-drop-point-open-map-0'),
    );
    await tester.ensureVisible(openMapsButton);
    await tester.pumpAndSettle();
    await tester.tap(openMapsButton);
    await tester.pumpAndSettle();
    expect(launchedUrls.last.host, 'maps.app.goo.gl');

    final image = tester.widget<Image>(
      find.byKey(const Key('dashboard-profile-photo-image')),
    );
    expect(image.image, isA<NetworkImage>());
    expect(
      (image.image as NetworkImage).url,
      endsWith('/uploads/foto-nasabah/profil.jpg'),
    );
  });

  testWidgets('Avatar dashboard membuka tab Profil', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: MainShell()));
    await tester.pump();

    await tester.tap(find.byKey(const Key('dashboard-profile-button')));
    await tester.pump();

    expect(find.byKey(const Key('nasabah-profile-tab')), findsOneWidget);
  });

  testWidgets(
    'Ringkasan riwayat menampilkan saldo penuh, bukan pembulatan ribuan',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RiwayatPage(
              loadDeposits: () async => {
                'data': [
                  {
                    'status': 'berhasil',
                    'jenis': 'Minyak Jelantah',
                    'total_saldo': 12500,
                    'berat_kg': 2.5,
                    'tanggal': DateTime.now().toIso8601String(),
                  },
                ],
              },
              loadTransactions: () async => {'data': <dynamic>[]},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Rp 12.500'), findsOneWidget);
      expect(find.text('Rp 12k'), findsNothing);
    },
  );

  testWidgets('Riwayat setoran membuka rincian jenis dan berat sampah', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    int? requestedDepositId;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RiwayatPage(
            loadDeposits: () async => {
              'data': [
                {
                  'id': 42,
                  'status': 'berhasil',
                  'jenis': 'Minyak Jelantah, Plastik PET',
                  'total_saldo': 14500,
                  'berat_kg': 3.5,
                  'tanggal': '2026-11-24T12:00:00.000Z',
                },
              ],
            },
            loadTransactions: () async => {'data': <dynamic>[]},
            loadDepositDetail: (id) async {
              requestedDepositId = id;
              return {
                'data': {
                  'id': id,
                  'kode': 'STR-0042',
                  'status': 'berhasil',
                  'total_berat': 3.5,
                  'total_nilai': 14500,
                  'total_poin': 500,
                  'created_at': '2026-11-24T12:00:00.000Z',
                  'items': [
                    {
                      'jenis': 'Minyak Jelantah',
                      'berat': 2.5,
                      'harga_per_kg': 5000,
                      'subtotal': 12500,
                      'poin': 400,
                    },
                    {
                      'jenis': 'Plastik PET',
                      'berat': 1,
                      'harga_per_kg': 2000,
                      'subtotal': 2000,
                      'poin': 100,
                    },
                  ],
                },
              };
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final depositCard = find.byKey(const Key('history-deposit-card-42'));
    await tester.ensureVisible(depositCard);
    await tester.pumpAndSettle();
    await tester.tap(depositCard);
    await tester.pumpAndSettle();

    expect(requestedDepositId, 42);
    expect(find.text('Detail Setoran'), findsOneWidget);
    expect(find.text('Minyak Jelantah'), findsOneWidget);
    expect(find.text('Plastik PET'), findsOneWidget);
    expect(find.text('2.5 kg'), findsOneWidget);
    expect(find.text('1 kg'), findsOneWidget);
  });

  testWidgets('Kartu kategori sampah bisa dipilih di seluruh area', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SetorPage(
            loadWasteTypes: () async => {
              'data': [
                {'id': 1, 'nama': 'Kardus', 'harga_per_kg': 1500},
                {'id': 2, 'nama': 'Minyak Jelantah', 'harga_per_kg': 5000},
                {'id': 3, 'nama': 'Plastik PET', 'harga_per_kg': 2000},
              ],
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('1 JENIS'), findsOneWidget);

    final plasticTile = find.byKey(const Key('setor-waste-category-2'));
    await tester.ensureVisible(plasticTile);
    await tester.pumpAndSettle();
    final tileRect = tester.getRect(plasticTile);
    await tester.tapAt(Offset(tileRect.right - 8, tileRect.bottom - 8));
    await tester.pumpAndSettle();

    expect(find.text('2 JENIS'), findsOneWidget);
  });

  testWidgets('Chatbot tidak menampilkan saran jadwal penjemputan', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ChatPage())),
    );
    await tester.pump();

    expect(find.text('Jadwal penjemputan?'), findsNothing);
    expect(find.text('Cara tarik saldo?'), findsOneWidget);
  });

  testWidgets('Chatbot mengirim pesan dan memberi jawaban sesuai topik', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ChatPage())),
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('chatbot-suggestion-1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Cara setor sampah?'), findsNWidgets(2));
    expect(
      find.textContaining('Pisahkan dan bersihkan sampah'),
      findsOneWidget,
    );
    expect(find.text('Jadwal penjemputan?'), findsNothing);
  });

  testWidgets('Login memulihkan pilihan Ingat saya dan nomor akun tersimpan', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'resik_remember_me': true,
      'resik_remembered_login': '081234567890',
    });

    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await tester.pumpAndSettle();

    expect(tester.widget<Checkbox>(find.byType(Checkbox).first).value, isTrue);
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller!.text,
      '081234567890',
    );
  });

  testWidgets(
    'Ingat saya langsung menyimpan akun dan tidak mengingat password',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'dhika@example.com');
      await tester.pumpAndSettle();

      var prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('resik_remember_me'), isTrue);
      expect(prefs.getString('resik_remembered_login'), 'dhika@example.com');
      expect(prefs.getString('resik_password'), isNull);

      await ApiService.saveToken('test-session-token');
      await ApiService.logout();
      prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('resik_token'), isNull);
      expect(prefs.getBool('resik_remember_me'), isTrue);
      expect(prefs.getString('resik_remembered_login'), 'dhika@example.com');

      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();
      prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('resik_remember_me'), isFalse);
      expect(prefs.getString('resik_remembered_login'), isNull);
    },
  );

  testWidgets('Login menampilkan popup saat kredensial belum diisi', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Data belum lengkap'), findsOneWidget);
    expect(
      find.text('Masukkan nomor telepon atau email dan password untuk masuk.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Mengerti'));
    await tester.pumpAndSettle();
    expect(find.text('Data belum lengkap'), findsNothing);
  });

  testWidgets('Lupa password membuka form email dan memvalidasi email', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lupa Password?'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Masukkan email yang terhubung dengan akun RESIK untuk menerima kode verifikasi.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Kirim Kode'));
    await tester.pumpAndSettle();
    expect(find.text('Masukkan alamat email yang valid.'), findsOneWidget);
  });

  testWidgets('Lupa password dapat dibuka dari tab profil', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: MainShell()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lupa Password?'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Masukkan email yang terhubung dengan akun RESIK untuk menerima kode verifikasi.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Profil menampilkan data API dan popup kelola rekening', (
    WidgetTester tester,
  ) async {
    var profilePhotoUploaded = false;
    var profilePhotoLoaded = false;
    await tester.pumpWidget(
      MaterialApp(
        home: ProfilNasabahPage(
          loadProfile: () async => {
            'data': {
              'nama': 'Dhika Ahmad',
              'foto': 'foto-nasabah/profil.jpg',
              'telepon': '08123456789',
              'email': 'dhika@example.com',
              'nik': '1234567890123456',
              'jenis_tempat': 'Rumah Tangga',
              'alamat_lengkap': 'Jl. Sigura-gura',
              'rt': '005',
              'rw': '012',
              'kelurahan': 'Sigura-gura',
              'kecamatan': 'Lowokwaru',
              'kota': 'Malang',
              'latitude': '-7.95',
              'longitude': '112.61',
            },
          },
          loadPaymentMethods: () async => {'data': <dynamic>[]},
          loadProfilePhoto: () async {
            profilePhotoLoaded = true;
            return Uint8List.fromList([1, 2, 3]);
          },
          pickProfilePhoto: () async => Uint8List.fromList([1, 2, 3]),
          uploadProfilePhoto: (_) async {
            profilePhotoUploaded = true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(profilePhotoLoaded, isTrue);
    expect(find.text('Dhika Ahmad'), findsNWidgets(2));
    expect(find.text('Member Gold'), findsOneWidget);
    await tester.tap(find.byKey(const Key('profile-photo-button')));
    await tester.pumpAndSettle();
    expect(profilePhotoUploaded, isTrue);
    expect(find.byKey(const Key('profile-photo-image')), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -1600));
    await tester.pumpAndSettle();
    expect(find.text('PINPOINT LOKASI'), findsNothing);
    expect(
      find.text(
        'Belum ada metode pencairan. Tambahkan rekening atau e-wallet.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Tambah Metode Pencairan'));
    await tester.pumpAndSettle();
    expect(find.text('Tambah Rekening Pencairan'), findsOneWidget);
    expect(find.text('Nomor Akun / Nomor Rekening'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Keluar dari Akun'));
    await tester.tap(find.text('Keluar dari Akun'));
    await tester.pumpAndSettle();
    expect(find.text('Yakin mau keluar?'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('Yakin mau keluar?'), findsNothing);
  });

  testWidgets('Rekening dapat dihapus dan metode utama otomatis beralih', (
    WidgetTester tester,
  ) async {
    var paymentMethods = <Map<String, dynamic>>[
      {
        'id': 1,
        'metode': 'GoPay',
        'nama_pemilik': 'Ayu',
        'nomor_rekening': '081234567890',
        'utama': true,
      },
      {
        'id': 2,
        'metode': 'DANA',
        'nama_pemilik': 'Ayu',
        'nomor_rekening': '082345678901',
        'utama': false,
      },
    ];
    int? deletedMethodId;
    await tester.pumpWidget(
      MaterialApp(
        home: ProfilNasabahPage(
          loadProfile: () async => {
            'data': {'nama': 'Ayu'},
          },
          loadPaymentMethods: () async => {'data': paymentMethods},
          deletePaymentMethod: (id) async {
            deletedMethodId = id;
            paymentMethods = paymentMethods
                .where((method) => method['id'] != id)
                .toList();
            if (id == 1 && paymentMethods.isNotEmpty) {
              paymentMethods.first['utama'] = true;
            }
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -1600));
    await tester.pumpAndSettle();
    final deleteButton = find.byKey(const Key('payment-method-delete-1'));
    await tester.ensureVisible(deleteButton);
    await tester.pumpAndSettle();
    await tester.tap(deleteButton);
    await tester.pumpAndSettle();
    expect(find.text('Hapus rekening/e-wallet?'), findsOneWidget);
    expect(find.textContaining('otomatis menjadi utama'), findsOneWidget);

    await tester.tap(find.byKey(const Key('payment-method-delete-confirm')));
    await tester.pumpAndSettle();

    expect(deletedMethodId, 1);
    expect(find.text('DANA'), findsOneWidget);
    expect(find.text('METODE UTAMA'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Gagal tambah rekening tampil inline tanpa crash dialog', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ProfilNasabahPage(
          loadProfile: () async => {
            'data': {'nama': 'Dhika Ahmad'},
          },
          loadPaymentMethods: () async => {'data': <dynamic>[]},
          addPaymentMethod:
              ({
                required String metode,
                required String namaPemilik,
                required String nomorRekening,
              }) async {
                throw ApiException('Metode pencairan sudah ada', 409);
              },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -1600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah Metode Pencairan'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, '081234567890');
    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();

    expect(find.text('Metode pencairan sudah ada'), findsOneWidget);
    expect(find.text('Tambah Rekening Pencairan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tambah rekening sukses menutup dialog dan memuat ulang daftar', (
    WidgetTester tester,
  ) async {
    var methodAdded = false;
    await tester.pumpWidget(
      MaterialApp(
        home: ProfilNasabahPage(
          loadProfile: () async => {
            'data': {'nama': 'Dhika Ahmad'},
          },
          loadPaymentMethods: () async => {
            'data': methodAdded
                ? [
                    {
                      'id': 1,
                      'metode': 'GoPay',
                      'nama_pemilik': 'Dhika Ahmad',
                      'nomor_rekening': '081234567890',
                      'utama': true,
                    },
                  ]
                : <dynamic>[],
          },
          addPaymentMethod:
              ({
                required String metode,
                required String namaPemilik,
                required String nomorRekening,
              }) async {
                methodAdded = true;
              },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -1600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah Metode Pencairan'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, '081234567890');
    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();

    expect(find.text('Tambah Rekening Pencairan'), findsNothing);
    expect(find.text('GoPay'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Profil menampilkan pilihan metode pencairan lain', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(
        home: ProfilNasabahPage(
          loadProfile: () async => {
            'data': {'nama': 'Dhika Ahmad'},
          },
          loadPaymentMethods: () async => {
            'data': [
              {
                'id': 1,
                'metode': 'GoPay',
                'nomor_rekening': '081234567890',
                'nama_pemilik': 'Dhika Ahmad',
                'utama': true,
              },
              {
                'id': 2,
                'metode': 'DANA',
                'nomor_rekening': '082345678901',
                'nama_pemilik': 'Dhika Ahmad',
                'utama': false,
              },
            ],
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -1200));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('GANTI METODE'));
    await tester.tap(find.text('GANTI METODE'));
    await tester.pumpAndSettle();

    expect(find.text('Ganti Metode Utama'), findsOneWidget);
    expect(find.text('DANA'), findsNWidgets(2));
    expect(find.text('•••• 8901'), findsOneWidget);
  });

  testWidgets('Registrasi menolak nomor tidak valid lalu lanjut ke password', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: RegisterStep1()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'Siti Aminah');
    await tester.enterText(find.byType(TextField).at(1), '123');
    await tester.ensureVisible(find.text('Lanjut'));
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();

    expect(find.text('Nomor belum valid'), findsOneWidget);
    await tester.tap(find.text('Mengerti'));
    await tester.pumpAndSettle();
    expect(find.text('Daftar Akun'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(1), '+62 812 3456 7890');
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();

    expect(find.text('Satu langkah lagi!'), findsOneWidget);
  });

  testWidgets(
    'Sesi tanpa pilihan ingat saya tidak dipertahankan saat dibuka ulang',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      await ApiService.saveToken('test-session-token');
      await ApiService.saveRememberMe(false);

      await tester.pumpWidget(const MaterialApp(home: SessionGate()));
      await tester.pumpAndSettle();

      expect(find.text('Selamat Datang'), findsOneWidget);
      expect(await ApiService.isLoggedIn(), isFalse);
    },
  );

  testWidgets('Tab setor menampilkan fallback jika API tidak tersedia', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: MainShell()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Setor'));
    await tester.pumpAndSettle();

    expect(find.text('Data jenis sampah belum tersedia.'), findsOneWidget);
  });

  testWidgets('Tab tukar tetap tampil tanpa riwayat penarikan', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: MainShell()));
    await tester.pump();

    await tester.tap(find.text('Tukar'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Belum ada riwayat penarikan'), findsOneWidget);
  });

  testWidgets('Tukar meminta nomor tujuan lalu memberi popup saldo kurang', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: MainShell()));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Tukar'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    await tester.ensureVisible(find.text('Tukar Sekarang'));
    await tester.tap(find.text('Tukar Sekarang'));
    await tester.pumpAndSettle();
    expect(find.text('Masukkan nomor tujuan'), findsOneWidget);

    await tester.tap(find.text('Lanjutkan'));
    await tester.pumpAndSettle();
    expect(find.text('Nomor tujuan wajib diisi.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('exchange-destination-dialog-field')),
      '081234567890',
    );
    await tester.tap(find.text('Lanjutkan'));
    await tester.pumpAndSettle();

    expect(find.text('Saldo tidak cukup'), findsOneWidget);
    expect(find.textContaining('Saldo tersedia'), findsOneWidget);
    expect(find.text('Ubah nominal'), findsOneWidget);
  });
}
