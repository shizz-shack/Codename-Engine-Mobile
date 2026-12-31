package funkin.mobile;

#if (mobile && FLX_KEYBOARD)
import flixel.FlxG;
import flixel.input.FlxInput.FlxInputState;
import flixel.input.keyboard.FlxKey;
import funkin.backend.system.Controls;
import mobile.GestureKeys.KeyPhase;

class MobileInterp extends hscript.Interp {
	override function get(o:Dynamic, f:String):Dynamic {
		var value:Dynamic = super.get(o, f);
		#if (FLX_MOUSE && FLX_TOUCH)
		if (TouchMouse.mirrored && o == FlxG.mouse && MobileControls.covered(scriptObject)
			&& (f == "justPressed" || f == "pressed" || f == "justReleased")) return false;
		#end
		if (!MobileControls.receivesGestures(scriptObject)) return value;
		var keys = MobileControls.gestures;
		#if FLX_MOUSE
		if (o == FlxG.mouse && value == true) {
			switch (f) {
				case "justPressed": return keys.read("MOUSE", DOWN);
				case "pressed": return keys.read("MOUSE", HELD);
				case "justReleased": return keys.read("MOUSE", UP);
				default:
			}
		}
		#end
		if (value != false) return value;
		if (o == FlxG.keys.justPressed) return keys.read(f, DOWN);
		if (o == FlxG.keys.pressed) return keys.read(f, HELD);
		if (o == FlxG.keys.justReleased) return keys.read(f, UP);
		if (o is Controls) {
			return switch (f) {
				case "ACCEPT": keys.read("ACCEPT", DOWN);
				case "ACCEPT_HOLD": keys.read("ACCEPT", HELD);
				case "ACCEPT_R": keys.read("ACCEPT", UP);
				case "BACK": keys.read("ESCAPE", DOWN);
				case "BACK_HOLD": keys.read("ESCAPE", HELD);
				case "BACK_R": keys.read("ESCAPE", UP);
				case "LEFT", "RIGHT", "UP", "DOWN": keys.read(f, HELD);
				case "LEFT_P", "RIGHT_P", "UP_P", "DOWN_P": keys.read(f.substr(0, -2), DOWN);
				case "LEFT_R", "RIGHT_R", "UP_R", "DOWN_R": keys.read(f.substr(0, -2), UP);
				default: value;
			}
		}
		return value;
	}

	override function fcall(o:Dynamic, f:String, args:Array<Dynamic>):Dynamic {
		var value:Dynamic = super.fcall(o, f, args);
		if (!MobileControls.receivesGestures(scriptObject) || o != FlxG.keys || value != false) return value;
		var keys = MobileControls.gestures;
		switch (f) {
			case "anyJustPressed", "anyPressed", "anyJustReleased":
				var phase:KeyPhase = f == "anyJustPressed" ? DOWN : (f == "anyPressed" ? HELD : UP);
				var list:Array<FlxKey> = args[0];
				if (list != null)
					for (key in list)
						if (keys.read(key.toString(), phase)) return true;
			case "checkStatus":
				var key:FlxKey = args[0];
				var state:FlxInputState = args[1];
				return switch (state) {
					case JUST_PRESSED: keys.read(key.toString(), DOWN);
					case PRESSED: keys.read(key.toString(), HELD);
					case JUST_RELEASED: keys.read(key.toString(), UP);
					default: false;
				}
			default:
		}
		return value;
	}
}
#end
