pluginManagement {
    includeBuild("build-logic")
    repositories {
        google {
            content {
                includeGroupByRegex("com\\.android.*")
                includeGroupByRegex("com\\.google.*")
                includeGroupByRegex("androidx.*")
            }
        }
        mavenCentral()
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
}

rootProject.name = "ForgeCircle"

include(":app")

// Core modules
include(":core:common")
include(":core:designsystem")
include(":core:network")
include(":core:domain")
include(":core:auth")
include(":core:database")
include(":core:datastore")
include(":core:data")

// Feature modules (staged per phase; add back as each module is implemented)
include(":feature:auth")
include(":feature:dashboard")
include(":feature:directory")
include(":feature:jobs")
// include(":feature:mentorship")
include(":feature:events")
include(":feature:groups")
// include(":feature:messages")
// include(":feature:news")
// include(":feature:notifications")
// include(":feature:alumnigiving")
include(":feature:profile")
// include(":feature:placement")
// include(":feature:admin")
// include(":feature:company")
