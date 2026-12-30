import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_card.dart';
import '../state/auth_state.dart';

/// Sign In / Register screen with configurable backend URL and offline mode.
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _urlController = TextEditingController();

  bool _isRegister = false;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authProvider).value;
    _urlController.text = auth?.baseUrl ?? 'http://10.0.2.2:4000';
    _autoRefreshTunnel();
  }

  Future<void> _autoRefreshTunnel() async {
    final discovered = await ref.read(authProvider.notifier).refreshTunnelUrl();
    if (discovered != null && mounted) {
      setState(() => _urlController.text = discovered);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final notifier = ref.read(authProvider.notifier);
      if (_isRegister) {
        await notifier.register(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          name: _nameController.text.trim().isEmpty
              ? 'Developer'
              : _nameController.text.trim(),
          baseUrl: _urlController.text.trim(),
        );
      } else {
        await notifier.login(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          baseUrl: _urlController.text.trim(),
        );
      }
      if (mounted) context.pop();
    } on SocketException catch (e) {
      if (mounted) {
        final url = _urlController.text.trim();
        final isEmulatorHost = url.contains('10.0.2.2');
        setState(() {
          _error = isEmulatorHost
              ? 'Timed out connecting to 10.0.2.2:4000 (emulator-only address). On a physical phone, enter your PC LAN IP (e.g. http://192.168.x.x:4000) or use "adb reverse tcp:4000 tcp:4000" with http://localhost:4000, and ensure the backend is running.'
              : 'Cannot reach $url (${e.message}). Check that the backend is running and your phone is on the same Wi-Fi (or using adb reverse).';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isRegister ? 'Create Account' : 'Sign In')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_isRegister) ...[
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: 'Name'),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _urlController,
                  decoration: const InputDecoration(
                    labelText: 'Backend URL',
                    helperText:
                        'Emulator: 10.0.2.2:4000 | USB adb: localhost:4000 | Wi-Fi: LAN IP',
                    helperStyle: TextStyle(color: AppColors.muted),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ActionChip(
                      label: const Text('Emulator'),
                      onPressed: () => setState(
                        () => _urlController.text = 'http://10.0.2.2:4000',
                      ),
                    ),
                    ActionChip(
                      label: const Text('USB (localhost)'),
                      onPressed: () => setState(
                        () => _urlController.text = 'http://localhost:4000',
                      ),
                    ),
                    ActionChip(
                      label: const Text('Auto-detect Pinggy'),
                      onPressed: _autoRefreshTunnel,
                    ),
                  ],
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: const TextStyle(color: AppColors.error, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  child: Text(
                    _loading
                        ? 'Please wait...'
                        : (_isRegister ? 'Register' : 'Sign In'),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => setState(() => _isRegister = !_isRegister),
                  child: Text(
                    _isRegister
                        ? 'Already have an account? Sign In'
                        : 'Need an account? Register',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
