import AtelierCore

extension ToolUse {
    /// The part of the input that tells what the call does: the command, the file or
    /// the pattern. The whole input otherwise.
    var summary: String {
        for key in ["command", "file_path", "path", "pattern", "url"] {
            if let value = input[key]?.stringValue {
                return value
            }
        }
        return input.prettyPrinted
    }
}
