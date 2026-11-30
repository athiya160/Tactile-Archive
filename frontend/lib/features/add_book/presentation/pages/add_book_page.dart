import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import '../../../../core/services/api_service.dart';
import '../../../../core/design_system/tokens/ds_colors.dart';
import '../../../../core/design_system/tokens/ds_radius.dart';

class AddBookPage extends StatefulWidget {
  const AddBookPage({super.key});

  @override
  State<AddBookPage> createState() => _AddBookPageState();
}

class _AddBookPageState extends State<AddBookPage> {
  // 4 Steps: 0: Intention, 1: Book Details & Condition, 2: Photos & Video, 3: Review & Publish
  int _currentStep = 0;
  final _formKeyStep2 = GlobalKey<FormState>();

  // STEP 1: INTENTION & COMMERCIAL TERMS
  String _intention = 'sell'; // 'sell', 'rent', 'lend'
  // Sell fields
  final _sellingPriceController = TextEditingController(text: '350');
  final _copiesController = TextEditingController(text: '1');
  bool _isNegotiable = false;
  String _shippingPref = 'both'; // 'shipping', 'pickup', 'both'

  // Rent fields
  final _rentalPriceController = TextEditingController(text: '60');
  String _rentalDurationType = 'weekly'; // 'daily', 'weekly', 'monthly'
  final _minRentalDaysController = TextEditingController(text: '7');
  final _maxRentalDaysController = TextEditingController(text: '30');
  final _securityDepositController = TextEditingController(text: '200');
  final _rentalConditionsController = TextEditingController(
    text: 'Please handle with clean hands. Avoid dog-earing or margin markings. Return promptly on agreed date.',
  );

  // Lend fields
  bool _isFreeLending = true;
  final _approvedFeeController = TextEditingController(text: '0');
  final _lendingDurationController = TextEditingController(text: '14');
  final _lendingConditionsController = TextEditingController(
    text: 'Community sharing: Keep book dry and protected. Return within 14 days so others can read.',
  );
  final _lendingDepositController = TextEditingController(text: '0');

  // STEP 2: BOOK DETAILS & CONDITION
  final _titleController = TextEditingController();
  final _authorController = TextEditingController();
  final _isbnController = TextEditingController();
  final _editionController = TextEditingController(text: '1st Edition');
  final _publisherController = TextEditingController();
  final _pubYearController = TextEditingController(text: '2024');
  final _languageController = TextEditingController(text: 'English');
  final _genreController = TextEditingController();
  final _pagesController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _defectsController = TextEditingController();
  
  String _selectedCategory = 'Fiction';
  String _bindingType = 'Paperback'; // Paperback, Hardcover
  String _condition = 'Very Good'; // New, Like New, Very Good, Good, Acceptable
  bool _isFetchingIsbn = false;

  final List<String> _categories = [
    'Academic', 'Fiction', 'Non-Fiction', 'Science & Technology', 'Self-Help', 'History', 'Philosophy', 'Art & Design'
  ];

  final List<String> _conditions = [
    'New', 'Like New', 'Very Good', 'Good', 'Acceptable'
  ];

  // STEP 3: UPLOAD MEDIA
  // Photos: Front, Back, Spine, Inside Pages, Condition Evidence
  final Map<String, XFile?> _photos = {
    'Front Cover': null,
    'Back Cover': null,
    'Spine': null,
    'Inside Pages': null,
    'Damage Evidence': null,
  };
  final List<XFile> _extraPhotos = [];
  XFile? _conditionVideo;
  bool _isUploadingMedia = false;
  String _uploadStatus = '';

  // Confirmed upload URLs from backend
  String? _frontCoverUrl;
  final List<String> _uploadedGalleryUrls = [];
  String? _uploadedVideoUrl;

  // STEP 4: SUBMISSION STATE
  bool _isSubmitting = false;
  bool _confirmAccuracy = false;
  String? _draftId;

  @override
  void initState() {
    super.initState();
    _draftId = 'draft_${DateTime.now().millisecondsSinceEpoch}';
  }

