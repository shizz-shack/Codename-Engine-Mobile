package funkin.options.categories;

class DebugOptions extends TreeMenuScreen {
	public function new() {
		super('DebugOptions.title', 'DebugOptions.desc', 'DebugOptions.');

		#if windows
		add(new TextOption(getNameID("showConsole"), getDescID("showConsole"), () -> funkin.backend.utils.NativeAPI.allocConsole()));
		#if IMGUI_ENABLED
		add(new Checkbox(getNameID("useNativeConsole"), getDescID("useNativeConsole"), "useNativeConsole", () -> { @:privateAccess if (Options.useNativeConsole) funkin.backend.system.console.ConsoleUI.instance.active = false; }));
		#end
		#end
		add(new Checkbox(getNameID("legacyModMenuNames"), getDescID("legacyModMenuNames"), "legacyModMenuNames"));
		#if (cpp && (windows || mac || linux))
		add(new Checkbox(getNameID("legacyMemoryCounter"), getDescID("legacyMemoryCounter"), "legacyMemoryCounter"));
		#end
		#if IMGUI_ENABLED
		add(new Checkbox(getNameID("imguiMultiViewport"), getDescID("imguiMultiViewport"), "imguiMultiViewport"));
		#end
	}
}