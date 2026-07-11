plugins {
    `kotlin-dsl`
}

dependencies {
    implementation(libs.agp)
    implementation(libs.kotlin.gradle)
    implementation(libs.ksp.gradle)
    implementation(libs.hilt.gradle)
    implementation(libs.compose.compiler.gradle)
    implementation(libs.serialization.gradle)
}

gradlePlugin {
    plugins {
        register("androidApplication") {
            id = "forgecircle.android.application"
            implementationClass = "com.forgecircle.convention.AndroidApplicationConventionPlugin"
        }
        register("androidLibrary") {
            id = "forgecircle.android.library"
            implementationClass = "com.forgecircle.convention.AndroidLibraryConventionPlugin"
        }
        register("androidCompose") {
            id = "forgecircle.android.compose"
            implementationClass = "com.forgecircle.convention.AndroidComposeConventionPlugin"
        }
        register("hilt") {
            id = "forgecircle.hilt"
            implementationClass = "com.forgecircle.convention.HiltConventionPlugin"
        }
        register("supabase") {
            id = "forgecircle.supabase"
            implementationClass = "com.forgecircle.convention.SupabaseConventionPlugin"
        }
    }
}
