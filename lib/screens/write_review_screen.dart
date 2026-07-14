import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/product.dart';
import '../providers/locale_provider.dart';
import '../providers/providers.dart';
import '../services/review_service.dart';
import '../utils/app_messenger.dart';
import '../widgets/common_widgets.dart';

class WriteReviewScreen extends ConsumerStatefulWidget {
  const WriteReviewScreen({super.key, required this.product});

  final Product product;

  @override
  ConsumerState<WriteReviewScreen> createState() => _WriteReviewScreenState();
}

class _WriteReviewScreenState extends ConsumerState<WriteReviewScreen> {
  final _controller = TextEditingController();
  int _rating = 5;
  bool _submitting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final strings = ref.read(stringsProvider);
    final content = _controller.text.trim();
    if (content.isEmpty) {
      context.showAppWarning(strings.reviewContentRequired);
      return;
    }

    final auth = ref.read(authServiceProvider);
    final token = auth.accessToken;
    if (token == null || token.isEmpty) {
      context.showAppWarning(strings.pleaseLogin);
      return;
    }

    setState(() => _submitting = true);
    try {
      await ReviewService(
        bridgeBaseUrl: ref.read(bridgeBaseUrlProvider),
      ).submitReview(
        product: widget.product,
        rating: _rating,
        content: content,
        accessToken: token,
      );
      if (!mounted) return;
      context.showAppSuccess(strings.reviewSubmitted);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      context.showAppError('${strings.reviewSubmitFailed}: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(strings.reviewTitle)),
      body: NeonPage(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Text(
              widget.product.name,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              strings.rating,
              style: const TextStyle(
                color: Color(0xFFB8BED2),
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            _StarPicker(
              rating: _rating,
              onChanged: (value) => setState(() => _rating = value),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _controller,
              minLines: 6,
              maxLines: 10,
              maxLength: 500,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: strings.reviewContent,
                hintText: strings.reviewHint,
                alignLabelWithHint: true,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(strings.submitReview),
            ),
          ],
        ),
      ),
    );
  }
}

class _StarPicker extends StatelessWidget {
  const _StarPicker({required this.rating, required this.onChanged});

  final int rating;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(5, (index) {
        final value = index + 1;
        return IconButton(
          onPressed: () => onChanged(value),
          icon: Icon(
            value <= rating ? Icons.star_rounded : Icons.star_border_rounded,
            color: Colors.amber.shade700,
            size: 32,
          ),
        );
      }),
    );
  }
}
