import 'package:flutter/foundation.dart';
import 'package:liste/core/utils/api_consts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Initializes Supabase when URL/anon key are provided via `--dart-define`.
Future<void> initSupabaseIfConfigured() async {
  if (!ApiConsts.hasSupabase) {
    if (kDebugMode) {
      debugPrint(
        'Supabase skipped: set SUPABASE_URL and SUPABASE_ANON_KEY dart-defines '
        'to deliver episode broadcasts via Edge Functions.',
      );
    }
    return;
  }

  await Supabase.initialize(
    url: "https://mgvsneoaiwwytwzpjjba.supabase.co",
    publishableKey: "sb_publishable_PkdM1hTy3hFrGOFNY306qQ_2bRS32X7",
  );
  if (kDebugMode) {
    debugPrint('Supabase initialized for Edge Functions.');
  }
}

bool get isSupabaseReady {
  if (!ApiConsts.hasSupabase) return false;
  try {
    Supabase.instance.client;
    return true;
  } catch (_) {
    return false;
  }
}
