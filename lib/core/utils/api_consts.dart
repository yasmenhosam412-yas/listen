// class ApiConsts {
//   static const apiKey =
//       'c034aedfa9d53a0dfb496b858ad3eb44193e5a3235b09894869a6b0c35879c45ecf26a8556b01e539a24115efcddbbd5f7';
//   static const userId = '3419';
//
//   static const apiKey2 =
//       '1ca2ca56da5aa9f213f1437d14851d00a4b4edbdf9941d3777ce6ace7f17732ea11767735465ac30290c06c2ff996eed44';
//   static const userId2 = '3469';
//
//   static const apiKey3 =
//       '6f6c524795a05913750282bffaff0dfa8c59651cc1f965b2883888c472d61546640f090ba999813a616c7b0ca10631332f';
//   static const userId3 = '3470';
//
//   static const apiKey4 =
//       'd5e9e9d1c1b372286276ea5c340521c850979190b7dd15080c6af26be2cfd8282ed3d729d0a8ff56f64c9ecce5828120df';
//   static const userId4 = '3471';
// }

class ApiConsts {
  static final keys = [
    // {'apiKey': 'c034aedfa9d53a0dfb496b858ad3eb44193e5a3235b09894869a6b0c35879c45ecf26a8556b01e539a24115efcddbbd5f7', 'userId': '3419'},
    // {'apiKey': '1ca2ca56da5aa9f213f1437d14851d00a4b4edbdf9941d3777ce6ace7f17732ea11767735465ac30290c06c2ff996eed44', 'userId': '3469'},
    // {'apiKey': '6f6c524795a05913750282bffaff0dfa8c59651cc1f965b2883888c472d61546640f090ba999813a616c7b0ca10631332f', 'userId': '3470'},
    {'apiKey': 'd5e9e9d1c1b372286276ea5c340521c850979190b7dd15080c6af26be2cfd8282ed3d729d0a8ff56f64c9ecce5828120df', 'userId': '3471'},
  ];

  static int currentIndex = 0;

  static Map<String, String> get current => keys[currentIndex];

  static void nextKey() {
    currentIndex = (currentIndex + 1) % keys.length;
  }
}
