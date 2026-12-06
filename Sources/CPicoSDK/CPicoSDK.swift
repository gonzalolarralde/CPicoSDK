@_exported import ARMClib

#if (Platform_RP2040 && (Platform_RP2350 || Platform_RP2350_arm_s || Platform_RP2350_riscv || Platform_Host))
    #error("Only one Platform can be selected at a time.")
#elseif (Platform_RP2350 && (Platform_RP2350_arm_s || Platform_RP2350_riscv || Platform_Host))
    #error("Only one Platform can be selected at a time.")
#elseif (Platform_RP2350_arm_s && (Platform_RP2350_riscv || Platform_Host || Platform_RP2040))
    #error("Only one Platform can be selected at a time.")
#elseif (Platform_RP2350_riscv && (Platform_Host || Platform_RP2040))
    #error("Only one Platform can be selected at a time.")
#elseif !Platform_RP2040 && !Platform_RP2350 && !Platform_RP2350_arm_s && !Platform_RP2350_riscv && !Platform_Host
    #error("At least one Platform needs to be selected.")
#endif

#if Platform_RP2040
    #if !Variant_RP2040
        #error("Platform_RP2040 requires Variant_RP2040.")
    #elseif Variant_RP2350A || Variant_RP2350B
        #error("Platform_RP2040 cannot be combined with RP2350 variants.")
    #endif
#endif

#if (Platform_RP2350 || Platform_RP2350_arm_s || Platform_RP2350_riscv)
    #if Variant_RP2040
        #error("RP2350 platforms cannot be combined with Variant_RP2040.")
    #elseif (Variant_RP2350A && Variant_RP2350B)
        #error("Only one Variant can be selected at a time.")
    #elseif !Variant_RP2350A && !Variant_RP2350B
        #error("At least one Variant needs to be selected.")
    #endif
#endif

// SwiftPM unifies dependency traits, including boards requested by different packages.
#if (Board_pico && (Board_pico_w || Board_pico2 || Board_pico2_w || Board_pimoroni_pico_plus2_rp2350 || Board_pimoroni_pico_plus2_w_rp2350)) || (Board_pico_w && (Board_pico2 || Board_pico2_w || Board_pimoroni_pico_plus2_rp2350 || Board_pimoroni_pico_plus2_w_rp2350)) || (Board_pico2 && (Board_pico2_w || Board_pimoroni_pico_plus2_rp2350 || Board_pimoroni_pico_plus2_w_rp2350)) || (Board_pico2_w && (Board_pimoroni_pico_plus2_rp2350 || Board_pimoroni_pico_plus2_w_rp2350)) || (Board_pimoroni_pico_plus2_rp2350 && Board_pimoroni_pico_plus2_w_rp2350)
    #error("Only one Board_* trait can be selected across the dependency graph.")
#endif

#if (Board_pico || Board_pico_w) && !Platform_RP2040
    #error("Pico and Pico W require Platform_RP2040.")
#elseif (Board_pico2 || Board_pico2_w || Board_pimoroni_pico_plus2_rp2350 || Board_pimoroni_pico_plus2_w_rp2350) && !(Platform_RP2350 || Platform_RP2350_arm_s || Platform_RP2350_riscv)
    #error("RP2350 boards require an RP2350 platform trait.")
#endif

#if Board_pico
    @_cdecl("_cpicosdk_combination_pico")
    func cpicosdk_combination_pico_marker() {}

    @_exported import _CPicoSDK_pico
#elseif Board_pico_w
    @_cdecl("_cpicosdk_combination_pico_w")
    func cpicosdk_combination_pico_w_marker() {}

    @_exported import _CPicoSDK_pico_w
#elseif Board_pico2
    @_cdecl("_cpicosdk_combination_pico2")
    func cpicosdk_combination_pico2_marker() {}

    @_exported import _CPicoSDK_pico2
#elseif Board_pico2_w
    @_cdecl("_cpicosdk_combination_pico2_w")
    func cpicosdk_combination_pico2_w_marker() {}

    @_exported import _CPicoSDK_pico2_w
#elseif Board_pimoroni_pico_plus2_rp2350
    @_cdecl("_cpicosdk_combination_pimoroni_pico_plus2_rp2350")
    func cpicosdk_combination_pimoroni_pico_plus2_rp2350_marker() {}

    @_exported import _CPicoSDK_pimoroni_pico_plus2_rp2350
#elseif Board_pimoroni_pico_plus2_w_rp2350
    @_cdecl("_cpicosdk_combination_pimoroni_pico_plus2_w_rp2350")
    func cpicosdk_combination_pimoroni_pico_plus2_w_rp2350_marker() {}

    @_exported import _CPicoSDK_pimoroni_pico_plus2_w_rp2350
#else
    #error("Select one Board_* trait on the CPicoSDK dependency (for example, Board_pico2).")
#endif

#if StdIO_Automatic && (StdIO_UART || StdIO_USB || StdIO_RTT)
    #error("StdIO_Automatic mode is selected, StdIO_UART, StdIO_USB or StdIO_RTT can't be selected at the same time.")
#endif

#if StdIO_Automatic
    // Automatic mode will enable USB when using picotool and UART when using cortex-debug.
    // Depends on the environment where the binary is being built, vscode extensions may be required.
    @_cdecl("_cpicosdk_trait_stdio_automatic")
    func cpicosdk_trait_stdio_automatic_marker() {}
#endif

#if StdIO_UART
    @_cdecl("_cpicosdk_trait_stdio_uart")
    func cpicosdk_trait_stdio_uart_marker() {}
#endif

#if StdIO_USB
    @_cdecl("_cpicosdk_trait_stdio_usb")
    func cpicosdk_trait_stdio_usb_marker() {}
#endif

#if StdIO_RTT
    @_cdecl("_cpicosdk_trait_stdio_rtt")
    func cpicosdk_trait_stdio_rtt_marker() {}
#endif

// TODO: Implement trait generation.
// GENERATOR MARK: TRAIT DEFINITIONS

#if Platform_RP2040
    // RP2040's pio_program_t doesn't have the used_gpio_ranges field, so we need to provide a custom initializer.
     @inlinable
     public func pio_program(
         instructions: UnsafePointer<UInt16>,
         length: Int,
         origin: Int,
         pio_version: UInt8,
         used_gpio_ranges: Int = 0
     ) -> pio_program_t {
         return pio_program_t(
             instructions: instructions,
             length: UInt8(length),
             origin: Int8(origin),
             pio_version: pio_version
         )
     }
#endif

@_spi(Internal) public func setupPicoSDK() {
    stdio_init_all()
}
