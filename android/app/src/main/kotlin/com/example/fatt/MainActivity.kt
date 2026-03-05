package com.example.fatt

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import android.widget.Toast
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    
    private val BATTERY_REQUEST_CODE = 1001
    
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        // Start background service to keep app running
        startBackgroundService()
        
        // Request battery optimization exemption
        requestBatteryOptimizationExemption()
        
        // Request autostart permission (for some manufacturers)
        requestAutoStartPermission()
    }
    
    private fun startBackgroundService() {
        try {
            val serviceIntent = Intent(this, BackgroundService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                ContextCompat.startForegroundService(this, serviceIntent)
            } else {
                startService(serviceIntent)
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }
    
    private fun requestBatteryOptimizationExemption() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val powerManager = getSystemService(POWER_SERVICE) as PowerManager
            val packageName = packageName
            
            if (!powerManager.isIgnoringBatteryOptimizations(packageName)) {
                try {
                    val intent = Intent().apply {
                        action = Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS
                        data = Uri.parse("package:$packageName")
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK
                    }
                    startActivityForResult(intent, BATTERY_REQUEST_CODE)
                    
                    Toast.makeText(
                        this,
                        "Please allow app to run in background",
                        Toast.LENGTH_LONG
                    ).show()
                } catch (e: Exception) {
                    // If direct request fails, open battery settings
                    try {
                        val settingsIntent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                        startActivity(settingsIntent)
                        Toast.makeText(
                            this,
                            "Please find this app and allow background activity",
                            Toast.LENGTH_LONG
                        ).show()
                    } catch (ex: Exception) {
                        ex.printStackTrace()
                    }
                }
            }
        }
    }
    
    private fun requestAutoStartPermission() {
        // For Xiaomi, Oppo, Vivo, and other manufacturers
        try {
            val manufacturer = Build.MANUFACTURER.lowercase()
            val intent = Intent()
            
            when {
                manufacturer.contains("xiaomi") -> {
                    intent.component = android.content.ComponentName(
                        "com.miui.securitycenter",
                        "com.miui.permcenter.autostart.AutoStartManagementActivity"
                    )
                }
                manufacturer.contains("oppo") -> {
                    intent.component = android.content.ComponentName(
                        "com.coloros.safecenter",
                        "com.coloros.safecenter.permission.startup.StartupAppListActivity"
                    )
                }
                manufacturer.contains("vivo") -> {
                    intent.component = android.content.ComponentName(
                        "com.vivo.permissionmanager",
                        "com.vivo.permissionmanager.activity.BgStartUpManagerActivity"
                    )
                }
            }
            
            startActivity(intent)
            Toast.makeText(
                this,
                "Please enable Autostart for this app",
                Toast.LENGTH_LONG
            ).show()
        } catch (e: Exception) {
            // Autostart settings not available on this device
        }
    }
    
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == BATTERY_REQUEST_CODE) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                val powerManager = getSystemService(POWER_SERVICE) as PowerManager
                if (powerManager.isIgnoringBatteryOptimizations(packageName)) {
                    Toast.makeText(this, "Background running enabled!", Toast.LENGTH_SHORT).show()
                }
            }
        }
    }
    
    override fun onDestroy() {
        // Restart background service if app is being destroyed
        startBackgroundService()
        // Don't call super to prevent full destruction
        // This helps keep the app alive in background
    }
    
    override fun onPause() {
        super.onPause()
        // Ensure service is running when app goes to background
        startBackgroundService()
    }
    
    override fun onStop() {
        super.onStop()
        // Keep service running when app is stopped
        startBackgroundService()
    }
}
