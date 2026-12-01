pluginManagement {
    repositories {
        google()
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

rootProject.name = "AtelieStudio"

include(":core:model")
include(":core:storage")
include(":engine:brush")
include(":engine:color")
include(":engine:drawing")
include(":engine:layer")
include(":engine:fill")
include(":engine:animation")
include(":engine:export")
include(":feature:home")
include(":feature:editor")
include(":app")
