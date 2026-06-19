import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:url_launcher/url_launcher.dart';
import '../models/post.dart';

class PostDetailScreen extends StatelessWidget {
  final Post post;

  const PostDetailScreen({super.key, required this.post});

  Future<void> _downloadHighRes(BuildContext context) async {
    final url = post.mediaRawUrl;
    if (url != null && url.isNotEmpty) {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not launch URL')),
          );
        }
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('High-Res URL not available')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Post Detail'),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Hero(
              tag: 'post_image_${post.id}',
              child: AspectRatio(
                aspectRatio: 1,
                child: post.mediaMobileUrl != null
                    ? kIsWeb
                        ? Image.network(
                            post.mediaMobileUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => const Icon(Icons.error),
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return const Center(child: CircularProgressIndicator());
                            },
                          )
                        : CachedNetworkImage(
                            imageUrl: post.mediaMobileUrl!,
                            fit: BoxFit.cover,
                            fadeInDuration: const Duration(milliseconds: 500),
                            // Display the cached thumbnail instantly while mobile res loads
                            placeholder: (context, url) => post.mediaThumbUrl != null
                                ? CachedNetworkImage(
                                    imageUrl: post.mediaThumbUrl!,
                                    fit: BoxFit.cover,
                                  )
                                : const Center(child: CircularProgressIndicator()),
                          )
                    : post.mediaThumbUrl != null
                        ? kIsWeb
                            ? Image.network(
                                post.mediaThumbUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => const Icon(Icons.error),
                              )
                            : CachedNetworkImage(
                                imageUrl: post.mediaThumbUrl!,
                                fit: BoxFit.cover,
                              )
                        : const ColoredBox(
                            color: Colors.grey,
                            child: Icon(Icons.image_not_supported, size: 50),
                          ),
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () => _downloadHighRes(context),
              icon: const Icon(Icons.download),
              label: const Text('Download High-Res'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
