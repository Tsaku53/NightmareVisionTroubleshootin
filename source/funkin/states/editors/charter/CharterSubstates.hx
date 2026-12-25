package funkin.states.editors.charter;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.addons.ui.FlxUIInputText;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;

import funkin.backend.MusicBeatSubstate;
import funkin.data.CharacterData.CharacterParser;
import funkin.objects.Alphabet;
import funkin.objects.HealthIcon;
import funkin.states.editors.charter.CharterTypes;
import funkin.states.editors.charter.CharterUI.CharterButton;
import funkin.states.editors.charter.CharterUI.CharterUIHelper;

import haxe.io.Path;

using StringTools;

class CharterPauseSubstate extends MusicBeatSubstate
{
	var grpItems:FlxTypedGroup<Alphabet>;
	var items:Array<String> = [
		'Resume',
		'Play from beginning',
		'Play from here',
		'Set start time',
		'Play from start time',
		'Exit to Editor Menu'
	];
	var curSelected:Int = 0;
	var ready:Bool = false;
	var state:CharterState;
	
	public function new(state:CharterState)
	{
		super();
		this.state = state;
		
		var dim = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK, true);
		dim.alpha = 0.65;
		dim.scrollFactor.set();
		add(dim);
		
		grpItems = new FlxTypedGroup<Alphabet>();
		add(grpItems);
		
		for (i => label in items)
		{
			var item = new Alphabet(0, 70 * i, label, true, false);
			item.isMenuItem = true;
			item.targetY = i;
			item.scrollFactor.set();
			grpItems.add(item);
		}
		
		new FlxTimer().start(0.06, _ -> ready = true);
		changeSel(0);
		cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];
	}
	
	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (FlxG.keys.justPressed.ESCAPE && ready) close();
		if (controls.UI_UP_P) changeSel(-1);
		if (controls.UI_DOWN_P) changeSel(1);
		if (controls.ACCEPT)
		{
			switch (items[curSelected])
			{
				case 'Resume':
					close();
				case 'Play from beginning':
					CharterState.enterSong();
				case 'Play from here':
					CharterState.enterSong(state.audio.time);
				case 'Set start time':
					CharterState.startTime = state.audio.time;
					state.ui.showToast('Start time set: ${CharterUtil.formatTime(CharterState.startTime)}');
					close();
				case 'Play from start time':
					CharterState.enterSong(CharterState.startTime);
				case 'Exit to Editor Menu':
					state.exitToMenu();
			}
		}
	}
	
	function changeSel(delta:Int):Void
	{
		curSelected += delta;
		if (curSelected < 0) curSelected = items.length - 1;
		if (curSelected >= items.length) curSelected = 0;
		FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
		for (i => item in grpItems.members)
		{
			item.targetY = i - curSelected;
			item.alpha = item.targetY == 0 ? 1 : 0.55;
		}
	}
}

class CharterConfirmSubstate extends MusicBeatSubstate
{
	var onYes:Void->Void;
	var buttons:Array<CharterButton> = [];
	
	public function new(message:String, onYes:Void->Void)
	{
		super();
		this.onYes = onYes;
		
		var dim = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK, true);
		dim.alpha = 0.55;
		dim.scrollFactor.set();
		add(dim);
		
		var box = new FlxSprite();
		CharterUIHelper.drawPanel(box, 420, 150, 0xFFC6C6C6);
		box.screenCenter();
		box.scrollFactor.set();
		add(box);
		
		var txt = new FlxText(box.x + 20, box.y + 30, 380, message, 14);
		txt.setFormat(Paths.DEFAULT_FONT, 14, 0xFF111111, CENTER);
		txt.scrollFactor.set();
		add(txt);
		
		var yesBtn = new CharterButton(box.x + 90, box.y + 98, 110, 26, 'Confirm', () -> {
			close();
			if (this.onYes != null) this.onYes();
		});
		var noBtn = new CharterButton(box.x + 220, box.y + 98, 110, 26, 'Cancel', () -> close());
		buttons.push(yesBtn);
		buttons.push(noBtn);
		add(yesBtn);
		add(noBtn);
		
		cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];
	}
	
	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		var mp = FlxG.mouse.getScreenPosition(cameras[0]);
		var clicked = FlxG.mouse.justPressed;
		for (b in buttons)
			b.hitCheck(mp.x, mp.y, clicked);
		mp.put();
		if (FlxG.keys.justPressed.ESCAPE) close();
		if (FlxG.keys.justPressed.ENTER)
		{
			close();
			if (onYes != null) onYes();
		}
	}
}

class CharterEventPicker extends MusicBeatSubstate
{
	static inline var VISIBLE_ROWS:Int = 13;
	static inline var ROW_H:Int = 28;
	static inline var MODAL_W:Int = 480;
	
	var defs:Array<Array<String>>;
	var onPick:String->Void;
	var scrollIdx:Int = 0;
	var box:FlxSprite;
	var rowBgs:Array<FlxSprite> = [];
	var rowLabels:Array<FlxText> = [];
	var descTxt:FlxText;
	var cancelBtn:CharterButton;
	
