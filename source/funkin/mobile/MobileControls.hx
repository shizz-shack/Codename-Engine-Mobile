package funkin.mobile;

import flixel.FlxG;
import flixel.input.actions.FlxAction.FlxActionDigital;
import funkin.backend.system.Controls;
import funkin.backend.scripting.ModState;
import funkin.backend.scripting.ModSubState;
import funkin.game.cutscenes.ScriptedCutscene;
import funkin.game.GameOverSubstate;
import funkin.menus.PauseSubState;
import mobile.GestureKeys;

class MobileControls
{
	static var installed:Bool = false;
	static var pending:Bool = false;
	static var owner:flixel.FlxState;
	static var screen:flixel.FlxState;
	public static var gestures(default, null) = new GestureKeys();
	static var acceptsGestures:Bool = false;

	public static function init() {
		if (installed) return;
		installed = true;
		#if android
		var window = lime.app.Application.current.window;
		window.onKeyUp.add((code, modifiers) -> {
			if (code != lime.ui.KeyCode.APP_CONTROL_BACK) return;
			if (FlxG.state is funkin.menus.TitleState && FlxG.state.subState == null) return;
			pending = true;
			window.onKeyUp.cancel();
		}, false, 1000);
		#end
		#if (mobile && FLX_MOUSE && FLX_TOUCH)
		FlxG.signals.preDraw.add(TouchMouse.hide);
		#end
		FlxG.signals.preUpdate.add(frame);
		FlxG.signals.focusLost.add(reset);
		FlxG.signals.preStateSwitch.add(reset);
	}

	static function reset() {
		screen = null;
		acceptsGestures = false;
		gestures.reset();
		#if (mobile && FLX_MOUSE && FLX_TOUCH)
		TouchMouse.reset();
		#end
		owner = null;
		pending = false;
	}

	static function isScriptScreen(top:flixel.FlxState):Bool {
		if (top == null || top is PlayState) return false;
		if (top is PauseSubState) return @:privateAccess cast(top, PauseSubState).__cancelDefault;
		if (top is GameOverSubstate) return @:privateAccess cast(top, GameOverSubstate).__cancelDefault;
		return top is ModState || top is ModSubState || top is ScriptedCutscene
			|| Type.getClass(top) == MusicBeatState || Type.getClass(top) == MusicBeatSubstate;
	}

	static function frame() {
		var top = FlxG.state;
		while (top != null && top.subState != null) top = top.subState;
		if (screen != top) {
			screen = top;
			gestures.reset();
			acceptsGestures = isScriptScreen(top);
			#if (mobile && FLX_MOUSE && FLX_TOUCH)
			TouchMouse.reset();
			#end
		}

		#if ios
		pending = TouchUtil.swipeBack;
		#end
		owner = pending ? top : null;
		pending = false;

		#if (mobile && FLX_MOUSE && FLX_TOUCH)
		TouchMouse.frame(top is PlayState);
		#end
		if (!acceptsGestures) return;
		var action:String = null;
		if (owner != null) action = "ESCAPE";
		#if FLX_TOUCH
		else if (TouchUtil.currentTouch() == null) action = null;
		#end
		else if (TouchUtil.tapped || TouchUtil.holding) action = GestureKeys.TAP;
		else if (TouchUtil.swipeLeft) action = "LEFT";
		else if (TouchUtil.swipeRight) action = "RIGHT";
		else if (TouchUtil.swipeUp) action = "UP";
		else if (TouchUtil.swipeDown) action = "DOWN";
		gestures.frame(action, TouchUtil.holding && !TouchUtil.longPressed);
	}

	public static inline function covered(parent:Dynamic):Bool
		return screen != parent && parent is flixel.FlxState;

	public static inline function receivesGestures(parent:Dynamic):Bool
		return acceptsGestures && gestures.active && (parent == null || screen == parent) && screen.subState == null;

	public static inline function backPressed(state:flixel.FlxState):Bool
		return owner == state;

	public static function trigger(controls:Controls, control:Control)
	{
		if (controls == null)
			return;
		var action:FlxActionDigital = cast controls.getActionFromControl(control);
		if (action == null)
			return;
		@:privateAccess {
			action._timestamp = FlxG.game.ticks;
			action.triggered = true;
		}
	}
}
