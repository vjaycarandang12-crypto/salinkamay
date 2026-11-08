// Root build file
tasks.register("clean", Delete::class) {
    delete(layout.buildDirectory)
}