	public function new(defs:Array<Array<String>>, onPick:String->Void)
	{
		super();
		this.defs = defs;
		this.onPick = onPick;
		
		var dim = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK, true);
		dim.alpha = 0.55;
		dim.scrollFactor.set();
		add(dim);
		
		var modalH = 44 + VISIBLE_ROWS * (ROW_H + 2) + 84;
		box = new FlxSprite();
		CharterUIHelper.drawPanel(box, MODAL_W, modalH, 0xFFC6C6C6);
		box.screenCenter();
		box.scrollFactor.set();
		add(box);
		
		var header = new FlxSprite(box.x + 1, box.y + 1).makeGraphic(MODAL_W - 2, 28, 0xFFAEAEAE, true);
		header.scrollFactor.set();
		add(header);
		
		var title = new FlxText(box.x + 12, box.y + 7, MODAL_W - 24, 'Choose an event type...', 13);
		title.setFormat(Paths.DEFAULT_FONT, 13, 0xFF111111, LEFT);
		title.scrollFactor.set();
		add(title);
		
		var listTop = box.y + 36;
		for (i in 0...VISIBLE_ROWS)
		{
			var ry = listTop + i * (ROW_H + 2);
			var rbg = new FlxSprite(box.x + 12, ry);
			CharterUIHelper.drawPanel(rbg, MODAL_W - 24, ROW_H, 0xFFDCDCDC);
			rbg.scrollFactor.set();
			add(rbg);
			rowBgs.push(rbg);
			
			var rlbl = new FlxText(box.x + 18, ry + 7, MODAL_W - 36, '', 12);
			rlbl.setFormat(Paths.DEFAULT_FONT, 12, 0xFF111111, CENTER);
			rlbl.scrollFactor.set();
			add(rlbl);
			rowLabels.push(rlbl);
		}
		
		descTxt = new FlxText(box.x + 14, listTop + VISIBLE_ROWS * (ROW_H + 2) + 6, MODAL_W - 28, '', 11);
		descTxt.setFormat(Paths.DEFAULT_FONT, 11, 0xFF282828, CENTER);
		descTxt.scrollFactor.set();
		add(descTxt);
		
		cancelBtn = new CharterButton(box.x + 12, box.y + modalH - 36, MODAL_W - 24, 24, 'Cancel', () -> close());
		add(cancelBtn);
		
		refreshRows();
		cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];
	}
	
	function refreshRows():Void
	{
		for (i in 0...VISIBLE_ROWS)
		{
			var idx = scrollIdx + i;
			var has = idx < defs.length;
			rowBgs[i].visible = rowLabels[i].visible = has;
			if (!has) continue;
			var name = defs[idx][0];
			rowLabels[i].text = name.length == 0 ? '(Empty Event)' : name;
		}
	}
	
	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (FlxG.keys.justPressed.ESCAPE)
		{
			close();
			return;
		}
		if (FlxG.mouse.wheel != 0 && defs.length > VISIBLE_ROWS)
		{
			scrollIdx = Std.int(FlxMath.bound(scrollIdx - FlxG.mouse.wheel, 0, defs.length - VISIBLE_ROWS));
			refreshRows();
		}
		
		var mp = FlxG.mouse.getScreenPosition(cameras[0]);
		var clicked = FlxG.mouse.justPressed;
		var hoveredDesc = 'Scroll with mouse wheel';
		for (i in 0...VISIBLE_ROWS)
		{
			var idx = scrollIdx + i;
			if (idx >= defs.length) continue;
			var rbg = rowBgs[i];
			var over = mp.x >= rbg.x && mp.x <= rbg.x + rbg.width && mp.y >= rbg.y && mp.y <= rbg.y + rbg.height;
			rbg.color = over ? 0xFFEBEBEB : 0xFFFFFFFF;
			if (over)
			{
				hoveredDesc = defs[idx][1].replace('\n', ' | ');
				if (clicked)
				{
					var chosen = defs[idx][0];
					close();
					if (onPick != null) onPick(chosen);
					mp.put();
					return;
				}
			}
		}
		descTxt.text = hoveredDesc;
		cancelBtn.hitCheck(mp.x, mp.y, clicked);
		mp.put();
	}
}

class CharterEventEditor extends MusicBeatSubstate
{
	var state:CharterState;
	var evData:Array<Dynamic>;
	var isGlobal:Bool;
	var oldList:Array<Array<Dynamic>>;
	var subIdx:Int = 0;
	
	var titleTxt:FlxText;
	var descTxt:FlxText;
	var stackTxt:FlxText;
	var val1Input:FlxUIInputText;
	var val2Input:FlxUIInputText;
	var buttons:Array<CharterButton> = [];
	
