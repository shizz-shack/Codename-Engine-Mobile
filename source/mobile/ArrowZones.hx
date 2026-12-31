package mobile;

abstract LaneHit(Int) from Int to Int {
	public static inline function single(lane:Int):LaneHit
		return lane < 0 ? -1 : lane * 2;

	public static inline function pair(left:Int):LaneHit
		return left * 2 + 1;

	public var first(get, never):Int;
	public var last(get, never):Int;

	inline function get_first():Int
		return this >> 1;

	inline function get_last():Int
		return this < 0 ? -1 : (this + 1) >> 1;

	public inline function includes(lane:Int):Bool
		return lane >= 0 && (lane == first || lane == last);
}

class ArrowZones {
	var x:Float;
	var previous:LaneHit;
	var prevIndex:Int;
	var prevX:Float;
	var prevWidth:Float;
	var bestDistance:Float;
	var hit:LaneHit;

	public function new() {}

	public function begin(x:Float, previous:LaneHit) {
		this.x = x;
		this.previous = previous;
		prevIndex = -2;
		hit = -1;
		bestDistance = Math.POSITIVE_INFINITY;
	}

	public function add(index:Int, center:Float, width:Float, radius:Float) {
		var distance = Math.abs(x - center);
		if (distance <= radius && distance < bestDistance) {
			bestDistance = distance;
			hit = LaneHit.single(index);
		}
		if (index == prevIndex + 1) {
			var step = Math.abs(center - prevX);
			var gap = step - (width + prevWidth) * 0.5;
			var half = Math.min(step * 0.20, Math.max(step * 0.10, gap * 0.5));
			var pair = LaneHit.pair(prevIndex);
			if (previous == pair)
				half += Math.min(9, step * 0.05);
			var offset = Math.abs(x - (prevX + center) * 0.5);
			if (step > 0 && offset <= half && offset < bestDistance) {
				bestDistance = offset;
				hit = pair;
			}
		}
		prevIndex = index;
		prevX = center;
		prevWidth = width;
	}

	public inline function result():LaneHit
		return hit;
}
