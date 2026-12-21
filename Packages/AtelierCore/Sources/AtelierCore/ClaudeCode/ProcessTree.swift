import Darwin

/// The processes a process started, and the ones they started in turn.
enum ProcessTree {
    static func descendants(of pid: pid_t) -> [pid_t] {
        var found: [pid_t] = []
        var parents = [pid]
        while let parent = parents.popLast() {
            let children = children(of: parent)
            found += children
            parents += children
        }
        return found
    }

    private static func children(of pid: pid_t) -> [pid_t] {
        let estimate = proc_listchildpids(pid, nil, 0)
        guard estimate > 0 else { return [] }
        // Room for children started between the two calls.
        var pids = [pid_t](repeating: 0, count: Int(estimate) + 16)
        let count = pids.withUnsafeMutableBytes { buffer in
            proc_listchildpids(pid, buffer.baseAddress, Int32(buffer.count))
        }
        guard count > 0 else { return [] }
        return Array(pids.prefix(Int(count))).filter { $0 > 0 }
    }
}