	public function new(state:CharterState, evData:Array<Dynamic>, isGlobal:Bool)
	{
		super();
		this.state = state;
		this.evData = evData;
		this.isGlobal = isGlobal;
		this.oldList = CharterUtil.copyEventList(evData[1]);
		
		var dim = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK, true);
		dim.alpha = 0.55;
		dim.scrollFactor.set();
		add(dim);
		
		var box = new FlxSprite();
		CharterUIHelper.drawPanel(box, 440, 290, 0xFFC6C6C6);
		box.screenCenter();
		box.scrollFactor.set();
		add(box);
		
		var header = new FlxSprite(box.x + 1, box.y + 1).makeGraphic(438, 28, 0xFFAEAEAE, true);
		header.scrollFactor.set();
		add(header);
		
		titleTxt = new FlxText(box.x + 12, box.y + 7, 416, '', 13);
		titleTxt.setFormat(Paths.DEFAULT_FONT, 13, 0xFF111111, LEFT);
		titleTxt.scrollFactor.set();
		add(titleTxt);
		
		var sx = box.x + 14;
		var sy = box.y + 40;
		addBtn(sx, sy, 130, 22, 'Change Type...', () -> pickTypeForCurrent());
		addBtn(sx + 138, sy, 28, 22, '<', () -> shiftSub(-1));
		stackTxt = new FlxText(sx + 170, sy + 4, 80, '1 / 1', 11);
		stackTxt.setFormat(Paths.DEFAULT_FONT, 11, 0xFF111111, CENTER);
		stackTxt.scrollFactor.set();
		add(stackTxt);
		addBtn(sx + 254, sy, 28, 22, '>', () -> shiftSub(1));
		addBtn(sx + 288, sy, 58, 22, '+ Stack', () -> addStacked());
		addBtn(sx + 350, sy, 62, 22, '- Remove', () -> removeStacked(), 0xFF7A1414);
		
		var lbl1 = new FlxText(sx, sy + 36, 412, 'Value 1:', 11);
		lbl1.setFormat(Paths.DEFAULT_FONT, 11, 0xFF111111, LEFT);
		lbl1.scrollFactor.set();
		add(lbl1);
		var f1 = new FlxSprite(sx - 1, sy + 52);
		CharterUIHelper.drawInputFrame(f1, 414, 20);
		f1.scrollFactor.set();
		add(f1);
		val1Input = new FlxUIInputText(sx, sy + 54, 412, '', 11, 0xFF111111, 0xFFFFFFFF);
		val1Input.scrollFactor.set();
		val1Input.callback = (text, action) -> writeValues(text, val2Input.text);
		add(val1Input);
		
		var lbl2 = new FlxText(sx, sy + 82, 412, 'Value 2:', 11);
		lbl2.setFormat(Paths.DEFAULT_FONT, 11, 0xFF111111, LEFT);
		lbl2.scrollFactor.set();
		add(lbl2);
		var f2 = new FlxSprite(sx - 1, sy + 98);
		CharterUIHelper.drawInputFrame(f2, 414, 20);
		f2.scrollFactor.set();
		add(f2);
		val2Input = new FlxUIInputText(sx, sy + 100, 412, '', 11, 0xFF111111, 0xFFFFFFFF);
		val2Input.scrollFactor.set();
		val2Input.callback = (text, action) -> writeValues(val1Input.text, text);
		add(val2Input);
		
		descTxt = new FlxText(sx, sy + 130, 412, '', 11);
		descTxt.setFormat(Paths.DEFAULT_FONT, 11, 0xFF282828, LEFT);
		descTxt.scrollFactor.set();
		add(descTxt);
		
		addBtn(sx, box.y + 252, 120, 24, 'Delete Flag', () -> {
			state.deleteEventFlag(evData, isGlobal);
			close();
		}, 0xFF7A1414);
		addBtn(box.x + 306, box.y + 252, 120, 24, 'Done', () -> saveAndClose());
		
