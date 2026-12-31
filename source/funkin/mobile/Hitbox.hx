package funkin.mobile;

import mobile.LaneMath;
import mobile.VSliceTouchLayout;
import mobile.ArrowZones;
import mobile.ArrowZones.LaneHit;
import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.math.FlxPoint;

class Hitbox extends FlxBasic
{
	public static var instance:Hitbox;

	public static var ARROWS_SCALE_FACTOR:Float = 1.95;
	public static var ARROWS_SPACING_FACTOR:Float = 2.8;
	public static var ARROWS_X_OFFSET:Float = 48;
	public static var ARROWS_SHIFT:Float = 35;
	public static var ARROWS_CENTER_OFFSET:Float = 42;
	public static var ARROWS_Y_OFFSET:Float = 24;
	public static var ARROWS_BOTTOM_RATIO:Float = 0.95;
	public static var ARROWS_HIT_WIDTH:Float = VSliceTouchLayout.HIT_FACTOR;
	public static var ARROWS_HIT_HEIGHT:Float = 8;
	public static var ARROWS_HIT_TOP:Float = VSliceTouchLayout.TOUCH_ABOVE;
	public static var STICKY_SLACK:Float = 30;
	public static var OPPONENT_MINI_SCALE:Float = 0.4;
	public static var OPPONENT_X_OFFSET:Float = 30;

	public var keyCount(default, null):Int = 4;

	public var arrowTargets:Void->Array<FlxSprite> = null;
	public var arrowCamera:FlxCamera = null;
	public var arrowStride:Float = 0;

	var pressedLanes:Array<Bool> = [];
	var justPressedLanes:Array<Bool> = [];
	var justReleasedLanes:Array<Bool> = [];
	var lastPressedLanes:Array<Bool> = [];

	var zones = new ArrowZones();
	var touchLanes:Map<Int, LaneHit> = new Map();
	var nextLanes:Map<Int, LaneHit> = new Map();
	var blockedTouches:Map<Int, Bool> = new Map();

	var laneSprites:Array<FlxSprite> = [];
	var laneWidth:Int = -1;
	var laneHeight:Int = -1;
	var laneColors:Array<Int> = [0xFFC24B99, 0xFF00FFFF, 0xFF12FA05, 0xFFF9393F];
	var lastFrame:Int = -1;
	var updateFrame:Int = 0;

	public function new(keyCount:Int = 4)
	{
		super();
		instance = this;
		setKeyCount(keyCount);
		FlxG.signals.preUpdate.add(onPreUpdate);
	}

	public static function isArrowsMode():Bool
		return #if mobile Options.hitboxMode == "V-Slice" #else false #end;

	public static function getArrowsAmplification():Float
	{
		var initialRatio = FlxG.initialWidth / FlxG.initialHeight;
		if (initialRatio <= 0 || FlxG.height <= 0)
			return 1;
		return (FlxG.width / FlxG.height) / initialRatio;
	}

	public static function getArrowsScale():Float
		return FlxG.initialWidth > 0 ? ARROWS_SCALE_FACTOR * FlxG.initialHeight / FlxG.initialWidth : 1;

	public static function getArrowsSpacing():Float
		return FlxG.initialWidth > 0 ? ARROWS_SPACING_FACTOR * FlxG.initialHeight / FlxG.initialWidth : 1;

	public static function getOpponentScale():Float
		return OPPONENT_MINI_SCALE * getArrowsAmplification();

	public function setKeyCount(count:Int)
	{
		if (count < 1)
			count = 1;
		keyCount = count;
		clearLanes();
		blockedTouches.clear();
		lastFrame = -1;
		touchLanes.clear();
		nextLanes.clear();
		pressedLanes = [for (_ in 0...keyCount) false];
		justPressedLanes = [for (_ in 0...keyCount) false];
		justReleasedLanes = [for (_ in 0...keyCount) false];
		lastPressedLanes = [for (_ in 0...keyCount) false];
	}

