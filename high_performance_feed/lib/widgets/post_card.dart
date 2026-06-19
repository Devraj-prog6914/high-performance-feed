import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:share_plus/share_plus.dart';
import '../models/post.dart';
import '../providers/feed_provider.dart';
import '../providers/saved_posts_provider.dart';
import '../screens/post_detail_screen.dart';

class PostCard extends ConsumerStatefulWidget {
  final Post post;

  const PostCard({super.key, required this.post});

  @override
  ConsumerState<PostCard> createState() => _PostCardState();
}

class _PostCardState extends ConsumerState<PostCard> with SingleTickerProviderStateMixin {
  late AnimationController _heartController;
  late Animation<double> _heartScale;

  @override
  void initState() {
    super.initState();
    _heartController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _heartScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.2).chain(CurveTween(curve: Curves.easeOutBack)), weight: 30),
      TweenSequenceItem(tween: ConstantTween(1.2), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 1.2, end: 0.0).chain(CurveTween(curve: Curves.easeIn)), weight: 40),
    ]).animate(_heartController);
  }

  @override
  void dispose() {
    _heartController.dispose();
    super.dispose();
  }

  void _onLikePressed() {
    HapticFeedback.lightImpact();
    ref.read(feedProvider.notifier).toggleLike(
      widget.post.id,
      (errorMsg) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMsg),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
    );
  }

  void _onDoubleTap() {
    HapticFeedback.lightImpact();
    _heartController.forward(from: 0.0);
    if (!widget.post.isLikedLocally) {
      _onLikePressed();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Determine if this specific post is saved
    final savedPosts = ref.watch(savedPostsProvider);
    final isSaved = savedPosts.any((p) => p.id == widget.post.id);

    // RAM Protection: Use memCacheWidth based on screen size
    final devicePixelRatio = MediaQuery.of(context).devicePixelRatio;
    final screenWidth = MediaQuery.of(context).size.width;
    final cacheWidth = (screenWidth * devicePixelRatio).round();

    return RepaintBoundary(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2E3239), Color(0xFF1A1C23)],
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white.withOpacity(0.15), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.5),
              blurRadius: 60, 
              spreadRadius: 10,
              offset: const Offset(0, 30),
            ),
            BoxShadow(
              color: Colors.black.withOpacity(0.8),
              blurRadius: 15,
              spreadRadius: -5,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Avatar Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Container(
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [Colors.purpleAccent, Colors.orangeAccent],
                        ),
                      ),
                      padding: const EdgeInsets.all(2.5),
                      child: const CircleAvatar(
                        radius: 18,
                        backgroundColor: Color(0xFF1E1E1E),
                        child: Icon(Icons.person, color: Colors.white70, size: 20),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'flutter_dev',
                      style: TextStyle(
                        color: Colors.white, 
                        fontWeight: FontWeight.w600, 
                        fontSize: 15,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              
              // Image Section
              GestureDetector(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PostDetailScreen(post: widget.post),
                    ),
                  );
                },
                onDoubleTap: _onDoubleTap,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Hero(
                      tag: 'post_image_${widget.post.id}',
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: widget.post.mediaThumbUrl != null
                            ? kIsWeb
                                ? Image.network(
                                    widget.post.mediaThumbUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) => const Icon(Icons.error),
                                    loadingBuilder: (context, child, loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return const Center(child: CircularProgressIndicator());
                                    },
                                  )
                                : CachedNetworkImage(
                                    imageUrl: widget.post.mediaThumbUrl!,
                                    fit: BoxFit.cover,
                                    memCacheWidth: cacheWidth,
                                    placeholder: (context, url) => const Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                    errorWidget: (context, url, error) => const Icon(Icons.error),
                                  )
                            : const ColoredBox(
                                color: Colors.grey,
                                child: Icon(Icons.image_not_supported, size: 50),
                              ),
                      ),
                    ),
                    IgnorePointer(
                      child: ScaleTransition(
                        scale: _heartScale,
                        child: const Icon(
                          Icons.favorite,
                          color: Colors.white,
                          size: 120,
                          shadows: [Shadow(color: Colors.black54, blurRadius: 20)],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              
              // Footer Section
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            IconButton(
                              icon: Icon(
                                widget.post.isLikedLocally ? Icons.favorite : Icons.favorite_border,
                                color: widget.post.isLikedLocally ? Colors.redAccent : Colors.white,
                                size: 32,
                              ),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: _onLikePressed,
                            ),
                            const SizedBox(width: 16),
                            IconButton(
                              icon: const Icon(Icons.send_outlined, color: Colors.white, size: 30),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                Share.share('Check out this amazing post! ${widget.post.mediaRawUrl ?? widget.post.mediaMobileUrl}');
                              },
                            ),
                          ],
                        ),
                    IconButton(
                      icon: Icon(
                        isSaved ? Icons.bookmark : Icons.bookmark_border, 
                        color: isSaved ? Colors.amber : Colors.white, 
                        size: 32,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        ref.read(savedPostsProvider.notifier).toggleSave(widget.post);
                      },
                    ),
                  ],
                ),
                    const SizedBox(height: 12),
                    Text(
                      '${widget.post.likeCount} likes',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 6),
                    RichText(
                      text: const TextSpan(
                        style: TextStyle(color: Colors.white, fontSize: 14),
                        children: [
                          TextSpan(text: 'flutter_dev ', style: TextStyle(fontWeight: FontWeight.bold)),
                          TextSpan(text: 'Building high-performance social feeds with Riverpod and Supabase! 🚀'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Posted ${widget.post.createdAt.toLocal().toString().split(' ')[0]}',
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
