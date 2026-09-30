class ApiConsts {
  static const String graphQlUrl = String.fromEnvironment(
    'LISTE_GRAPHQL_URL',
    defaultValue: 'https://api.taddy.org/graphql',
  );

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://mgvsneoaiwwytwzpjjba.supabase.co',
  );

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
    {
      "apiKey":
          "e2caca88ba08b135247eaf06983a096c024b308682e84a3366214d73f82c7b536d768799947dbc6370f598a834943046c5",
      "userId": "5528",
    },
    {
      "apiKey":
          "60e4a769ffed5486b8b1722d9670ed912cdb6645135ebb7a84d5bc4445e6b4547f2073d65d67ccc5fff4c492d987bf86dd",
      "userId": "5529",
    },
    {
      "apiKey":
          "cad0417589f4b4e35f1265dbb6b86e4fe7705d27a62af4f8eb0d6c7cfb28f7a65d36341dc5524a0fac303cb43fcf9f8a4e",
      "userId": "4382",
    },
  ];

  static int currentIndex = 0;

  static Map<String, String> get current => keys[currentIndex];

  static void nextKey() {
    currentIndex = (currentIndex + 1) % keys.length;
  }
}
