package app.downloadgram

import android.content.ClipboardManager
import android.content.Context
import android.os.Build

/** Reads text the user copied in another app, once per copy. */
class CopiedText(context: Context) {
    private val clipboard = context.getSystemService(ClipboardManager::class.java)
    private val memory = context.getSharedPreferences("copied_text", Context.MODE_PRIVATE)

    /** Returns null if there is nothing new that looks like an Instagram link. */
    fun takeInstagramLink(): String? {
        val description = clipboard.primaryClipDescription ?: return null
        if (description.extras?.getBoolean(SENSITIVE) == true) return null

        // Checking the time first means old text is not read again, which also
        // avoids Android's "pasted from your clipboard" message.
        val copiedAt =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) description.timestamp else 0L
        if (copiedAt > 0 && !isNew(copiedAt)) return null

        val text = clipboard.primaryClip?.getItemAt(0)?.text?.toString() ?: return null
        if (copiedAt == 0L && !isNew(text.hashCode().toLong())) return null
        return text.takeIf { it.contains("instagram.com/", ignoreCase = true) }
    }

    /** Remembers [id], and returns false if it was already the last one. */
    private fun isNew(id: Long): Boolean {
        if (memory.getLong(LAST_ID, 0) == id) return false
        memory.edit().putLong(LAST_ID, id).apply()
        return true
    }

    private companion object {
        const val LAST_ID = "last_id"

        /** Set by password managers. ClipDescription has it only on Android 13+. */
        const val SENSITIVE = "android.content.extra.IS_SENSITIVE"
    }
}
