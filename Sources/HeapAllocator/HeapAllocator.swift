// Free-list heap allocator providing posix_memalign / free required by the
// Swift runtime when linking with -nostdlib in bare-metal Embedded Swift.
//
// Heap region is defined by linker symbols _heap_start / _heap_end.
// Uses boundary tags (header + footer) for O(1) adjacent-block coalescing,
// first-fit allocation, and block splitting.

// MARK: - Linker Symbols

@inline(__always)
func linkerSymbolAddress(_ symbol: inout UInt8) -> UInt {
    withUnsafePointer(to: &symbol) { UInt(bitPattern: $0) }
}

@_extern(c, "_heap_start") nonisolated(unsafe) var _heap_start: UInt8
@_extern(c, "_heap_end") nonisolated(unsafe) var _heap_end: UInt8

// MARK: - Constants (computed properties to avoid lazy global initialization)

@inline(__always) var headerSize: UInt { 4 }
@inline(__always) var footerSize: UInt { 4 }
@inline(__always) var minBlock: UInt { 16 }
@inline(__always) var usedBit: UInt { 1 }

// MARK: - Global State

nonisolated(unsafe) var freeListHead: UInt = 0
nonisolated(unsafe) var heapStart: UInt = 0
nonisolated(unsafe) var heapEnd: UInt = 0

// MARK: - Helpers

@inline(__always)
func load(_ addr: UInt) -> UInt {
    UnsafePointer<UInt>(bitPattern: addr)!.pointee
}

@inline(__always)
func store(_ addr: UInt, _ value: UInt) {
    UnsafeMutablePointer<UInt>(bitPattern: addr)!.pointee = value
}

@inline(__always)
func alignUp(_ value: UInt, _ alignment: UInt) -> UInt {
    let mask = alignment &- 1
    return (value &+ mask) & ~mask
}

func removeFromFreeList(_ block: UInt) {
    var prev: UInt = 0
    var curr = freeListHead
    while curr != 0 {
        if curr == block {
            let next = load(curr &+ headerSize)
            if prev == 0 {
                freeListHead = next
            } else {
                store(prev &+ headerSize, next)
            }
            return
        }
        prev = curr
        curr = load(curr &+ headerSize)
    }
}

func initHeap() {
    heapStart = alignUp(linkerSymbolAddress(&_heap_start), 4)
    heapEnd = linkerSymbolAddress(&_heap_end)
    let totalSize = heapEnd &- heapStart
    store(heapStart, totalSize)
    store(heapStart &+ headerSize, 0)
    store(heapStart &+ totalSize &- footerSize, totalSize)
    freeListHead = heapStart
}

// MARK: - Public API

@c(posix_memalign)
func posixMemalign(
    _ memptr: UnsafeMutablePointer<UnsafeMutableRawPointer?>,
    _ alignment: Int,
    _ size: Int
) -> Int32 {
    if heapStart == 0 {
        initHeap()
    }

    let align = max(UInt(alignment), 4)
    let requestSize = UInt(size)

    var prev: UInt = 0
    var curr = freeListHead

    while curr != 0 {
        let blockSize = load(curr)
        let bodyStart = curr &+ headerSize
        var userPtr = alignUp(bodyStart, align)

        if userPtr != bodyStart && (userPtr &- bodyStart) < 4 {
            userPtr = alignUp(bodyStart &+ 4, align)
        }

        var needed = (userPtr &- curr) &+ requestSize &+ footerSize
        needed = alignUp(needed, 4)
        if needed < minBlock {
            needed = minBlock
        }

        if blockSize >= needed {
            let remainder = blockSize &- needed

            if remainder >= minBlock {
                let newBlock = curr &+ needed
                store(newBlock, remainder)
                store(newBlock &+ headerSize, load(curr &+ headerSize))
                store(newBlock &+ remainder &- footerSize, remainder)
                if prev == 0 {
                    freeListHead = newBlock
                } else {
                    store(prev &+ headerSize, newBlock)
                }
            } else {
                needed = blockSize
                let next = load(curr &+ headerSize)
                if prev == 0 {
                    freeListHead = next
                } else {
                    store(prev &+ headerSize, next)
                }
            }

            store(curr, needed | usedBit)
            store(curr &+ needed &- footerSize, needed | usedBit)

            if userPtr != bodyStart {
                store(userPtr &- 4, curr)
            }

            memptr.pointee = UnsafeMutableRawPointer(bitPattern: userPtr)
            return 0
        }

        prev = curr
        curr = load(curr &+ headerSize)
    }

    return 12 // ENOMEM
}

@c(free)
func freeBlock(_ ptr: UnsafeMutableRawPointer?) {
    guard let ptr else { return }

    let ptrAddr = UInt(bitPattern: ptr)
    let word = load(ptrAddr &- 4)
    let blockAddr: UInt
    if word & usedBit != 0 {
        blockAddr = ptrAddr &- headerSize
    } else {
        blockAddr = word
    }

    var blockSize = load(blockAddr) & ~usedBit

    let nextBlock = blockAddr &+ blockSize
    if nextBlock < heapEnd {
        let nextSize = load(nextBlock)
        if nextSize & usedBit == 0 {
            removeFromFreeList(nextBlock)
            blockSize &+= nextSize
        }
    }

    if blockAddr > heapStart {
        let prevFooter = load(blockAddr &- footerSize)
        if prevFooter & usedBit == 0 {
            let prevSize = prevFooter
            let prevBlock = blockAddr &- prevSize
            removeFromFreeList(prevBlock)
            blockSize &+= prevSize
            let mergedAddr = prevBlock
            store(mergedAddr, blockSize)
            store(mergedAddr &+ headerSize, freeListHead)
            store(mergedAddr &+ blockSize &- footerSize, blockSize)
            freeListHead = mergedAddr
            return
        }
    }

    store(blockAddr, blockSize)
    store(blockAddr &+ headerSize, freeListHead)
    store(blockAddr &+ blockSize &- footerSize, blockSize)
    freeListHead = blockAddr
}
