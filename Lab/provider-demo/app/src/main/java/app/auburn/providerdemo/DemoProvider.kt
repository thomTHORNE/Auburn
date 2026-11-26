package app.auburn.providerdemo

import android.content.ContentProvider
import android.content.ContentValues
import android.content.pm.PackageManager
import android.database.Cursor
import android.net.Uri
import android.os.Bundle
import android.os.ParcelFileDescriptor
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.io.FileNotFoundException
import java.security.MessageDigest

/**
 * A provider installed beside Auburn, for the spike's second question: does Auburn take a provider it was never
 * built with? It serves one run and one note file, through the same contract WatchSync serves.
 */
class DemoProvider : ContentProvider() {

    override fun onCreate(): Boolean = true

    private fun note(): File {
        val f = File(requireNotNull(context).filesDir, "note.txt")
        if (!f.exists()) f.writeText("A run served by the provider demo, to show Auburn takes a provider it was not built with.\n")
        return f
    }

    private fun sha256(f: File) = MessageDigest.getInstance("SHA-256").digest(f.readBytes()).joinToString("") { "%02x".format(it) }

    override fun call(method: String, arg: String?, extras: Bundle?): Bundle {
        val ctx = requireNotNull(context)
        if (ctx.checkCallingPermission(PERMISSION) != PackageManager.PERMISSION_GRANTED) throw SecurityException("Only Auburn may read this")
        val json = when (method) {
            "describe" -> JSONObject().put("contract", 1).put("id", ctx.packageName).put("name", "Provider demo")
                .put("version", "0.1.0").put("kinds", JSONArray(listOf("session"))).put("sync", false)
            "changes" -> {
                val cursor = arg?.toLongOrNull() ?: 0L
                val records = JSONArray()
                if (cursor < 1) {
                    val f = note()
                    records.put(JSONObject()
                        .put("id", "demo/run-1")
                        .put("revision", "1")
                        .put("kind", "session")
                        .put("at", "2026-11-21T06:30:00Z")
                        .put("device", "demo:0001")
                        .put("files", JSONArray().put(JSONObject().put("name", "note.txt").put("type", "text/plain")
                            .put("size", f.length()).put("sha256", sha256(f))))
                        .put("summary", JSONObject().put("sport", 1).put("subSport", 0).put("startedAt", "2026-11-21T06:30:00Z")
                            .put("durationS", 1500.0).put("distanceM", 4200.0).put("hrAvgBpm", 141)))
                }
                JSONObject().put("records", records).put("cursor", "1").put("more", false)
            }
            else -> throw IllegalArgumentException("Unknown method $method")
        }
        return Bundle().apply { putString("json", json.toString()) }
    }

    override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor {
        val s = uri.pathSegments
        if (mode != "r" || s.size != 3 || s[0] != "file" || s[1] != "demo/run-1" || s[2] != "note.txt") throw FileNotFoundException("$uri")
        return ParcelFileDescriptor.open(note(), ParcelFileDescriptor.MODE_READ_ONLY)
    }

    override fun getType(uri: Uri): String = "text/plain"
    override fun query(uri: Uri, p: Array<out String>?, s: String?, a: Array<out String>?, o: String?): Cursor? = null
    override fun insert(uri: Uri, values: ContentValues?): Uri? = null
    override fun delete(uri: Uri, s: String?, a: Array<out String>?): Int = 0
    override fun update(uri: Uri, values: ContentValues?, s: String?, a: Array<out String>?): Int = 0

    companion object {
        const val PERMISSION = "app.auburn.permission.READ_PROVIDERS"
    }
}
