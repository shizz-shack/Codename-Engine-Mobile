package mobile;

class VSliceTouchLayout {
	public static inline var HIT_FACTOR = 1.18;
	public static inline var TOUCH_ABOVE = 220.0;
	public static inline var PAUSE_CENTER = 83.0;

	public static function centers(count:Int, width:Float, left:Float, right:Float, diameter:Float,
		stride:Float, shift:Float, xOffset:Float):Array<Float> {
		if (count < 1) return [];
		var lo = left + diameter * 0.5;
		var hi = width - right - diameter * 0.5;
		if (count == 1 || hi <= lo) return [for (_ in 0...count) (lo + hi) / 2];
		var gap = count % 2 == 0 ? shift * 3 : 0.0;
		var span = (count - 1) * stride + gap;
		var fit = span > hi - lo ? (hi - lo) / span : 1.0;
		var start = (width - span * fit) / 2;
		if (count == 4)
			start += (xOffset + 50 - (stride + shift) / 2) * fit;
		start = Math.max(lo, Math.min(start, hi - span * fit));
		return [for (i in 0...count) start + (stride * i + (i >= count / 2 ? gap : 0)) * fit];
	}

	public static function playerY(height:Float, safeBottom:Float, diameter:Float, pixel:Bool, android:Bool,
		ratio:Float, offset:Float):Float {
		var frame = 160.0;
		var center = (height - frame) * ratio - offset + frame / 2 + (pixel ? -10 : android ? 10 : 0);
		return Math.max(diameter / 2, Math.min(height - safeBottom - diameter / 2, center));
	}

	public static inline function spriteY(center:Float, height:Float, spriteHeight:Float, down:Bool):Float
		return (down ? height - center : center) - spriteHeight / 2;

	public static inline function opponentX(width:Float, baseWidth:Float, safeLeft:Float, size:Float, offset:Float):Float
		return Math.max(safeLeft + size / 2 + 8, 48 - offset + 50 + Math.max(0, width - baseWidth) / 2.5);

	public static inline function opponentY(top:Float):Float
		return top + 24 * 0.3 + 80;

	public static inline function radius(stride:Float, diameter:Float, factor:Float = HIT_FACTOR):Float
		return Math.max(diameter, stride * factor) / 2;

	public static inline function inButton(x:Float, y:Float, w:Float, h:Float, pad:Float, round:Bool):Bool {
		if (round) {
			var dx = x - w * 0.5;
			var dy = y - h * 0.5;
			var r = w * 0.5 + pad;
			return dx * dx + dy * dy <= r * r;
		}
		return x >= -pad && y >= -pad && x < w + pad && y < h + pad;
	}
}
