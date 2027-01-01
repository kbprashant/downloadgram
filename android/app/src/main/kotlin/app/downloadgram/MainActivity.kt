package app.downloadgram

import android.content.Intent
import android.webkit.CookieManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.io.File

/**
 * Gives Dart what only Android can do: shared and copied links
 * (link_receiver.dart), WebView cookies (session_store.dart) and saving to the
 * Downloads folder (media_saver.dart).
 */
class MainActivity : FlutterActivity() {
    private val copiedText by lazy { CopiedText(this) }
    private var channel: MethodChannel? = null
    private var openedByShare = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        openedByShare = isShare(intent)
        channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "app.downloadgram/links",
        ).apply {
            setMethodCallHandler { call, result ->
                if (call.method == "getInitialText") {
                    result.success(takeSharedText(intent))
                } else {
                    result.notImplemented()
                }
            }
        }

        // The WebView plugin corrupts cookie values that contain "=",
        // so the login session is read straight from Android.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "app.downloadgram/cookies",
        ).setMethodCallHandler { call, result ->
            if (call.method == "getCookies") {
                result.success(CookieManager.getInstance().getCookie(call.arguments as String))
            } else {
                result.notImplemented()
            }
        }

        // Runs on a background thread, so copying a video never freezes the UI.
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        val downloadsFolder = DownloadsFolder(applicationContext)
        MethodChannel(
            messenger,
            "app.downloadgram/downloads",
            StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue(),
        ).setMethodCallHandler { call, result ->
            if (call.method == "save") {
                try {
                    downloadsFolder.save(
                        File(call.argument<String>("path")!!),
                        call.argument<String>("mimeType")!!,
                    )
                    result.success(null)
                } catch (error: Exception) {
                    result.error("save_failed", error.message, null)
                }
            } else {
                result.notImplemented()
            }
        }
    }

    /** Called when something is shared while the app is already open. */
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        openedByShare = isShare(intent)
        takeSharedText(intent)?.let { channel?.invokeMethod("onSharedText", it) }
    }

    /** Android only allows reading the clipboard once the app has focus. */
    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (!hasFocus) return
        if (openedByShare) {
            openedByShare = false // The shared link matters more than a copied one.
            return
        }
        // If Flutter is still starting, it holds this message until it is ready.
        copiedText.takeInstagramLink()?.let { channel?.invokeMethod("onCopiedText", it) }
    }

    private fun isShare(intent: Intent): Boolean {
        val isOldIntent = intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        return intent.action == Intent.ACTION_SEND && !isOldIntent
    }

    /** Returns the shared text once, so that it is never handled twice. */
    private fun takeSharedText(intent: Intent): String? {
        if (!isShare(intent)) return null
        return intent.getStringExtra(Intent.EXTRA_TEXT)
            .also { intent.removeExtra(Intent.EXTRA_TEXT) }
    }
}
