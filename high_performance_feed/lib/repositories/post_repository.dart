import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/post.dart';

class PostRepository {
  final SupabaseClient _supabase;

  PostRepository(this._supabase);

  Future<List<Post>> fetchPosts(int from, int to) async {
    final response = await _supabase
        .from('posts')
        .select()
        .order('created_at', ascending: false)
        .range(from, to);
    return (response as List).map((e) => Post.fromJson(e)).toList();
  }

  Future<void> toggleLike(String postId, String userId) async {
    await _supabase.rpc('toggle_like', params: {
      'p_post_id': postId,
      'p_user_id': userId,
    });
  }
}
