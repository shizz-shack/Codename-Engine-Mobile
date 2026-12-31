package funkin.menus;

import flixel.sound.FlxSound;
import funkin.backend.FunkinText;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import funkin.backend.FunkinText;
import funkin.backend.scripting.Script;
import funkin.backend.scripting.events.NameEvent;
import funkin.backend.scripting.events.menu.MenuChangeEvent;
import funkin.backend.scripting.events.menu.pause.*;
import funkin.backend.system.Conductor;
import funkin.backend.utils.FunkinParentDisabler;
import funkin.backend.utils.FunkinParentDisabler.ParentDisableable;
import funkin.mobile.TouchUtil;
import funkin.mobile.PauseSkin;
import mobile.PauseControl;
import funkin.menus.StoryMenuState;
import funkin.options.OptionsMenu;
import funkin.options.keybinds.KeybindsOptions;

class PauseSubState extends MusicBeatSubstate
{
	public static var script:String = Flags.DEFAULT_PAUSE_SCRIPT;

	var grpMenuShit:FlxTypedGroup<Alphabet>;

	var levelInfo:FunkinText;
	var levelDifficulty:FunkinText;
	var deathCounter:FunkinText;
	var multiplayerText:FunkinText;

	var parentDisablerExcludeList:Array<ParentDisableable>;
	var menuItems:Array<String>;

	var curSelected:Int = 0;

	var pauseMusic:FlxSound;

	public var pauseScript:Script;
	public var selectCall:NameEvent->Void;  // Mainly for extern stuff that aren't scripts  - Nex

	public var game:PlayState = PlayState.instance; // shortcut

	private var __cancelDefault:Bool = false;

	public var touchLayout:Bool = false;

	public static inline var TOUCH_ITEM_X:Float = 150;
	public static inline var TOUCH_ITEM_START_X:Float = 110;
	public static inline var TOUCH_ITEM_SELECT_X:Float = 165;
	public static inline var TOUCH_ITEM_SPACING:Float = 105;
	public static inline var TOUCH_ITEM_TOP:Float = 150;

	public function new(?items:Array<String>, ?selectCall:NameEvent->Void, ?excludeList:Array<ParentDisableable>) {
		super();

		parentDisablerExcludeList = excludeList != null ? excludeList : [];
		menuItems = items != null ? items : Flags.DEFAULT_PAUSE_ITEMS.copy();
		this.selectCall = selectCall;
	}

