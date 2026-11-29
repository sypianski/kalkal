package app.sypianski.kalkal

import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Flutter has no `update: slow` media query; e-ink phones and readers
        // are recognised by their maker so the e-ink look can switch on by itself.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.sypianski.kalkal/display")
            .setMethodCallHandler { call, result ->
                if (call.method == "isEink") result.success(isEinkDevice()) else result.notImplemented()
            }
    }

    private fun isEinkDevice(): Boolean = EinkDevices.matches(
        manufacturer = Build.MANUFACTURER ?: "",
        brand = Build.BRAND ?: "",
        model = Build.MODEL ?: "",
        device = Build.DEVICE ?: "",
    )
}

/**
 * Allowlist of Android e-ink devices — Android cannot report the panel type.
 * Sources: KOReader's DeviceInfo.kt (koreader/android-luajit-launcher) and the
 * lists derived from it in WordPress-Android (PR 22663) and Readest (PR 6392).
 * The Settings "E-ink?" entry covers anything still missing.
 */
object EinkDevices {
    // Makers and brands that sell only e-ink devices (matched in MANUFACTURER + BRAND).
    private val einkOnly = listOf(
        "onyx", "boox", "bigme", "supernote", "ratta",
        "meebook", "haoqing", // Meebook's manufacturer string
        "boyue", "boeye", "likebook",
        "pocketbook", "tolino", "kobo", "barnesandnoble", "nook",
        "hanvon", "hyread", "dasung", "moan", "crema", "inkbook", "artatech",
        "topjoy", "viwoods", "mobiscribe", "bookeen",
    )

    // Model/device tokens that are e-ink whoever the maker claims to be
    // (several readers report the SoC vendor, e.g. "rockchip", as manufacturer).
    private val einkModels = listOf("inkpalm", "moaan", "xiaomi_reader")

    // Mixed-lineup makers: e-ink only with these models (MODEL or DEVICE).
    private val einkModelsOf = mapOf(
        "hisense" to listOf(
            "a5pro", "a5 pro", "a7cc", // A5 Pro / A5 Pro CC, A7 CC
            "hlte202n", // A5
            "hlte556n", // A9
            "hitv205n", // Touch Lite
        ),
    )

    fun matches(manufacturer: String, brand: String, model: String, device: String): Boolean {
        val maker = "$manufacturer $brand".lowercase(Locale.US)
        val ids = "$model $device".lowercase(Locale.US)
        if (einkOnly.any { maker.contains(it) }) return true
        if (einkModels.any { ids.contains(it) }) return true
        return einkModelsOf.any { (m, models) -> maker.contains(m) && models.any { ids.contains(it) } }
    }
}
