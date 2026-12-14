package app.hugshuffle.couples

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.hugshuffle.couples/widget")
            .setMethodCallHandler { call, result ->
                val message = call.arguments as? String
                if (call.method != "update" || message == null) {
                    result.notImplemented()
                } else {
                    val context = applicationContext
                    context.getSharedPreferences("couple_widget", MODE_PRIVATE)
                        .edit().putString("detail", message).apply()
                    val manager = AppWidgetManager.getInstance(context)
                    val ids = manager.getAppWidgetIds(ComponentName(context, CoupleWidget::class.java))
                    if (ids.isNotEmpty()) CoupleWidget().onUpdate(context, manager, ids)
                    result.success(null)
                }
            }
    }
}