		syncUI();
		cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];
	}
	
	function addBtn(x:Float, y:Float, w:Int, h:Int, text:String, cb:Void->Void, ?textCol:FlxColor):Void
	{
		var btn = new CharterButton(x, y, w, h, text, cb, 0xFFDCDCDC, textCol);
		buttons.push(btn);
		add(btn);
	}
	
	function shiftSub(delta:Int):Void
	{
		var list:Array<Dynamic> = cast evData[1];
		subIdx = FlxMath.wrap(subIdx + delta, 0, list.length - 1);
		syncUI();
	}
	
	function addStacked():Void
	{
		var list:Array<Dynamic> = cast evData[1];
		list.push(['', '', '']);
		subIdx = list.length - 1;
		syncUI();
		pickTypeForCurrent();
	}
	
	function removeStacked():Void
	{
		var list:Array<Dynamic> = cast evData[1];
		if (list.length <= 1)
		{
			state.deleteEventFlag(evData, isGlobal);
			close();
			return;
		}
		list.splice(subIdx, 1);
		if (subIdx >= list.length) subIdx = list.length - 1;
		syncUI();
	}
	
	function pickTypeForCurrent():Void
	{
		var picker = new CharterEventPicker(state.getEventDefs(), chosen -> {
			var list:Array<Dynamic> = cast evData[1];
			if (list[subIdx] != null) list[subIdx][0] = chosen;
			syncUI();
		});
		openSubState(picker);
	}
	
	function writeValues(v1:String, v2:String):Void
	{
		var list:Array<Dynamic> = cast evData[1];
		if (list[subIdx] == null) return;
		list[subIdx][1] = v1;
		list[subIdx][2] = v2;
	}
	
	function syncUI():Void
	{
		var list:Array<Dynamic> = cast evData[1];
		var item:Array<Dynamic> = list[subIdx];
		var evName = Std.string(item[0]);
		var side = isGlobal ? 'Global Event' : 'Local Event';
		titleTxt.text = '$side @ ${CharterUtil.formatTimeMs(evData[0])} - ${evName.length > 0 ? evName : "(Empty)"}';
		stackTxt.text = '${subIdx + 1} / ${list.length}';
		val1Input.text = Std.string(item[1] ?? '');
		val2Input.text = Std.string(item[2] ?? '');
		
		var desc = '';
		for (d in state.getEventDefs())
		{
			if (d[0] == evName)
			{
				desc = d[1];
				break;
			}
		}
		descTxt.text = desc;
	}
	
	function saveAndClose():Void
	{
		writeValues(val1Input.text, val2Input.text);
		state.commitEventEdit(evData, oldList);
		close();
	}
	
	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		var mp = FlxG.mouse.getScreenPosition(cameras[0]);
		var clicked = FlxG.mouse.justPressed;
		for (b in buttons)
			b.hitCheck(mp.x, mp.y, clicked);
		mp.put();
		if (FlxG.keys.justPressed.ESCAPE && !val1Input.hasFocus && !val2Input.hasFocus) saveAndClose();
	}
}

class CharterSongDialog extends MusicBeatSubstate
{
	var state:CharterState;
	var characters:Array<String>;
	var stages:Array<String>;
	var titleInput:FlxUIInputText;
	var infoTxt:FlxText;
	var buttons:Array<CharterButton> = [];
	
	public function new(state:CharterState)
	{
		super();
		this.state = state;
		characters = CharterDefaults.collectCharacters();
		stages = CharterDefaults.collectStages();
		
		var dim = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK, true);
		dim.alpha = 0.55;
		dim.scrollFactor.set();
		add(dim);
		
		var box = new FlxSprite();
		CharterUIHelper.drawPanel(box, 520, 380, 0xFFC6C6C6);
		box.screenCenter();
		box.scrollFactor.set();
		add(box);
		
		var header = new FlxSprite(box.x + 1, box.y + 1).makeGraphic(518, 28, 0xFFAEAEAE, true);
		header.scrollFactor.set();
		add(header);
		
		var title = new FlxText(box.x + 12, box.y + 7, 496, 'Chart & Song Data', 13);
		title.setFormat(Paths.DEFAULT_FONT, 13, 0xFF111111, LEFT);
		title.scrollFactor.set();
		add(title);
		
		var titleLbl = new FlxText(box.x + 16, box.y + 46, 100, 'Song Name:', 11);
		titleLbl.setFormat(Paths.DEFAULT_FONT, 11, 0xFF111111, LEFT);
		titleLbl.scrollFactor.set();
		add(titleLbl);
		
		var nameFrame = new FlxSprite(box.x + 115, box.y + 42);
		CharterUIHelper.drawInputFrame(nameFrame, 386, 20);
		nameFrame.scrollFactor.set();
		add(nameFrame);
		
		titleInput = new FlxUIInputText(box.x + 116, box.y + 44, 384, CharterState.song.song, 11, 0xFF111111, 0xFFFFFFFF);
		titleInput.scrollFactor.set();
		add(titleInput);
		
		infoTxt = new FlxText(box.x + 16, box.y + 82, 260, '', 12);
		infoTxt.setFormat(Paths.DEFAULT_FONT, 12, 0xFF111111, LEFT);
		infoTxt.scrollFactor.set();
		add(infoTxt);
		
