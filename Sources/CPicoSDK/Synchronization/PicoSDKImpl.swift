#if Board_pico
    import _CPicoSDK_pico
#elseif Board_pico_w
    import _CPicoSDK_pico_w
#elseif Board_pico2
    import _CPicoSDK_pico2
#elseif Board_pico2_w
    import _CPicoSDK_pico2_w
#elseif Board_pimoroni_pico_plus2_rp2350
    import _CPicoSDK_pimoroni_pico_plus2_rp2350
#elseif Board_pimoroni_pico_plus2_w_rp2350
    import _CPicoSDK_pimoroni_pico_plus2_w_rp2350
#else
    import _CPicoSDK_pico2_w
#endif

@_staticExclusiveOnly
public struct _MutexHandle: ~Copyable {
    @usableFromInline
    let storage: UnsafeMutablePointer<mutex_t>

    @_alwaysEmitIntoClient
    @_transparent
    public init() {
        storage = UnsafeMutablePointer.allocate(capacity: 1)
        mutex_init(storage)
    }

    deinit {
        storage.deallocate()
    }
}

extension _MutexHandle {
    @_alwaysEmitIntoClient
    @_transparent
    internal borrowing func _lock() {
        mutex_enter_blocking(storage)
    }

    @_alwaysEmitIntoClient
    @_transparent
    internal borrowing func _tryLock() -> Bool {
        mutex_try_enter(storage, nil)
    }

    @_alwaysEmitIntoClient
    @_transparent
    internal borrowing func _unlock() {
        mutex_exit(storage)
    }
}
