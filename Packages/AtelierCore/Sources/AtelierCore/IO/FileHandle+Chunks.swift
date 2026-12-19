import Foundation

extension FileHandle {
    /// The bytes read from this handle, as they arrive. The stream ends at end of file.
    ///
    /// This uses `readabilityHandler` rather than `bytes`, because iterating `bytes`
    /// can block the calling thread in `read()`. In an actor, that blocks every other
    /// call to the actor until data arrives.
    func chunks() -> AsyncStream<Data> {
        AsyncStream { continuation in
            readabilityHandler = { handle in
                let data = handle.availableData
                if data.isEmpty {
                    handle.readabilityHandler = nil
                    continuation.finish()
                } else {
                    continuation.yield(data)
                }
            }
        }
    }

    /// The lines read from this handle, without their line feed.
    func lines() -> AsyncStream<String> {
        let chunks = chunks()
        return AsyncStream { continuation in
            let task = Task {
                var buffer = LineBuffer()
                for await chunk in chunks {
                    for line in buffer.append(chunk) {
                        continuation.yield(line)
                    }
                }
                if let last = buffer.finish() {
                    continuation.yield(last)
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}