		var rx = box.x + 292;
		var ry = box.y + 80;
		addBtn(rx, ry, 100, 22, 'BF <', () -> cycleChar(1, -1));
		addBtn(rx + 106, ry, 100, 22, 'BF >', () -> cycleChar(1, 1));
		addBtn(rx, ry + 27, 100, 22, 'Opp <', () -> cycleChar(2, -1));
		addBtn(rx + 106, ry + 27, 100, 22, 'Opp >', () -> cycleChar(2, 1));
		addBtn(rx, ry + 54, 100, 22, 'GF <', () -> cycleChar(3, -1));
		addBtn(rx + 106, ry + 54, 100, 22, 'GF >', () -> cycleChar(3, 1));
		addBtn(rx, ry + 81, 100, 22, 'Stage <', () -> cycleStage(-1));
		addBtn(rx + 106, ry + 81, 100, 22, 'Stage >', () -> cycleStage(1));
		addBtn(rx, ry + 112, 48, 22, 'BPM-', () -> {
			state.adjustBpm(-1);
			refreshInfo();
		});
		addBtn(rx + 52, ry + 112, 48, 22, 'BPM+', () -> {
			state.adjustBpm(1);
			refreshInfo();
		});
		addBtn(rx + 106, ry + 112, 48, 22, 'Spd-', () -> {
			state.adjustSpeed(-0.1);
			refreshInfo();
		});
		addBtn(rx + 158, ry + 112, 48, 22, 'Spd+', () -> {
			state.adjustSpeed(0.1);
			refreshInfo();
		});
		addBtn(rx, ry + 139, 48, 22, 'Key-', () -> {
			state.adjustKeys(-1);
			refreshInfo();
		});
		addBtn(rx + 52, ry + 139, 48, 22, 'Key+', () -> {
			state.adjustKeys(1);
			refreshInfo();
		});
		addBtn(rx + 106, ry + 139, 48, 22, 'Ln-', () -> {
			state.adjustLanes(-1);
			refreshInfo();
		});
		addBtn(rx + 158, ry + 139, 48, 22, 'Ln+', () -> {
			state.adjustLanes(1);
			refreshInfo();
		});
		addBtn(rx, ry + 166, 206, 22, 'Toggle Has Voices', () -> {
			state.toggleHasVoices();
			refreshInfo();
		});
		addBtn(rx, ry + 193, 100, 22, 'P1 Voc <', () -> {
			state.cycleLaneVocalSuffix(0, -1);
			refreshInfo();
		});
		addBtn(rx + 106, ry + 193, 100, 22, 'P1 Voc >', () -> {
			state.cycleLaneVocalSuffix(0, 1);
			refreshInfo();
		});
		addBtn(rx, ry + 220, 100, 22, 'P2 Voc <', () -> {
			state.cycleLaneVocalSuffix(1, -1);
			refreshInfo();
		});
		addBtn(rx + 106, ry + 220, 100, 22, 'P2 Voc >', () -> {
			state.cycleLaneVocalSuffix(1, 1);
			refreshInfo();
		});
		
		addBtn(box.x + 16, box.y + 338, 170, 26, 'Grid Theme', () -> {
			CharterSettings.gridTheme = (CharterSettings.gridTheme + 1) % CharterSettings.themeNames.length;
			state.reloadVisuals();
			refreshInfo();
		});
		addBtn(box.x + 388, box.y + 338, 114, 26, 'Done', () -> applyAndClose());
		
		refreshInfo();
		cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];
	}
	
	function addBtn(x:Float, y:Float, w:Int, h:Int, text:String, cb:Void->Void):Void
	{
		var btn = new CharterButton(x, y, w, h, text, cb);
		buttons.push(btn);
		add(btn);
	}
	
	function cycleChar(slot:Int, delta:Int):Void
	{
		var cur = switch (slot)
		{
			case 1: CharterState.song.player1;
			case 2: CharterState.song.player2;
			default: CharterState.song.gfVersion;
		};
		var idx = characters.indexOf(cur);
		if (idx < 0) idx = 0;
		idx = Std.int(MathUtil.euclideanMod(idx + delta, characters.length));
		var next = characters[idx];
		switch (slot)
		{
			case 1:
				CharterState.song.player1 = next;
			case 2:
				CharterState.song.player2 = next;
			default:
				CharterState.song.gfVersion = next;
		}
		state.refreshIcons();
		refreshInfo();
	}
	
	function cycleStage(delta:Int):Void
	{
		var idx = stages.indexOf(CharterState.song.stage);
		if (idx < 0) idx = 0;
		idx = Std.int(MathUtil.euclideanMod(idx + delta, stages.length));
		CharterState.song.stage = stages[idx];
		refreshInfo();
	}
	
	function refreshInfo():Void
	{
		var s = CharterState.song;
		infoTxt.text = 'BF: ${s.player1}\n\nOpp: ${s.player2}\n\nGF: ${s.gfVersion}\n\nStage: ${s.stage}\n\nBPM: ${s.bpm}  |  Speed: ${s.speed}\nKeys: ${s.keys}  |  Lanes: ${s.lanes}\nHas Voices: ${s.needsVoices}\nInst: ${state.loadedInstName}\nP1 Voc (${state.laneVocalLabel(0)}): ${state.loadedPlayerVocalName}\nP2 Voc (${state.laneVocalLabel(1)}): ${state.loadedOppVocalName}\nGrid Theme: ${CharterSettings.themeName()}';
	}
	
	function applyAndClose():Void
	{
		CharterState.song.song = titleInput.text.trim().length > 0 ? titleInput.text.trim() : CharterState.song.song;
		state.refreshHeaders();
		close();
	}
	
	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		var mp = FlxG.mouse.getScreenPosition(cameras[0]);
		var clicked = FlxG.mouse.justPressed;
		for (b in buttons)
			b.hitCheck(mp.x, mp.y, clicked);
		mp.put();
		if (FlxG.keys.justPressed.ESCAPE && !titleInput.hasFocus) applyAndClose();
	}
}

