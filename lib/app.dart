
import 'package:flutter/material.dart';

import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/pos_repository.dart';
import 'features/auth/auth_service.dart';
import 'features/auth/biometric_service.dart';
import 'features/auth/login_screen.dart';
import 'features/shell/pos_shell.dart';

class SupermarketPosApp extends StatefulWidget {
  const SupermarketPosApp({
    super.key,
    required this.repository,
    required this.config,
  });

  final PosRepository repository;
  final AppConfig config;

  @override
  State<SupermarketPosApp> createState() => _SupermarketPosAppState();
}

class _SupermarketPosAppState extends State<SupermarketPosApp> {
  StaffProfile? _profile;

  bool _loading = true;
  String? _error;

  late final AuthService _authService;
  final BiometricService _biometricService = BiometricService();

  @override
  void initState() {
    super.initState();

    if (widget.config.hasSupabaseConfig) {
      _authService = AuthService();
      _restoreSession();
    } else {
      _loading = false;
    }
  }

  Future<void> _restoreSession() async {
    try {
      final profile = await _authService.getCurrentProfile();

      if (profile != null &&
          await _biometricService.isEnabledForUser(profile.id)) {
        final authenticated = await _biometricService.authenticate();

        if (!authenticated) {
          if (!mounted) return;

          setState(() {
            _profile = null;
            _loading = false;
            _error = null;
          });
          return;
        }
      }

      if (!mounted) return;

      setState(() {
        _profile = profile;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _handleLogin(StaffProfile profile) async {
    if (!mounted) return;

    setState(() {
      _profile = profile;
      _error = null;
    });

    final available = await _biometricService.isAvailable();
    if (!available || !mounted) return;

    final alreadyEnabled =
        await _biometricService.isEnabledForUser(profile.id);

    if (alreadyEnabled || !mounted) return;

    final enable = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enable Biometric Login?'),
        content: const Text(
          'Use fingerprint or face authentication '
          'for your next login.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Not Now'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Enable'),
          ),
        ],
      ),
    );

    if (enable != true || !mounted) return;

    final authenticated = await _biometricService.authenticate();

    if (!mounted) return;

    if (authenticated) {
      await _biometricService.enableForUser(profile.id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Biometric login enabled successfully.'),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Biometric verification failed. Not enabled.'),
        ),
      );
    }
  }

  Future<void> _handleLogout() async {
    await _authService.signOut();
    await _biometricService.disable();

    if (!mounted) return;

    setState(() {
      _profile = null;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    Widget home;

    if (!widget.config.hasSupabaseConfig) {
      home = const Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Supabase configuration is missing.\n'
              'Please configure SUPABASE_URL and SUPABASE_ANON_KEY.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    } else if (_loading) {
      home = const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    } else if (_error != null) {
      home = Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  color: Colors.red,
                  size: 48,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Unable to restore login session.',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () {
                    setState(() {
                      _loading = true;
                      _error = null;
                    });
                    _restoreSession();
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    } else if (_profile == null) {
      home = LoginScreen(onLogin: _handleLogin);
    } else {
      home = PosShell(
        repository: widget.repository,
        config: widget.config,
        profile: _profile!,
        onLogout: _handleLogout,
      );
    }

    return MaterialApp(
      title: 'FreshMart POS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: home,
    );
  }
}
