import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/design_system/design_system.dart';
import '../../../../core/services/api_service.dart';
import 'package:flutter/material.dart';
import '../../../home/domain/entities/book.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class BookReviewsSection extends StatefulWidget {
  final Book book;

  const BookReviewsSection({super.key, required this.book});

  @override
  State<BookReviewsSection> createState() => _BookReviewsSectionState();
}

class _BookReviewsSectionState extends State<BookReviewsSection> {
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _reviews = const [];

  @override
  void initState() {
    super.initState();
    _fetchReviews();
  }

  Future<void> _fetchReviews() async {
    final parsedBookId = int.tryParse(widget.book.id);
    if (parsedBookId == null) {
      if (mounted) {
        setState(() {
          _reviews = const [];
          _isLoading = false;
        });
      }
      return;
    }
    try {
      final res = await ApiService.get('/books/$parsedBookId/reviews');
      if (!mounted) return;
      if (res.statusCode == 200 && res.data is List) {
        setState(() {
          _reviews = (res.data as List)
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
          _isLoading = false;
          _error = null;
        });
      } else {
        setState(() {
          _error = 'Unable to load reviews right now.';
          _isLoading = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load reviews right now.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Customer Reviews',
          style: GoogleFonts.playfairDisplay(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: DSColors.deepForestGreen,
          ),
        ),
        const SizedBox(height: 24),
        if (_isLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: CircularProgressIndicator(color: DSColors.primary),
            ),
          )
        else if (_error != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFEEEEEE)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text(_error!, style: const TextStyle(color: Color(0xFF888888)))),
                TextButton(onPressed: _fetchReviews, child: const Text('Retry')),
              ],
            ),
          )
        else if (_reviews.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFEEEEEE)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const FaIcon(
                  FontAwesomeIcons.commentSlash,
                  size: 48,
                  color: Color(0xFFCCCCCC),
                ),
                const SizedBox(height: 16),
                const Text(
                  'No reviews yet',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF555555),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Verified buyers can rate and review this book after delivery.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF888888),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 24),
                OutlinedButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Select a delivered order in Order History to write a verified review.'),
                      ),
                    );
                    context.push('/order-history');
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0B3D2E),
                    side: const BorderSide(color: Color(0xFF0B3D2E)),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('Review from Order History'),
                ),
              ],
            ),
          )
        else
          Column(
            children: _reviews.map((review) {
              final rating = (review['rating'] as num?)?.toInt() ?? 5;
              final userName = review['user_name']?.toString() ?? 'Verified Reader';
              final comment = review['comment']?.toString() ?? '';
              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFEEEEEE)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          userName,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        Row(
                          children: List.generate(
                            5,
                            (i) => Icon(
                              i < rating ? Icons.star_rounded : Icons.star_border_rounded,
                              size: 16,
                              color: const Color(0xFFD97706),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (comment.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(comment, style: const TextStyle(color: Color(0xFF444444), height: 1.4)),
                    ],
                  ],
                ),
              );
            }).toList(),
          ),
      ],
    );
  }
}
