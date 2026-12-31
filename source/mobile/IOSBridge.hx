package mobile;

#if macro
import haxe.macro.Context;
import haxe.macro.Expr;

class IOSBridge {
	public static function build():Array<Field> {
		var file = StringTools.htmlEscape(sys.FileSystem.fullPath(Context.resolvePath("mobile/Feedback.mm")), true);
		var xml = '<files id="haxe"><file name="$file" /></files>';
		Context.getLocalClass().get().meta.add(":buildXml", [macro $v{xml}], Context.currentPos());
		return Context.getBuildFields();
	}
}
#end
