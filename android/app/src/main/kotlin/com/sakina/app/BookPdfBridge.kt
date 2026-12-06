package com.sakina.app

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.concurrent.Executors
import kotlin.math.roundToInt

internal class BookPdfBridge(
    context: Context,
    messenger: BinaryMessenger,
    private val setFullscreen: (Boolean) -> Unit
) {
    private val app = context.applicationContext
    private val channel = MethodChannel(messenger, "com.sakina.app/book_pdf")
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    @Volatile private var closed = false

    init {
        channel.setMethodCallHandler { call, result ->
            if (call.method == "setFullscreen") {
                setFullscreen(call.arguments == true)
                result.success(null)
                return@setMethodCallHandler
            }
            if (call.method != "renderPage") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val book = call.argument<String>("book")
            val page = call.argument<Int>("page")
            val filename = when (book) {
                "mushaf" -> "mushaf.pdf"
                else -> null
            }
            if (filename == null || page == null || page < 1) {
                result.error("BAD_PAGE", null, null)
                return@setMethodCallHandler
            }
            worker.execute {
                if (closed) return@execute
                try {
                    val bytes = render(filename, page)
                    main.post { if (!closed) result.success(bytes) }
                } catch (error: Exception) {
                    main.post { if (!closed) result.error("PDF_RENDER", error.message, null) }
                }
            }
        }
    }

    private fun render(filename: String, page: Int): ByteArray {
        val folder = File(app.cacheDir, "books-v1").apply { mkdirs() }
        val pdf = File(folder, filename)
        if (!pdf.isFile) {
            val temporary = File(folder, "$filename.tmp")
            try {
                temporary.outputStream().use { output ->
                    val assets = if (filename == "mushaf.pdf") {
                        (0..5).map { "mushaf.pdf.%02d".format(java.util.Locale.US, it) }
                    } else {
                        listOf(filename)
                    }
                    for (asset in assets) {
                        app.assets.open("flutter_assets/assets/books/$asset").use {
                            it.copyTo(output)
                        }
                    }
                }
                check(temporary.renameTo(pdf))
            } finally {
                if (temporary.exists()) temporary.delete()
            }
        }
        val fd = ParcelFileDescriptor.open(pdf, ParcelFileDescriptor.MODE_READ_ONLY)
        val renderer = try {
            PdfRenderer(fd)
        } catch (error: Exception) {
            fd.close()
            throw error
        }
        return renderer.use {
            it.openPage(page - 1).use { sheet ->
                val scale = 1900f / maxOf(sheet.width, sheet.height)
                val bitmap = Bitmap.createBitmap(
                    (sheet.width * scale).roundToInt().coerceAtLeast(1),
                    (sheet.height * scale).roundToInt().coerceAtLeast(1),
                    Bitmap.Config.ARGB_8888
                )
                try {
                    bitmap.eraseColor(Color.WHITE)
                    sheet.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                    ByteArrayOutputStream().use { output ->
                        check(bitmap.compress(Bitmap.CompressFormat.PNG, 100, output))
                        output.toByteArray()
                    }
                } finally {
                    bitmap.recycle()
                }
            }
        }
    }

    fun close() {
        closed = true
        channel.setMethodCallHandler(null)
        worker.shutdown()
    }
}
