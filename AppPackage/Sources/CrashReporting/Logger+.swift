import OSLogExt

extension Logger {
    init(category: String) {
        self.init(moduleName: "CrashReporting", category: category)
    }
}
