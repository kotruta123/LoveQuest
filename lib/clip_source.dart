// Platform adapters keep local clip bytes off the network, including on web.
export 'clip_source_mobile.dart'
    if (dart.library.js_interop) 'clip_source_web.dart';
