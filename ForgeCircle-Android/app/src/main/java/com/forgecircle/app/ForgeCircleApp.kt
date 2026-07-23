package com.forgecircle.app

import android.app.Application
import androidx.hilt.work.HiltWorkerFactory
import androidx.work.Configuration
import com.forgecircle.core.security.RootDetector
import dagger.hilt.android.HiltAndroidApp
import timber.log.Timber
import javax.inject.Inject

@HiltAndroidApp
class ForgeCircleApp : Application(), Configuration.Provider {

    @Inject
    lateinit var workerFactory: HiltWorkerFactory

    override val workManagerConfiguration: Configuration
        get() = Configuration.Builder()
            .setWorkerFactory(workerFactory)
            .setMinimumLoggingLevel(android.util.Log.INFO)
            .build()

    override fun onCreate() {
        super.onCreate()

        // P1-SEC: Root detection — log warning if device is rooted
        if (RootDetector.isDeviceRooted(this)) {
            Timber.w("[SECURITY] Device appears to be rooted — sensitive operations may be at risk")
        }
        if (RootDetector.isFridaPresent()) {
            Timber.w("[SECURITY] Frida framework detected — app may be instrumented")
        }

        if (BuildConfig.DEBUG) {
            Timber.plant(Timber.DebugTree())
        }
    }
}
