package com.auburn.lab.auburn_gym_week

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

/**
 * The Android side of Auburn's provider host. It finds every app that declares the contract's provider, passes
 * calls and file copies through, and opens a provider's sync screen. It knows no provider by name.
 */
class MainActivity : FlutterActivity() {
    private val io = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "auburn/providers").setMethodCallHandler { call, result ->
            fun background(work: () -> Any?) = io.execute {
                try {
                    val value = work()
                    main.post { result.success(value) }
                } catch (e: Exception) {
                    main.post { result.error(e.javaClass.simpleName, e.message, null) }
                }
            }
            when (call.method) {
                "discover" -> background { discover() }
                "call" -> background {
                    val extras = Bundle().apply { call.argument<Int>("limit")?.let { putInt("limit", it) } }
                    contentResolver.call(
                        Uri.parse("content://" + call.argument<String>("authority")),
                        call.argument<String>("method")!!,
                        call.argument<String>("arg"),
                        extras,
                    )?.getString("json")
                }
                "copy" -> background {
                    val dest = File(call.argument<String>("dest")!!)
                    dest.parentFile?.mkdirs()
                    val tmp = File(dest.path + ".part")
                    val input = contentResolver.openInputStream(Uri.parse(call.argument<String>("uri")))
                        ?: throw IllegalStateException("no file")
                    input.use { i -> tmp.outputStream().use { o -> i.copyTo(o, 64 * 1024) } }
                    if (!tmp.renameTo(dest)) throw IllegalStateException("could not keep ${dest.name}")
                    dest.length()
                }
                "openSync" -> {
                    try {
                        startActivity(Intent(ACTION_SYNC).setPackage(call.argument<String>("package")))
                        result.success(null)
                    } catch (e: Exception) {
                        result.error(e.javaClass.simpleName, e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun discover(): List<Map<String, Any>> {
        val pm = packageManager
        return pm.queryIntentContentProviders(Intent(ACTION_DATA), 0)
            .mapNotNull { it.providerInfo }
            .filter { it.packageName != packageName }
            .map { info ->
                val sync = pm.queryIntentActivities(Intent(ACTION_SYNC).setPackage(info.packageName), 0).isNotEmpty()
                mapOf(
                    "authority" to info.authority.substringBefore(';'),
                    "package" to info.packageName,
                    "label" to info.loadLabel(pm).toString(),
                    "hasSync" to sync,
                )
            }
    }

    companion object {
        const val ACTION_DATA = "app.auburn.provider.DATA"
        const val ACTION_SYNC = "app.auburn.provider.SYNC"
    }
}
