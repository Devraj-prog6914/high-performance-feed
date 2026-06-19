import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mocktail/mocktail.dart';
import 'package:high_performance_feed/models/post.dart';
import 'package:high_performance_feed/providers/feed_provider.dart';
import 'package:high_performance_feed/repositories/post_repository.dart';
import 'package:easy_debounce/easy_debounce.dart';

class MockPostRepository extends Mock implements PostRepository {}

void main() {
  late MockPostRepository mockRepository;
  late FeedNotifier notifier;

  setUp(() {
    mockRepository = MockPostRepository();
    
    when(() => mockRepository.fetchPosts(any(), any()))
        .thenAnswer((_) async => [
              Post(id: '1', createdAt: DateTime.now(), likeCount: 5),
              Post(id: '2', createdAt: DateTime.now(), likeCount: 10),
            ]);
            
    final container = ProviderContainer(
      overrides: [
        postRepositoryProvider.overrideWithValue(mockRepository),
      ],
    );
    notifier = container.read(feedProvider.notifier);
  });
  
  tearDown(() {
    EasyDebounce.cancelAll();
  });

  test('fetchPosts populates state', () async {
    // Wait for initial fetch in build to complete
    await Future.delayed(const Duration(milliseconds: 100));
    
    expect(notifier.state.posts.length, 2);
    expect(notifier.state.isLoading, false);
    expect(notifier.state.hasMore, false);
  });

  test('toggleLike updates optimistically and calls repository', () async {
    await Future.delayed(const Duration(milliseconds: 100));
    
    when(() => mockRepository.toggleLike(any(), any()))
        .thenAnswer((_) async {});

    bool errorCalled = false;
    notifier.toggleLike('1', (msg) {
      errorCalled = true;
    });

    expect(notifier.state.posts.first.isLikedLocally, true);
    expect(notifier.state.posts.first.likeCount, 6);

    await Future.delayed(const Duration(milliseconds: 600));

    verify(() => mockRepository.toggleLike('1', 'user_123')).called(1);
    expect(errorCalled, false);
  });

  test('toggleLike reverts on repository error', () async {
    await Future.delayed(const Duration(milliseconds: 100));
    
    when(() => mockRepository.toggleLike(any(), any()))
        .thenThrow(Exception('Network error'));

    bool errorCalled = false;
    notifier.toggleLike('1', (msg) {
      errorCalled = true;
    });

    expect(notifier.state.posts.first.isLikedLocally, true);
    expect(notifier.state.posts.first.likeCount, 6);

    await Future.delayed(const Duration(milliseconds: 600));

    expect(errorCalled, true);
    expect(notifier.state.posts.first.isLikedLocally, false);
    expect(notifier.state.posts.first.likeCount, 5);
  });
  
  test('spam clicking only calls repository once', () async {
    await Future.delayed(const Duration(milliseconds: 100));
    
    when(() => mockRepository.toggleLike(any(), any()))
        .thenAnswer((_) async {});

    for(int i=0; i<5; i++) {
      notifier.toggleLike('1', (_) {});
      await Future.delayed(const Duration(milliseconds: 50));
    }
    
    expect(notifier.state.posts.first.isLikedLocally, true);
    expect(notifier.state.posts.first.likeCount, 6);

    await Future.delayed(const Duration(milliseconds: 600));

    verify(() => mockRepository.toggleLike('1', 'user_123')).called(1);
  });
}
