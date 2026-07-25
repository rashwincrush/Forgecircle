package com.forgecircle.core.security

import android.content.Context
import android.os.Build
import java.io.File

/**
 * P1-SEC: Root detection utility — checks for common root indicators.
 * Not foolproof but raises the bar for attackers on rooted devices.
 */
object RootDetector {

    private val SU_PATHS = arrayOf(
        "/system/bin/su",
        "/system/xbin/su",
        "/sbin/su",
        "/su/bin/su",
        "/system/sbin/su",
        "/vendor/bin/su",
        "/system/app/Superuser.apk",
        "/system/app/SuperSU.apk",
        "/system/app/Superuser",
        "/system/app/SuperSU",
        "/data/data/com.topjohnwu.magisk",
        "/data/data/eu.chainfire.supersu",
        "/data/data/com.koushikdutta.superuser",
        "/data/data/com.thirdparty.superuser"
    )

    private val ROOT_APPS = arrayOf(
        "com.topjohnwu.magisk",
        "eu.chainfire.supersu",
        "com.koushikdutta.superuser",
        "com.thirdparty.superuser",
        "com.noshufou.android.su",
        "com.yellowes.su",
        "com.kingo.root",
        "com.smedialink.oneclickroot",
        "com.zhiqupk.root.global",
        "com.alephzain.framaroot"
    )

    /**
     * Returns true if the device appears to be rooted.
     * Checks: su binary, root apps installed, system tags.
     */
    fun isDeviceRooted(context: Context): Boolean {
        return checkSuBinary() || checkRootApps(context) || checkBuildTags()
    }

    private fun checkSuBinary(): Boolean {
        return SU_PATHS.any { path -> File(path).exists() }
    }

    private fun checkRootApps(context: Context): Boolean {
        val pm = context.packageManager
        return ROOT_APPS.any { pkg ->
            try {
                pm.getPackageInfo(pkg, 0)
                true
            } catch (e: Exception) {
                false
            }
        }
    }

    private fun checkBuildTags(): Boolean {
        val tags = Build.TAGS
        return tags != null && tags.contains("test-keys")
    }

    /**
     * Check for Frida/Xposed frameworks (tamper detection).
     */
    fun isFridaPresent(): Boolean {
        return try {
            File("/data/local/tmp/frida-server").exists() ||
            Runtime.getRuntime().exec(arrayOf("which", "frida")).waitFor() == 0
        } catch (e: Exception) {
            false
        }
    }

    /**
     * Check if app is running in debuggable mode in production.
     */
    fun isDebuggableInProduction(context: Context): Boolean {
        val isDebuggable = (context.applicationContext.applicationInfo.flags and
            android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE) != 0
        // In a release build, debuggable should always be false.
        // If it's true, the app is either a debug build or misconfigured.
        return isDebuggable
    }
}
