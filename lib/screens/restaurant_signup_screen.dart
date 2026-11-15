import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../models/city.dart';
import '../models/restaurant_signup_request.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import 'application_status_screen.dart';

class RestaurantSignUpScreen extends StatefulWidget {
  const RestaurantSignUpScreen({Key? key}) : super(key: key);

  @override
  State<RestaurantSignUpScreen> createState() => _RestaurantSignUpScreenState();
}

class _RestaurantSignUpScreenState extends State<RestaurantSignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final PartnerApiService _apiService = PartnerApiService();

  // Form Controllers
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _addressController = TextEditingController();
  final _latController = TextEditingController(text: '22.7196');
  final _lngController = TextEditingController(text: '75.8577');
  final _fssaiController = TextEditingController();
  final _imageUrlController = TextEditingController();
  final _ownerNameController = TextEditingController();
  final _ownerPhoneController = TextEditingController();
  final _ownerEmailController = TextEditingController();

  List<City> _cities = [];
  String? _selectedCityId;
  bool _isLoadingCities = true;
  bool _isSubmitting = false;
  bool _isLocating = false;

  @override
  void initState() {
    super.initState();
    _loadCities();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _addressController.dispose();
    _latController.dispose();
    _lngController.dispose();
    _fssaiController.dispose();
    _imageUrlController.dispose();
    _ownerNameController.dispose();
    _ownerPhoneController.dispose();
    _ownerEmailController.dispose();
    super.dispose();
  }

  Future<void> _loadCities() async {
    try {
      final list = await _apiService.fetchCities();
      if (mounted) {
        setState(() {
          _cities = list;
          if (_cities.isNotEmpty) {
            _selectedCityId = _cities.first.id;
          }
          _isLoadingCities = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingCities = false);
    }
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _isLocating = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location services disabled. Using default coordinates (22.7196, 75.8577)')),
          );
          _latController.text = '22.7196';
          _lngController.text = '75.8577';
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Location permission denied. Using default coordinates (22.7196, 75.8577)')),
            );
            _latController.text = '22.7196';
            _lngController.text = '75.8577';
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permission permanently denied. Using default coordinates (22.7196, 75.8577)')),
          );
          _latController.text = '22.7196';
          _lngController.text = '75.8577';
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );

      if (mounted) {
        setState(() {
          _latController.text = position.latitude.toStringAsFixed(6);
          _lngController.text = position.longitude.toStringAsFixed(6);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('GPS Location updated: ${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _latController.text = '22.7196';
          _lngController.text = '75.8577';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not fetch GPS location. Default coordinates set.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCityId == null || _selectedCityId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a city'), backgroundColor: Colors.redAccent),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final request = RestaurantSignUpRequest(
      restaurantName: _nameController.text.trim(),
      description: _descController.text.trim(),
      cityId: _selectedCityId!,
      address: _addressController.text.trim(),
      latitude: double.tryParse(_latController.text) ?? 22.7196,
      longitude: double.tryParse(_lngController.text) ?? 75.8577,
      foodLicenseNumber: _fssaiController.text.trim(),
      imageUrl: _imageUrlController.text.trim(),
      ownerFullName: _ownerNameController.text.trim(),
      ownerPhone: _ownerPhoneController.text.trim(),
      ownerEmail: _ownerEmailController.text.trim(),
    );

    try {
      final response = await _apiService.submitRestaurantSignUp(request);

      if (mounted) {
        setState(() => _isSubmitting = false);
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => ApplicationStatusScreen(
              initialPhone: request.ownerPhone,
              initialResponse: response,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Submission Error: ${e.toString()}'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Register Restaurant Shop'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.darkCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.primaryOrange.withValues(alpha: 0.4)),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.storefront_rounded, color: AppColors.primaryOrange, size: 28),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Partner Onboarding',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Register your restaurant to receive live online orders on Parindey.',
                        style: TextStyle(fontSize: 12, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // --- Restaurant Details ---
                const Text('🏬 Restaurant Information', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primaryOrange)),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Restaurant Name *',
                    hintText: 'e.g. Royal Biryani House',
                    prefixIcon: Icon(Icons.restaurant),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Restaurant name is required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'Authentic Dum Biryani, Kebabs & Curries',
                    prefixIcon: Icon(Icons.description_outlined),
                  ),
                ),
                const SizedBox(height: 12),

                // City Dropdown
                _isLoadingCities
                    ? const Center(child: CircularProgressIndicator(color: AppColors.primaryOrange))
                    : DropdownButtonFormField<String>(
                        initialValue: _selectedCityId,
                        decoration: const InputDecoration(
                          labelText: 'City *',
                          prefixIcon: Icon(Icons.location_city_outlined),
                        ),
                        items: _cities.map((city) {
                          return DropdownMenuItem<String>(
                            value: city.id,
                            child: Text('${city.name} (${city.state ?? ''})'),
                          );
                        }).toList(),
                        onChanged: (val) => setState(() => _selectedCityId = val),
                        validator: (v) => v == null || v.isEmpty ? 'Please select a city' : null,
                      ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _addressController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Complete Address *',
                    hintText: 'Shop 12, Central Market, Vijay Nagar, Indore',
                    prefixIcon: Icon(Icons.place_outlined),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Complete address is required' : null,
                ),
                const SizedBox(height: 16),

                // --- Location Coordinates ---
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text('📍 Location Coordinates', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                    ),
                    TextButton.icon(
                      icon: _isLocating
                          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryOrange))
                          : const Icon(Icons.my_location, size: 16, color: AppColors.primaryOrange),
                      label: Text(
                        _isLocating ? 'Locating...' : 'Use Current GPS Location',
                        style: const TextStyle(fontSize: 12, color: AppColors.primaryOrange),
                      ),
                      onPressed: _isLocating ? null : _useCurrentLocation,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _latController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Latitude', hintText: '22.7196'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _lngController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Longitude', hintText: '75.8577'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // --- License & Storefront ---
                const Text('📜 Licensing & Storefront Image', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primaryOrange)),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _fssaiController,
                  decoration: const InputDecoration(
                    labelText: 'FSSAI Food License Number',
                    hintText: 'e.g. FSSAI-11223344556677',
                    prefixIcon: Icon(Icons.verified_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _imageUrlController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Banner / Storefront Image URL',
                    hintText: 'https://images.unsplash.com/...',
                    prefixIcon: Icon(Icons.image_outlined),
                  ),
                ),
                if (_imageUrlController.text.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      _imageUrlController.text.trim(),
                      height: 120,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (ctx, err, stack) => Container(
                        height: 60,
                        color: AppColors.darkSurface,
                        alignment: Alignment.center,
                        child: const Text('Image preview unavailable', style: TextStyle(color: Colors.grey, fontSize: 12)),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // --- Owner Details ---
                const Text('👤 Owner Information', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primaryOrange)),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _ownerNameController,
                  decoration: const InputDecoration(
                    labelText: 'Owner Full Name *',
                    hintText: 'e.g. Vikram Singh',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Owner full name is required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _ownerPhoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Owner Mobile Number *',
                    hintText: '10-digit mobile number',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Mobile number is required';
                    if (v.trim().length < 10) return 'Enter a valid 10-digit mobile number';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _ownerEmailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Owner Email',
                    hintText: 'vikram@example.com',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                ),
                const SizedBox(height: 28),

                // Submit Button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryOrange,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: _isSubmitting ? null : _handleSubmit,
                    child: _isSubmitting
                        ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('Submit Application', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                              SizedBox(width: 8),
                              Icon(Icons.arrow_forward),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