@:access(funkin.objects.HealthIcon.updateOffset)
class CharterLanePropertiesSubstate extends MusicBeatSubstate
{
	static final TYPES:Array<String> = ['PLAYER', 'OPPONENT', 'ADDITIONAL'];
	static final POSITIONS:Array<String> = ['BF', 'DAD', 'GIRLFRIEND'];

	var state:CharterState;
	var laneIdx:Int;
	var characters:Array<String>;
	var suffixes:Array<String>;
	var cfg:CharterLaneConfig;

	var charIcon:HealthIcon;
	var charInput:FlxUIInputText;
	var scaleInput:FlxUIInputText;
	var spacingInput:FlxUIInputText;
	var hudXInput:FlxUIInputText;
	var hudYInput:FlxUIInputText;
	var speedInput:FlxUIInputText;
	var keysInput:FlxUIInputText;
	var suffixInput:FlxUIInputText;
	var typeTxt:FlxText;
	var posTxt:FlxText;
	var resolvedTxt:FlxText;
	var visibleBtn:CharterButton;
	var chartSpeedBtn:CharterButton;
	var buttons:Array<CharterButton> = [];
	var inputs:Array<FlxUIInputText> = [];

	public function new(state:CharterState, laneIdx:Int)
	{
		super();
		this.state = state;
		this.laneIdx = laneIdx;
		this.characters = CharterDefaults.collectCharacters();
		this.suffixes = state.getAvailableVocalSuffixes();

		var src = CharterSettings.getLaneConfig(laneIdx);
		this.cfg = {
			type: src.type,
			stagePos: src.stagePos,
			scale: src.scale,
			spacing: src.spacing,
			hudX: src.hudX,
			hudY: src.hudY,
			visible: src.visible,
			usesChartSpeed: src.usesChartSpeed,
			scrollSpeed: src.scrollSpeed,
			vocalSuffix: src.vocalSuffix
		};

		var dim = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK, true);
		dim.alpha = 0.6;
		dim.scrollFactor.set();
		add(dim);

		var box = new FlxSprite();
		CharterUIHelper.drawPanel(box, 580, 390, 0xFF262626);
		box.screenCenter();
		box.scrollFactor.set();
		add(box);

		var header = new FlxSprite(box.x + 1, box.y + 1).makeGraphic(578, 28, 0xFF333333, true);
		header.scrollFactor.set();
		add(header);

		var topTitle = new FlxText(box.x + 12, box.y + 7, 556, 'Editing strumline #$laneIdx Properties', 12);
		topTitle.setFormat(Paths.DEFAULT_FONT, 12, 0xFFEAEAEA, LEFT);
		topTitle.scrollFactor.set();
		add(topTitle);

		var bigTitle = new FlxText(box.x + 16, box.y + 38, 548, 'Edit Strumline Properties', 18);
		bigTitle.setFormat(Paths.DEFAULT_FONT, 18, 0xFFF2F2F2, LEFT);
		bigTitle.scrollFactor.set();
		add(bigTitle);

		var lx = box.x + 16;
		var ly = box.y + 74;
		addLabel(lx, ly, 196, 'Characters');

		var charPanel = new FlxSprite(lx, ly + 18);
		CharterUIHelper.drawPanel(charPanel, 196, 178, 0xFF1A1A1A);
		charPanel.scrollFactor.set();
		add(charPanel);

		var curChar = switch (laneIdx)
		{
			case 0: CharterState.song.player2;
			case 1: CharterState.song.player1;
			default: CharterState.song.gfVersion;
		};

		var info = CharacterParser.fetchInfo(curChar);
		charIcon = new HealthIcon(info != null && info.healthicon != null ? info.healthicon : 'face');
		charIcon.updateOffset = false;
		charIcon.setGraphicSize(0, 56);
		charIcon.updateHitbox();
		charIcon.setPosition(lx + 70, ly + 32);
		charIcon.scrollFactor.set();
		add(charIcon);

		charInput = addInput(lx + 14, ly + 102, 168, curChar);
		charInput.callback = (txt, action) -> updateIconPreview(txt);
		addBtn(lx + 14, ly + 132, 80, 24, '< Prev', () -> cycleChar(-1));
		addBtn(lx + 102, ly + 132, 80, 24, 'Next >', () -> cycleChar(1));

		var rx = box.x + 230;
		addLabel(rx, ly, 150, 'Type');
		addBtn(rx, ly + 18, 28, 22, '<', () -> cycleType(-1));
		typeTxt = addValueBox(rx + 32, ly + 18, 92, cfg.type);
		addBtn(rx + 128, ly + 18, 28, 22, '>', () -> cycleType(1));

