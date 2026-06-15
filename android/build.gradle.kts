allprojects {
    repositories {
        google()
        mavenCentral()
        maven {
            url = uri("https://storage.googleapis.com/download.flutter.io")
        }
    }
}


subprojects {
    project.evaluationDependsOn(":app")
}

rootProject.layout.buildDirectory.set(
    rootProject.projectDir.parentFile.resolve("build")
)

subprojects {
    project.layout.buildDirectory.set(
        rootProject.layout.buildDirectory.get().dir(project.name)
    )
}