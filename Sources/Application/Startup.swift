typealias InterruptHandler = @convention(c) () -> Void

@used
@section(".vectors")
let vectorTable: (UInt, InterruptHandler, InterruptHandler, InterruptHandler) = (
    0x2002_0000,    // [0] Initial SP = end of 128KB SRAM (_stack_top)
    resetHandler,   // [1] Reset
    faultHandler,   // [2] NMI
    faultHandler    // [3] HardFault
)

@c(resetHandler)
func resetHandler() {
    initializeMemory()
    applicationMain()
    while true {}
}

func faultHandler() {
    while true {}
}

// MARK: - Memory Initialization

@_extern(c, "_sidata") nonisolated(unsafe) var _sidata: UInt8
@_extern(c, "_sdata")  nonisolated(unsafe) var _sdata: UInt8
@_extern(c, "_edata")  nonisolated(unsafe) var _edata: UInt8
@_extern(c, "_sbss")   nonisolated(unsafe) var _sbss: UInt8
@_extern(c, "_ebss")   nonisolated(unsafe) var _ebss: UInt8

@inline(__always)
private func symbolAddress(_ symbol: inout UInt8) -> UInt {
    withUnsafePointer(to: &symbol) { UInt(bitPattern: $0) }
}

private func initializeMemory() {
    let dataDst = symbolAddress(&_sdata)
    let dataEnd = symbolAddress(&_edata)
    let dataSrc = symbolAddress(&_sidata)
    if let s = UnsafePointer<UInt8>(bitPattern: dataSrc),
       let d = UnsafeMutablePointer<UInt8>(bitPattern: dataDst) {
        var i = 0
        while dataDst &+ UInt(i) < dataEnd {
            d[i] = s[i]
            i &+= 1
        }
    }

    let bssStart = symbolAddress(&_sbss)
    let bssEnd = symbolAddress(&_ebss)
    if let b = UnsafeMutablePointer<UInt8>(bitPattern: bssStart) {
        var i = 0
        while bssStart &+ UInt(i) < bssEnd {
            b[i] = 0
            i &+= 1
        }
    }
}