		var rx2 = rx + 174;
		addLabel(rx2, ly, 156, 'Stage Position');
		addBtn(rx2, ly + 18, 28, 22, '<', () -> cyclePos(-1));
		posTxt = addValueBox(rx2 + 32, ly + 18, 92, cfg.stagePos);
		addBtn(rx2 + 128, ly + 18, 28, 22, '>', () -> cyclePos(1));

		var row2Y = ly + 56;
		addLabel(rx, row2Y, 72, 'Scale');
		scaleInput = addInput(rx, row2Y + 18, 70, '${cfg.scale}');

		addLabel(rx + 84, row2Y, 72, 'Spacing');
		spacingInput = addInput(rx + 84, row2Y + 18, 70, '${cfg.spacing}');

		addLabel(rx2, row2Y, 160, 'Hud Position (X 0-1, Y)');
		hudXInput = addInput(rx2, row2Y + 18, 72, '${cfg.hudX}');
		hudYInput = addInput(rx2 + 80, row2Y + 18, 72, '${cfg.hudY}');

		var row3Y = ly + 112;
		addLabel(rx, row3Y, 150, 'Scroll Speed');
		speedInput = addInput(rx, row3Y + 18, 76, '${cfg.usesChartSpeed ? CharterState.song.speed : cfg.scrollSpeed}');
		chartSpeedBtn = addBtn(rx + 84, row3Y + 16, 150, 24, '', () -> {
			cfg.usesChartSpeed = !cfg.usesChartSpeed;
			syncToggles();
		});
		visibleBtn = addBtn(rx2 + 72, row3Y + 16, 86, 24, '', () -> {
			cfg.visible = !cfg.visible;
			syncToggles();
		});

		var row4Y = ly + 168;
		addLabel(rx, row4Y, 210, 'Vocal Suffix');
		addBtn(rx, row4Y + 18, 28, 22, '<', () -> cycleSuffix(-1));
		suffixInput = addInput(rx + 32, row4Y + 18, 128, cfg.vocalSuffix);
		suffixInput.callback = (txt, action) -> {
			cfg.vocalSuffix = txt.trim();
			syncResolvedLabel();
		};
		addBtn(rx + 164, row4Y + 18, 28, 22, '>', () -> cycleSuffix(1));

		addLabel(rx2 + 52, row4Y, 108, 'Key Count');
		keysInput = addInput(rx2 + 52, row4Y + 18, 100, '${CharterState.song.keys}');

		resolvedTxt = new FlxText(rx, row4Y + 46, 330, '', 11);
		resolvedTxt.setFormat(Paths.DEFAULT_FONT, 11, 0xFFB8C4D4, LEFT);
		resolvedTxt.scrollFactor.set();
		add(resolvedTxt);

		addBtn(box.x + box.width - 252, box.y + 344, 106, 30, 'Close', () -> close(), 0xFF6B2828, 0xFFFFFFFF);
		addBtn(box.x + box.width - 134, box.y + 344, 118, 30, 'Save & Close', () -> saveAndClose(), 0xFF3E6B3A, 0xFFFFFFFF);

