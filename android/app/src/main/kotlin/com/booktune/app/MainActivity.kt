package com.booktune.app

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import androidx.annotation.NonNull
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// AudioServiceActivity est OBLIGATOIRE pour audio_service : il fournit le
// FlutterEngine au plugin. Avec FlutterActivity, AudioService.init() bloque
// indéfiniment (pas de service de premier plan, lecture tuée en arrière-plan).
class MainActivity : AudioServiceActivity() {
    private val BATTERY_CHANNEL = "com.example.booktune/battery"

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, BATTERY_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isBatteryOptimizationExempted" -> {
                        result.success(checkBatteryOptimizationExemption())
                    }
                    "requestBatteryOptimizationExemption" -> {
                        result.success(requestBatteryOptimizationExemption())
                    }
                    "openBatteryOptimizationSettings" -> {
                        openBatteryOptimizationSettings()
                        result.success(true)
                    }
                    "openAppLaunchSettings" -> {
                        openAppDetailsSettings()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /**
     * Vérifie si l'app est exemptée des optimisations de batterie.
     */
    private fun checkBatteryOptimizationExemption(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
            powerManager.isIgnoringBatteryOptimizations(packageName)
        } else {
            true
        }
    }

    /**
     * Demande directement à l'utilisateur d'exempter l'app des optimisations
     * de batterie (dialogue système).
     */
    private fun requestBatteryOptimizationExemption(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            try {
                val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                    data = Uri.parse("package:$packageName")
                }
                startActivity(intent)
                true
            } catch (e: Exception) {
                e.printStackTrace()
                openBatteryOptimizationSettings()
                false
            }
        } else {
            true
        }
    }

    /**
     * Ouvre la liste des applications à optimiser.
     */
    private fun openBatteryOptimizationSettings() {
        try {
            val intent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
            startActivity(intent)
        } catch (e: Exception) {
            e.printStackTrace()
            openAppDetailsSettings()
        }
    }

    /**
     * Ouvre la fiche de l'app dans les paramètres Android (pour Honor/Huawei,
     * c'est là que se trouvent "Lancement d'applications" et "Batterie").
     */
    private fun openAppDetailsSettings() {
        try {
            val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.parse("package:$packageName")
            }
            startActivity(intent)
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }
}
