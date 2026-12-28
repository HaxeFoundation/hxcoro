package hxcoro.dispatchers;

import go.Chan;
import go.Syntax;
import haxe.Exception;
import haxe.atomic.AtomicInt;
import haxe.coro.dispatchers.Dispatcher;
import haxe.coro.dispatchers.IDispatchObject;
import haxe.coro.schedulers.IScheduler;

class GoroutineDispatcher extends Dispatcher {

    private final _scheduler: IScheduler;
    private final _running: AtomicInt;
    private final _idle: Chan<Bool>;

    public function new(scheduler: IScheduler) {
        _scheduler = scheduler;
        _running = new AtomicInt(0);
        _idle = new Chan(1);
    }

    function get_scheduler(): IScheduler {
        return _scheduler;
    }

    public function dispatch(obj: IDispatchObject): Void {
        _running.add(1);
        Syntax.go(() -> run(obj));
    }

    public function wait(): Void {
        while (_running.load() > 0) {
            _idle.receive();
        }
    }

    private function run(obj: IDispatchObject): Void {
        try {
            obj.onDispatch();
        } catch (e: Exception) {
            Sys.println('GOROUTINE ABORTED : ' + e.message + haxe.CallStack.toString(e.stack));
        }

        if (_running.sub(1) == 1) {
            Syntax.select(
                Select.send(_idle, true, () -> {}),
                Select.defaultCase(() -> {})
            );
        }
    }

}