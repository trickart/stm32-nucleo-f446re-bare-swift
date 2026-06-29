// 64-bit software integer helpers required by the ARM EABI.
// On 32-bit targets (Cortex-M4) the compiler lowers variable-amount 64-bit
// shifts to calls to these functions. Provided manually due to -nostdlib.
//
// Important: using variable-amount 64-bit shifts (v << n / v >> n) inside
// these implementations would be lowered to __aeabi_llsl / __aeabi_llsr,
// causing infinite recursion. Therefore we split into lo/hi 32-bit halves
// and use only 32-bit masked shifts (&<<, &>>: amounts 0..31 are native
// instructions) and compile-time-constant shifts (v >> 32, x << 32: lowered
// to register moves).

@inline(__always) private func lo32(_ v: UInt64) -> UInt32 { UInt32(truncatingIfNeeded: v) }
@inline(__always) private func hi32(_ v: UInt64) -> UInt32 { UInt32(truncatingIfNeeded: v >> 32) }
@inline(__always) private func join(_ hi: UInt32, _ lo: UInt32) -> UInt64 {
    (UInt64(hi) << 32) | UInt64(lo)
}

// MARK: - Logical Left Shift (long long << int)

@c(__aeabi_llsl)
public func aeabi_llsl(_ v: UInt64, _ shift: Int32) -> UInt64 {
    let n = UInt32(truncatingIfNeeded: shift) & 63
    let lo = lo32(v)
    let hi = hi32(v)
    if n == 0 {
        return v
    } else if n < 32 {
        return join((hi &<< n) | (lo &>> (32 &- n)), lo &<< n)
    } else {
        return join(lo &<< (n &- 32), 0)
    }
}

// MARK: - Logical Right Shift (unsigned long long >> int)

@c(__aeabi_llsr)
public func aeabi_llsr(_ v: UInt64, _ shift: Int32) -> UInt64 {
    let n = UInt32(truncatingIfNeeded: shift) & 63
    let lo = lo32(v)
    let hi = hi32(v)
    if n == 0 {
        return v
    } else if n < 32 {
        return join(hi &>> n, (lo &>> n) | (hi &<< (32 &- n)))
    } else {
        return join(0, hi &>> (n &- 32))
    }
}
