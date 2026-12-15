package com.yazilimkalitesi.stok_takip

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val exportRequest = 1201
    private var exportResult: MethodChannel.Result? = null
    private var exportContent: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "stok_takip/csv")
            .setMethodCallHandler { call, result ->
                val name = call.argument<String>("name")
                val content = call.argument<String>("content")
                when {
                    call.method != "save" -> result.notImplemented()
                    name == null || content == null -> result.error("ARGS", "CSV is missing.", null)
                    exportResult != null -> result.error("BUSY", "An export is already in progress.", null)
                    else -> {
                        exportResult = result
                        exportContent = content
                        val document = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "text/csv"
                            putExtra(Intent.EXTRA_TITLE, name)
                        }
                        try {
                            startActivityForResult(document, exportRequest)
                        } catch (error: Exception) {
                            exportResult = null
                            exportContent = null
                            result.error("PICKER", "Could not open the document picker.", null)
                        }
                    }
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != exportRequest) return
        val result = exportResult ?: return
        val content = exportContent
        exportResult = null
        exportContent = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null || content == null) {
            result.success(false)
            return
        }
        Thread {
            try {
                val output = contentResolver.openOutputStream(uri)
                    ?: throw IllegalStateException("Could not open the selected file.")
                output.bufferedWriter(Charsets.UTF_8).use { it.write(content) }
                runOnUiThread { result.success(true) }
            } catch (error: Exception) {
                runOnUiThread { result.error("WRITE", "Could not write the CSV file.", null) }
            }
        }.start()
    }
}
