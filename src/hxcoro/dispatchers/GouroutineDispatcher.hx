package hxcoro.dispatchers;

import go.Syntax;
import haxe.Exception;
import haxe.coro.dispatchers.Dispatcher;
import haxe.coro.dispatchers.IDispatchObject;
import haxe.coro.schedulers.IScheduler;

class GoroutineDispatcher extends Dispatcher {

    private final _scheduler: IScheduler;

    public function new(scheduler: IScheduler) {
        _scheduler = scheduler;
    }

    function get_scheduler(): IScheduler {
        return _scheduler;
    }

    public function dispatch(obj: IDispatchObject): Void {
        Syntax.go(() -> run(obj));
    }

    private static function run(obj: IDispatchObject): Void {
        try {
            obj.onDispatch();
        } catch (e: Exception) {
            Sys.println('GOROUTINE ABORTED : ' + e.message + haxe.CallStack.toString(e.stack));
        }
    }

}