	var parentDisabler:FunkinParentDisabler;
	override function create()
	{
		super.create();


		#if mobile
		menuItems.remove("Change Controls");
		#end

		add(parentDisabler = new FunkinParentDisabler(parentDisablerExcludeList));

		pauseScript = Script.create(Paths.script(script));
		pauseScript.setParent(this);
		pauseScript.load();

		var event = EventManager.get(PauseCreationEvent).recycle(Flags.DEFAULT_PAUSE_MENU_MUSIC, menuItems);
		pauseScript.call('create', [event]);

		menuItems = event.options;

		if (Assets.exists(Paths.music(event.music))) {
			pauseMusic = FlxG.sound.load(Assets.getMusic(Paths.music(event.music)), 0, true);
			pauseMusic.persist = false;
			pauseMusic.group = FlxG.sound.defaultMusicGroup;
			pauseMusic.play(false, FlxG.random.int(0, Std.int(pauseMusic.length / 2)));
		}

		if (__cancelDefault = event.cancelled) return;

		touchLayout = #if mobile !funkin.mobile.ExternalInput.touchDisabled #else false #end;

		var bg:FlxSprite = new FlxSprite().makeSolid(FlxG.width + 100, FlxG.height + 100, FlxColor.BLACK);
		bg.updateHitbox();
		bg.alpha = 0;
		bg.screenCenter();
		bg.scrollFactor.set();
		add(bg);

		var multiplayerInfo:String = PlayState.opponentMode ? 'pause.opponentMode' :
									 PlayState.coopMode ? 'pause.coopMode' :
									 null;

		levelInfo = new FunkinText(20, 15, 0, PlayState.SONG.meta.displayName, 32, false);
		levelDifficulty = new FunkinText(20, 15, 0, TU.translateDiff(PlayState.difficulty).toUpperCase(), 32, false);
		deathCounter = new FunkinText(20, 15, 0, TU.translate("pause.deathCounter", [PlayState.deathCounter]), 32, false);
		multiplayerText = null;
		if(multiplayerInfo != null)
			multiplayerText = new FunkinText(20, 15, 0, TU.translate(multiplayerInfo), 32, false);

		var labels = [for (label in [levelInfo, levelDifficulty, deathCounter, multiplayerText]) if (label != null) label];
		var labelsTop:Float = touchLayout ? FlxG.height - 155 - Math.max(0, labels.length - 3) * 32 - funkin.backend.utils.ScreenUtil.safeBottom : 15;
		for(k=>label in labels) {
			label.scrollFactor.set();
			label.alpha = 0;
			label.x = FlxG.width - (label.width + 20) - (touchLayout ? funkin.backend.utils.ScreenUtil.safeRight : 0);
			label.y = labelsTop + (32 * k);
			if (touchLayout)
				FlxTween.tween(label, {alpha: 1, y: label.y - 5}, 1.8, {ease: FlxEase.quartOut, startDelay: 0.3 + 0.1 * (k + 1)});
			else
				FlxTween.tween(label, {alpha: 1, y: label.y + 5}, 0.4, {ease: FlxEase.quartInOut, startDelay: 0.3 * (k+1)});
			add(label);
		}

		FlxTween.tween(bg, {alpha: 0.6}, touchLayout ? 0.8 : 0.4, {ease: touchLayout ? FlxEase.quartOut : FlxEase.quartInOut});

		grpMenuShit = new FlxTypedGroup<Alphabet>();
		add(grpMenuShit);

		for (i in 0...menuItems.length)
		{
			var pauseId = "pause." + TU.raw2Id(menuItems[i]);
			if (touchLayout) {
				var songText:Alphabet = new Alphabet(TOUCH_ITEM_START_X + funkin.backend.utils.ScreenUtil.safeLeft, TOUCH_ITEM_SPACING * i + TOUCH_ITEM_TOP, TU.translate(pauseId), "bold");
				songText.isMenuItem = false;
				songText.scrollFactor.set();
				songText.alpha = 0;
				FlxTween.tween(songText, {x: TOUCH_ITEM_X + funkin.backend.utils.ScreenUtil.safeLeft}, 0.4 * (i + 1), {ease: FlxEase.expoOut});
				grpMenuShit.add(songText);
			} else {
				var songText:Alphabet = new Alphabet(0, (70 * i) + 30, TU.translate(pauseId), "bold");
				songText.isMenuItem = true;
				songText.targetY = i;
				grpMenuShit.add(songText);
			}
		}

		if (touchLayout)
			playTouchIntro();

		changeSelection();

		camera = new FlxCamera();
		camera.bgColor = 0;
		FlxG.cameras.add(camera, false);

	}

	override function createPost() {
		super.createPost();
		pauseScript.call("postCreate");
		game.updateDiscordPresence();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		if (pauseMusic != null && pauseMusic.volume < 0.5)
			pauseMusic.volume += 0.01 * elapsed;

		pauseScript.call("update", [elapsed]);

		if (__cancelDefault) return;
		if (mobileBackPressed || controls.BACK) {
			close();
			return;
		}

		var upP = controls.UP_P;
		var downP = controls.DOWN_P;
		var scroll = FlxG.mouse.wheel - TouchUtil.verticalScroll;

		if (upP || downP || scroll != 0)  // like this we wont break mods that expect a 0 change event when calling sometimes  - Nex
			changeSelection((upP ? -1 : 0) + (downP ? 1 : 0) - scroll);

		if (grpMenuShit != null) {
			if (touchLayout && TouchUtil.justPressed) {
				var pressed = TouchUtil.pickRow(grpMenuShit.members, camera, 30);
				if (pressed >= 0 && pressed != curSelected) {
					changeSelection(pressed - curSelected);
				}
			}
			var index = TouchUtil.tappedRow(grpMenuShit.members, camera, touchLayout ? 30 : 18);
			if (index >= 0) {
				if (index != curSelected) changeSelection(index - curSelected);
				else {
					if (touchLayout) funkin.mobile.Haptics.medium();
					selectOption();
				}
				return;
			}
		}

		if (controls.ACCEPT)
			selectOption();
	}

