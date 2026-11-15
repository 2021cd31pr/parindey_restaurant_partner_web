import 'package:flutter/material.dart';
import '../models/application_status_response.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import 'login_screen.dart';

class ApplicationStatusScreen extends StatefulWidget {
  final String? initialPhone;
  final ApplicationStatusResponse? initialResponse;

  const ApplicationStatusScreen({
    Key? key,
    this.initialPhone,
    this.initialResponse,
  }) : super(key: key);

  @override
  State<ApplicationStatusScreen> createState() => _ApplicationStatusScreenState();
}

class _ApplicationStatusScreenState extends State<ApplicationStatusScreen> {
  final PartnerApiService _apiService = PartnerApiService();
  late TextEditingController _phoneController;

  ApplicationStatusResponse? _statusResponse;
  bool _isLoading = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _phoneController = TextEditingController(text: widget.initialPhone ?? '');
    _statusResponse = widget.initialResponse;

    if (_statusResponse == null && widget.initialPhone != null && widget.initialPhone!.isNotEmpty) {
      _checkStatus();
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _checkStatus() async {
    final phone = _phoneController.text.trim();
    if (phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your mobile phone number'), backgroundColor: Colors.redAccent),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMsg = null;
    });

    try {
      final res = await _apiService.checkApplicationStatus(phone);
      if (mounted) {
        setState(() {
          _statusResponse = res;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMsg = e.toString().replaceAll('PartnerApiException: ', '');
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Application Status'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Phone Check Card
            Card(
              color: AppColors.darkCard,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Registered Mobile Phone',
                          hintText: 'e.g. 9876543210',
                          prefixIcon: Icon(Icons.phone),
                        ),
                        onSubmitted: (_) => _checkStatus(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryOrange,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      ),
                      onPressed: _isLoading ? null : _checkStatus,
                      child: _isLoading
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text('Check'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            if (_errorMsg != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.withValues(alpha: 0.4)),
                ),
                child: Text(_errorMsg!, style: const TextStyle(color: Colors.redAccent)),
              ),
              const SizedBox(height: 20),
            ],

            if (_statusResponse != null) _buildStatusContent(context, _statusResponse!),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusContent(BuildContext context, ApplicationStatusResponse response) {
    final status = response.status.toUpperCase();

    if (status == 'APPROVED') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.green.shade900.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.green.shade400),
        ),
        child: Column(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.greenAccent, size: 64),
            const SizedBox(height: 12),
            const Text(
              'Application Approved! 🎉',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.greenAccent),
            ),
            const SizedBox(height: 12),
            Text(
              'Your application for "${response.restaurantName}" has been approved by Parindey Admin.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: Colors.white70),
            ),
            if (response.assignedUsername != null && response.assignedUsername!.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.darkSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.green.withValues(alpha: 0.4)),
                ),
                child: Text(
                  'Assigned Login Username: ${response.assignedUsername}',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.login),
                label: const Text('Proceed to Login', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                onPressed: () {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(
                      builder: (_) => LoginScreen(
                        presetUsername: response.assignedUsername ?? '',
                      ),
                    ),
                    (route) => false,
                  );
                },
              ),
            ),
          ],
        ),
      );
    } else if (status == 'REJECTED') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.red.shade900.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.red.shade400),
        ),
        child: Column(
          children: [
            const Icon(Icons.cancel_rounded, color: Colors.redAccent, size: 64),
            const SizedBox(height: 12),
            const Text(
              'Application Rejected',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.redAccent),
            ),
            const SizedBox(height: 12),
            Text(
              'Your application for "${response.restaurantName}" was not approved.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: Colors.white70),
            ),
            if (response.adminNotes != null && response.adminNotes!.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.darkSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Reason: ${response.adminNotes}',
                  style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                ),
              ),
            ],
            const SizedBox(height: 20),
            ElevatedButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh Status'),
              onPressed: _checkStatus,
            ),
          ],
        ),
      );
    } else {
      // PENDING Status
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.amber.shade900.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.amber.shade400),
        ),
        child: Column(
          children: [
            const Icon(Icons.hourglass_top_rounded, color: Colors.amber, size: 64),
            const SizedBox(height: 12),
            const Text(
              '⏳ Status: PENDING',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.amber),
            ),
            const SizedBox(height: 14),
            const Text(
              'Thank you for registering! Your application has been submitted to Parindey Admin for verification. Once approved, you will receive your login username and password.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.white70, height: 1.4),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryAmber,
                side: const BorderSide(color: AppColors.primaryAmber),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Refresh Status'),
              onPressed: _checkStatus,
            ),
          ],
        ),
      );
    }
  }
}
