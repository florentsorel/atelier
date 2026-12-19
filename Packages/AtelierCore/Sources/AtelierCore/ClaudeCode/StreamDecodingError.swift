public enum StreamDecodingError: Error, Equatable {
    case invalidJSON
    case missingField(String)
}