	public function selectOption() {
		var event = EventManager.get(NameEvent).recycle(menuItems[curSelected]);
		if (selectCall != null) selectCall(event);
		pauseScript.call("onSelectOption", [event]);
		if (event.cancelled) return;

		switch (event.name)
		{
			case "Resume":
				close();
			case "Restart Song":
				parentDisabler.reset();
				game.registerSmoothTransition();
				FlxG.resetState();
			case "Change Controls":
				persistentDraw = false;
				openSubState(new KeybindsOptions());
			case "Change Options":
				FlxG.switchState(new OptionsMenu((_) -> FlxG.switchState(new PlayState())));
			case "Exit to menu":
				{

					// prevents certain notes to disappear early when exiting  - Nex
					game.strumLines.forEachAlive(function(grp) grp.notes.__forcedSongPos = Conductor.songPosition);

					CoolUtil.playMenuSong();
					FlxG.switchState(PlayState.isStoryMode ? new StoryMenuState() : new FreeplayState());
				}

		}
	}
	override function destroy()
	{
		if(camera != FlxG.camera && _cameras != null) {
			if(FlxG.cameras.list.contains(camera))
				FlxG.cameras.remove(camera, true);
		}
		pauseScript.call("destroy");
		pauseScript.destroy();

		if(pauseMusic != null) pauseMusic.destroy();
		super.destroy();
	}

	function changeSelection(change:Int = 0):Void
	{
		var target = touchLayout ? Std.int(FlxMath.bound(curSelected + change, 0, menuItems.length - 1)) : FlxMath.wrap(curSelected + change, 0, menuItems.length-1);
		var event = EventManager.get(MenuChangeEvent).recycle(curSelected, target, change, change != 0);
		pauseScript.call("onChangeItem", [event]);
		if (event.cancelled) return;

		var previous = curSelected;
		curSelected = event.value;
		if (touchLayout && curSelected != previous) funkin.mobile.Haptics.select();

		for (i=>item in grpMenuShit.members)
		{
			item.targetY = i - curSelected;

			item.alpha = (item.targetY == 0) ? 1 : 0.6;

			if (touchLayout && item.targetY == 0 && curSelected != previous) {
				FlxTween.cancelTweensOf(item, ["x"]);
				item.x = TOUCH_ITEM_SELECT_X + funkin.backend.utils.ScreenUtil.safeLeft;
				FlxTween.tween(item, {x: TOUCH_ITEM_X + funkin.backend.utils.ScreenUtil.safeLeft}, 0.2, {ease: FlxEase.backInOut});
			}
		}
	}

	function playTouchIntro()
	{
		funkin.mobile.Haptics.light();

		var source = game != null ? game.mobilePauseButton : null;
		if (source == null || source.graphic == null || !source.visible) return;
		var button = new FlxSprite(source.x, source.y);
		if (PauseSkin.load(button, source.frames)) {
			var ring = PauseSkin.circle();
			if (ring != null) {
				PauseSkin.align(ring, button);
				ring.alpha = 0.4;
				ring.scale.set(PauseControl.RING_X * 1.4, PauseControl.RING_Y * 1.4);
				add(ring);
				FlxTween.tween(ring.scale, {x: PauseControl.RING_X * 0.8, y: PauseControl.RING_Y * 0.8}, 0.4, {ease: FlxEase.backInOut});
				FlxTween.tween(ring, {alpha: 0}, 0.6, {ease: FlxEase.quartOut});
			}
			button.animation.play("confirm");
		} else {
			button.loadGraphic(source.graphic);
			button.scrollFactor.set();
			button.antialiasing = true;
		}
		add(button);
		FlxTween.tween(button, {alpha: 0}, 0.6, {ease: FlxEase.quartOut, startDelay: 0.3});
	}
}
