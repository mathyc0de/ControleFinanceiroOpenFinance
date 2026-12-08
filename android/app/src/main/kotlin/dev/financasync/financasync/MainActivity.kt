package dev.financasync.financasync

import android.content.ComponentName
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// FragmentActivity: exigida pelo local_auth (diálogo de biometria/PIN do bloqueio).
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "financasync/app_icon").setMethodCallHandler { call, result ->
            when (call.method) {
                "setLevel" -> {
                    val level = call.arguments as? Int
                    if (level == null || level !in LEVELS) {
                        result.error("nivel_invalido", "nível de ícone inválido: ${call.arguments}", null)
                    } else {
                        setIconLevel(level)
                        result.success(null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    /** Liga o alias do nível pedido e desliga os outros (lib/data/app_icon.dart). */
    private fun setIconLevel(level: Int) {
        // liga o novo antes de desligar os outros: o app nunca fica sem ícone
        for (other in listOf(level) + LEVELS.filter { it != level }) {
            val wanted = other == level
            if (isEnabled(other) == wanted) continue
            val state = if (wanted) PackageManager.COMPONENT_ENABLED_STATE_ENABLED else PackageManager.COMPONENT_ENABLED_STATE_DISABLED
            packageManager.setComponentEnabledSetting(alias(other), state, PackageManager.DONT_KILL_APP)
        }
    }

    private fun isEnabled(level: Int): Boolean =
        when (packageManager.getComponentEnabledSetting(alias(level))) {
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED -> true
            PackageManager.COMPONENT_ENABLED_STATE_DEFAULT -> level == DEFAULT_LEVEL
            else -> false
        }

    // o alias fica no pacote da MainActivity (o namespace), que não muda com o applicationId
    private fun alias(level: Int) = ComponentName(this, "${javaClass.name.substringBeforeLast('.')}.IconLevel$level")

    private companion object {
        val LEVELS = listOf(100, 75, 50, 25)
        const val DEFAULT_LEVEL = 75 // o alias ligado no AndroidManifest
    }
}