	public function ensureKeyCount(count:Int)
	{
		if (count != keyCount && count > 0)
			setKeyCount(count);
	}

	function onPreUpdate()
		updateFrame++;

	function refresh()
	{
		if (lastFrame == updateFrame)
			return;
		lastFrame = updateFrame;

		for (i in 0...keyCount)
		{
			lastPressedLanes[i] = pressedLanes[i];
			pressedLanes[i] = false;
			justPressedLanes[i] = false;
			justReleasedLanes[i] = false;
		}

		var currentLanes = nextLanes;
		nextLanes = touchLanes;
		currentLanes.clear();
		if (ExternalInput.touchDisabled)
		{
			touchLanes = currentLanes;
			blockedTouches.clear();
			for (i in 0...keyCount)
				if (lastPressedLanes[i])
					justReleasedLanes[i] = true;
			return;
		}
		var world = FlxPoint.get();
		var camera = getArrowCamera();

		#if FLX_TOUCH
		for (touch in FlxG.touches.list)
		{
			if (touch.pressed || touch.justPressed)
			{
				touch.getViewPosition(camera, world);
				processPointer(touch.touchPointID, touch.gameX, touch.gameY, world.x, world.y, touch.justPressed, currentLanes);
			}
			else if (touch.justReleased && !touchLanes.exists(touch.touchPointID))
			{
				touch.getViewPosition(camera, world);
				processPointer(touch.touchPointID, touch.gameX, touch.gameY, world.x, world.y, true, new Map());
			}
		}
		#elseif FLX_MOUSE
		if (FlxG.mouse.pressed || FlxG.mouse.justPressed)
		{
			FlxG.mouse.getViewPosition(camera, world);
			processPointer(-1, FlxG.mouse.gameX, FlxG.mouse.gameY, world.x, world.y, FlxG.mouse.justPressed, currentLanes);
		}
		#end

		world.put();
		touchLanes = currentLanes;
		for (id in [for (key in blockedTouches.keys()) key])
			if (!currentLanes.exists(id))
				blockedTouches.remove(id);

		for (i in 0...keyCount)
		{
			if (justPressedLanes[i])
				pressedLanes[i] = true;
			if (lastPressedLanes[i] && !pressedLanes[i])
				justReleasedLanes[i] = true;
		}
	}

	function processPointer(id:Int, x:Float, y:Float, worldX:Float, worldY:Float, justPressed:Bool, currentLanes:Map<Int, LaneHit>)
	{
		if (justPressed)
			blockedTouches.remove(id);
		if (blockedTouches.exists(id))
		{
			currentLanes.set(id, -1);
			return;
		}
		for (button in MobileButton.instances)
			if (button.containsScreenPoint(x, y))
			{
				if (justPressed)
				{
					blockedTouches.set(id, true);
					currentLanes.set(id, -1);
				}
				return;
			}

		if (x < 0 || y < 0 || x >= FlxG.width || y >= FlxG.height) {
			currentLanes.set(id, -1);
			return;
		}
		var previous:LaneHit = !justPressed && touchLanes.exists(id) ? touchLanes.get(id) : -1;
		var hit:LaneHit = isArrowsMode()
			? getArrowsAt(worldX, worldY, previous)
			: LaneHit.single(LaneMath.pick(x, y, FlxG.width, FlxG.height, keyCount));
		currentLanes.set(id, hit);
		if (hit.first < 0 || hit.last >= keyCount)
			return;

		for (lane in hit.first...(hit.last + 1))
		{
			pressedLanes[lane] = true;
			if (!lastPressedLanes[lane] && !previous.includes(lane))
				justPressedLanes[lane] = true;
			else if (justPressed && (!isArrowsMode() || !heldByOtherFinger(id, lane)))
				justPressedLanes[lane] = true;
		}
	}

	function heldByOtherFinger(id:Int, lane:Int):Bool {
		#if FLX_TOUCH
		for (touch in FlxG.touches.list) {
			var other = touch.touchPointID;
			if (other != id && touch.pressed && !touch.justPressed && touchLanes.exists(other)
				&& touchLanes.get(other).includes(lane)) return true;
		}
		#end
		return false;
	}