  @override
  void dispose() {
    _sellingPriceController.dispose();
    _copiesController.dispose();
    _rentalPriceController.dispose();
    _minRentalDaysController.dispose();
    _maxRentalDaysController.dispose();
    _securityDepositController.dispose();
    _rentalConditionsController.dispose();
    _approvedFeeController.dispose();
    _lendingDurationController.dispose();
    _lendingConditionsController.dispose();
    _lendingDepositController.dispose();

    _titleController.dispose();
    _authorController.dispose();
    _isbnController.dispose();
    _editionController.dispose();
    _publisherController.dispose();
    _pubYearController.dispose();
    _languageController.dispose();
    _genreController.dispose();
    _pagesController.dispose();
    _descriptionController.dispose();
    _defectsController.dispose();
    super.dispose();
  }

  // ISBN Lookup with verified details
  Future<void> _lookupIsbn() async {
    final isbn = _isbnController.text.trim();
    if (isbn.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an ISBN-10 or ISBN-13 to lookup.')),
      );
      return;
    }

    setState(() => _isFetchingIsbn = true);
    try {
      final res = await http.get(Uri.parse('https://openlibrary.org/api/books?bibkeys=ISBN:$isbn&jscmd=data&format=json'))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        final key = 'ISBN:$isbn';
        if (data.containsKey(key)) {
          final item = data[key];
          setState(() {
            _titleController.text = item['title'] ?? _titleController.text;
            if (item['authors'] != null && (item['authors'] as List).isNotEmpty) {
              _authorController.text = (item['authors'] as List).map((a) => a['name']).join(', ');
            }
            if (item['publishers'] != null && (item['publishers'] as List).isNotEmpty) {
              _publisherController.text = item['publishers'][0]['name'] ?? _publisherController.text;
            }
            if (item['publish_date'] != null) {
              _pubYearController.text = item['publish_date'].toString();
            }
            if (item['number_of_pages'] != null) {
              _pagesController.text = item['number_of_pages'].toString();
            }
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Book details retrieved. Please verify before continuing.')),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('ISBN not found in public registry. You can enter details manually.')),
          );
        }
      }
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not reach ISBN service. Please enter details manually.')),
      );
    } finally {
      if (mounted) setState(() => _isFetchingIsbn = false);
    }
  }

  // Media picking helper
  Future<void> _pickPhoto(String key, ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, imageQuality: 85);
    if (picked != null) {
      setState(() {
        _photos[key] = picked;
      });
    }
  }

  Future<void> _pickVideo() async {
    final picker = ImagePicker();
    final picked = await picker.pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(seconds: 60),
    );
    if (picked != null) {
      setState(() {
        _conditionVideo = picked;
      });
    }
  }

  // Upload Step 3 files to backend
  Future<bool> _uploadMediaFiles() async {
    setState(() {
      _isUploadingMedia = true;
      _uploadStatus = 'Uploading verified book photos...';
    });

    try {
      final List<Map<String, dynamic>> imagePayloads = [];
      for (final entry in _photos.entries) {
        if (entry.value != null) {
          final bytes = await entry.value!.readAsBytes();
          imagePayloads.add({
            'name': '${entry.key.replaceAll(" ", "_")}_${entry.value!.name}',
            'bytes': bytes,
          });
        }
      }
      for (final extra in _extraPhotos) {
        final bytes = await extra.readAsBytes();
        imagePayloads.add({
          'name': 'Extra_${extra.name}',
          'bytes': bytes,
        });
      }

      if (imagePayloads.isNotEmpty) {
        final urls = await ApiService.uploadBookImageBytes(imagePayloads);
        _uploadedGalleryUrls.clear();
        _uploadedGalleryUrls.addAll(urls);
        if (urls.isNotEmpty) {
          _frontCoverUrl = urls.first;
        }
      }

      if (_conditionVideo != null) {
        setState(() => _uploadStatus = 'Uploading condition demonstration video...');
        final vidBytes = await _conditionVideo!.readAsBytes();
        final vidUrl = await ApiService.uploadVideoBytes(vidBytes, _conditionVideo!.name);
        _uploadedVideoUrl = vidUrl;
      }

      setState(() => _isUploadingMedia = false);
      return true;
    } catch (e) {
      setState(() {
        _isUploadingMedia = false;
        _uploadStatus = 'Upload failed: $e';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Media upload error: $e'), backgroundColor: Colors.red),
      );
      return false;
    }
  }

  // Save Draft to Backend
  Future<void> _saveDraft() async {
    try {
      final payload = _buildListingPayload();
      await ApiService.post('/drafts/$_draftId/save', data: payload);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Listing draft saved securely. You can resume anytime in Provider Studio.'),
            backgroundColor: DSColors.deepForestGreen,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save draft: $e')),
      );
    }
  }

  Map<String, dynamic> _buildListingPayload() {
    double price = 0.0;
    if (_intention == 'sell') {
      price = double.tryParse(_sellingPriceController.text.trim()) ?? 0.0;
    } else if (_intention == 'rent') {
      price = double.tryParse(_rentalPriceController.text.trim()) ?? 0.0;
    } else {
      price = _isFreeLending ? 0.0 : (double.tryParse(_approvedFeeController.text.trim()) ?? 0.0);
    }

    return {
      'title': _titleController.text.trim(),
      'author': _authorController.text.trim(),
      'isbn': _isbnController.text.trim(),
      'edition': _editionController.text.trim(),
      'publisher': _publisherController.text.trim(),
      'category': _selectedCategory,
      'condition': _condition,
      'description': _descriptionController.text.trim(),
      'pages': _pagesController.text.trim(),
      'binding_type': _bindingType,
      'defects_description': _defectsController.text.trim(),
      'listing_type': _intention,
      'price': price,
      'stock': int.tryParse(_copiesController.text.trim()) ?? 1,
      'cover_url': _frontCoverUrl ?? (_uploadedGalleryUrls.isNotEmpty ? _uploadedGalleryUrls.first : ''),
      'images': _uploadedGalleryUrls,
      'video_url': _uploadedVideoUrl,
      'rental_price': double.tryParse(_rentalPriceController.text.trim()) ?? 0.0,
      'rental_duration': _rentalDurationType,
      'min_rental_days': int.tryParse(_minRentalDaysController.text.trim()) ?? 7,
      'max_rental_days': int.tryParse(_maxRentalDaysController.text.trim()) ?? 30,
      'security_deposit': double.tryParse(_securityDepositController.text.trim()) ?? 0.0,
      'rental_terms': _rentalConditionsController.text.trim(),
      'lending_duration_days': int.tryParse(_lendingDurationController.text.trim()) ?? 14,
      'lending_terms': _lendingConditionsController.text.trim(),
      'is_price_negotiable': _isNegotiable,
      'shipping_preference': _shippingPref,
    };
  }

  // Submit Listing for Quality Review
  Future<void> _submitListing() async {
    if (!_confirmAccuracy) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please confirm that your listing details and condition evidence are accurate.')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final payload = _buildListingPayload();
      final res = await ApiService.post('/books', data: payload);
      if (res.statusCode == 200 || res.statusCode == 201) {
        if (mounted) {
          _showSubmissionSuccessDialog();
        }
      } else {
        throw Exception(res.message ?? 'Server rejected listing (${res.statusCode})');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Submission failed: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showSubmissionSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(DSRadius.card)),
        title: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.green, size: 28),
            const SizedBox(width: 10),
            Text('Listing Submitted!', style: GoogleFonts.playfairDisplay(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(
          'Your book listing has entered "Pending Review". Our curation team validates the photos, ISBN, and condition before publishing it publicly in Explore.\n\nYou can track review progress and manage inventory inside Provider Studio.',
          style: GoogleFonts.inter(height: 1.5, color: DSColors.charcoal),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              context.go('/provider');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: DSColors.deepForestGreen,
              foregroundColor: Colors.white,
            ),
            child: const Text('Go to Provider Studio'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFBF8F2),
      appBar: AppBar(
        backgroundColor: DSColors.deepForestGreen,
        foregroundColor: Colors.white,
        title: Text(
          'List Your Book — Provider Wizard',
          style: GoogleFonts.playfairDisplay(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: [
          TextButton.icon(
            onPressed: _saveDraft,
            icon: const Icon(Icons.save_as_outlined, color: Colors.white, size: 18),
            label: Text('Save Draft', style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            tooltip: 'Cancel & Exit',
            onPressed: () => context.go('/provider'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // STEP PROGRESS HEADER
            _buildStepIndicator(),

            // SCROLLABLE STEP BODY
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: Center(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 820),
                    child: _buildCurrentStepContent(),
                  ),
                ),
              ),
            ),

            // NAVIGATION BAR
            _buildBottomNav(),
          ],
        ),
      ),
    );
  }

  // Step indicator
  Widget _buildStepIndicator() {
    final steps = [
      '1. Intention & Terms',
      '2. Details & Condition',
      '3. Photos & Video',
      '4. Review & Publish',
    ];

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Row(
            children: List.generate(steps.length, (index) {
              final isCurrent = _currentStep == index;
              final isPast = _currentStep > index;

              return Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: isPast
                            ? Colors.green
                            : (isCurrent ? DSColors.deepForestGreen : const Color(0xFFE2E8F0)),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: isPast
                          ? const Icon(Icons.check, size: 14, color: Colors.white)
                          : Text(
                              '${index + 1}',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: isCurrent ? Colors.white : DSColors.textMuted,
                              ),
                            ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        steps[index],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
                          color: isCurrent ? DSColors.deepForestGreen : DSColors.textMuted,
                        ),
                      ),
                    ),
                    if (index < steps.length - 1)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Icon(Icons.chevron_right, size: 16, color: Color(0xFFCBD5E1)),
                      ),
                  ],
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentStepContent() {
    switch (_currentStep) {
      case 0:
        return _buildStep1Intention();
      case 1:
        return _buildStep2BookDetails();
      case 2:
        return _buildStep3UploadMedia();
      case 3:
        return _buildStep4ReviewPublish();
      default:
        return const SizedBox.shrink();
    }
  }

  // ──────────────────────────────────────────────────────────────────────────
  // STEP 1: WHAT DO YOU WANT TO DO WITH YOUR BOOK? (SELL, RENT, LEND)
  // ──────────────────────────────────────────────────────────────────────────
  Widget _buildStep1Intention() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'What do you want to do with your book?',
          style: GoogleFonts.playfairDisplay(fontSize: 24, fontWeight: FontWeight.bold, color: DSColors.deepForestGreen),
        ),
        const SizedBox(height: 6),
        Text(
          'Choose your listing intention. Each option provides transparent terms for readers in the community.',
          style: GoogleFonts.inter(fontSize: 13, color: DSColors.textMuted),
        ),
        const SizedBox(height: 24),

        // 3 Selectable Cards
        Row(
          children: [
            Expanded(
              child: _buildIntentionCard(
                id: 'sell',
                title: 'Sell',
                subtitle: 'Sell permanently to another reader with immediate payout.',
                icon: Icons.sell_outlined,
                badge: 'PERMANENT',
                color: DSColors.deepForestGreen,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _buildIntentionCard(
                id: 'rent',
                title: 'Rent',
                subtitle: 'Rent temporarily with transparent daily/weekly pricing + refundable deposit.',
                icon: Icons.schedule_outlined,
                badge: 'EARN RENT',
                color: const Color(0xFF2B6CB0),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _buildIntentionCard(
                id: 'lend',
                title: 'Lend',
                subtitle: 'Lend to fellow community members for free borrowing or nominal verified fee.',
                icon: Icons.volunteer_activism_outlined,
                badge: 'COMMUNITY',
                color: const Color(0xFFB7791F),
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),

        // Commercial terms subform according to selected intention
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(DSRadius.card),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _intention == 'sell'
                    ? 'Commercial Terms for Selling'
                    : (_intention == 'rent' ? 'Commercial Terms for Renting' : 'Commercial Terms for Lending'),
                style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: DSColors.charcoal),
              ),
              const SizedBox(height: 16),
              if (_intention == 'sell') _buildSellCommercialTerms(),
              if (_intention == 'rent') _buildRentCommercialTerms(),
              if (_intention == 'lend') _buildLendCommercialTerms(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildIntentionCard({
    required String id,
    required String title,
    required String subtitle,
    required IconData icon,
    required String badge,
    required Color color,
  }) {
    final isSelected = _intention == id;

    return InkWell(
      onTap: () => setState(() => _intention = id),
      borderRadius: BorderRadius.circular(DSRadius.card),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(DSRadius.card),
          border: Border.all(
            color: isSelected ? color : const Color(0xFFE2E8F0),
            width: isSelected ? 2.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isSelected ? 0.08 : 0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, size: 20, color: isSelected ? color : DSColors.textMuted),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(badge, style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.bold, color: color)),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(title, style: GoogleFonts.playfairDisplay(fontSize: 18, fontWeight: FontWeight.bold, color: DSColors.charcoal)),
            const SizedBox(height: 6),
            Text(subtitle, style: GoogleFonts.inter(fontSize: 11, color: DSColors.textMuted, height: 1.4)),
          ],
        ),
      ),
    );
  }

  Widget _buildSellCommercialTerms() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _sellingPriceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Selling Price (₹) *',
                  prefixText: '₹ ',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: TextFormField(
                controller: _copiesController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Available Copies *',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _shippingPref,
                decoration: const InputDecoration(labelText: 'Fulfillment Method', border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(value: 'both', child: Text('Shipping & Campus/Hub Pickup')),
                  DropdownMenuItem(value: 'shipping', child: Text('Shipping Only')),
                  DropdownMenuItem(value: 'pickup', child: Text('Campus/Hub Pickup Only')),
                ],
                onChanged: (val) => setState(() => _shippingPref = val!),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: CheckboxListTile(
                title: Text('Price is Negotiable', style: GoogleFonts.inter(fontSize: 13)),
                value: _isNegotiable,
                onChanged: (val) => setState(() => _isNegotiable = val ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRentCommercialTerms() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _rentalPriceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Rental Price (₹) *',
                  prefixText: '₹ ',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _rentalDurationType,
                decoration: const InputDecoration(labelText: 'Pricing Basis', border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(value: 'daily', child: Text('Per Day')),
                  DropdownMenuItem(value: 'weekly', child: Text('Per Week (Recommended)')),
                  DropdownMenuItem(value: 'monthly', child: Text('Per Month')),
                ],
                onChanged: (val) => setState(() => _rentalDurationType = val!),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _minRentalDaysController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Min Rental Period (Days)',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: TextFormField(
                controller: _maxRentalDaysController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Max Rental Period (Days)',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: TextFormField(
                controller: _securityDepositController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Refundable Deposit (₹)',
                  prefixText: '₹ ',
                  helperText: 'Held in escrow, not platform revenue',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _rentalConditionsController,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Rental Conditions & Return Expectations',
            border: OutlineInputBorder(),
          ),
        ),
      ],
    );
  }

  Widget _buildLendCommercialTerms() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: CheckboxListTile(
                title: Text('Free Lending (Zero Fee)', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold)),
                subtitle: const Text('Allow community members to borrow for free'),
                value: _isFreeLending,
                onChanged: (val) => setState(() {
                  _isFreeLending = val ?? true;
                  if (_isFreeLending) _approvedFeeController.text = '0';
                }),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
              ),
            ),
            const SizedBox(width: 16),
            if (!_isFreeLending)
              Expanded(
                child: TextFormField(
                  controller: _approvedFeeController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Nominal Service Fee (₹)',
                    prefixText: '₹ ',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _lendingDurationController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Lending Duration (Days) *',
                  helperText: 'Standard duration is 14 days',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: TextFormField(
                controller: _lendingDepositController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Approved Refundable Deposit (₹)',
                  prefixText: '₹ ',
                  helperText: 'Fully refunded on safe return',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _lendingConditionsController,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Borrowing Conditions & Expectations',
            border: OutlineInputBorder(),
          ),
        ),
      ],
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // STEP 2: BOOK DETAILS AND CONDITION
  // ──────────────────────────────────────────────────────────────────────────
  Widget _buildStep2BookDetails() {
    return Form(
      key: _formKeyStep2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Book Details & Condition',
            style: GoogleFonts.playfairDisplay(fontSize: 24, fontWeight: FontWeight.bold, color: DSColors.deepForestGreen),
          ),
          const SizedBox(height: 6),
          Text(
            'Provide accurate bibliographic information and describe the physical condition truthfully.',
            style: GoogleFonts.inter(fontSize: 13, color: DSColors.textMuted),
          ),
          const SizedBox(height: 24),

          // ISBN Lookup Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(DSRadius.card),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _isbnController,
                    decoration: const InputDecoration(
                      labelText: 'ISBN (ISBN-10 or ISBN-13)',
                      hintText: 'e.g. 9780143127741',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: _isFetchingIsbn ? null : _lookupIsbn,
                  icon: _isFetchingIsbn
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.search, size: 18),
                  label: const Text('Lookup ISBN'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: DSColors.deepForestGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Main Fields Container
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(DSRadius.card),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _titleController,
                        decoration: const InputDecoration(labelText: 'Book Title *', border: OutlineInputBorder()),
                        validator: (v) => v == null || v.trim().isEmpty ? 'Book title is required' : null,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _authorController,
                        decoration: const InputDecoration(labelText: 'Author *', border: OutlineInputBorder()),
                        validator: (v) => v == null || v.trim().isEmpty ? 'Author is required' : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedCategory,
                        decoration: const InputDecoration(labelText: 'Category *', border: OutlineInputBorder()),
                        items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                        onChanged: (v) => setState(() => _selectedCategory = v!),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _condition,
                        decoration: const InputDecoration(labelText: 'Physical Condition *', border: OutlineInputBorder()),
                        items: _conditions.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                        onChanged: (v) => setState(() => _condition = v!),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _bindingType,
                        decoration: const InputDecoration(labelText: 'Binding Type', border: OutlineInputBorder()),
                        items: const [
                          DropdownMenuItem(value: 'Paperback', child: Text('Paperback')),
                          DropdownMenuItem(value: 'Hardcover', child: Text('Hardcover')),
                          DropdownMenuItem(value: 'Spiral Bound', child: Text('Spiral Bound')),
                        ],
                        onChanged: (v) => setState(() => _bindingType = v!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _editionController,
                        decoration: const InputDecoration(labelText: 'Edition', border: OutlineInputBorder()),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _publisherController,
                        decoration: const InputDecoration(labelText: 'Publisher', border: OutlineInputBorder()),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _pubYearController,
                        decoration: const InputDecoration(labelText: 'Publication Year', border: OutlineInputBorder()),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _pagesController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Pages', border: OutlineInputBorder()),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Synopsis & Book Description',
                    hintText: 'Brief summary of the book, topics covered or edition notes...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _defectsController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Condition Description & Defects (If Any)',
                    hintText: 'Describe missing pages, highlighting, owner signature, binding wear, watermarks, etc.',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // STEP 3: UPLOAD BOOK PHOTOS AND VIDEO
  // ──────────────────────────────────────────────────────────────────────────
  Widget _buildStep3UploadMedia() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Upload Book Photos & Video Evidence',
          style: GoogleFonts.playfairDisplay(fontSize: 24, fontWeight: FontWeight.bold, color: DSColors.deepForestGreen),
        ),
        const SizedBox(height: 6),
        Text(
          'Provide clear photos of the physical copy you are listing. A 60-second condition video helps readers verify book state.',
          style: GoogleFonts.inter(fontSize: 13, color: DSColors.textMuted),
        ),
        const SizedBox(height: 24),

        // Photo Grid Required
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(DSRadius.card),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Required Book Photos', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: DSColors.charcoal)),
              const SizedBox(height: 4),
              Text('Front cover is required. Back cover, spine, and inside pages are recommended.', style: GoogleFonts.inter(fontSize: 12, color: DSColors.textMuted)),
              const SizedBox(height: 16),

              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: _photos.keys.map((slot) {
                  final file = _photos[slot];
                  return _buildPhotoSlot(slot, file);
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Video Evidence Card
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(DSRadius.card),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Condition Video (Up to 60s)', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: DSColors.charcoal)),
                      const SizedBox(height: 4),
                      Text('Flip through pages to show spine integrity and absence of watermark damage.', style: GoogleFonts.inter(fontSize: 12, color: DSColors.textMuted)),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: const Color(0xFFEDF2F7), borderRadius: BorderRadius.circular(4)),
                    child: Text('OPTIONAL / RECOMMENDED', style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.bold, color: DSColors.charcoal)),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              if (_conditionVideo == null)
                InkWell(
                  onTap: _pickVideo,
                  borderRadius: BorderRadius.circular(DSRadius.md),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(DSRadius.md),
                      border: Border.all(color: const Color(0xFFCBD5E1), style: BorderStyle.solid),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.videocam_outlined, size: 36, color: DSColors.deepForestGreen),
                        const SizedBox(height: 8),
                        Text('Select or Record Video (Max 60 Seconds)', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13, color: DSColors.charcoal)),
                        Text('Supports MP4, MOV, WEBM up to 25MB', style: GoogleFonts.inter(fontSize: 11, color: DSColors.textMuted)),
                      ],
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(DSRadius.md),
                    border: Border.all(color: Colors.green.shade200),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.video_file, color: Colors.green, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_conditionVideo!.name, style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 13)),
                            Text('Video selected and ready for quality review', style: GoogleFonts.inter(fontSize: 11, color: Colors.green.shade800)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.red),
                        onPressed: () => setState(() => _conditionVideo = null),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),

        if (_isUploadingMedia) ...[
          const SizedBox(height: 20),
          Center(
            child: Column(
              children: [
                const CircularProgressIndicator(color: DSColors.deepForestGreen),
                const SizedBox(height: 10),
                Text(_uploadStatus, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPhotoSlot(String label, XFile? file) {
    return Container(
      width: 135,
      height: 175,
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: file != null ? Colors.green : const Color(0xFFCBD5E1)),
      ),
      child: file == null
          ? InkWell(
              onTap: () => _pickPhoto(label, ImageSource.gallery),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.add_a_photo_outlined, size: 26, color: DSColors.deepForestGreen),
                  const SizedBox(height: 8),
                  Text(label, textAlign: TextAlign.center, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, color: DSColors.charcoal)),
                  Text(label == 'Front Cover' ? 'Required' : 'Optional', style: GoogleFonts.inter(fontSize: 9, color: DSColors.textMuted)),
                ],
              ),
            )
          : Stack(
              children: [
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.image, size: 36, color: Colors.green),
                      const SizedBox(height: 6),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(label, textAlign: TextAlign.center, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.green.shade900)),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: InkWell(
                    onTap: () => setState(() => _photos[label] = null),
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                      child: const Icon(Icons.close, size: 14, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // STEP 4: REVIEW, CONFIRM AND PUBLISH
  // ──────────────────────────────────────────────────────────────────────────
  Widget _buildStep4ReviewPublish() {
    final title = _titleController.text.trim().isNotEmpty ? _titleController.text.trim() : 'Untitled Book';
    final author = _authorController.text.trim().isNotEmpty ? _authorController.text.trim() : 'Unknown Author';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Review, Confirm & Publish',
          style: GoogleFonts.playfairDisplay(fontSize: 24, fontWeight: FontWeight.bold, color: DSColors.deepForestGreen),
        ),
        const SizedBox(height: 6),
        Text(
          'Preview how your listing will appear to Customers. Confirm the commercial terms and condition before submitting.',
          style: GoogleFonts.inter(fontSize: 13, color: DSColors.textMuted),
        ),
        const SizedBox(height: 24),

        // Live Listing Preview Card
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(DSRadius.card),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 100,
                    height: 140,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(Icons.book, size: 40, color: DSColors.deepForestGreen),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: DSColors.deepForestGreen.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'INTENTION: ${_intention.toUpperCase()}',
                            style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, color: DSColors.deepForestGreen),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(title, style: GoogleFonts.playfairDisplay(fontSize: 20, fontWeight: FontWeight.bold, color: DSColors.charcoal)),
                        Text('by $author', style: GoogleFonts.inter(fontSize: 13, color: DSColors.textMuted)),
                        const SizedBox(height: 8),
                        Text('Category: $_selectedCategory • Condition: $_condition', style: GoogleFonts.inter(fontSize: 12, color: DSColors.charcoal)),
                        Text('Binding: $_bindingType • Publisher: ${_publisherController.text}', style: GoogleFonts.inter(fontSize: 12, color: DSColors.textMuted)),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 32),

              // Pricing Summary
              Text('Commercial Terms Summary', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              if (_intention == 'sell')
                Text('• Selling Price: ₹${_sellingPriceController.text} (Negotiable: ${_isNegotiable ? "Yes" : "No"}) • Available Copies: ${_copiesController.text}')
              else if (_intention == 'rent')
                Text('• Rent: ₹${_rentalPriceController.text} / $_rentalDurationType • Refundable Escrow Deposit: ₹${_securityDepositController.text} • Period: ${_minRentalDaysController.text} to ${_maxRentalDaysController.text} days')
              else
                Text('• Free Borrowing: ${_isFreeLending ? "Yes (Zero Fee)" : "Nominal Fee ₹${_approvedFeeController.text}"} • Duration: ${_lendingDurationController.text} days'),

              if (_defectsController.text.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('Condition Notes / Defects: ${_defectsController.text.trim()}', style: GoogleFonts.inter(fontSize: 12, fontStyle: FontStyle.italic)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Quality & Accuracy Confirmation Checkbox
        CheckboxListTile(
          value: _confirmAccuracy,
          onChanged: (val) => setState(() => _confirmAccuracy = val ?? false),
          activeColor: DSColors.deepForestGreen,
          title: Text(
            'I confirm that all entered book information, commercial terms, condition descriptions, and uploaded photo/video media are truthful and accurate.',
            style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: DSColors.charcoal),
          ),
          subtitle: Text(
            'Listings are subject to administrative quality verification before becoming discoverable in Explore.',
            style: GoogleFonts.inter(fontSize: 11, color: DSColors.textMuted),
          ),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ),
      ],
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // BOTTOM NAVIGATION CONTROLS (BACK, CONTINUE, SAVE DRAFT, PUBLISH)
  // ──────────────────────────────────────────────────────────────────────────
  Widget _buildBottomNav() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Row(
            children: [
              if (_currentStep > 0)
                OutlinedButton.icon(
                  onPressed: () => setState(() => _currentStep--),
                  icon: const Icon(Icons.arrow_back, size: 16),
                  label: const Text('Back'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: DSColors.deepForestGreen,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  ),
                ),
              const Spacer(),

              OutlinedButton(
                onPressed: _saveDraft,
                style: OutlinedButton.styleFrom(
                  foregroundColor: DSColors.charcoal,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                ),
                child: const Text('Save Draft'),
              ),
              const SizedBox(width: 12),

              if (_currentStep < 3)
                ElevatedButton.icon(
                  onPressed: () async {
                    if (_currentStep == 1) {
                      if (!_formKeyStep2.currentState!.validate()) return;
                    }
                    if (_currentStep == 2) {
                      // Check front cover
                      if (_photos['Front Cover'] == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Please upload at least the Front Cover photo.')),
                        );
                        return;
                      }
                      final ok = await _uploadMediaFiles();
                      if (!ok) return;
                    }
                    setState(() => _currentStep++);
                  },
                  icon: const Icon(Icons.arrow_forward, size: 16),
                  label: const Text('Continue'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: DSColors.deepForestGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  ),
                )
              else
                ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : _submitListing,
                  icon: _isSubmitting
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.publish, size: 16),
                  label: const Text('Submit for Review'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: DSColors.deepForestGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
