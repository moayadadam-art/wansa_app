import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// عميل Supabase الرئيسي
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

/// مراقبة تغيرات حالة المصادقة لحظياً
final authStateProvider = StreamProvider<AuthState>((ref) {
  return ref.watch(supabaseClientProvider).auth.onAuthStateChange;
});

/// المستخدم الحالي (أو null إن لم يكن مسجلاً)
final currentUserProvider = Provider<User?>((ref) {
  final authState = ref.watch(authStateProvider).asData?.value;
  return authState?.session?.user ??
      ref.watch(supabaseClientProvider).auth.currentUser;
});
