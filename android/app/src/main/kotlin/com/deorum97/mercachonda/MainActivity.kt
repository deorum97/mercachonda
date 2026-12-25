package com.deorum97.mercachonda

import android.content.ActivityNotFoundException
import android.content.Intent
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mercachonda/instalador")
            .setMethodCallHandler { llamada, respuesta ->
                if (llamada.method != "instalar") {
                    respuesta.notImplemented()
                    return@setMethodCallHandler
                }
                try {
                    instalar(File(llamada.arguments as String))
                    respuesta.success(null)
                } catch (error: ActivityNotFoundException) {
                    respuesta.error("sin_instalador", error.message, null)
                } catch (error: IllegalArgumentException) {
                    // El archivo no está en la carpeta que comparte ProveedorApk.
                    respuesta.error("archivo", error.message, null)
                }
            }
    }

    /** Abre el instalador del sistema, que pide permiso y confirmación. */
    private fun instalar(apk: File) {
        val uri = FileProvider.getUriForFile(this, "$packageName.actualizacion", apk)
        startActivity(
            Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, "application/vnd.android.package-archive")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION),
        )
    }
}

/** Clase propia para no chocar con el FileProvider de otros paquetes. */
class ProveedorApk : FileProvider()
