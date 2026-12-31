package mobile;

class LaneMath {
	public static inline function pick(x:Float, y:Float, width:Int, height:Int, count:Int):Int {
		return (count < 1 || x < 0 || y < 0 || x >= width || y >= height) ? -1 : Math.floor(x * count / width);
	}

	public static function viewport(w:Int, h:Int, baseW:Int, baseH:Int, full:Bool):{w:Int, h:Int} {
		if (!full || w <= 0 || h <= 0 || baseW <= 0 || baseH <= 0)
			return {w:baseW, h:baseH};
		return w * baseH >= h * baseW
			? {w:Math.round(baseH * w / h), h:baseH}
			: {w:baseW, h:Math.round(baseW * h / w)};
	}
}