		syncToggles();
		syncResolvedLabel();
		cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];
	}

	function addLabel(x:Float, y:Float, w:Int, text:String):Void
	{
		var lbl = new FlxText(x, y, w, text, 11);
		lbl.setFormat(Paths.DEFAULT_FONT, 11, 0xFFDCDCDC, LEFT);
		lbl.scrollFactor.set();
		add(lbl);
	}

	function addValueBox(x:Float, y:Float, w:Int, text:String):FlxText
	{
		var bg = new FlxSprite(x, y);
		CharterUIHelper.drawInputFrame(bg, w, 22);
		bg.scrollFactor.set();
		add(bg);
		var txt = new FlxText(x + 2, y + 4, w - 4, text, 11);
		txt.setFormat(Paths.DEFAULT_FONT, 11, 0xFFEAEAEA, CENTER);
		txt.scrollFactor.set();
		add(txt);
		return txt;
	}

	function addInput(x:Float, y:Float, w:Int, text:String):FlxUIInputText
	{
		var frame = new FlxSprite(x - 1, y - 1);
		CharterUIHelper.drawInputFrame(frame, w + 2, 22);
		frame.scrollFactor.set();
		add(frame);
		var inp = new FlxUIInputText(x, y + 2, w, text, 11, 0xFFEAEAEA, 0xFF1A1A1A);
		inp.scrollFactor.set();
		add(inp);
		inputs.push(inp);
		return inp;
	}

	function addBtn(x:Float, y:Float, w:Int, h:Int, text:String, cb:Void->Void, color:FlxColor = 0xFF3A3A3A, ?textColor:FlxColor):CharterButton
	{
		var btn = new CharterButton(x, y, w, h, text, cb, color, textColor);
		buttons.push(btn);
		add(btn);
		return btn;
	}

	function updateIconPreview(charName:String):Void
	{
		var clean = charName.trim();
		if (clean.length == 0) return;
		var info = CharacterParser.fetchInfo(clean);
		charIcon.updateOffset = false;
		charIcon.changeIcon(info != null && info.healthicon != null ? info.healthicon : 'face');
		charIcon.setGraphicSize(0, 56);
		charIcon.updateHitbox();
	}

	function cycleChar(delta:Int):Void
	{
		var idx = characters.indexOf(charInput.text.trim());
		if (idx < 0) idx = 0;
		idx = Std.int(MathUtil.euclideanMod(idx + delta, characters.length));
		charInput.text = characters[idx];
		updateIconPreview(charInput.text);
	}

	function cycleType(delta:Int):Void
	{
		var idx = TYPES.indexOf(cfg.type);
		if (idx < 0) idx = 0;
		cfg.type = TYPES[Std.int(MathUtil.euclideanMod(idx + delta, TYPES.length))];
		typeTxt.text = cfg.type;
	}

	function cyclePos(delta:Int):Void
	{
		var idx = POSITIONS.indexOf(cfg.stagePos);
		if (idx < 0) idx = 0;
		cfg.stagePos = POSITIONS[Std.int(MathUtil.euclideanMod(idx + delta, POSITIONS.length))];
		posTxt.text = cfg.stagePos;
	}

	function cycleSuffix(delta:Int):Void
	{
		var cur = suffixInput.text.trim();
		var idx = suffixes.indexOf(cur);
		if (idx < 0) idx = 0;
		idx = Std.int(MathUtil.euclideanMod(idx + delta, suffixes.length));
		cfg.vocalSuffix = suffixes[idx];
		suffixInput.text = cfg.vocalSuffix;
		syncResolvedLabel();
	}

	function syncToggles():Void
	{
		visibleBtn.label.text = cfg.visible ? '[X] Visible?' : '[ ] Visible?';
		visibleBtn.toggled = cfg.visible;
		chartSpeedBtn.label.text = cfg.usesChartSpeed ? '[X] Chart Speed' : '[ ] Chart Speed';
		chartSpeedBtn.toggled = cfg.usesChartSpeed;
		speedInput.alpha = cfg.usesChartSpeed ? 0.5 : 1;
	}

	function syncResolvedLabel():Void
	{
		var suffix = suffixInput.text.trim();
		var label = suffix == '' ? 'NONE (Voices.ogg)' : suffix;
		var match = state.resolveVocalFileForLane(laneIdx, null, suffix);
		if (suffix.toLowerCase() == 'off')
		{
			resolvedTxt.text = 'Vocal: OFF (muted for this lane)';
		}
		else if (match != null)
		{
			resolvedTxt.text = 'Suffix "$label" -> ${Path.withoutDirectory(match)}';
		}
		else
		{
			resolvedTxt.text = 'Suffix "$label" -> (no matching Voices*.ogg found)';
		}
	}

	function parseFloatSafe(raw:String, fallback:Float):Float
	{
		var v = Std.parseFloat(raw.trim());
		return Math.isNaN(v) ? fallback : v;
	}

	function saveAndClose():Void
	{
		var nextChar = charInput.text.trim();
		if (nextChar.length > 0)
		{
			switch (laneIdx)
			{
				case 0: CharterState.song.player2 = nextChar;
				case 1: CharterState.song.player1 = nextChar;
				default: CharterState.song.gfVersion = nextChar;
			}
		}

		cfg.scale = Math.max(0.1, parseFloatSafe(scaleInput.text, cfg.scale));
		cfg.spacing = Math.max(0.1, parseFloatSafe(spacingInput.text, cfg.spacing));
		cfg.hudX = FlxMath.bound(parseFloatSafe(hudXInput.text, cfg.hudX), 0, 1);
		cfg.hudY = parseFloatSafe(hudYInput.text, cfg.hudY);
		cfg.scrollSpeed = Math.max(0.1, parseFloatSafe(speedInput.text, cfg.scrollSpeed));
		cfg.vocalSuffix = suffixInput.text.trim();

		var parsedKeys = Std.parseInt(keysInput.text.trim());
		if (parsedKeys != null)
		{
			CharterState.song.keys = Std.int(FlxMath.bound(parsedKeys, 1, 9));
		}

		CharterSettings.laneConfigs.set(laneIdx, cfg);
		if (cfg.vocalSuffix.toLowerCase() != 'off' && !CharterState.song.needsVoices)
		{
			CharterState.song.needsVoices = true;
		}
		state.reloadAudio();
		state.refreshHeaders();
		state.reloadVisuals();
		state.ui.showToast('Updated lane #${laneIdx + 1} (${state.laneVocalLabel(laneIdx)})');
		close();
	}

	function hasAnyFocus():Bool
	{
		for (inp in inputs)
		{
			if (inp.hasFocus) return true;
		}
		return false;
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		var mp = FlxG.mouse.getScreenPosition(cameras[0]);
		var clicked = FlxG.mouse.justPressed;
		for (b in buttons)
			b.hitCheck(mp.x, mp.y, clicked);
		mp.put();
		if (FlxG.keys.justPressed.ESCAPE && !hasAnyFocus()) close();
	}
}
