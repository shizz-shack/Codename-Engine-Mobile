package funkin.options.categories;

class MobileOptions extends TreeMenuScreen {
	public function new() {
		super('optionsTree.mobile-name', 'optionsTree.mobile-desc', 'MobileOptions.');

		add(new ArrayOption(getNameID('hitboxMode'), getDescID('hitboxMode'), ["V-Slice", "Hitboxes"], ["V-Slice", "Hitboxes"], 'hitboxMode'));
		add(new Checkbox(getNameID('invisibleHitbox'), getDescID('invisibleHitbox'), 'invisibleHitbox'));
		add(new NumOption(getNameID('hitboxOpacity'), getDescID('hitboxOpacity'), 0, 100, 5, 'hitboxOpacity'));
		add(new ArrayOption(getNameID('screenStyle'), getDescID('screenStyle'), ["Full", "1280x720"], ["Full", "1280x720"], 'screenStyle', (_) -> funkin.backend.system.FunkinRatioScaleMode.refresh()));
		add(new ArrayOption(getNameID('hapticsMode'), getDescID('hapticsMode'), funkin.mobile.Haptics.MODES, funkin.mobile.Haptics.MODES, 'hapticsMode', (_) -> {
			if (funkin.mobile.Haptics.enabled) funkin.mobile.Haptics.preview();
			else funkin.mobile.Haptics.cancel();
		}));
		add(new NumOption(getNameID('hapticsIntensity'), getDescID('hapticsIntensity'), funkin.mobile.Haptics.MIN_INTENSITY, funkin.mobile.Haptics.MAX_INTENSITY, 0.1, 'hapticsIntensity', (_) -> funkin.mobile.Haptics.preview()));
	}
}
