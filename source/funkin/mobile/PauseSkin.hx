package funkin.mobile;

import flixel.FlxSprite;
import flixel.graphics.frames.FlxFramesCollection;
import funkin.backend.assets.Paths;
import mobile.PauseControl;
import openfl.utils.Assets;

class PauseSkin {
	public static inline var BUTTON = "ui/pause-button";
	public static inline var CIRCLE = "ui/pause-circle";

	public static function load(button:FlxSprite, ?existing:FlxFramesCollection):Bool {
		try {
			if (existing == null) {
				if (!Assets.exists(Paths.image(BUTTON)) || !Assets.exists(Paths.file("images/" + BUTTON + ".xml"))) return false;
				existing = Paths.getFrames(BUTTON);
			}
			if (existing == null || existing.frames.length < 33) return false;
			var order = PauseControl.indices([for (f in existing.frames) f.name]);
			if (order == null) return false;
			button.frames = existing;
			button.animation.add("idle", [order[0]], PauseControl.FPS, false);
			button.animation.add("hold", [order[5]], PauseControl.FPS, false);
			button.animation.add("confirm", order.slice(6, 33), PauseControl.FPS, false);
			button.animation.play("idle");
			button.scale.set(PauseControl.SIZE, PauseControl.SIZE);
			button.updateHitbox();
			button.antialiasing = true;
			button.scrollFactor.set();
			return true;
		} catch (_:Dynamic) {
			return false;
		}
	}

	public static function circle():FlxSprite {
		var path = Paths.image(CIRCLE);
		if (!Assets.exists(path)) return null;
		var ring = new FlxSprite().loadGraphic(path);
		ring.scrollFactor.set();
		ring.scale.set(PauseControl.RING_X, PauseControl.RING_Y);
		ring.updateHitbox();
		ring.antialiasing = true;
		ring.alpha = PauseControl.RING_ALPHA;
		return ring;
	}

	public static inline function align(ring:FlxSprite, button:FlxSprite):Void
		ring.setPosition(button.x + (button.width - ring.width) * 0.5, button.y + (button.height - ring.height) * 0.5);
}
