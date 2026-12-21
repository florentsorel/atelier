import Darwin
import Foundation
import Synchronization

/// What the shell prints, read from the pseudo-terminal only as fast as it is consumed.
///
/// Reading stops once `highWaterMark` bytes wait for the consumer. The pseudo-terminal then
/// fills up and the program that prints blocks, as in Terminal: a command that prints without
/// end cannot fill the app's memory, and Control-C stops the screen at once.
public final class TerminalOutput: AsyncSequence, Sendable {
    public typealias Element = [UInt8]

    private struct State: ~Copyable {
        var pending: [UInt8] = []
        var isReading = false
        var isFinished = false
        var waiter: CheckedContinuation<[UInt8]?, Never>?
        /// Reused for every read. Reads happen under the lock, as a resumed handler can start
        /// before the one it replaces has returned.
        let buffer = UnsafeMutableRawBufferPointer.allocate(byteCount: TerminalOutput.readSize, alignment: 1)
    }

    private let handle: FileHandle
    private let state = Mutex(State())
    private let highWaterMark: Int

    static let readSize = 64 * 1024

    /// Takes ownership of `descriptor`, a copy of the primary side.
    init(descriptor: Int32, highWaterMark: Int = 256 * 1024) {
        handle = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        self.highWaterMark = highWaterMark
        state.withLock { resumeReading(&$0) }
    }

    deinit {
        handle.readabilityHandler = nil
        state.withLock { $0.buffer.deallocate() }
    }

    /// Everything that arrived since the last call, or `nil` once the output has ended and
    /// was all taken.
    func next() async -> [UInt8]? {
        await withCheckedContinuation { continuation in
            state.withLock { state in
                if state.pending.isEmpty == false {
                    let taken = state.pending
                    state.pending.removeAll(keepingCapacity: true)
                    if state.isFinished == false {
                        resumeReading(&state)
                    }
                    continuation.resume(returning: taken)
                } else if state.isFinished {
                    continuation.resume(returning: nil)
                } else {
                    state.waiter = continuation
                }
            }
        }
    }

    /// Stops reading. What was read is still given; then the sequence ends.
    func finish() {
        state.withLock { state in
            guard state.isFinished == false else { return }
            state.isFinished = true
            stopReading(&state)
            if state.pending.isEmpty, let waiter = state.waiter {
                state.waiter = nil
                waiter.resume(returning: nil)
            }
        }
    }

    public func makeAsyncIterator() -> Iterator {
        Iterator(output: self)
    }

    public struct Iterator: AsyncIteratorProtocol {
        let output: TerminalOutput

        public mutating func next() async -> [UInt8]? {
            await output.next()
        }
    }

    // MARK: Reading

    /// The handler is set and cleared under the lock, so that a pause and a resume cannot
    /// cross. FileHandle neither waits for a running handler when it is changed nor holds a
    /// lock of its own while it runs one, so this cannot deadlock.
    private func resumeReading(_ state: inout State) {
        guard state.isReading == false else { return }
        state.isReading = true
        handle.readabilityHandler = { [weak self] _ in
            self?.readAvailable()
        }
    }

    private func stopReading(_ state: inout State) {
        guard state.isReading else { return }
        state.isReading = false
        handle.readabilityHandler = nil
    }

    private func readAvailable() {
        state.withLock { state in
            guard state.isFinished == false else { return }
            // `availableData` raises an exception on the error a pseudo-terminal returns once
            // its last program is gone (EIO), so this reads the descriptor itself. The
            // descriptor does not block.
            let count = read(handle.fileDescriptor, state.buffer.baseAddress, state.buffer.count)
            if count > 0 {
                state.pending.append(contentsOf: UnsafeRawBufferPointer(rebasing: state.buffer[..<count]))
                if state.pending.count >= highWaterMark {
                    stopReading(&state)
                }
            } else if count == 0 || (errno != EAGAIN && errno != EINTR) {
                state.isFinished = true
                stopReading(&state)
            }
            if let waiter = state.waiter, state.pending.isEmpty == false || state.isFinished {
                state.waiter = nil
                let taken = state.pending
                state.pending.removeAll(keepingCapacity: true)
                if state.isFinished == false {
                    resumeReading(&state)
                }
                waiter.resume(returning: taken.isEmpty ? nil : taken)
            }
        }
    }
}
