package com.forgecircle.convention

import org.gradle.api.Plugin
import org.gradle.api.Project
import org.gradle.kotlin.dsl.dependencies

class SupabaseConventionPlugin : Plugin<Project> {
    override fun apply(target: Project) {
        with(target) {
            with(pluginManager) {
                apply("org.jetbrains.kotlin.plugin.serialization")
            }

            dependencies {
                val libs = target.libs
                add("implementation", platform(libs.findLibrary("supabase.bom").get()))
                add("implementation", libs.findLibrary("supabase.postgrest").get())
                add("implementation", libs.findLibrary("supabase.auth").get())
                add("implementation", libs.findLibrary("supabase.realtime").get())
                add("implementation", libs.findLibrary("supabase.storage").get())
                add("implementation", libs.findLibrary("supabase.functions").get())
                add("implementation", libs.findLibrary("ktor.client.android").get())
                add("implementation", libs.findLibrary("ktor.client.core").get())
                add("implementation", libs.findLibrary("ktor.client.websockets").get())
                add("implementation", libs.findLibrary("ktor.client.content.negotiation").get())
                add("implementation", libs.findLibrary("ktor.serialization.json").get())
                add("implementation", libs.findLibrary("kotlinx.serialization.json").get())
                add("implementation", libs.findLibrary("kotlinx.coroutines.core").get())
                add("implementation", libs.findLibrary("kotlinx.coroutines.android").get())
                add("implementation", libs.findLibrary("kotlinx.datetime").get())
            }
        }
    }
}
