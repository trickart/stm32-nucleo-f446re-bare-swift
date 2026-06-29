// ARM EABI memory functions (__aeabi_memcpy / memset / memclr, etc.).
// The compiler (compiler-rt equivalent) references these, so they must be
// provided manually in a -nostdlib environment.
// Note: __aeabi_memset argument order differs from standard C memset:
//   __aeabi_memset(dest, n, c)   -- NOT (dest, c, n)
//   __aeabi_memclr(dest, n)      -- zero-fill

@inline(__always)
private func fill(_ dest: UnsafeMutableRawPointer, _ count: Int, _ value: UInt8) {
    let p = dest.assumingMemoryBound(to: UInt8.self)
    for i in 0..<count { p[i] = value }
}

@inline(__always)
private func copy(_ dest: UnsafeMutableRawPointer, _ src: UnsafeRawPointer, _ count: Int) {
    let d = dest.assumingMemoryBound(to: UInt8.self)
    let s = src.assumingMemoryBound(to: UInt8.self)
    for i in 0..<count { d[i] = s[i] }
}

// MARK: - memcpy variants

@c(__aeabi_memcpy)
public func aeabi_memcpy(_ d: UnsafeMutableRawPointer, _ s: UnsafeRawPointer, _ n: Int) { copy(d, s, n) }
@c(__aeabi_memcpy4)
public func aeabi_memcpy4(_ d: UnsafeMutableRawPointer, _ s: UnsafeRawPointer, _ n: Int) { copy(d, s, n) }
@c(__aeabi_memcpy8)
public func aeabi_memcpy8(_ d: UnsafeMutableRawPointer, _ s: UnsafeRawPointer, _ n: Int) { copy(d, s, n) }

// MARK: - memmove variants

@c(__aeabi_memmove)
public func aeabi_memmove(_ d: UnsafeMutableRawPointer, _ s: UnsafeRawPointer, _ n: Int) {
    if UInt(bitPattern: d) < UInt(bitPattern: s) {
        copy(d, s, n)
    } else if UInt(bitPattern: d) > UInt(bitPattern: s) {
        let dd = d.assumingMemoryBound(to: UInt8.self)
        let ss = s.assumingMemoryBound(to: UInt8.self)
        var i = n
        while i > 0 { i &-= 1; dd[i] = ss[i] }
    }
}
@c(__aeabi_memmove4)
public func aeabi_memmove4(_ d: UnsafeMutableRawPointer, _ s: UnsafeRawPointer, _ n: Int) { aeabi_memmove(d, s, n) }
@c(__aeabi_memmove8)
public func aeabi_memmove8(_ d: UnsafeMutableRawPointer, _ s: UnsafeRawPointer, _ n: Int) { aeabi_memmove(d, s, n) }

// MARK: - memset variants (argument order: dest, n, c)

@c(__aeabi_memset)
public func aeabi_memset(_ d: UnsafeMutableRawPointer, _ n: Int, _ c: Int32) { fill(d, n, UInt8(truncatingIfNeeded: c)) }
@c(__aeabi_memset4)
public func aeabi_memset4(_ d: UnsafeMutableRawPointer, _ n: Int, _ c: Int32) { fill(d, n, UInt8(truncatingIfNeeded: c)) }
@c(__aeabi_memset8)
public func aeabi_memset8(_ d: UnsafeMutableRawPointer, _ n: Int, _ c: Int32) { fill(d, n, UInt8(truncatingIfNeeded: c)) }

// MARK: - memclr variants (zero-fill)

@c(__aeabi_memclr)
public func aeabi_memclr(_ d: UnsafeMutableRawPointer, _ n: Int) { fill(d, n, 0) }
@c(__aeabi_memclr4)
public func aeabi_memclr4(_ d: UnsafeMutableRawPointer, _ n: Int) { fill(d, n, 0) }
@c(__aeabi_memclr8)
public func aeabi_memclr8(_ d: UnsafeMutableRawPointer, _ n: Int) { fill(d, n, 0) }
