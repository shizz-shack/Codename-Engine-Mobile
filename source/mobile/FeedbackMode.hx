package mobile;

class FeedbackMode {
	public static inline var NONE = "None";
	public static inline var NOTES = "Only Notes";
	public static inline var MENUS = "Only Menus";
	public static inline var ALL = "All";

	public static inline function menus(value:String):Bool
		return value == MENUS || value == ALL;

	public static inline function notes(value:String):Bool
		return value == NOTES || value == ALL;

	public static inline function hit(cpu:Bool, sustain:Bool):Bool
		return !cpu && !sustain;

	public static inline function ready(previous:Float, now:Float, minimum:Float, force:Bool):Bool
		return force || previous < 0 || now - previous >= minimum;
}
