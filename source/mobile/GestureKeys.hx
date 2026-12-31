package mobile;

enum abstract KeyPhase(Int) {
	var DOWN;
	var HELD;
	var UP;
}

class GestureKeys {
	public static inline var TAP = "TAP";
	public var active(get, never):Bool;
	public var gesture(default, null):String;
	var binding:String;
	var released:String;
	var releasedBinding:String;
	var started:Bool;

	public function new() {}

	inline function get_active():Bool
		return gesture != null || released != null;

	public function reset() {
		gesture = binding = released = releasedBinding = null;
		started = false;
	}

	public function frame(next:String, continuing:Bool = false) {
		released = null;
		releasedBinding = null;
		started = false;
		if (continuing && gesture == TAP && next == TAP)
			return;
		released = gesture;
		releasedBinding = binding;
		binding = null;
		gesture = next;
		started = next != null;
	}

	public function read(key:String, phase:KeyPhase):Bool {
		var up = phase == UP;
		var value = up ? released : gesture;
		if (value == null || (phase == DOWN && !started)) return false;
		if (value != TAP) return value == key || key == "ANY";
		if (key != "SPACE" && key != "ENTER" && key != "ACCEPT" && key != "MOUSE" && key != "ANY") return false;
		var selected = up ? releasedBinding : binding;
		if (selected != null) return key == selected || (key == "ANY" && selected != "MOUSE");
		if (up) releasedBinding = key;
		else binding = key;
		return true;
	}
}
