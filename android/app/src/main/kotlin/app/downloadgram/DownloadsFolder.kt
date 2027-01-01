package app.downloadgram

import android.content.ContentValues
import android.content.Context
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import java.io.File
import java.io.IOException

/** Copies finished downloads to Download/Downloadgram on the phone. */
class DownloadsFolder(private val context: Context) {
    fun save(source: File, mimeType: String) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            saveWithMediaStore(source, mimeType)
        } else {
            saveDirectly(source, mimeType)
        }
    }

    /** Android 10 and newer: needs no storage permission. */
    private fun saveWithMediaStore(source: File, mimeType: String) {
        val resolver = context.contentResolver
        val details = ContentValues().apply {
            put(MediaStore.Downloads.DISPLAY_NAME, source.name)
            put(MediaStore.Downloads.MIME_TYPE, mimeType)
            put(
                MediaStore.Downloads.RELATIVE_PATH,
                "${Environment.DIRECTORY_DOWNLOADS}/$FOLDER",
            )
            // Hides the file from other apps until it is complete.
            put(MediaStore.Downloads.IS_PENDING, 1)
        }
        val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, details)
            ?: throw IOException("Could not create the file")
        try {
            val output = resolver.openOutputStream(uri)
                ?: throw IOException("Could not open the file")
            output.use { out -> source.inputStream().use { it.copyTo(out) } }
            val done = ContentValues().apply { put(MediaStore.Downloads.IS_PENDING, 0) }
            resolver.update(uri, done, null, null)
        } catch (error: Exception) {
            resolver.delete(uri, null, null)
            throw error
        }
    }

    /** Android 9 and older: needs the storage permission. */
    private fun saveDirectly(source: File, mimeType: String) {
        val downloads =
            Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
        val target = File(File(downloads, FOLDER), source.name)
        source.copyTo(target, overwrite = true)
        // Makes the file show up in gallery apps.
        MediaScannerConnection.scanFile(
            context,
            arrayOf(target.path),
            arrayOf(mimeType),
            null,
        )
    }

    private companion object {
        const val FOLDER = "Downloadgram"
    }
}
