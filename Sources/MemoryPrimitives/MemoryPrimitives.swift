// Memory operation stubs required for bare-metal Embedded Swift.
// Since we link with -nostdlib, memset/memcpy/memmove from the C standard
// library are unavailable and must be provided manually.
//
// This target is compiled with -Xllvm -disable-loop-idiom-memcpy.
// Without it, LLVM transforms the byte-copy loops here back into
// memcpy/memset calls, causing infinite recursion.

@c(memset)
@inline(never)
public func memsetStub(
    _ dest: UnsafeMutableRawPointer,
    _ value: Int32,
    _ count: Int
) -> UnsafeMutableRawPointer {
    let byte = UInt8(truncatingIfNeeded: value)
    let ptr = dest.assumingMemoryBound(to: UInt8.self)
    for i in 0..<count {
        ptr[i] = byte
    }
    return dest
}

@c(memcpy)
@inline(never)
public func memcpyStub(
    _ dest: UnsafeMutableRawPointer,
    _ src: UnsafeRawPointer,
    _ count: Int
) -> UnsafeMutableRawPointer {
    let d = dest.assumingMemoryBound(to: UInt8.self)
    let s = src.assumingMemoryBound(to: UInt8.self)
    for i in 0..<count {
        d[i] = s[i]
    }
    return dest
}

@c(memmove)
@inline(never)
public func memmoveStub(
    _ dest: UnsafeMutableRawPointer,
    _ src: UnsafeRawPointer,
    _ count: Int
) -> UnsafeMutableRawPointer {
    let d = dest.assumingMemoryBound(to: UInt8.self)
    let s = src.assumingMemoryBound(to: UInt8.self)
    if UInt(bitPattern: d) < UInt(bitPattern: s) {
        for i in 0..<count {        // Forward copy
            d[i] = s[i]
        }
    } else if UInt(bitPattern: d) > UInt(bitPattern: s) {
        var i = count               // Backward copy
        while i > 0 {
            i &-= 1
            d[i] = s[i]
        }
    }
    return dest
}
