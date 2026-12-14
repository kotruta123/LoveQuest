import 'dart:js_interop';

@JS('LanguageModel')
external JSObject? get _api;

@JS('LanguageModel.availability')
external JSPromise<JSString> _availability();

@JS('LanguageModel.create')
external JSPromise<_Model> _create();

extension type _Model(JSObject _) implements JSObject {
  external JSPromise<JSString> prompt(JSString input);
  external void destroy();
}

/// Skip browsers that require downloading a model. They retain local templates.
Future<bool> supportsLocalModel() async {
  try {
    if (_api == null) return false;
    return (await _availability().toDart).toDart == 'available';
  } catch (_) {
    return false;
  }
}

Future<String> askLocalModel(String prompt) async {
  if (!await supportsLocalModel()) throw StateError('No installed model');
  final session = await _create().toDart;
  try {
    final answer = await session
        .prompt(prompt.toJS)
        .toDart
        .timeout(const Duration(seconds: 25));
    return answer.toDart;
  } finally {
    session.destroy();
  }
}
