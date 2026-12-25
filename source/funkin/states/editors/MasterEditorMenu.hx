package funkin.states.editors;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.addons.transition.FlxTransitionableState;
import flixel.effects.FlxFlicker;
import flixel.group.FlxSpriteGroup.FlxTypedSpriteGroup;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.util.FlxColor;

import funkin.data.*;
import funkin.objects.*;
import funkin.objects.Character;
import funkin.states.editors.charter.CharterState;

typedef EditorEntry =
{
	var name:String;
	var id:String;
	var desc:String;
	var accent:FlxColor;
	var ?substate:Bool;
	var ?disabled:Bool;
	var ?onOpen:Void->Void;
}

class MasterEditorMenu extends MusicBeatState
{
<<<<<<< HEAD
	static inline var BOTTOM_BAR_H:Int = 48;
	static inline var MOD_ARROW_W:Int = 72;
=======
	var options:Array<String> = [
		'Chart Editor',
		'Character Editor',
		'Note Skin Editor',
		'Chart Converter',
		"Metadata Editor",
		'Mods Manager',
		'Week Editor',
		'Menu Character Editor',
		'New Chart Editor (Unfinished)',
	];
	private var grpTexts:FlxTypedGroup<Alphabet>;
	private var directories:Array<String> = [null];
>>>>>>> upstream/dev
	
	static var curSelected:Int = 0;
	
	var options:Array<EditorEntry>;
	var rows:Array<MasterEditorOption> = [];
	var bg:FlxSprite;
	var bgR:Float = 53;
	var bgG:Float = 53;
	var bgB:Float = 53;
	
	var optionHeight:Float = 0;
	var listBottom:Float = 0;
	var leaving:Bool = false;
	var camVelocity:Float = 0;
	
	var oldMousePos:FlxPoint = FlxPoint.get();
	var curMousePos:FlxPoint = FlxPoint.get();
	
	#if MODS_ALLOWED
	var directories:Array<String> = [null];
	var curDirectory:Int = 0;
	var modBar:FlxSprite;
	var modLine:FlxSprite;
	var directoryTxt:FlxText;
	var prevArrow:FlxText;
	var nextArrow:FlxText;
	#end
	var hintTxt:FlxText;
	
	override function create():Void
	{
		DiscordClient.changePresence("Editors Main Menu");
		persistentUpdate = false;
		FlxG.camera.scroll.set(0, 0);
		
		options = [
			{
				name: 'Chart Editor',
				id: 'chart',
				desc: 'Notes, sustains, events & waveforms',
				accent: 0xFF3A86FF,
				onOpen: () -> {
					CharterState.openPickerOnStart = true;
					FlxG.switchState(new CharterState());
				}
			},
			{
				name: 'Character Editor',
				id: 'character',
				desc: 'Animations, offsets & health icons',
				accent: 0xFF00C2A8,
				onOpen: () -> FlxG.switchState(() -> new CharacterEditorState(Character.DEFAULT_CHARACTER, false))
			},
			{
				name: 'Stage Editor',
				id: 'stage',
				desc: 'Stage layers, cameras & character spots',
				accent: 0xFF8AC926,
				onOpen: () -> FlxG.switchState(() -> new StageEditor('stage', false))
			},
			{
				name: 'Note Skin Editor',
				id: 'noteskin',
				desc: 'WIP - temporarily unavailable',
				accent: 0xFF718096,
				disabled: true
			},
			{
				name: 'Chart Converter',
				id: 'converter',
				desc: 'Convert external chart formats',
				accent: 0xFFFF9F1C,
				onOpen: () -> FlxG.switchState(() -> new ChartConverterState())
			},
			{
				name: 'Metadata Editor',
				id: 'metadata',
				desc: 'Song credits, vocals & display info',
				accent: 0xFFA855F7,
				substate: true,
				onOpen: () -> openSubState(new SongMetaEditor())
			},
			{
				name: 'Mods Manager',
				id: 'mods',
				desc: 'Enable, sort & configure mods',
				accent: 0xFFFF4D6D,
				onOpen: () -> FlxG.switchState(() -> new ModsState())
			},
			{
				name: 'Week Editor',
				id: 'week',
				desc: 'Story weeks, tracks & freeplay lists',
				accent: 0xFF38BDF8,
				onOpen: () -> FlxG.switchState(() -> new WeekEditorState())
			},
			{
				name: 'Menu Character Editor',
				id: 'menuChar',
				desc: 'Story mode menu character sprites',
				accent: 0xFFFACC15,
				onOpen: () -> FlxG.switchState(() -> new MenuCharacterEditorState())
			}
		];
		
		if (curSelected < 0 || curSelected >= options.length) curSelected = 0;
		
		bg = new FlxSprite().loadGraphic(Paths.image('menus/menuDesat'));
		bg.scrollFactor.set();
		bg.setGraphicSize(FlxG.width, FlxG.height);
		bg.updateHitbox();
		bg.screenCenter();
		add(bg);
		
		var shade = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF000000);
		shade.scrollFactor.set();
		shade.alpha = 0.58;
		add(shade);
		
