// ============================================================================
//  MainActivity.kt
//
//  Two MethodChannels:
//   1. com.filcon.app/scanner  — routes to C++ JNI scanner engine
//   2. com.filcon.app/utils    — utility ops (content URI → bytes)
//
//  BUG FIX: Added readContentUri handler so the ViewModel can resolve
//  content:// gallery URIs into byte arrays that get written to cache
//  as real files before being passed to the C++ engine.
// ============================================================================

package com.filcon.app

import android.content.ContentResolver
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.os.Handler
import android.os.Looper
import java.io.ByteArrayOutputStream
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {

    companion object {
        private const val SCANNER_CHANNEL = "com.filcon.app/scanner"
        private const val UTILS_CHANNEL   = "com.filcon.app/utils"

        init { System.loadLibrary("scanner_engine") }
    }

    // ── JNI declarations ────────────────────────────────────────────────────
    external fun renderStack(imagePath: String, stackJson: String): String
    external fun detectEdges(imagePath: String): String
    external fun perspectiveWarp(imagePath: String, cornersJson: String): String
    external fun removeShadow(imagePath: String): String
    external fun magicColor(imagePath: String): String
    external fun generateFilterPreviews(imagePath: String): String
    external fun applyFilter(imagePath: String, filterName: String): String

    private val executor    = Executors.newCachedThreadPool()
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        setupScannerChannel(flutterEngine)
        setupUtilsChannel(flutterEngine)
    }

    // ── 1. Scanner channel ───────────────────────────────────────────────────
    private fun setupScannerChannel(engine: FlutterEngine) {
        MethodChannel(engine.dartExecutor.binaryMessenger, SCANNER_CHANNEL)
            .setMethodCallHandler { call, result ->
                executor.execute {
                    try {
                        val output: Any = when (call.method) {
                            "detectEdges" -> {
                                val path = call.argument<String>("imagePath")!!
                                detectEdges(path)
                            }
                            "perspectiveWarp" -> {
                                val path    = call.argument<String>("imagePath")!!
                                val corners = call.argument<String>("cornersJson")!!
                                perspectiveWarp(path, corners)
                            }
                            "removeShadow" -> {
                                val path = call.argument<String>("imagePath")!!
                                removeShadow(path)
                            }
                            "magicColor" -> {
                                val path = call.argument<String>("imagePath")!!
                                magicColor(path)
                            }
                            "generateFilterPreviews" -> {
                                val path = call.argument<String>("imagePath")!!
                                generateFilterPreviews(path)
                            }
                            "applyFilter" -> {
                                val path   = call.argument<String>("imagePath")!!
                                val filter = call.argument<String>("filterName")!!
                                applyFilter(path, filter)
                            }
                            "renderStack" -> {
                                val path  = call.argument<String>("imagePath")!!
                                val stack = call.argument<String>("stackJson")!!
                                renderStack(path, stack)
                            }
                            else -> throw UnsupportedOperationException(
                                "Unknown scanner method: ${call.method}"
                            )
                        }
                        mainHandler.post { result.success(output) }
                    } catch (e: Exception) {
                        mainHandler.post {
                            result.error("SCANNER_ERROR", e.message, null)
                        }
                    }
                }
            }
    }

    // ── 2. Utils channel ─────────────────────────────────────────────────────
    // FIX: reads a content:// URI and returns raw bytes to Flutter/Dart
    // so the ViewModel can write them to a cache file and pass the path to C++
    private fun setupUtilsChannel(engine: FlutterEngine) {
        MethodChannel(engine.dartExecutor.binaryMessenger, UTILS_CHANNEL)
            .setMethodCallHandler { call, result ->
                executor.execute {
                    try {
                        when (call.method) {
                            "readContentUri" -> {
                                val uriString = call.argument<String>("uri")!!
                                val uri       = Uri.parse(uriString)
                                val bytes     = readBytesFromUri(uri)
                                mainHandler.post { result.success(bytes) }
                            }
                            else -> mainHandler.post {
                                result.notImplemented()
                            }
                        }
                    } catch (e: Exception) {
                        mainHandler.post {
                            result.error("UTILS_ERROR", e.message, null)
                        }
                    }
                }
            }
    }

    private fun readBytesFromUri(uri: Uri): ByteArray {
        val resolver: ContentResolver = contentResolver
        val input = resolver.openInputStream(uri)
            ?: throw IllegalArgumentException("Cannot open URI: $uri")
        val buffer = ByteArrayOutputStream()
        input.use { stream ->
            val chunk = ByteArray(8192)
            var read: Int
            while (stream.read(chunk).also { read = it } != -1) {
                buffer.write(chunk, 0, read)
            }
        }
        return buffer.toByteArray()
    }
}