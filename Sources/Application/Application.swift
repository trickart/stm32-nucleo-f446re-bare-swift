import _Volatile

// Nucleo-F446RE LED Blink
// User LED (LD2) = PA5

// MARK: - STM32F446 Register Addresses

let RCC_AHB1ENR: UInt32 = 0x4002_3830

let GPIOA_MODER: UInt32 = 0x4002_0000
let GPIOA_ODR: UInt32   = 0x4002_0014

// MARK: - Register Access

@inline(__always)
func regLoad(_ address: UInt32) -> UInt32 {
    VolatileMappedRegister<UInt32>(unsafeBitPattern: UInt(address)).load()
}

@inline(__always)
func regStore(_ address: UInt32, _ value: UInt32) {
    VolatileMappedRegister<UInt32>(unsafeBitPattern: UInt(address)).store(value)
}

// MARK: - Application

func applicationMain() {
    // Enable GPIOA clock (RCC_AHB1ENR bit 0)
    regStore(RCC_AHB1ENR, regLoad(RCC_AHB1ENR) | (1 << 0))

    // Configure PA5 as general-purpose output (MODER5 = 01)
    var moder = regLoad(GPIOA_MODER)
    moder &= ~(0b11 << 10)  // Clear bits [11:10]
    moder |=  (0b01 << 10)  // 01 = General-purpose output
    regStore(GPIOA_MODER, moder)

    while true {
        // Toggle PA5
        regStore(GPIOA_ODR, regLoad(GPIOA_ODR) ^ (1 << 5))
        delay(500_000)
    }
}

@inline(never)
func delay(_ loops: UInt32) {
    var i: UInt32 = 0
    while i < loops {
        _ = regLoad(GPIOA_ODR)
        i &+= 1
    }
}

@main
struct Firmware {
    static func main() {
        applicationMain()
    }
}