		listBottom = #if MODS_ALLOWED FlxG.height - BOTTOM_BAR_H #else FlxG.height - 26 #end;
		optionHeight = listBottom / options.length;
		
		for (i => entry in options)
		{
<<<<<<< HEAD
			var row = new MasterEditorOption(entry, optionHeight);
			row.y = i * optionHeight;
			row.selected = (i == curSelected);
			row.selectionLerp = row.selected ? 1 : 0;
			add(row);
			rows.push(row);
=======
			var leText:Alphabet = new Alphabet(0, (70 * i) + 30, options[i], true);
			leText.isMenuItem = true;
			leText.targetY = i;
			grpTexts.add(leText);
			if (leText.width > 980) // we need to rewrite alphabet bad
			{
				var textScale:Float = 980 / leText.width;
				leText.scale.x = textScale;
				for (letter in leText.lettersArray)
				{
					letter.x *= textScale;
					letter.offset.x *= textScale;
				}
			}
>>>>>>> upstream/dev
		}
		
		var initCol = options[curSelected].accent;
		bgR = FlxMath.lerp(40, initCol.red, 0.35);
		bgG = FlxMath.lerp(40, initCol.green, 0.35);
		bgB = FlxMath.lerp(40, initCol.blue, 0.35);
		bg.color = FlxColor.fromRGB(Std.int(bgR), Std.int(bgG), Std.int(bgB));
		
		#if MODS_ALLOWED
		modBar = new FlxSprite(0, FlxG.height - BOTTOM_BAR_H).makeGraphic(FlxG.width, BOTTOM_BAR_H, 0xFF000000);
		modBar.scrollFactor.set();
		modBar.alpha = 0.78;
		add(modBar);
		
		modLine = new FlxSprite(0, modBar.y).makeGraphic(FlxG.width, 2, FlxColor.WHITE);
		modLine.scrollFactor.set();
		modLine.color = initCol;
		add(modLine);
		
		prevArrow = new FlxText(0, modBar.y + 6, MOD_ARROW_W, '<', 22);
		prevArrow.setFormat(Paths.DEFAULT_FONT, 22, FlxColor.WHITE, CENTER);
		prevArrow.scrollFactor.set();
		add(prevArrow);
		
		nextArrow = new FlxText(FlxG.width - MOD_ARROW_W, modBar.y + 6, MOD_ARROW_W, '>', 22);
		nextArrow.setFormat(Paths.DEFAULT_FONT, 22, FlxColor.WHITE, CENTER);
		nextArrow.scrollFactor.set();
		add(nextArrow);
		
		directoryTxt = new FlxText(MOD_ARROW_W, modBar.y + 6, FlxG.width - MOD_ARROW_W * 2, '', 18);
		directoryTxt.setFormat(Paths.DEFAULT_FONT, 18, FlxColor.WHITE, CENTER);
		directoryTxt.scrollFactor.set();
		add(directoryTxt);
		
		hintTxt = new FlxText(MOD_ARROW_W, modBar.y + 28, FlxG.width - MOD_ARROW_W * 2, 'UP/DOWN • MOUSE • LEFT/RIGHT MOD • ENTER • ESC', 11);
		hintTxt.setFormat(Paths.DEFAULT_FONT, 11, 0xFFB0B8C8, CENTER);
		hintTxt.scrollFactor.set();
		add(hintTxt);
		
		for (folder in Mods.getModDirectories())
		{
			directories.push(folder);
		}
		var found:Int = directories.indexOf(Mods.currentModDirectory);
		if (found > -1) curDirectory = found;
		changeDirectory(0, false);
		#else
		var footerBar = new FlxSprite(0, FlxG.height - 26).makeGraphic(FlxG.width, 26, 0xFF000000);
		footerBar.scrollFactor.set();
		footerBar.alpha = 0.65;
		add(footerBar);
		