	function getArrowCamera():FlxCamera
		return arrowCamera != null ? arrowCamera : FlxG.camera;

	function getArrowsAt(worldX:Float, worldY:Float, previous:LaneHit):LaneHit
	{
		if (arrowTargets == null)
			return -1;
		var targets = arrowTargets();
		if (targets == null)
			return -1;

		var camera = getArrowCamera();
		var point = FlxPoint.get();
		zones.begin(worldX, previous);
		for (i => target in targets)
		{
			if (target == null || !target.exists || !target.visible || i >= keyCount || target.width <= 0)
				continue;
			target.getScreenPosition(point, camera);
			var slack = previous.includes(i) ? STICKY_SLACK : 0;
			var top = point.y - ARROWS_HIT_TOP;
			var bottom = Math.max(camera.height, top + target.height * ARROWS_HIT_HEIGHT);
			if (worldY < top - slack || worldY > bottom + slack) continue;
			var radius = VSliceTouchLayout.radius(arrowStride, target.width, ARROWS_HIT_WIDTH);
			zones.add(i, point.x + target.width / 2, target.width, radius + slack);
		}
		point.put();
		return zones.result();
	}

	public function pressed(lane:Int):Bool
	{
		refresh();
		return lane >= 0 && lane < keyCount && pressedLanes[lane];
	}

	public function justPressed(lane:Int):Bool
	{
		refresh();
		return lane >= 0 && lane < keyCount && justPressedLanes[lane];
	}

	public function justReleased(lane:Int):Bool
	{
		refresh();
		return lane >= 0 && lane < keyCount && justReleasedLanes[lane];
	}

	public static inline function checkPressed(lane:Int, count:Int):Bool
		return instance != null && instance.exists && instance.keyCount == count && instance.pressed(lane);

	public static inline function checkJustPressed(lane:Int, count:Int):Bool
		return instance != null && instance.exists && instance.keyCount == count && instance.justPressed(lane);

	public static inline function checkJustReleased(lane:Int, count:Int):Bool
		return instance != null && instance.exists && instance.keyCount == count && instance.justReleased(lane);

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		refresh();
		if (isArrowsMode() || Options.invisibleHitbox || Options.hitboxOpacity <= 0) {
			if (laneSprites.length > 0) clearLanes();
			return;
		}
		if (laneWidth != FlxG.width || laneHeight != FlxG.height || laneSprites.length != keyCount) {
			clearLanes();
			laneWidth = FlxG.width;
			laneHeight = FlxG.height;
			for (i in 0...keyCount) {
				var left = Math.floor(laneWidth * i / keyCount);
				var right = Math.floor(laneWidth * (i + 1) / keyCount);
				var spr = new FlxSprite(left, 0).makeGraphic(1, 1, 0xFFFFFFFF);
				spr.color = laneColors[i % laneColors.length];
				spr.scale.set(right - left, laneHeight);
				spr.updateHitbox();
				spr.scrollFactor.set();
				spr.alpha = 0;
				laneSprites.push(spr);
			}
		}
		for (i => spr in laneSprites)
			spr.alpha = pressedLanes[i] ? Math.min(1, Options.hitboxOpacity / 100) : Math.max(0, spr.alpha - 3 * elapsed);
	}

	override function draw() {
		if (!visible || isArrowsMode() || Options.invisibleHitbox || Options.hitboxOpacity <= 0) return;
		for (spr in laneSprites) if (spr.alpha > 0) {
			spr.cameras = cameras;
			spr.draw();
		}
	}

	function clearLanes() {
		for (spr in laneSprites) spr.destroy();
		laneSprites.resize(0);
	}

	override function destroy()
	{
		clearLanes();
		arrowTargets = null;
		arrowCamera = null;
		FlxG.signals.preUpdate.remove(onPreUpdate);
		if (instance == this)
			instance = null;
		super.destroy();
	}
}
