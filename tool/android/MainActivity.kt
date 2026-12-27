package __PACKAGE__

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.speech.RecognizerIntent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Adds two things the Flutter side can't do alone:
 *  - "recognize": opens Google's (or the phone's default) voice typing popup and returns the words.
 *  - "takeShared": hands over text that ShareReceiverActivity received from another app.
 */
class MainActivity : FlutterActivity() {
    private val channelName = "dincharya/native"
    private val speechRequest = 4101
    private val googleApp = "com.google.android.googlequicksearchbox"
    private var pending: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "recognize" -> {
                    val language = call.argument<String>("language") ?: "en-IN"
                    val prompt = call.argument<String>("prompt") ?: "Speak now"
                    val preferGoogle = call.argument<Boolean>("google") ?: true
                    recognize(language, prompt, preferGoogle, result)
                }
                "takeShared" -> result.success(takeShared())
                else -> result.notImplemented()
            }
        }
    }

    private fun recognize(language: String, prompt: String, preferGoogle: Boolean, result: MethodChannel.Result) {
        if (pending != null) {
            result.error("busy", "Already listening", null)
            return
        }
        val other = if (language.startsWith("hi")) "en-IN" else "hi-IN"
        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, language)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_PREFERENCE, language)
            putExtra("android.speech.extra.EXTRA_ADDITIONAL_LANGUAGES", arrayOf(other))
            putExtra(RecognizerIntent.EXTRA_PROMPT, prompt)
            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
        }
        if (preferGoogle) {
            val google = Intent(intent).setPackage(googleApp)
            if (google.resolveActivity(packageManager) != null) intent.setPackage(googleApp)
        }
        if (intent.resolveActivity(packageManager) == null) {
            result.error("unavailable", "No voice typing app found on this phone", null)
            return
        }
        pending = result
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, speechRequest)
        } catch (e: ActivityNotFoundException) {
            pending = null
            result.error("unavailable", "No voice typing app found on this phone", null)
        } catch (e: SecurityException) {
            pending = null
            result.error("unavailable", "Voice typing is blocked on this phone", null)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == speechRequest) {
            val r = pending
            pending = null
            if (resultCode == Activity.RESULT_OK) {
                val list = data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)
                r?.success(list?.firstOrNull() ?: "")
            } else {
                r?.success(null)
            }
            return
        }
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
    }

    private fun takeShared(): String? {
        val prefs = getSharedPreferences(ShareReceiverActivity.PREFS, Context.MODE_PRIVATE)
        val text = prefs.getString(ShareReceiverActivity.KEY, null)
        if (text != null) prefs.edit().remove(ShareReceiverActivity.KEY).commit()
        return text
    }
}
