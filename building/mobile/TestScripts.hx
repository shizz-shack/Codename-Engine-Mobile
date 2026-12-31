import hscript.Interp;
import hscript.Parser;
import sys.io.File;

class TestScripts {
	static function main() {
		var dir = "source/funkin/backend/scripting/";
		var factory = File.getContent(dir + "Script.hx");
		var imports = File.getContent(dir + "HScript.hx");
		var start = factory.indexOf("var scriptExtensions:");
		var formats = factory.substring(start, factory.indexOf("];", start));
		var table = imports.substring(imports.indexOf("static final hxExts ="), imports.indexOf("private function _importFailedCallback"));
		for (ext in ["hx", "hxs", "hsc", "hscript"]) {
			var suffix = '"' + ext + '"';
			if (formats.indexOf(suffix) < 0 || table.indexOf(suffix) < 0) throw 'Missing extension $ext';
			var expr = new Parser();
			expr.allowTypes = expr.allowMetadata = expr.allowJSON = true;
			expr.preprocessorValues = ["mobile" => true, "CODENAME_ENGINE" => true];
			var runtime = new Interp();
			runtime.allowPublicVariables = runtime.allowStaticVariables = true;
			runtime.publicVariables = new Map();
			runtime.staticVariables = new Map();
			var program = expr.parseString('
				import StringTools;
				class Counter {
					public var n:Int;
					function new(n:Int) { this.n = n; }
					public function add(v:Int):Int { return n += v; }
				}
				public var seen:Int = 0;
				static var total:Int = 0;
				function onPlayerHit(event) {
					var obj = new Counter(3);
					#if mobile
					if (StringTools.trim(event.name) == "note") seen += obj.add(event.amount);
					#end
					total++;
					return seen + total;
				}
			', 'Example.' + ext);
			runtime.execute(program);
			var callback = runtime.variables.get("onPlayerHit");
			if (callback == null) throw 'No callback for $ext';
			for (n in 1...3) {
				var result = Reflect.callMethod(null, callback, [{name:" note ", amount:2}]);
				if (result != n * 6) throw 'State was not persisted for $ext ($result)';
			}
			runtime.dispose();
			Sys.println('HScript parser, class, import and callback passed for .$ext');
		}
	}
}
