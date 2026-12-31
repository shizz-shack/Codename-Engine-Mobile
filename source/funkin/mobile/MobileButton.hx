package funkin.mobile;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.math.FlxPoint;
import funkin.backend.assets.Paths;
import openfl.display.BitmapData;
import openfl.geom.ColorTransform;
import openfl.geom.Point;
import funkin.backend.utils.ScreenUtil;
import mobile.VSliceTouchLayout;
import mobile.PauseControl;

class MobileButton extends FlxSprite
{
	public static var instances:Array<MobileButton> = [];

	public var animPrefix:String;
	public var onPress:Void->Void = null;
	public var enabled:Bool = true;
	public static var touchPadding:Float = 16;

	public var justPressed(get, never):Bool;

	var anchored:Bool = false;
	var menuLeft:Null<Float>;
	var lastWidth:Int = -1;
	var lastHeight:Int = -1;
	var lastInset:Float = -1;
	var lastTop:Float = -1;
	var baseScale:Float = 1;
	var pressTimer:Float = 0;
	var pauseControl:PauseControl;
	var pauseCircle:FlxSprite;
	var resumeProgress:Float = 1;

	var lastCheckedFrame:Int = -1;
	var lastResult:Bool = false;

	static var frameCounter:Int = 0;
	static var frameCounterReady:Bool = false;

	public function new(x:Float = 0, y:Float = 0, image:String, animPrefix:String, scale:Float = 1)
	{
		super(x, y);

		if (!frameCounterReady)
		{
			frameCounterReady = true;
			FlxG.signals.preUpdate.add(() -> frameCounter++);
		}

		this.animPrefix = animPrefix;
		baseScale = scale;
		if (animPrefix == "mods") {
			loadGraphic(modsLabel(), false, 0, 0, true);
		} else if (animPrefix == "pause" && PauseSkin.load(this)) {
			scale = baseScale = PauseControl.SIZE;
			pauseControl = new PauseControl();
			pauseCircle = PauseSkin.circle();
		} else {
			var isPause = animPrefix == "pause";
			var dim = isPause ? 192 : 114;
			makeGraphic(dim, dim, 0x00000000, true);
			var shape = new openfl.display.Shape();
			var g = shape.graphics;
			if (isPause) {
				g.beginFill(0xF1E9FB, 0.10);
				g.drawCircle(96, 96, 94);
				g.endFill();
				g.lineStyle(7, 0x232226, 0.95);
				g.beginFill(0xA9A9A8, 0.94);
				g.drawRoundRect(59, 64, 29, 64, 10, 10);
				g.drawRoundRect(104, 63, 29, 65, 10, 10);
			} else {
				g.lineStyle(3, 0xFFFFFF, 0.75);
				g.beginFill(0x10121A, 0.60);
				g.drawCircle(dim / 2, dim / 2, dim / 2 - 4);
				g.endFill();
				g.lineStyle();
				g.beginFill(0xFFFFFF, 0.95);
				for (i in 0...2) for (j in 0...2)
					g.drawRoundRect(30 + 30 * i, 30 + 30 * j, 24, 24, 6);
			}
			g.endFill();
			pixels.draw(shape);
		}
		dirty = true;
		this.scale.set(scale, scale);
		updateHitbox();
		scrollFactor.set();
		antialiasing = true;

		instances.push(this);
	}


