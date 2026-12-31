package funkin.mobile;

#if (mobile && FLX_MOUSE && FLX_TOUCH)
import flixel.FlxG;
import flixel.input.FlxInput.FlxInputState;
import flixel.input.mouse.FlxMouseButton;

class TouchMouse {
	static var held = false;
	public static var mirrored(default, null) = false;
	static var lastX:Float = 0;
	static var lastY:Float = 0;

	public static function hide() {
		if (FlxG.mouse == null) return;
		if (FlxG.mouse.useSystemCursor) FlxG.mouse.useSystemCursor = false;
		if (FlxG.mouse.cursorContainer != null)
			FlxG.mouse.cursorContainer.visible = false;
	}

	public static function reset() {
		if (mirrored && FlxG.mouse != null)
			FlxMouseButton.getByID(LEFT).reset();
		held = mirrored = false;
	}

	public static function frame(immediate:Bool) {
		hide();
		var mouse = FlxG.mouse;
		if (mouse == null || !mouse.enabled || ExternalInput.touchDisabled) {
			reset();
			return;
		}
		var touch = TouchUtil.currentTouch();
		var hasTouches = FlxG.touches.list.length != 0;
		if (!hasTouches && !held) {
			mirrored = false;
			return;
		}
		mirrored = true;
		var button = FlxMouseButton.getByID(LEFT);
		var down = false;
		if (touch != null) {
			lastX = @:privateAccess touch._rawX;
			lastY = @:privateAccess touch._rawY;
			down = immediate ? touch.pressed || (TouchUtil.justPressed && touch.justReleased)
				: TouchUtil.tapped || TouchUtil.holding;
		}

		if (touch != null || held) {
			@:privateAccess {
				mouse._rawX = lastX;
				mouse._rawY = lastY;
				mouse.updatePositions();
			}
		}
		var state:FlxInputState = down ? (held ? PRESSED : JUST_PRESSED) : (held ? JUST_RELEASED : RELEASED);
		button.last = button.current = state;
		if (state == JUST_PRESSED) {
			button.justPressedPosition.set(mouse.viewX, mouse.viewY);
			@:privateAccess button.justPressedTimeInTicks = FlxG.game.ticks;
		}
		held = down;
	}
}
#end
