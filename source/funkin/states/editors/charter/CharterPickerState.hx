package funkin.states.editors.charter;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.util.FlxColor;

import funkin.backend.MusicBeatState;
import funkin.states.editors.charter.CharterUI.CharterButton;
import funkin.states.editors.charter.CharterUI.CharterUIHelper;

class CharterPickerState extends MusicBeatState
{
	var mods:Array<String> = [];
	var modIdx:Int = 0;
	
	var songs:Array<String> = [];
	var songScroll:Int = 0;
	var selectedSong:String = '';
	
	var diffs:Array<String> = [];
	var diffIdx:Int = 0;
	
	var modLabel:FlxText;
	var diffLabel:FlxText;
	var songRows:Array<{bg:FlxSprite, txt:FlxText, name:String}> = [];
	var buttons:Array<CharterButton> = [];
	
	override public function create():Void
	{
		super.create();
		FlxG.mouse.visible = true;
		
		var bg = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF1A1A1A, true);
		bg.scrollFactor.set();
		add(bg);
		
		var panel = new FlxSprite(40, 32);
		CharterUIHelper.drawPanel(panel, FlxG.width - 80, FlxG.height - 64, 0xFF262626);
		panel.scrollFactor.set();
		add(panel);
		
		var title = new FlxText(60, 44, FlxG.width - 120, 'Charter - Select Song', 18);
		title.setFormat(Paths.DEFAULT_FONT, 18, 0xFFF0F0F0, LEFT);
		title.scrollFactor.set();
		add(title);
		
		modLabel = new FlxText(260, 82, 420, '', 13);
		modLabel.setFormat(Paths.DEFAULT_FONT, 13, 0xFFEAEAEA, CENTER);
		modLabel.scrollFactor.set();
		add(modLabel);
		
		addBtn(60, 78, 180, 26, '< Mod Dir', () -> cycleMod(-1));
		addBtn(700, 78, 180, 26, 'Mod Dir >', () -> cycleMod(1));
		
		var listTop = 122;
		var rowH = 30;
		var maxRows = Std.int(Math.max(4, (FlxG.height - 260) / (rowH + 4)));
		for (i in 0...maxRows)
		{
			var ry = listTop + i * (rowH + 4);
			var rbg = new FlxSprite(60, ry);
			CharterUIHelper.drawPanel(rbg, FlxG.width - 520, rowH, 0xFF333333);
			rbg.scrollFactor.set();
			add(rbg);
			
			var rtxt = new FlxText(72, ry + 7, FlxG.width - 544, '', 13);
			rtxt.setFormat(Paths.DEFAULT_FONT, 13, 0xFFEAEAEA, LEFT);
			rtxt.scrollFactor.set();
			add(rtxt);
			
			songRows.push({bg: rbg, txt: rtxt, name: ''});
		}
		
		var rx = FlxG.width - 440;
		addBtn(rx, 122, 180, 28, '< Difficulty', () -> cycleDiff(-1));
		addBtn(rx + 190, 122, 190, 28, 'Difficulty >', () -> cycleDiff(1));
		
		diffLabel = new FlxText(rx, 160, 380, '', 14);
		diffLabel.setFormat(Paths.DEFAULT_FONT, 14, 0xFFCCCCCC, CENTER);
		diffLabel.scrollFactor.set();
		add(diffLabel);
		
		addBtn(rx, FlxG.height - 128, 380, 38, 'Open in Charter', () -> launchCharter(), 0xFF4A7C44, 0xFFFFFFFF);
		addBtn(60, FlxG.height - 128, 180, 38, 'Back', () -> exitBack());
		
