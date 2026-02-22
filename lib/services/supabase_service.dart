import 'package:supabase_flutter/supabase_flutter.dart';

/// Singleton accessor for the Supabase client instance.
class SupabaseService {
  SupabaseService._();

  static SupabaseClient get client => Supabase.instance.client;

  // ── Convenience: current session / user ───────────────────
  static Session? get currentSession => client.auth.currentSession;
  static User? get currentUser => client.auth.currentUser;
}
