class ApiConsts {
  /// Podcast catalog GraphQL endpoint (Taddy-compatible by default).
  /// Build override: `flutter run --dart-define=LISTE_GRAPHQL_URL=https://your.api/graphql`
  static const String graphQlUrl = String.fromEnvironment(
    'LISTE_GRAPHQL_URL',
    defaultValue: 'https://api.taddy.org/graphql',
  );

  /// Supabase project URL for Edge Functions (episode broadcast delivery).
  /// Override: `--dart-define=SUPABASE_URL=https://xxxx.supabase.co`
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://mgvsneoaiwwytwzpjjba.supabase.co',
  );

  /// Supabase anon / publishable key (safe for client apps).
  /// Override: `--dart-define=SUPABASE_ANON_KEY=...`
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_PkdM1hTy3hFrGOFNY306qQ_2bRS32X7',
  );

  static bool get hasSupabase =>
      supabaseUrl.trim().isNotEmpty && supabaseAnonKey.trim().isNotEmpty;

  static const String geminiApiKey = "AIzaSyAEsd4GHYLcAIBdtIgEn5Ev27I-t0Dtg7g";

  static final keys = [
    {
      'apiKey':
          'c034aedfa9d53a0dfb496b858ad3eb44193e5a3235b09894869a6b0c35879c45ecf26a8556b01e539a24115efcddbbd5f7',
      'userId': '3419',
    },
    {
      'apiKey':
          '1ca2ca56da5aa9f213f1437d14851d00a4b4edbdf9941d3777ce6ace7f17732ea11767735465ac30290c06c2ff996eed44',
      'userId': '3469',
    },
    {
      'apiKey':
          '6f6c524795a05913750282bffaff0dfa8c59651cc1f965b2883888c472d61546640f090ba999813a616c7b0ca10631332f',
      'userId': '3470',
    },
    {
      'apiKey':
          'd5e9e9d1c1b372286276ea5c340521c850979190b7dd15080c6af26be2cfd8282ed3d729d0a8ff56f64c9ecce5828120df',
      'userId': '3471',
    },
    {
      "apiKey":
          "b0961eb451997a5bc4f5a4a6d00c897bd0ae8aca013f95f3610854f388677eaf0b07ff47c813c3f494b1fbede569ca0179",
      "userId": "4432",
    },
  ];

  static int currentIndex = 0;

  static Map<String, String> get current => keys[currentIndex];

  static void nextKey() {
    currentIndex = (currentIndex + 1) % keys.length;
  }
}