		hintTxt = new FlxText(0, FlxG.height - 20, FlxG.width, 'UP/DOWN • MOUSE • ENTER • ESC', 12);
		hintTxt.setFormat(Paths.DEFAULT_FONT, 12, 0xFFB0B8C8, CENTER);
		hintTxt.scrollFactor.set();
		add(hintTxt);
		#end
		
		FlxG.mouse.visible = true;
		FlxG.mouse.getScreenPosition(FlxG.camera, oldMousePos);
		super.create();
	}
	
	override function update(elapsed:Float):Void
	{
		super.update(elapsed);
		
		var targetCol = options[curSelected].accent;
		var targetR = FlxMath.lerp(36, targetCol.red, 0.35);
		var targetG = FlxMath.lerp(36, targetCol.green, 0.35);
		var targetB = FlxMath.lerp(36, targetCol.blue, 0.35);
		bgR = MathUtil.fpsLerp(bgR, targetR, 0.14);
		bgG = MathUtil.fpsLerp(bgG, targetG, 0.14);
		bgB = MathUtil.fpsLerp(bgB, targetB, 0.14);
		bg.color = FlxColor.fromRGB(Std.int(bgR), Std.int(bgG), Std.int(bgB));
		
		#if MODS_ALLOWED
		modLine.color = bg.color.getLightened(0.35);
		#end
		
		if (leaving)
		{
			camVelocity += FlxG.width * elapsed * 2;
			FlxG.camera.scroll.x += camVelocity * elapsed;
			return;
		}
		
		if (controls.UI_UP_P) changeSelection(-1);
		if (controls.UI_DOWN_P) changeSelection(1);
		if (FlxG.mouse.wheel != 0) changeSelection(FlxG.mouse.wheel > 0 ? -1 : 1);
		
		#if MODS_ALLOWED
		if (controls.UI_LEFT_P) changeDirectory(-1);
		if (controls.UI_RIGHT_P) changeDirectory(1);
		#end
		
		FlxG.mouse.getScreenPosition(FlxG.camera, curMousePos);
		var mouseMoved = curMousePos.x != oldMousePos.x || curMousePos.y != oldMousePos.y;
		if (mouseMoved)
		{
			oldMousePos.copyFrom(curMousePos);
			if (curMousePos.y >= 0 && curMousePos.y < listBottom)
			{
				var hovered = Std.int(curMousePos.y / optionHeight);
				if (hovered >= 0 && hovered < options.length && hovered != curSelected)
				{
					changeSelection(hovered - curSelected);
				}
			}
		}
		
		#if MODS_ALLOWED
		var onBar = curMousePos.y >= modBar.y;
		var canCycle = directories.length > 1;
		var onPrev = canCycle && onBar && curMousePos.x < MOD_ARROW_W;
		var onNext = canCycle && onBar && curMousePos.x > FlxG.width - MOD_ARROW_W;
		prevArrow.visible = nextArrow.visible = canCycle;
		prevArrow.alpha = onPrev ? 1 : 0.55;
		nextArrow.alpha = onNext ? 1 : 0.55;
		if (FlxG.mouse.justPressed)
		{
			if (onPrev) changeDirectory(-1);
			else if (onNext) changeDirectory(1);
			else if (curMousePos.y >= 0 && curMousePos.y < listBottom) openSelected();
		}
		#else
		if (FlxG.mouse.justPressed && curMousePos.y >= 0 && curMousePos.y < listBottom)
		{
			openSelected();
		}
		#end
		
		if (controls.BACK)
		{
			FlxG.sound.play(Paths.sound('cancelMenu'), 0.6);
			FlxG.mouse.visible = false;
			FlxG.switchState(() -> new MainMenuState());
			return;
		}
		
		if (controls.ACCEPT)
		{
<<<<<<< HEAD
			openSelected();
=======
			var muteMusic:Bool = true;
			switch (options[curSelected])
			{
				case 'Mods Manager':
					FlxG.switchState(() -> new ModsState());
				case 'Character Editor':
					FlxG.switchState(() -> new CharacterEditorState(Character.DEFAULT_CHARACTER, false));
				case 'Week Editor':
					FlxG.switchState(() -> new WeekEditorState());
				case 'Metadata Editor':
					openSubState(new SongMetaEditor());
					muteMusic = false;
				case 'Menu Character Editor':
					FlxG.switchState(() -> new MenuCharacterEditorState());
				case 'Chart Editor': // felt it would be cool maybe
					FlxG.switchState(OLDChartEditorState.new);
				// case 'Note Skin Editor':
				// 	FlxG.switchState(() -> new NoteSkinEditor('default'));
				case 'Chart Converter':
					FlxG.switchState(() -> new ChartConverterState());
				case "New Chart Editor (Unfinished)":
					FlxG.switchState(ChartEditorState.new);
			}
			if (muteMusic)
			{
				if (FlxG.sound.music != null) FlxG.sound.music.volume = 0;
				FreeplayState.destroyFreeplayVocals();
			}
>>>>>>> upstream/dev
		}
	}
	
	function openSelected():Void
	{
		var entry = options[curSelected];
		if (entry.disabled || entry.onOpen == null)
		{
			FlxG.sound.play(Paths.sound('cancelMenu'), 0.5);
			rows[curSelected].nudgeError();
			return;
		}
		
		if (entry.substate)
		{
			FlxG.sound.play(Paths.sound('confirmMenu'), 0.55);
			entry.onOpen();
			return;
		}
		
		leaving = true;
		FlxG.sound.play(Paths.sound('confirmMenu'), 0.7);
		FlxTransitionableState.skipNextTransIn = true;
		FlxTransitionableState.skipNextTransOut = true;
		
		if (FlxG.sound.music != null)
		{
			FlxG.sound.music.fadeOut(0.45, 0, _ -> FlxG.sound.music.volume = 0);
		}
		
		rows[curSelected].flicker(() -> {
			FlxG.camera.fade(0xFF000000, 0.25, false, () -> {
				FreeplayState.destroyFreeplayVocals();
				entry.onOpen();
			});
		});
	}
	
	function changeSelection(change:Int = 0, playSound:Bool = true):Void
	{
		if (change == 0) return;
		curSelected = FlxMath.wrap(curSelected + change, 0, options.length - 1);
		if (playSound) FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
		for (i => row in rows)
		{
			row.selected = (i == curSelected);
		}
	}
	
	#if MODS_ALLOWED
	function changeDirectory(change:Int = 0, playSound:Bool = true):Void
	{
		if (playSound && directories.length > 1) FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
		curDirectory = FlxMath.wrap(curDirectory + change, 0, directories.length - 1);
		WeekData.setDirectoryFromWeek();
		if (directories[curDirectory] == null || directories[curDirectory].length < 1)
		{
			Mods.currentModDirectory = '';
			directoryTxt.text = '< NO MOD DIRECTORY LOADED >';
		}
		else
		{
			Mods.currentModDirectory = directories[curDirectory];
			directoryTxt.text = '< LOADED MOD DIRECTORY: ${Mods.currentModDirectory.toUpperCase()} >';
		}
	}
	#end
	
	override function destroy():Void
	{
		oldMousePos.put();
		curMousePos.put();
		super.destroy();
	}
}

