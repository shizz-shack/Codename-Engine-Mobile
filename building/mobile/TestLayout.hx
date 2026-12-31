import mobile.LaneMath;
import mobile.VSliceTouchLayout;
import mobile.FeedbackMode;
import mobile.PauseControl;
import sys.io.File;
import mobile.ArrowZones;
import mobile.ArrowZones.LaneHit;
import mobile.GestureKeys;

class TestLayout {
	static function main() {
		for (test in [[1280, 720, 1280, 720], [2400, 1080, 1600, 720], [2532, 1170, 1558, 720], [2048, 1536, 1280, 960], [0, 0, 1280, 720]]) {
			var v = LaneMath.viewport(test[0], test[1], 1280, 720, true);
			if (v.w != test[2] || v.h != test[3]) throw "Unexpected screen size";
			var f = LaneMath.viewport(test[0], test[1], 1280, 720, false);
			if (f.w != 1280 || f.h != 720) throw "Fixed size changed";
			for (count in [1, 4, 5, 6, 9]) {
				for (i in 0...count)
					if (LaneMath.pick(v.w * (i + 0.5) / count, v.h / 2, v.w, v.h, count) != i) throw "Wrong lane";
				for (xy in [[-1, 0], [0, -1], [v.w, 0], [0, v.h]])
					if (LaneMath.pick(xy[0], xy[1], v.w, v.h, count) != -1) throw "Out of bounds";
			}
		}
		for (i in 0...4) {
			if (LaneMath.pick(320 * i, 1, 1280, 720, 4) != i) throw "Left edge";
			if (LaneMath.pick(320 * (i + 1) - 0.1, 719, 1280, 720, 4) != i) throw "Right edge";
		}
		testArrows();
		testGestures();
		testVSlice();
		testFeedback();
		testPause();
		Sys.println("Layout, chords and gestures passed");
	}

	static function testPause() {
		var dir = "assets/images/ui/";
		var data = File.getBytes(dir + "pause-button.png");
		var ring = File.getBytes(dir + "pause-circle.png");
		if (data.getString(1, 3) != "PNG" || ring.getString(1, 3) != "PNG") throw "Missing pause graphics";
		function sizeAt(index:Int) {
			return (data.get(index) << 24) | (data.get(index + 1) << 16) | (data.get(index + 2) << 8) | data.get(index + 3);
		}
		var sheet = Xml.parse(File.getContent(dir + "pause-button.xml")).firstElement();
		if (sheet.nodeName != "TextureAtlas") throw "Expected a Sparrow atlas";
		var names = [];
		for (frame in sheet.elementsNamed("SubTexture")) {
			var x = Std.parseInt(frame.get("x"));
			var y = Std.parseInt(frame.get("y"));
			var w = Std.parseInt(frame.get("width"));
			var h = Std.parseInt(frame.get("height"));
			if (x < 0 || y < 0 || w < 1 || h < 1 || x + w > sizeAt(16) || y + h > sizeAt(20)) throw "Atlas bounds";
			names.push(frame.get("name"));
		}
		var order = PauseControl.indices(names);
		if (order == null || order.length != 33 || order.slice(6, 33).length != 27) throw "Incomplete pause animation";
		var reverse = [for (i in 0...33) "back" + StringTools.lpad(Std.string(32 - i), "0", 4)];
		if (PauseControl.indices(reverse)[5] != 27 || PauseControl.indices(reverse.slice(1)) != null) throw "Pause frame order";
		for (width in [1280, 1600]) for (safe in [0, 64]) {
			var w = 123 * PauseControl.SIZE;
			var h = 113 * PauseControl.SIZE;
			var x = PauseControl.left(width, safe, w);
			var y = PauseControl.top(safe);
			close(width - x - w, 35 + safe);
			close(y, 35 + safe);
			close(width - x - w / 2, 84.2 + safe);
			close(y + h / 2, 80.2 + safe);
		}
		var tap = new PauseControl();
		for (age in [90, 200, 201]) {
			tap.startFrame();
			if (tap.sample(20, false, true, false, 0)) throw "Note triggered pause";
			if (tap.sample(21, true, true, false, 0) || tap.finger != 21) throw "Hold";
			tap.endFrame();
			tap.startFrame();
			if (tap.sample(20, true, false, true, 25)) throw "Wrong finger";
			if (tap.sample(21, true, false, true, age) != (age <= 200)) throw "Tap duration";
			tap.endFrame();
			if (tap.finger != null) throw "Stuck pause";
		}
		tap.sample(2, true, true, false, 0);
		tap.sample(2, false, false, false, 25);
		if (tap.sample(2, true, false, true, 65)) throw "Drag triggered pause";
		tap.sample(3, true, true, false, 0);
		tap.startFrame();
		tap.endFrame();
		if (tap.finger != null) throw "Lost touch";
		Sys.println("Pause atlas, 33 frames, anchors, hold and touch release passed");
	}

	static function close(a:Float, b:Float, epsilon:Float = 0.01) {
		if (!Math.isFinite(a) || Math.abs(a - b) > epsilon) throw 'Got $a instead of $b';
	}

