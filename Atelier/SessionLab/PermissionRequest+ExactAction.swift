import AtelierCore

extension PermissionRequest {
    /// What the agent wants to run, exactly: the shell command, or the whole input.
    var exactAction: String {
        command ?? input.prettyPrinted
    }
}
