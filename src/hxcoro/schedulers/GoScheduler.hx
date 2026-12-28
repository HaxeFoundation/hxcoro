package hxcoro.schedulers;

import go.Chan;
import go.Pointer;
import go.Syntax;
import haxe.Int64;
import haxe.Timer;
import haxe.coro.IContinuation;
import haxe.coro.dispatchers.IDispatchObject;
import haxe.coro.schedulers.IScheduler;
import haxe.coro.schedulers.ISchedulerHandle;
import haxe.exceptions.ArgumentException;
import hxcoro.concurrent.AtomicState;
import hxcoro.schedulers.ILoop;

using hxcoro.util.Convenience;

private enum abstract EventState(Int) to Int {
    final Waiting;
    final Done;
}

private class GoTimerEvent implements ISchedulerHandle implements IDispatchObject {

    private final _state: AtomicState<EventState>;
    private final _cont: IContinuation<Any>;
    private var _timer: Null<Pointer<go.time.Timer>>;

    public function new(cont: IContinuation<Any>) {
        _cont = cont;
        _state = new AtomicState(Waiting);
    }

    public function start(ns: Int64): Void {
        _timer = go.Time.afterFunc(cast ns, fire);
    }

    public function fire(): Void {
        if (_state.compareExchange(Waiting, Done) == Waiting) {
            _cont.context.dispatchOrCall(this);
        }
    }

    public function onDispatch(): Void {
        _cont.resume(null, null);
    }

    public function close(): Void {
        if (_state.exchange(Done) == Waiting && _timer != null) {
            _timer.stop();
        }
    }

}

class GoScheduler implements IScheduler implements ILoop {

    private static inline final NS_PER_MS: Int = 1000000;
    private static final MAX_MS: Int64 = Int64.make(0x7FFFFFFF, 0xFFFFFFFF) / NS_PER_MS;
    private final _wakeUps: Chan<Bool>;

    public function new() {
        _wakeUps = new Chan(1);
    }

    public function schedule(ms: Int64, cont: IContinuation<Any>): ISchedulerHandle {
        if (ms < 0) {
            throw new ArgumentException('Time must be greater or equal to zero');
        }

        var event = new GoTimerEvent(cont);
        if (ms == 0) {
            event.fire();
        } else {
            event.start((ms > MAX_MS ? MAX_MS : ms) * NS_PER_MS);
        }

        return event;
    }

    public function now(): Int64 {
        return Timer.milliseconds();
    }

    public function loop(runMode: RunMode): Void {
        if (runMode == Once) {
            _wakeUps.receive();
        }
    }

    public function wakeUp(): Void {
        Syntax.select(
            Select.send(_wakeUps, true, () -> {}),
            Select.defaultCase(() -> {})
        );
    }

}