class MasterEditorOption extends FlxTypedSpriteGroup<FlxSprite>
{
	public var entry:EditorEntry;
	public var selectionBG:FlxSprite;
	public var accentBar:FlxSprite;
	public var iconSpr:FlxSprite;
	public var label:Alphabet;
	public var descTxt:FlxText;
	
	public var selected:Bool = false;
	public var selectionLerp:Float = 0;
	
	var hasIcon:Bool = false;
	var iconSize:Float = 0;
	var iconCycle:Float = 0;
	var rowHeight:Float = 0;
	var errorShake:Float = 0;
	
	public function new(entry:EditorEntry, height:Float)
	{
		super();
		this.entry = entry;
		this.rowHeight = height;
		
		selectionBG = new FlxSprite(0, 0).makeGraphic(1, 1, FlxColor.WHITE);
		selectionBG.color = entry.accent;
		selectionBG.scale.set(FlxG.width, height);
		selectionBG.updateHitbox();
		selectionBG.alpha = 0;
		add(selectionBG);
		
		accentBar = new FlxSprite(0, 0).makeGraphic(1, 1, FlxColor.WHITE);
		accentBar.color = entry.accent;
		accentBar.scale.set(4, height);
		accentBar.updateHitbox();
		add(accentBar);
		
		iconSize = Math.min(54, height - 18);
		iconSpr = new FlxSprite();
		var iconPath = 'editors/icons/${entry.id}';
		if (FunkinAssets.exists(Paths.getCorePath('images/$iconPath.png')))
		{
			iconSpr.loadGraphic(Paths.image(iconPath));
			iconSpr.antialiasing = true;
			var s = Math.min(iconSize / iconSpr.width, iconSize / iconSpr.height);
			iconSpr.scale.set(s, s);
			iconSpr.updateHitbox();
			iconSpr.y = (height - iconSpr.height) * 0.5;
			hasIcon = true;
		}
		else
		{
			iconSpr.exists = false;
		}
		add(iconSpr);
		
		label = new Alphabet(0, 0, entry.name, true, false);
		var minY = Math.POSITIVE_INFINITY;
		var maxY = Math.NEGATIVE_INFINITY;
		for (letter in label.members)
		{
			if (letter == null) continue;
			if (letter.y < minY) minY = letter.y;
			if (letter.y + letter.height > maxY) maxY = letter.y + letter.height;
		}
		var rawH = (maxY > minY) ? (maxY - minY) : 64;
		var textScale = Math.min(0.68, (height - 28) / rawH);
		
		var scaledMinY = Math.POSITIVE_INFINITY;
		var scaledMaxY = Math.NEGATIVE_INFINITY;
		for (letter in label.members)
		{
			if (letter == null) continue;
			letter.x *= textScale;
			letter.y *= textScale;
			letter.scale.x *= textScale;
			letter.scale.y *= textScale;
			letter.updateHitbox();
			if (letter.y < scaledMinY) scaledMinY = letter.y;
			if (letter.y + letter.height > scaledMaxY) scaledMaxY = letter.y + letter.height;
		}
		var visualH = (scaledMaxY > scaledMinY) ? (scaledMaxY - scaledMinY) : rawH * textScale;
		var visualTop = (scaledMaxY > scaledMinY) ? scaledMinY : 0;
		label.y = (height - visualH) * 0.5 - visualTop;
		add(label);
		
		descTxt = new FlxText(FlxG.width - 430, (height - 18) * 0.5, 400, entry.desc, 14);
		descTxt.setFormat(Paths.DEFAULT_FONT, 14, entry.disabled ? 0xFFA0AEC0 : FlxColor.WHITE, RIGHT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		descTxt.borderSize = 1;
		add(descTxt);
	}
	
	public function nudgeError():Void
	{
		errorShake = 0.25;
	}
	
	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		iconCycle += elapsed;
		selectionLerp = MathUtil.fpsLerp(selectionLerp, selected ? 1 : 0, 0.25);
		
		var ease = FlxEase.cubeOut(selectionLerp);
		var shakeX:Float = 0;
		if (errorShake > 0)
		{
			errorShake = Math.max(0, errorShake - elapsed);
			shakeX = Math.sin(errorShake * 70) * 10 * (errorShake / 0.25);
		}
		
		selectionBG.alpha = ease * (entry.disabled ? 0.18 : 0.34);
		selectionBG.x = FlxMath.lerp(-FlxG.width, 0, ease);
		
		accentBar.scale.set(FlxMath.lerp(4, 10, ease), rowHeight);
		accentBar.updateHitbox();
		accentBar.alpha = FlxMath.lerp(entry.disabled ? 0.18 : 0.45, 1, ease);
		
		var targetLabelX = (hasIcon ? (28 + iconSize + 18) : 34) + shakeX;
		var idleLabelX = 18 + shakeX;
		label.x = FlxMath.lerp(idleLabelX, targetLabelX, ease);
		label.alpha = entry.disabled ? FlxMath.lerp(0.28, 0.48, ease) : FlxMath.lerp(0.55, 1, ease);
		
		if (hasIcon)
		{
			iconSpr.alpha = ease * (entry.disabled ? 0.4 : 1);
			iconSpr.x = label.x - 18 - iconSpr.width;
			iconSpr.angle = Math.sin(iconCycle * 0.5) * 5;
		}
		
		descTxt.alpha = entry.disabled ? FlxMath.lerp(0.28, 0.72, ease) : FlxMath.lerp(0, 0.92, ease);
		descTxt.x = FlxMath.lerp(FlxG.width - 400, FlxG.width - 430, ease);
		
		scrollFactor.set(FlxMath.lerp(1, 0.1, selectionLerp), 0);
		selectionBG.scrollFactor.set(0, 0);
		accentBar.scrollFactor.set(0, 0);
	}
	
	public function flicker(callback:Void->Void):Void
	{
		FlxFlicker.flicker(label, 0.4, 0.06, false, false, _ -> callback());
	}
}
