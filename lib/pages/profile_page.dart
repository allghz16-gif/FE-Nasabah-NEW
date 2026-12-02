part of '../main.dart';

class ProfilNasabahPage extends StatefulWidget {
  final Future<Map<String, dynamic>> Function()? loadProfile;
  final Future<Map<String, dynamic>> Function()? loadPaymentMethods;
  final Future<void> Function({
    required String metode,
    required String namaPemilik,
    required String nomorRekening,
  })?
  addPaymentMethod;
  final Future<void> Function(int id)? deletePaymentMethod;
  final Future<Uint8List?> Function()? pickProfilePhoto;
  final Future<Uint8List?> Function()? loadProfilePhoto;
  final Future<void> Function(Uint8List photo)? uploadProfilePhoto;
  final VoidCallback? onBack;
  final VoidCallback? onChat;

  const ProfilNasabahPage({
    super.key,
    this.loadProfile,
    this.loadPaymentMethods,
    this.addPaymentMethod,
    this.deletePaymentMethod,
    this.pickProfilePhoto,
    this.loadProfilePhoto,
    this.uploadProfilePhoto,
    this.onBack,
    this.onChat,
  });

  @override
  State<ProfilNasabahPage> createState() => _ProfilNasabahPageState();
}

class _AddPaymentMethodDialog extends StatefulWidget {
  final String initialName;
  final Future<void> Function({
    required String metode,
    required String namaPemilik,
    required String nomorRekening,
  })
  onSave;

  const _AddPaymentMethodDialog({
    required this.initialName,
    required this.onSave,
  });

  @override
  State<_AddPaymentMethodDialog> createState() =>
      _AddPaymentMethodDialogState();
}

