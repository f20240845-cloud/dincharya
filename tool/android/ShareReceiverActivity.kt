package __PACKAGE__

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.os.Bundle

/**
 * Receives text from other apps ("Add to Dincharya" in the text-selection menu, or Share),
 * stores it, and opens the app, which picks it up and shows it in the mic sheet.
 * Kept separate from MainActivity so the app never runs twice inside another app's task.
 */
class ShareReceiverActivity : Activity() {
    companion object {
        const val PREFS = "dincharya_share"
        const val KEY = "pending"
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val text: String? = when (intent?.action) {
            Intent.ACTION_SEND -> intent.getStringExtra(Intent.EXTRA_TEXT)
            Intent.ACTION_PROCESS_TEXT -> intent.getCharSequenceExtra(Intent.EXTRA_PROCESS_TEXT)?.toString()
            else -> null
        }
        if (!text.isNullOrBlank()) {
            getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString(KEY, text).commit()
        }
        val open = Intent(this, MainActivity::class.java).addFlags(
            Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
        )
        startActivity(open)
        finish()
    }
}
