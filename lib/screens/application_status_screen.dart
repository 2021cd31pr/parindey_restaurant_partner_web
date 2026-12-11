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
        const SnackBar(content: Text('Please enter your mobile phone number')),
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
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: AppColors.border),
        ),
        title: const Text('Application Status'),
        centerTitle: true,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Card(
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
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                          ),
                          onPressed: _isLoading ? null : _checkStatus,
                          child: _isLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(color: AppColors.pureWhite, strokeWidth: 2),
                                )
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
                      color: AppColors.pureWhite,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.pureBlack, width: 1.2),
                    ),
                    child: Text(_errorMsg!, style: const TextStyle(color: AppColors.pureBlack, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(height: 20),
                ],

                if (_statusResponse != null) _buildStatusContent(context, _statusResponse!),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusContent(BuildContext context, ApplicationStatusResponse response) {
    final status = response.status.toUpperCase();

    if (status == 'APPROVED') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.pureWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.pureBlack, width: 1.5),
        ),
        child: Column(
          children: [
            const Icon(Icons.check_circle_rounded, color: AppColors.pureBlack, size: 60),
            const SizedBox(height: 12),
            const Text(
              'Application Approved',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.pureBlack),
            ),
            const SizedBox(height: 10),
            Text(
              'Your application for "${response.restaurantName}" has been approved by Parindey Admin.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: AppColors.secondaryText),
            ),
            if (response.assignedUsername != null && response.assignedUsername!.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.subtleSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  'Assigned Login Username: ${response.assignedUsername}',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.pureBlack),
                ),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.login),
                label: const Text('Proceed to Login', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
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
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.pureWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border, width: 1.5),
        ),
        child: Column(
          children: [
            const Icon(Icons.cancel_rounded, color: AppColors.pureBlack, size: 60),
            const SizedBox(height: 12),
            const Text(
              'Application Rejected',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.pureBlack),
            ),
            const SizedBox(height: 10),
            Text(
              'Your application for "${response.restaurantName}" was not approved.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: AppColors.secondaryText),
            ),
            if (response.adminNotes != null && response.adminNotes!.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.subtleSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  'Reason: ${response.adminNotes}',
                  style: const TextStyle(color: AppColors.pureBlack, fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            ],
            const SizedBox(height: 20),
            OutlinedButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh Status'),
              onPressed: _checkStatus,
            ),
          ],
        ),
      );
    } else {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.pureWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border, width: 1.5),
        ),
        child: Column(
          children: [
            const Icon(Icons.hourglass_top_rounded, color: AppColors.pureBlack, size: 60),
            const SizedBox(height: 12),
            const Text(
              'Status: PENDING',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.pureBlack),
            ),
            const SizedBox(height: 12),
            const Text(
              'Thank you for registering! Your application has been submitted to Parindey Admin for verification. Once approved, you will receive your login username and password.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppColors.secondaryText, height: 1.4),
            ),
            const SizedBox(height: 22),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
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