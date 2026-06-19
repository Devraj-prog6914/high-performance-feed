import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/post.dart';

final savedPostsProvider = NotifierProvider<SavedPostsNotifier, List<Post>>(() {
  return SavedPostsNotifier();
});

class SavedPostsNotifier extends Notifier<List<Post>> {
  @override
  List<Post> build() {
    return [];
  }

  void toggleSave(Post post) {
    if (state.any((p) => p.id == post.id)) {
      state = state.where((p) => p.id != post.id).toList();
    } else {
      state = [post, ...state];
    }
  }

  bool isSaved(String id) {
    return state.any((p) => p.id == id);
  }
}
