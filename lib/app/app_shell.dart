part of '../main.dart';

class ResikApp extends StatelessWidget {
  const ResikApp({super.key});

  // google_fonts v9 punya tipe TextTheme sendiri, jadi font dipasang
  // per-style ke TextTheme bawaan Flutter.
  TextTheme _spaceGrotesk(TextTheme t) {
    TextStyle? f(TextStyle? s) =>
        s == null ? null : GoogleFonts.spaceGrotesk(textStyle: s);
    return t.copyWith(
      displayLarge: f(t.displayLarge),
      displayMedium: f(t.displayMedium),
      displaySmall: f(t.displaySmall),
      headlineLarge: f(t.headlineLarge),
      headlineMedium: f(t.headlineMedium),
      headlineSmall: f(t.headlineSmall),
      titleLarge: f(t.titleLarge),
      titleMedium: f(t.titleMedium),
      titleSmall: f(t.titleSmall),
      bodyLarge: f(t.bodyLarge),
      bodyMedium: f(t.bodyMedium),
      bodySmall: f(t.bodySmall),
      labelLarge: f(t.labelLarge),
      labelMedium: f(t.labelMedium),
      labelSmall: f(t.labelSmall),
    );
  }

  @override
  Widget build(BuildContext context) {
    final base = ThemeData(
      scaffoldBackgroundColor: AppColors.bg,
      colorScheme: ColorScheme.fromSeed(seedColor: AppColors.green),
      useMaterial3: true,
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'RESIK',
      theme: base.copyWith(textTheme: _spaceGrotesk(base.textTheme)),
      home: const SessionGate(),
    );
  }
}

class SessionGate extends StatefulWidget {
  const SessionGate({super.key});

  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  late final Future<bool> _session = _checkSession();

  Future<bool> _checkSession() async {
    if (!await ApiService.isLoggedIn()) return false;
    if (!await ApiService.shouldRememberMe()) {
      await ApiService.logout();
      return false;
    }
    try {
      await ApiService.getProfilSaya();
      return true;
    } on TimeoutException {
      await ApiService.logout();
      return false;
    } on ApiException {
      await ApiService.logout();
      return false;
    } catch (_) {
      await ApiService.logout();
      return false;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: _session,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (snapshot.hasError) {
        return Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Tidak dapat memeriksa sesi ke server RESIK: ${snapshot.error}',
              ),
            ),
          ),
        );
      }
      return snapshot.data == true ? const MainShell() : const LoginScreen();
    },
  );
}

class ChatbotHeaderButton extends StatelessWidget {
  final VoidCallback? onPressed;

  const ChatbotHeaderButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Buka chatbot AI',
    child: TextButton.icon(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        backgroundColor: AppColors.green,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
      ),
      icon: const Icon(Icons.smart_toy_outlined, size: 18),
      label: const Text('Chat AI'),
    ),
  );
}

// ---------------------------------------------------------------
// SHELL: halaman + bottom navigation
// ---------------------------------------------------------------
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int index = 0;
  bool showNotifications = false;
  bool showChat = false;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomePage(
        onNotifications: () => setState(() {
          showNotifications = true;
          showChat = false;
        }),
        onChat: _openChat,
        onProfile: () => setState(() {
          index = 4;
          showChat = false;
          showNotifications = false;
        }),
      ),
      TukarSaldoPage(
        onBack: () => setState(() => index = 0),
        onChat: _openChat,
        onViewAll: () => setState(() => index = 3),
      ),
      SetorPage(onBack: () => setState(() => index = 0), onChat: _openChat),
      RiwayatPage(onBack: () => setState(() => index = 0), onChat: _openChat),
      ProfilNasabahPage(
        key: const Key('nasabah-profile-tab'),
        onBack: () => setState(() => index = 0),
        onChat: _openChat,
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: showChat
            ? ChatPage(onBack: () => setState(() => showChat = false))
            : showNotifications
            ? NotifikasiNasabahPage(
                onBack: () => setState(() => showNotifications = false),
                onChat: _openChat,
              )
            : pages[index],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0xFFE6DFCF)),
            boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10)],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Expanded(child: _navItem(0, Icons.home_outlined, 'Beranda')),
              Expanded(
                child: _navItem(
                  1,
                  Icons.account_balance_wallet_outlined,
                  'Tukar',
                ),
              ),
              Expanded(child: _navItem(2, Icons.recycling_rounded, 'Setor')),
              Expanded(
                child: _navItem(3, Icons.receipt_long_outlined, 'Riwayat'),
              ),
              Expanded(child: _navItem(4, Icons.person_rounded, 'Profil')),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(int i, IconData icon, String label) {
    final active = index == i;
    return GestureDetector(
      key: Key('main-nav-tab-$i'),
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() {
        index = i;
        showChat = false;
        showNotifications = false;
      }),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: active ? AppColors.orange : AppColors.dark),
          const SizedBox(height: 2),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: active ? AppColors.orange : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: active ? FontWeight.bold : FontWeight.w500,
                color: active ? Colors.white : AppColors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openChat() {
    setState(() {
      showChat = true;
      showNotifications = false;
    });
  }
}
