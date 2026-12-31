package mobile;

class PauseControl {
	public static inline var SIZE:Float = 0.8;
	public static inline var INSET:Float = 35;
	public static inline var FPS:Int = 24;
	public static inline var TAP_MS:Float = 200;
	public static inline var RING_X:Float = 0.84;
	public static inline var RING_Y:Float = 0.8;
	public static inline var RING_ALPHA:Float = 0.1;

	public static inline function left(width:Float, safeRight:Float, buttonWidth:Float):Float
		return width - safeRight - buttonWidth - INSET;

	public static inline function top(safeTop:Float):Float
		return safeTop + INSET;

	public static function indices(names:Array<String>):Array<Int> {
		for (prefix in ["pause", "back"]) {
			var order = [for (_ in 0...33) -1];
			for (index => name in names) {
				if (name == null || !StringTools.startsWith(name, prefix)) continue;
				var suffix = StringTools.trim(name.substr(prefix.length));
				if (!~/^[0-9]+$/.match(suffix)) continue;
				var number = Std.parseInt(suffix);
				if (number != null && number >= 0 && number < order.length) order[number] = index;
			}
			if (order.indexOf(-1) == -1) return order;
		}
		return null;
	}

	public var finger(default, null):Null<Int> = null;
	var tracked:Bool = false;

	public function new() {}

	public inline function reset():Void {
		tracked = false;
		finger = null;
	}

	public inline function startFrame():Void
		tracked = false;

	public function sample(id:Int, inside:Bool, down:Bool, up:Bool, age:Float):Bool {
		if (down && inside && finger == null) finger = id;
		if (finger == null || finger != id) return false;
		tracked = true;
		if (!inside || age > TAP_MS || age < 0) {
			reset();
			return false;
		}
		if (!up) return false;
		reset();
		return true;
	}

	public inline function endFrame():Void {
		if (!tracked) reset();
	}
}
