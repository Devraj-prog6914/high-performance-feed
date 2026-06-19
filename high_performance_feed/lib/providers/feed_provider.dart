import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_debounce/easy_debounce.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/post.dart';
import '../repositories/post_repository.dart';

final postRepositoryProvider = Provider<PostRepository>((ref) {
  return PostRepository(Supabase.instance.client);
});

class FeedState {
  final List<Post> posts;
  final bool isLoading;
  final bool hasMore;
  final String? error;

  FeedState({
    this.posts = const [],
    this.isLoading = false,
    this.hasMore = true,
    this.error,
  });

  FeedState copyWith({
    List<Post>? posts,
    bool? isLoading,
    bool? hasMore,
    String? error,
  }) {
    return FeedState(
      posts: posts ?? this.posts,
      isLoading: isLoading ?? this.isLoading,
      hasMore: hasMore ?? this.hasMore,
      error: error,
    );
  }
}

class FeedNotifier extends Notifier<FeedState> {
  static const int _pageSize = 10;
  final String _testUserId = 'user_123';

  @override
  FeedState build() {
    Future.microtask(() => fetchPosts());
    return FeedState();
  }

  Future<void> fetchPosts({bool isRefresh = false}) async {
    if (state.isLoading || (!state.hasMore && !isRefresh)) return;

    state = state.copyWith(isLoading: true, error: null);

    try {
      final repository = ref.read(postRepositoryProvider);
      final int from = isRefresh ? 0 : state.posts.length;
      final int to = from + _pageSize - 1;

      final newPosts = await repository.fetchPosts(from, to);

      state = state.copyWith(
        posts: isRefresh ? newPosts : [...state.posts, ...newPosts],
        isLoading: false,
        hasMore: newPosts.length == _pageSize,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> refresh() => fetchPosts(isRefresh: true);

  void toggleLike(String postId, void Function(String) onErrorRevert) {
    final postIndex = state.posts.indexWhere((p) => p.id == postId);
    if (postIndex == -1) return;

    final post = state.posts[postIndex];
    final bool wasLiked = post.isLikedLocally;
    final int newLikeCount = wasLiked ? post.likeCount - 1 : post.likeCount + 1;

    final updatedPost = post.copyWith(
      isLikedLocally: !wasLiked,
      likeCount: newLikeCount,
    );

    final newPosts = [...state.posts];
    newPosts[postIndex] = updatedPost;
    
    state = state.copyWith(posts: newPosts);

    EasyDebounce.debounce(
      'like_$postId',
      const Duration(milliseconds: 500),
      () async {
        try {
          final repository = ref.read(postRepositoryProvider);
          await repository.toggleLike(postId, _testUserId);
        } catch (e) {
          onErrorRevert('Network error. Reverting like.');
          
          final revertIndex = state.posts.indexWhere((p) => p.id == postId);
          if (revertIndex != -1) {
            final revertPost = state.posts[revertIndex];
            final revertedPost = revertPost.copyWith(
              isLikedLocally: wasLiked,
              likeCount: wasLiked ? revertPost.likeCount + 1 : revertPost.likeCount - 1,
            );
            final revertedPosts = [...state.posts];
            revertedPosts[revertIndex] = revertedPost;
            state = state.copyWith(posts: revertedPosts);
          }
        }
      },
    );
  }
}

final feedProvider = NotifierProvider<FeedNotifier, FeedState>(() {
  return FeedNotifier();
});
