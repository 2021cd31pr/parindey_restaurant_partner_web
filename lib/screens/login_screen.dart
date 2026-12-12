import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/partner_provider.dart';
import '../theme/app_theme.dart';
import 'main_screen.dart';
import 'restaurant_signup_screen.dart';
import 'application_status_screen.dart';

class LoginScreen extends StatefulWidget {
  final String? presetPhone;

  const LoginScreen({super.key, this.presetPhone});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final TextEditingController _phone = TextEditingController(text: widget.presetPhone);
  final _otp = TextEditingController();
  bool _codeRequested = false;
  bool _busy = false;
  String? _error;
  Timer? _resendTimer;
  int _seconds = 0;

  @override
  void dispose() {
    _resendTimer?.cancel();
    _phone.dispose();
    _otp.dispose();
    super.dispose();
  }

  Future<void> _submit({bool resend = false}) async {
    if (_busy) return;
    final phone = _phone.text.trim();
    if (!RegExp(r'^\+?[1-9]\d{9,14}$').hasMatch(phone)) {
      setState(() => _error = 'Enter your registered mobile number.');
      return;
    }
    final otp = _otp.text.trim();
    if (_codeRequested && !resend && !RegExp(r'^\d{6}$').hasMatch(otp)) {
      setState(() => _error = 'Enter the 6-digit code.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final provider = context.read<PartnerProvider>();
    try {
      if (!_codeRequested || resend) {
        await provider.sendOwnerOtp(phone);
        if (!mounted) return;
        _otp.clear();
        setState(() {
          _codeRequested = true;
          _seconds = 60;
        });
        _resendTimer?.cancel();
        _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
          setState(() => _seconds--);
          if (_seconds == 0) timer.cancel();
        });
      } else {
        final success = await provider.login(phone, otp);
        if (!mounted) return;
        if (success) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const MainScreen()),
          );
        } else {
          setState(() => _error = provider.loginError ?? 'Could not sign in.');
        }
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showStatusDialog() {
    final phoneController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Check Application Status'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter the registered mobile phone number you used during shop registration:',
              style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Mobile Phone Number',
                hintText: 'e.g. 9876543210',
                prefixIcon: Icon(Icons.phone),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final phone = phoneController.text.trim();
              if (phone.isNotEmpty) {
                Navigator.pop(ctx);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ApplicationStatusScreen(initialPhone: phone),
                  ),
                );
              }
            },
            child: const Text('Check Status'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Parindey Partner')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Restaurant owner login', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                const Text('Sign in with the mobile number registered to your restaurant.'),
                const SizedBox(height: 24),
                TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  enabled: !_busy && !_codeRequested,
                  decoration: const InputDecoration(labelText: 'Registered mobile number'),
                ),
                if (_codeRequested) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _otp,
                    keyboardType: TextInputType.number,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    maxLength: 6,
                    enabled: !_busy,
                    decoration: const InputDecoration(labelText: 'Verification code'),
                  ),
                  Wrap(
                    children: [
                      TextButton(
                        onPressed: _busy || _seconds > 0 ? null : () => _submit(resend: true),
                        child: Text(_seconds > 0 ? 'Resend in ${_seconds}s' : 'Resend OTP'),
                      ),
                      TextButton(
                        onPressed: _busy ? null : () {
                          _resendTimer?.cancel();
                          setState(() {
                            _codeRequested = false;
                            _error = null;
                            _otp.clear();
                          });
                        },
                        child: const Text('Change number'),
                      ),
                    ],
                  ),
                ],
                if (_error case final error?)
                  Text(error, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                const SizedBox(height: 16),
                if (_busy) const LinearProgressIndicator(),
                FilledButton(
                  onPressed: _busy ? null : () => _submit(),
                  child: Text(_codeRequested ? 'Verify OTP and sign in' : 'Send OTP'),
                ),
                const SizedBox(height: 18),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RestaurantSignUpScreen()),
                  ),
                  child: const Text('Register your restaurant'),
                ),
                TextButton(
                  onPressed: _showStatusDialog,
                  child: const Text('Check application status'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
