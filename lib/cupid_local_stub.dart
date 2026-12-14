// No installed platform model was detected. Always retain local templates.
Future<bool> supportsLocalModel() async => false;
Future<String> askLocalModel(String prompt) async =>
    throw UnsupportedError('Local model unavailable');