	static function modsLabel():BitmapData
	{
		try {
			var path = Paths.image("menus/mobile-modlauncher");
			if (openfl.utils.Assets.exists(path)) {
				var icon = openfl.utils.Assets.getBitmapData(path);
				if (icon != null && icon.width > 0 && icon.height > 0) return icon.clone();
			}
		} catch (_:Dynamic) {}
		var letters:Array<BitmapData> = [];
		var gap = 6;
		var width = gap;
		var height = 0;
		try {
			var atlas = Paths.getFrames("menus/alphabet");
			for (ch in ["m", "o", "d", "s"]) {
				var frame = atlas.getByName('character-$ch-lowercase0000');
				if (frame == null) break;
				var letter = frame.paint();
				width += letter.width + gap;
				height = Std.int(Math.max(height, letter.height));
				letters.push(letter);
			}
		} catch (_:Dynamic) {}
		if (letters.length != 4) {
			for (letter in letters) letter.dispose();
			var text = new funkin.backend.FunkinText(0, 0, 0, "mods", 64);
			text.borderSize = 4;
			text.drawFrame(true);
			var result = text.framePixels.clone();
			text.destroy();
			return result;
		}

		var label = new BitmapData(width, height + 6, true, 0);
		var black = new ColorTransform(0, 0, 0, 1);
		var white = new ColorTransform(0, 0, 0, 1, 255, 255, 255);
		var x = gap;
		var point = new Point();
		for (index => letter in letters) {
			var y = height - letter.height + 3;
			letter.colorTransform(letter.rect, black);
			if (index == 1 || index == 3) {
				for (dx in -3...4) for (dy in -3...4) {
					if (dx * dx + dy * dy > 10) continue;
					point.setTo(x + dx, y + dy);
					label.copyPixels(letter, letter.rect, point, null, null, true);
				}
				letter.colorTransform(letter.rect, white);
			}
			point.setTo(x, y);
			label.copyPixels(letter, letter.rect, point, null, null, true);
			x += letter.width + gap;
			letter.dispose();
		}
		return label;
	}

	public static function createMods(?camera:FlxCamera, ?menuLeft:Float):MobileButton
	{
		var button = new MobileButton(0, 0, '', 'mods');
		button.anchored = true;
		button.anchor(menuLeft);
		if (camera != null) button.cameras = [camera];
		return button;
	}

	public static function createPause(?camera:FlxCamera):MobileButton
	{
		var button = new MobileButton(0, 0, '', 'pause');
		button.anchored = true;
		button.anchor();
		if (camera != null) button.cameras = [camera];
		return button;
	}

	public function anchor(?left:Float) {
		if (!anchored) return;
		var isPause = animPrefix == "pause";
		var inset = isPause ? ScreenUtil.safeRight : ScreenUtil.safeLeft;
		var top = ScreenUtil.safeTop;
		if (lastWidth == FlxG.width && lastHeight == FlxG.height && lastInset == inset && lastTop == top && left == menuLeft) return;
		lastWidth = FlxG.width;
		lastHeight = FlxG.height;
		lastInset = inset;
		lastTop = top;
		menuLeft = left;
		if (pauseControl != null) {
			x = PauseControl.left(FlxG.width, inset, width);
			y = PauseControl.top(top);
		} else if (isPause) {
			x = FlxG.width - inset - VSliceTouchLayout.PAUSE_CENTER - width / 2;
			y = top + VSliceTouchLayout.PAUSE_CENTER - height / 2;
		} else {
			x = inset + 36;
			y = top + 36;
			var available = left == null ? 200.0 : Math.max(80, left - x - touchPadding - 8);
			baseScale = Math.min(200, Math.min(FlxG.width * 0.16, available)) / frameWidth;
			scale.set(baseScale, baseScale);
			updateHitbox();
		}
	}

	public static function isBlocking():Bool
	{
		for (button in instances)
			if (button.isTouched(false))
				return true;
		return false;
	}

	public function acceptsTouch():Bool {
		if (!enabled || !exists || !alive || !visible || ExternalInput.touchDisabled) return false;
		if (FlxG.state == null || FlxG.state.subState == null) return true;
		if (animPrefix == "mods") return false;
		if (animPrefix == "pause")
			return FlxG.state.subState is funkin.game.cutscenes.Cutscene && FlxG.state.subState.subState == null;
		return true;
	}

