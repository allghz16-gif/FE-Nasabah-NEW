# RESIK Nasabah (Flutter)

Aplikasi nasabah RESIK terhubung ke RESIK Backend di `http://localhost:5000/api`
untuk web dan `http://127.0.0.1:5000/api` untuk Android dengan port forwarding
ADB. Nilai URL bisa diubah dengan `--dart-define=API_BASE_URL=http://<host>:5000/api`.

Jalankan backend, migrasikan database, dan isi data demo lebih dulu. Kemudian
jalankan preview Flutter Web:

```bash
flutter run -d web-server --web-hostname 0.0.0.0 --web-port 8080
```

Untuk Android yang terhubung via USB, teruskan port backend ke perangkat sebelum
menjalankan aplikasi:

```bash
adb reverse tcp:5000 tcp:5000
flutter run
```

Tanpa port forwarding, atur `API_BASE_URL` ke alamat backend yang bisa dijangkau
perangkat. Android emulator biasanya memakai `http://10.0.2.2:5000/api`.

Login demo nasabah dibuat oleh `backend/src/db/seed.js`.

Dashboard nasabah memakai `GET /api/nasabah/dashboard/saya` untuk mengambil
ringkasan akun, setoran bulanan, aktivitas, harga material, notifikasi, dan
titik setor dari backend.

Alur lupa password mengirim OTP ke email nasabah melalui konfigurasi SMTP.
Lihat `backend/README.md` untuk environment SMTP dan migrasi tabel OTP.
# RESIK-Lingkungan-Bank-Sampah-Digital