class _AddPaymentMethodDialogState extends State<_AddPaymentMethodDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _ownerController;
  final _numberController = TextEditingController();
  String _method = 'GoPay';
  bool _submitting = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _ownerController = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _ownerController.dispose();
    _numberController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _submitError = null;
    });

    try {
      await widget.onSave(
        metode: _method,
        namaPemilik: _ownerController.text.trim(),
        nomorRekening: _numberController.text.trim(),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitError = error is ApiException ? error.message : '$error';
      });
    }
  }

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Colors.transparent,
    child: Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.dark, width: 1.5),
        boxShadow: const [
          BoxShadow(color: AppColors.dark, offset: Offset(0, 5)),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: AppColors.orange,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Tambah Rekening Pencairan',
                    style: display(size: 18),
                  ),
                ),
                IconButton(
                  onPressed: _submitting
                      ? null
                      : () => Navigator.pop(context, false),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _method,
              decoration: const InputDecoration(labelText: 'Metode Pencairan'),
              items:
                  const [
                    'GoPay',
                    'DANA',
                    'OVO',
                    'ShopeePay',
                    'BCA',
                    'BRI',
                    'BNI',
                    'Mandiri',
                  ].map((item) {
                    return DropdownMenuItem(value: item, child: Text(item));
                  }).toList(),
              onChanged: (value) => setState(() => _method = value ?? _method),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _ownerController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nama Pemilik'),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Nama pemilik wajib diisi'
                  : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _numberController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Nomor Akun / Nomor Rekening',
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Nomor akun wajib diisi'
                  : null,
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.orange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Tambah'),
              ),
            ),
            if (_submitError != null) ...[
              const SizedBox(height: 10),
              Container(
                key: const Key('payment-method-submit-error'),
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEFE8),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _submitError!,
                  style: const TextStyle(
                    color: Color(0xFFB3261E),
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class _ProfilNasabahPageState extends State<ProfilNasabahPage> {
  final Map<String, TextEditingController> _fields = {
    for (final key in [
      'nama',
      'telepon',
      'email',
      'nik',
      'alamatLengkap',
      'rt',
      'rw',
      'kelurahan',
      'kecamatan',
      'kota',
    ])
      key: TextEditingController(),
  };
  List<Map<String, dynamic>> _paymentMethods = [];
  final Set<int> _deletingPaymentMethodIds = {};
  String _jenisTempat = 'Rumah Tangga';
  bool _loading = true;
  bool _saving = false;
  String? _error;
  Uint8List? _profilePhoto;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final responses = await Future.wait([
        widget.loadProfile?.call() ?? ApiService.getProfilSaya(),
        widget.loadPaymentMethods?.call() ??
            ApiService.getMetodePencairanSaya(),
      ]);
      final data = responses[0]['data'];
      final paymentRows = responses[1]['data'];
      if (data is! Map<String, dynamic> || paymentRows is! List<dynamic>) {
        throw const FormatException('Data profil tidak valid.');
      }
      final values = <String, String>{
        'nama': '${data['nama'] ?? ''}',
        'telepon': '${data['telepon'] ?? ''}',
        'email': '${data['email'] ?? ''}',
        'nik': '${data['nik'] ?? ''}',
        'alamatLengkap': '${data['alamat_lengkap'] ?? data['alamat'] ?? ''}',
        'rt': '${data['rt'] ?? ''}',
        'rw': '${data['rw'] ?? ''}',
        'kelurahan': '${data['kelurahan'] ?? ''}',
        'kecamatan': '${data['kecamatan'] ?? ''}',
        'kota': '${data['kota'] ?? ''}',
      };
      for (final entry in values.entries) {
        _fields[entry.key]!.text = entry.value == 'null' ? '' : entry.value;
      }
      final types = ['Rumah Tangga', 'Sekolah', 'Kantor', 'Usaha'];
      final savedType = '${data['jenis_tempat'] ?? types.first}';
      setState(() {
        _jenisTempat = types.contains(savedType) ? savedType : types.first;
        _paymentMethods = paymentRows
            .whereType<Map<String, dynamic>>()
            .toList();
        _loading = false;
      });
      unawaited(_loadProfilePhoto(data['foto']?.toString()));
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Gagal memuat profil dari server: $error';
      });
    }
  }

  Future<void> _loadProfilePhoto(String? photoPath) async {
    try {
      if (photoPath == null || photoPath.isEmpty) {
        if (mounted) setState(() => _profilePhoto = null);
        return;
      }
      final photo = widget.loadProfilePhoto != null
          ? await widget.loadProfilePhoto!()
          : await ApiService.getProfilePhoto(photoPath);
      if (mounted) setState(() => _profilePhoto = photo);
    } catch (error) {
      if (!mounted) return;
      await _showAuthPopup(
        context,
        title: 'Foto profil tidak dapat dimuat',
        message: 'Periksa penyimpanan foto profil dan coba lagi. $error',
        icon: Icons.broken_image_outlined,
      );
    }
  }

  Future<void> _changeProfilePhoto() async {
    try {
      final photo = widget.pickProfilePhoto != null
          ? await widget.pickProfilePhoto!()
          : await _pickProfilePhotoFromGallery();
      if (photo == null || !mounted) return;
      if (photo.lengthInBytes > 2 * 1024 * 1024) {
        await _showAuthPopup(
          context,
          title: 'Ukuran foto terlalu besar',
          message: 'Pilih foto dengan ukuran maksimal 2 MB.',
          icon: Icons.image_not_supported_outlined,
        );
        return;
      }
      if (widget.uploadProfilePhoto != null) {
        await widget.uploadProfilePhoto!(photo);
      } else {
        await ApiService.uploadProfilePhoto(photo);
      }
      if (!mounted) return;
      setState(() => _profilePhoto = photo);
    } catch (error) {
      if (!mounted) return;
      await _showAuthPopup(
        context,
        title: 'Foto profil gagal diperbarui',
        message: 'Coba pilih foto lain. $error',
        icon: Icons.error_outline_rounded,
      );
    }
  }

  Future<Uint8List?> _pickProfilePhotoFromGallery() async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 512,
      maxHeight: 512,
    );
    return image?.readAsBytes();
  }

  Future<void> _saveProfile() async {
    final name = _fields['nama']!.text.trim();
    if (name.isEmpty) {
      await _showAuthPopup(
        context,
        title: 'Nama wajib diisi',
        message: 'Masukkan nama lengkap sebelum menyimpan profil.',
        icon: Icons.person_outline_rounded,
      );
      return;
    }
    if (_fields['nik']!.text.trim().isNotEmpty &&
        !RegExp(r'^\d{16}$').hasMatch(_fields['nik']!.text.trim())) {
      await _showAuthPopup(
        context,
        title: 'NIK belum valid',
        message: 'NIK harus terdiri dari 16 digit angka.',
        icon: Icons.badge_outlined,
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await ApiService.updateProfil(
        nama: name,
        alamat: _fields['alamatLengkap']!.text.trim(),
        email: _fields['email']!.text.trim(),
        nik: _fields['nik']!.text.trim(),
        jenisTempat: _jenisTempat,
        alamatLengkap: _fields['alamatLengkap']!.text.trim(),
        rt: _fields['rt']!.text.trim(),
        rw: _fields['rw']!.text.trim(),
        kelurahan: _fields['kelurahan']!.text.trim(),
        kecamatan: _fields['kecamatan']!.text.trim(),
        kota: _fields['kota']!.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil diperbarui.')),
      );
    } catch (error) {
      if (!mounted) return;
      await _showAuthPopup(
        context,
        title: 'Profil belum tersimpan',
        message: error is ApiException ? error.message : '$error',
        icon: Icons.error_outline_rounded,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _addPaymentMethod() async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AddPaymentMethodDialog(
        initialName: _fields['nama']!.text.trim(),
        onSave:
            ({
              required String metode,
              required String namaPemilik,
              required String nomorRekening,
            }) {
              final saveMethod = widget.addPaymentMethod;
              if (saveMethod != null) {
                return saveMethod(
                  metode: metode,
                  namaPemilik: namaPemilik,
                  nomorRekening: nomorRekening,
                );
              }
              return ApiService.tambahMetodePencairan(
                metode: metode,
                namaPemilik: namaPemilik,
                nomorRekening: nomorRekening,
              );
            },
      ),
    );
    if (result == true && mounted) {
      try {
        await _reloadMethods();
      } catch (error) {
        if (!mounted) return;
        await _showAuthPopup(
          context,
          title: 'Metode belum dimuat',
          message: error is ApiException ? error.message : '$error',
          icon: Icons.error_outline_rounded,
        );
      }
    }
  }

  Future<void> _reloadMethods() async {
    final response =
        await widget.loadPaymentMethods?.call() ??
        await ApiService.getMetodePencairanSaya();
    final rows = response['data'];
    if (rows is! List<dynamic>) {
      throw const FormatException('Daftar rekening tidak valid.');
    }
    if (mounted) {
      setState(() {
        _paymentMethods = rows.whereType<Map<String, dynamic>>().toList();
      });
    }
  }

  Future<void> _makePrimary(Map<String, dynamic> method) async {
    final id = int.tryParse('${method['id']}');
    if (id == null) {
      await _showAuthPopup(
        context,
        title: 'Data rekening tidak valid',
        message: 'Tidak dapat mengubah rekening utama. Muat ulang halaman.',
        icon: Icons.error_outline_rounded,
      );
      return;
    }
    try {
      await ApiService.jadikanMetodePencairanUtama(id);
      await _reloadMethods();
    } catch (error) {
      if (!mounted) return;
      await _showAuthPopup(
        context,
        title: 'Metode belum berubah',
        message: error is ApiException ? error.message : '$error',
        icon: Icons.error_outline_rounded,
      );
    }
  }

  Future<void> _deletePaymentMethod(Map<String, dynamic> method) async {
    final id = int.tryParse('${method['id']}');
    if (id == null) {
      await _showAuthPopup(
        context,
        title: 'Data rekening tidak valid',
        message: 'Tidak dapat menghapus rekening. Muat ulang halaman.',
        icon: Icons.error_outline_rounded,
      );
      return;
    }

    final number = '${method['nomor_rekening'] ?? ''}';
    final maskedNumber = number.length > 4
        ? '•••• ${number.substring(number.length - 4)}'
        : number;
    final isPrimary = method['utama'] == 1 || method['utama'] == true;
    final promotesAlternative = isPrimary && _paymentMethods.length > 1;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Hapus rekening/e-wallet?', style: display(size: 20)),
        content: Text(
          'Hapus ${method['metode'] ?? 'metode pencairan'} $maskedNumber dari akun?'
          '${promotesAlternative ? '\nMetode lain akan otomatis menjadi utama.' : ''}'
          '\nRiwayat pencairan tetap tersimpan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('payment-method-delete-confirm'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deletingPaymentMethodIds.add(id));
    try {
      final deleteMethod = widget.deletePaymentMethod;
      if (deleteMethod != null) {
        await deleteMethod(id);
      } else {
        await ApiService.hapusMetodePencairan(id);
      }
      await _reloadMethods();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Rekening/e-wallet berhasil dihapus.')),
      );
    } catch (error) {
      if (!mounted) return;
      await _showAuthPopup(
        context,
        title: 'Rekening belum dihapus',
        message: error is ApiException ? error.message : '$error',
        icon: Icons.error_outline_rounded,
      );
    } finally {
      if (mounted) setState(() => _deletingPaymentMethodIds.remove(id));
    }
  }

  Future<void> _changePaymentMethod(Map<String, dynamic> currentMethod) async {
    final currentId = currentMethod['id'];
    final alternatives = _paymentMethods
        .where(
          (method) => currentId == null
              ? !identical(method, currentMethod)
              : method['id'] != currentId,
        )
        .toList();
    if (alternatives.isEmpty) {
      await _showAuthPopup(
        context,
        title: 'Belum ada metode lain',
        message: 'Tambahkan rekening atau e-wallet lain terlebih dahulu.',
        icon: Icons.account_balance_wallet_outlined,
      );
      return;
    }

    final selected = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Ganti Metode Utama', style: display(size: 20)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: alternatives.map((method) {
              final number = '${method['nomor_rekening'] ?? ''}';
              final maskedNumber = number.length > 4
                  ? '•••• ${number.substring(number.length - 4)}'
                  : number;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: AppColors.dark,
                ),
                title: Text('${method['metode'] ?? 'Metode pencairan'}'),
                subtitle: Text(maskedNumber),
                onTap: () => Navigator.pop(dialogContext, method),
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
        ],
      ),
    );
    if (selected != null && mounted) await _makePrimary(selected);
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(
          Icons.logout_rounded,
          color: AppColors.orange,
          size: 34,
        ),
        title: Text('Yakin mau keluar?', style: display(size: 21)),
        content: const Text(
          'Kamu akan keluar dari akun RESIK. Saldo dan riwayat setoran tetap aman, masuk lagi kapan saja.',
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.orange,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Ya, Keluar'),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ApiService.logoutNasabah();
      if (mounted) _goLogin(context);
    } catch (error) {
      if (!mounted) return;
      await _showAuthPopup(
        context,
        title: 'Sesi lokal dihapus',
        message: error is ApiException ? error.message : 'Akun telah dikeluarkan dari perangkat, tetapi server belum dapat mengakhiri sesi.',
        icon: Icons.info_outline_rounded,
        accent: AppColors.dark,
      );
      if (mounted) _goLogin(context);
    }
  }

  Widget _profileTopBar() => Row(
    children: [
      IconButton(
        tooltip: 'Kembali ke Beranda',
        onPressed: widget.onBack,
        style: IconButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: AppColors.dark,
          side: const BorderSide(color: AppColors.dark, width: 1.3),
          fixedSize: const Size(46, 46),
        ),
        icon: const Icon(Icons.arrow_back_rounded, size: 20),
      ),
      const SizedBox(width: 8),
      Expanded(child: Text('Profil', style: display(size: 22))),
      ChatbotHeaderButton(
        key: const Key('profile-chatbot-button'),
        onPressed: widget.onChat,
      ),
    ],
  );

  Widget _profileHeaderCard(String initial) {
    final name = _fields['nama']!.text.trim();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _line),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
      ),
      child: Row(
        children: [
          InkWell(
            key: const Key('profile-photo-button'),
            onTap: _changeProfilePhoto,
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 88,
              height: 88,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 82,
                    height: 82,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3EDD9),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.orange, width: 2.2),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: _profilePhoto == null
                          ? const Icon(
                              Icons.person_rounded,
                              size: 44,
                              color: AppColors.dark,
                            )
                          : Image.memory(
                              _profilePhoto!,
                              key: const Key('profile-photo-image'),
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.broken_image_outlined,
                                size: 30,
                                color: AppColors.dark,
                              ),
                            ),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: AppColors.orange,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(
                        Icons.photo_camera_rounded,
                        size: 13,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty ? initial : name,
                  key: const Key('profile-header-name'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: display(size: 20),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFBEBC8),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Member Gold',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF8A5A00),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        Container(
          width: 3,
          height: 20,
          decoration: BoxDecoration(
            color: AppColors.orange,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 7),
        Text(
          text.toUpperCase(),
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            letterSpacing: .4,
            color: AppColors.dark,
          ),
        ),
      ],
    ),
  );

  Widget _field(
    String key,
    String label, {
    bool readOnly = false,
    TextInputType? keyboardType,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 4),
          child: Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.muted,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        TextField(
          controller: _fields[key],
          readOnly: readOnly,
          keyboardType: keyboardType,
          style: const TextStyle(fontSize: 14, color: AppColors.dark),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: readOnly ? const Color(0xFFF5F3ED) : Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _line),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.orange),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _paymentCard(Map<String, dynamic> method) {
    final isPrimary = method['utama'] == 1 || method['utama'] == true;
    final methodId = int.tryParse('${method['id']}');
    final number = '${method['nomor_rekening'] ?? ''}';
    final masked = number.length > 4
        ? '${'•' * (number.length - 4)}${number.substring(number.length - 4)}'
        : number;
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.dark,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(color: Color(0x25000000), offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isPrimary ? 'METODE UTAMA' : 'METODE PENCAIRAN',
                  style: const TextStyle(
                    fontSize: 10,
                    color: Colors.white70,
                    letterSpacing: .5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Icon(
                isPrimary
                    ? Icons.check_circle_rounded
                    : Icons.account_balance_wallet_outlined,
                size: 15,
                color: AppColors.orange,
              ),
              if (methodId != null) ...[
                const SizedBox(width: 4),
                IconButton(
                  key: Key('payment-method-delete-$methodId'),
                  tooltip: 'Hapus rekening/e-wallet',
                  onPressed: _deletingPaymentMethodIds.contains(methodId)
                      ? null
                      : () => _deletePaymentMethod(method),
                  constraints: const BoxConstraints.tightFor(
                    width: 34,
                    height: 34,
                  ),
                  padding: EdgeInsets.zero,
                  icon: _deletingPaymentMethodIds.contains(methodId)
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(
                          Icons.delete_outline_rounded,
                          size: 20,
                          color: Colors.white,
                        ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${method['metode'] ?? ''}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'NOMOR AKUN',
            style: TextStyle(fontSize: 9, color: Colors.white70),
          ),
          Text(
            masked,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'NAMA PEMILIK',
                      style: TextStyle(fontSize: 9, color: Colors.white70),
                    ),
                    Text(
                      '${method['nama_pemilik'] ?? ''}',
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (isPrimary)
                TextButton(
                  onPressed: () => _changePaymentMethod(method),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.white24,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'GANTI METODE',
                    style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold),
                  ),
                )
              else
                TextButton(
                  onPressed: () => _makePrimary(method),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.white24,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'JADIKAN UTAMA',
                    style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.green),
      );
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, color: AppColors.orange),
              const SizedBox(height: 10),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _loadProfile,
                child: const Text('Coba lagi'),
              ),
              TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PasswordResetScreen(),
                  ),
                ),
                child: const Text('Lupa Password?'),
              ),
            ],
          ),
        ),
      );
    }
    final initial = _fields['nama']!.text.trim().isEmpty
        ? 'R'
        : _fields['nama']!.text.trim()[0].toUpperCase();
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: RefreshIndicator(
        onRefresh: _loadProfile,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          children: [
            _profileTopBar(),
            const SizedBox(height: 16),
            _profileHeaderCard(initial),
            const SizedBox(height: 18),
            _sectionLabel('DATA PRIBADI'),
            const SizedBox(height: 10),
            _field('nama', 'Nama Lengkap (Sesuai KTP)'),
            _field('telepon', 'Nomor HP / WhatsApp', readOnly: true),
            _field('nik', 'NIK (KTP)', keyboardType: TextInputType.number),
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(left: 2, bottom: 4),
                    child: Text(
                      'TIPE PENGGUNA',
                      style: TextStyle(
                        fontSize: 10,
                        color: AppColors.muted,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  DropdownButtonFormField<String>(
                    value: _jenisTempat,
                    decoration: InputDecoration(
                      isDense: true,
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: _line),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: _line),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.orange),
                      ),
                    ),
                    items: const ['Rumah Tangga', 'Sekolah', 'Kantor', 'Usaha']
                        .map((type) {
                          return DropdownMenuItem(
                            value: type,
                            child: Text(type),
                          );
                        })
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => _jenisTempat = value);
                    },
                  ),
                ],
              ),
            ),
            _sectionLabel('ALAMAT'),
            _field('alamatLengkap', 'Alamat Lengkap'),
            Row(
              children: [
                Expanded(child: _field('rt', 'RT')),
                const SizedBox(width: 8),
                Expanded(child: _field('rw', 'RW')),
              ],
            ),
            _field('kelurahan', 'Kelurahan / Desa'),
            _field('kecamatan', 'Kecamatan'),
            _field('kota', 'Kota / Kabupaten'),
            _sectionLabel('REKENING PENCAIRAN'),
            if (_paymentMethods.isEmpty)
              Container(
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 9),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _line),
                ),
                child: const Text(
                  'Belum ada metode pencairan. Tambahkan rekening atau e-wallet.',
                  style: TextStyle(fontSize: 11, color: AppColors.muted),
                ),
              )
            else
              ..._paymentMethods.map(_paymentCard),
            OutlinedButton.icon(
              onPressed: _addPaymentMethod,
              icon: const Icon(Icons.add_circle, color: AppColors.orange),
              label: const Text('Tambah Metode Pencairan'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.dark,
                side: const BorderSide(color: _line),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _saving ? null : _saveProfile,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.dark,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Simpan Perubahan'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _confirmLogout,
              icon: const Icon(Icons.logout_rounded, color: AppColors.orange),
              label: const Text('Keluar dari Akun'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.orange,
                side: const BorderSide(color: Color(0xFFFFD8D2)),
                backgroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 17),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PasswordResetScreen()),
              ),
              child: const Text('Lupa Password?'),
            ),
          ],
        ),
      ),
    );
  }
}