	public function isTouched(justPressedOnly:Bool = true):Bool
	{
		if (!acceptsTouch())
			return false;

		var camera = getDefaultCamera();
		var point = FlxPoint.get();
		var result = false;

		#if FLX_TOUCH
		for (touch in FlxG.touches.list)
		{
			if ((justPressedOnly ? touch.justPressed : touch.pressed || touch.justReleased) && touchHits(touch.getWorldPosition(camera, point), camera))
			{
				result = true;
				break;
			}
		}
		#end

		#if FLX_MOUSE
		if (!result && #if FLX_TOUCH FlxG.touches.list.length == 0 && #end (justPressedOnly ? FlxG.mouse.justPressed : FlxG.mouse.pressed || FlxG.mouse.justReleased))
			result = touchHits(FlxG.mouse.getWorldPosition(camera, point), camera);
		#end

		point.put();
		return result;
	}

	public function containsScreenPoint(x:Float, y:Float):Bool
	{
		if (!acceptsTouch())
			return false;
		return containsLocal(x - this.x, y - this.y);
	}

	inline function containsLocal(x:Float, y:Float):Bool {
		if (pauseControl != null)
			return VSliceTouchLayout.inButton(x, y, width, height, 0, false);
		var pause = animPrefix == "pause";
		return VSliceTouchLayout.inButton(x, y, width, height, pause ? -8.0 : touchPadding, pause);
	}

	public function touchHits(point:FlxPoint, camera:FlxCamera):Bool
	{
		if (ExternalInput.touchDisabled)
			return false;
		var screen = getScreenPosition(null, camera);
		var px = point.x - camera.scroll.x;
		var py = point.y - camera.scroll.y;
		var result = containsLocal(px - screen.x, py - screen.y);
		screen.put();
		return result;
	}

	function readPause():Bool {
		if (!acceptsTouch()) {
			pauseControl.reset();
			animation.play("idle");
			return false;
		}
		var tapped = false;
		pauseControl.startFrame();
		#if FLX_TOUCH
		for (touch in FlxG.touches.list) {
			if (!touch.justPressed && pauseControl.finger != touch.touchPointID) continue;
			var inside = containsLocal(touch.gameX - x, touch.gameY - y);
			if (pauseControl.sample(touch.touchPointID, inside, touch.justPressed, touch.justReleased, touch.ticksDeltaSincePress)) {
				tapped = true;
				break;
			}
		}
		#end
		#if FLX_MOUSE
		if (#if FLX_TOUCH FlxG.touches.list.length == 0 && #end (FlxG.mouse.justPressed || FlxG.mouse.pressed || FlxG.mouse.justReleased)) {
			var inside = containsLocal(FlxG.mouse.gameX - x, FlxG.mouse.gameY - y);
			tapped = pauseControl.sample(-1, inside, FlxG.mouse.justPressed, FlxG.mouse.justReleased, FlxG.mouse.ticksDeltaSincePress);
		}
		#end
		pauseControl.endFrame();
		animation.play(pauseControl.finger == null ? "idle" : "hold");
		return tapped;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		anchor(menuLeft);

		if (justPressed)
		{
			if (pauseControl == null) pressTimer = 0.15;
			if (onPress != null)
				onPress();
		}

		if (pressTimer > 0)
			pressTimer -= elapsed;
		var target = pressTimer > 0 ? baseScale * 0.9 : baseScale;
		scale.x = scale.y = scale.x + (target - scale.x) * Math.min(1, elapsed * 20);
	}

	override function draw()
	{
		if (ExternalInput.touchDisabled) return;
		if (FlxG.state != null && FlxG.state.subState != null) {
			if (animPrefix == "mods") return;
			var child = FlxG.state.subState;
			if (animPrefix == "pause" && (child is funkin.menus.PauseSubState || child.subState is funkin.menus.PauseSubState)) {
				if (pauseControl != null) {
					pauseControl.reset();
					resumeProgress = 0;
				}
				return;
			}
		}
		var opacity = alpha;
		if (pauseControl != null) {
			if (resumeProgress < 1) {
				resumeProgress = Math.min(1, resumeProgress + FlxG.elapsed / 0.25);
				alpha = opacity * flixel.tweens.FlxEase.quartOut(resumeProgress);
			}
			if (pauseCircle != null) {
				PauseSkin.align(pauseCircle, this);
				pauseCircle.cameras = cameras;
				pauseCircle.alpha = alpha * PauseControl.RING_ALPHA;
				pauseCircle.draw();
			}
		}
		super.draw();
		if (alpha != opacity) alpha = opacity;
	}

	function get_justPressed():Bool
	{
		if (lastCheckedFrame != frameCounter)
		{
			lastCheckedFrame = frameCounter;
			lastResult = pauseControl == null ? isTouched(true) : readPause();
		}
		return lastResult;
	}

	override function destroy()
	{
		instances.remove(this);
		if (pauseCircle != null) pauseCircle.destroy();
		pauseCircle = null;
		pauseControl = null;
		onPress = null;
		super.destroy();
	}
}