	static function testVSlice() {
		var size = 112 * 1.95 * 720 / 1280;
		var stride = size * 2.8 * 720 / 1280;
		for (width in [1280, 1600, 1558, 1440, 1920]) {
			var gain = width / 1280;
			var shift = 35 * gain;
			var row = VSliceTouchLayout.centers(4, width, 0, 0, size, stride, shift, 48);
			var model = width / 2 - 2 * stride + 48 + 52 - 2;
			close(row[0], model - 2 * shift);
			close(row[1], model + stride - 2 * shift);
			close(row[2], model + 2 * stride + shift);
			close(row[3], model + 3 * stride + shift);
			var zones = new ArrowZones();
			for (j in 0...7) {
				var at = Std.int(j / 2);
				var x = j % 2 == 0 ? row[at] : (row[at] + row[at + 1]) / 2;
				zones.begin(x, -1);
				for (i => c in row) zones.add(i, c, size, VSliceTouchLayout.radius(stride, size));
				var hit = zones.result();
				if (hit.first != at || hit.last != at + j % 2) throw 'Wrong touch for $width / $j';
			}
			if (width == 1280 || width == 1600) {
				var measured = width == 1280 ? [275, 474, 779, 976] : [424, 616, 940, 1134];
				for (i => x in row) close(x, measured[i], 11);
				close(VSliceTouchLayout.opponentX(width, 1280, 0, 112 * .4 * gain, 30), width == 1280 ? 68 : 196);
				Sys.println('$width x 720 player centers: ' + row.map(x -> Math.round(x)));
			}
			for (count in [1, 2, 4, 5, 6, 9]) {
				var custom = VSliceTouchLayout.centers(count, width, 78, 38, size, stride, shift, 48);
				for (i => x in custom) if (x < 78 + size / 2 - 0.01 || x > width - 38 - size / 2 + 0.01 || (i > 0 && x <= custom[i - 1])) throw "Unsafe lane";
			}
		}
		for (height in [720, 960]) for (android in [true, false]) for (pixel in [true, false]) {
			var center = VSliceTouchLayout.playerY(height, 34, size, pixel, android, .95, 24);
			var sprite = VSliceTouchLayout.spriteY(center, height, size, true);
			close(height - sprite - size / 2, center);
			close(VSliceTouchLayout.spriteY(center, height, size, false), center - size / 2);
			if (center + size / 2 > height - 34) throw "Home indicator";
		}
		if (!VSliceTouchLayout.inButton(96, 96, 192, 192, -8, true) || VSliceTouchLayout.inButton(1, 1, 192, 192, -8, true)) throw "Pause circle";
		if (!VSliceTouchLayout.inButton(100, 100, 200, 200, 16, false) || VSliceTouchLayout.inButton(300, 100, 200, 200, 16, false)) throw "Mod picker";
	}

	static function testFeedback() {
		for (mode in ["None", "Only Notes", "Only Menus", "All"]) {
			if (FeedbackMode.notes(mode) != (mode == "Only Notes" || mode == "All")) throw "Note vibration";
			if (FeedbackMode.menus(mode) != (mode == "Only Menus" || mode == "All")) throw "Menu vibration";
		}
		if (!FeedbackMode.hit(false, false) || FeedbackMode.hit(true, false) || FeedbackMode.hit(false, true)) throw "Spurious pulse";
		if (FeedbackMode.ready(1, 1.012, .035, false) || !FeedbackMode.ready(1, 1.060, .035, false)) throw "Pulse grouping";
		Sys.println("Haptic modes and single-pulse checks passed");
	}

	static function testArrows() {
		var zones = new ArrowZones();
		for (centers in [[150, 344, 643, 837], [440, 633, 975, 1168], [64, 146, 272, 354]]) {
			function at(x:Float, previous:LaneHit = -1, hidden:Int = -1):LaneHit {
				zones.begin(x, previous);
				for (i => center in centers) if (i != hidden)
					zones.add(i, center, 122, 164);
				return zones.result();
			}
			for (i => center in centers) {
				var hit = at(center);
				if (hit.first != i || hit.last != i) throw "Single arrow";
			}
			for (i in 0...3) {
				var middle = (centers[i] + centers[i + 1]) / 2;
				var hit = at(middle);
				if (hit.first != i || hit.last != i + 1) throw "Adjacent pair";
				if (at(middle + 5, hit) != hit || at(middle - 5, hit) != hit) throw "Hold jitter";
				if (at(centers[i + 1], hit) != LaneHit.single(i + 1)) throw "Slide onto single";
				if (at(middle, LaneHit.single(i)) != hit) throw "Slide onto pair";
				if (at(middle, -1, i).includes(i)) throw "Invisible arrow";
			}
			var a = at((centers[0] + centers[1]) / 2);
			var b = at((centers[2] + centers[3]) / 2);
			for (i in 0...4) if (a.includes(i) == b.includes(i)) throw "Two fingers";
			if (at(-500).first != -1 || at(3000).last != -1) throw "Outside arrows";
		}
	}

	static function testGestures() {
		var input = new GestureKeys();
		for (key in ["SPACE", "ENTER", "ACCEPT", "MOUSE"]) {
			input.frame(GestureKeys.TAP);
			if (!input.read(key, DOWN) || !input.read(key, HELD)) throw "Tap";
			for (other in ["SPACE", "ENTER", "ACCEPT", "MOUSE", "LEFT"])
				if (key != other && input.read(other, DOWN)) throw "Double action";
			input.frame(GestureKeys.TAP, true);
			if (input.read(key, DOWN) || !input.read(key, HELD)) throw "Hold";
			input.frame(null);
			if (!input.read(key, UP) || input.read(key, HELD)) throw "Release";
			input.frame(null);
			if (input.active) throw "Stuck key";
		}
		for (key in ["LEFT", "RIGHT", "UP", "DOWN", "ESCAPE"]) {
			input.frame(key);
			if (!input.read(key, DOWN) || input.read("ENTER", DOWN) || input.read("SPACE", DOWN))
				throw "Navigation";
			input.frame(null);
			if (!input.read(key, UP)) throw "Navigation release";
		}
		input.frame(GestureKeys.TAP);
		input.reset();
		if (input.active || input.read("ENTER", DOWN)) throw "State change";
	}
}