		mods = CharterPickerUtil.scanMods();
		#if MODS_ALLOWED
		if (Mods.currentModDirectory != null)
		{
			var found = mods.indexOf(Mods.currentModDirectory);
			if (found >= 0) modIdx = found;
		}
		#end
		loadSongsForMod();
	}
	
	function addBtn(x:Float, y:Float, w:Int, h:Int, text:String, cb:Void->Void, color:FlxColor = 0xFF3A3A3A, ?textColor:FlxColor):Void
	{
		var btn = new CharterButton(x, y, w, h, text, cb, color, textColor);
		btn.bg.scrollFactor.set();
		btn.label.scrollFactor.set();
		btn.forEach(spr -> {
			var obj:flixel.FlxObject = cast spr;
			if (obj != null) obj.scrollFactor.set();
		});
		buttons.push(btn);
		add(btn);
	}
	
	function cycleMod(delta:Int):Void
	{
		modIdx = CharterPickerUtil.wrapIndex(modIdx + delta, mods.length);
		songScroll = 0;
		loadSongsForMod();
	}
	
	function loadSongsForMod():Void
	{
		var modName = mods[modIdx];
		#if MODS_ALLOWED
		Mods.currentModDirectory = modName;
		#end
		modLabel.text = 'Mod: $modName (${modIdx + 1}/${mods.length})';
		
		songs = CharterPickerUtil.scanSongs(modName);
		selectedSong = songs.length > 0 ? songs[0] : '';
		loadDiffsForSong();
		refreshSongRows();
	}
	
	function loadDiffsForSong():Void
	{
		diffs = CharterPickerUtil.scanDiffs(mods[modIdx], selectedSong);
		diffIdx = 0;
		
		for (i => d in diffs)
		{
			if (d.toLowerCase() == 'normal')
			{
				diffIdx = i;
				break;
			}
		}
		diffLabel.text = diffs.length > 0 ? 'Diff: ${diffs[diffIdx]}' : '';
	}
	
	function cycleDiff(delta:Int):Void
	{
		if (diffs.length == 0) return;
		diffIdx = CharterPickerUtil.wrapIndex(diffIdx + delta, diffs.length);
		diffLabel.text = 'Difficulty: ${diffs[diffIdx]}';
	}
	
	function refreshSongRows():Void
	{
		for (i => row in songRows)
		{
			var idx = songScroll + i;
			var valid = idx < songs.length;
			
			row.bg.visible = row.txt.visible = valid;
			if (!valid)
			{
				row.name = '';
				continue;
			}
			
			row.name = songs[idx];
			row.txt.text = row.name;
			row.bg.color = (row.name == selectedSong) ? 0xFF5A6B82 : 0xFF333333;
		}
	}
	
	function launchCharter():Void
	{
		if (selectedSong == '') return;
		var diff = diffs.length > 0 ? diffs[diffIdx] : 'normal';
		CharterPickerUtil.loadIntoCharter(mods[modIdx], selectedSong, diff);
		
		CharterState.openedFromPicker = true;
		FlxG.switchState(new CharterState());
	}
	
	function exitBack():Void
	{
		FlxG.switchState(new funkin.states.editors.MasterEditorMenu());
	}
	
	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		
		if (FlxG.mouse.wheel != 0 && songs.length > songRows.length)
		{
			songScroll = Std.int(FlxMath.bound(songScroll - FlxG.mouse.wheel, 0, songs.length - songRows.length));
			refreshSongRows();
		}
		
		var mp = FlxG.mouse.getScreenPosition(camera);
		var clicked = FlxG.mouse.justPressed;
		
		for (b in buttons)
			b.hitCheck(mp.x, mp.y, clicked);
			
		for (row in songRows)
		{
			if (!row.bg.visible) continue;
			var over = mp.x >= row.bg.x && mp.x <= row.bg.x + row.bg.width && mp.y >= row.bg.y && mp.y <= row.bg.y + row.bg.height;
			if (row.name != selectedSong) row.bg.color = over ? 0xFF474747 : 0xFF333333;
			if (over && clicked)
			{
				selectedSong = row.name;
				loadDiffsForSong();
				refreshSongRows();
			}
		}
		
		mp.put();
		if (FlxG.keys.justPressed.ESCAPE) exitBack();
	}
}
