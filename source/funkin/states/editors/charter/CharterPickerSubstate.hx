package funkin.states.editors.charter;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxSubState;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.util.FlxColor;

import funkin.states.editors.charter.CharterUI.CharterButton;
import funkin.states.editors.charter.CharterUI.CharterUIHelper;

class CharterPickerSubstate extends FlxSubState
{
	static final PANEL_W:Int = 760;
	static final PANEL_H:Int = 460;
	static final ROW_H:Int = 26;
	static final MAX_ROWS:Int = 9;
	
	var onLoaded:Void->Void;
	var onCancel:Void->Void;
	var allowCancel:Bool;
	var pickerCam:FlxCamera;
	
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
	
	public function new(?onLoaded:Void->Void, allowCancel:Bool = true, ?onCancel:Void->Void)
	{
		super(0x99000000);
		this.onLoaded = onLoaded;
		this.allowCancel = allowCancel;
		this.onCancel = onCancel;
	}
	
	override public function create():Void
	{
		super.create();
		FlxG.mouse.visible = true;
		
		pickerCam = new FlxCamera();
		pickerCam.bgColor.alpha = 0;
		FlxG.cameras.add(pickerCam, false);
		
		var px = Math.floor((FlxG.width - PANEL_W) * 0.5);
		var py = Math.floor((FlxG.height - PANEL_H) * 0.5);
		
		var panel = new FlxSprite(px, py);
		CharterUIHelper.drawPanel(panel, PANEL_W, PANEL_H, 0xFF262626);
		panel.scrollFactor.set();
		add(panel);
		
		var title = new FlxText(px + 16, py + 12, PANEL_W - 32, 'Select Song', 16);
		title.setFormat(Paths.DEFAULT_FONT, 16, 0xFFF0F0F0, LEFT);
		title.scrollFactor.set();
		add(title);
		
		addBtn(px + 16, py + 42, 110, 24, '< Mod', () -> cycleMod(-1));
		modLabel = new FlxText(px + 134, py + 46, PANEL_W - 268, '', 12);
		modLabel.setFormat(Paths.DEFAULT_FONT, 12, 0xFFEAEAEA, CENTER);
		modLabel.scrollFactor.set();
		add(modLabel);
		addBtn(px + PANEL_W - 126, py + 42, 110, 24, 'Mod >', () -> cycleMod(1));
		
		var listX = px + 16;
		var listW = PANEL_W - 270;
		var listY = py + 78;
		
		for (i in 0...MAX_ROWS)
		{
			var ry = listY + i * (ROW_H + 3);
			var rbg = new FlxSprite(listX, ry);
			CharterUIHelper.drawPanel(rbg, listW, ROW_H, 0xFF333333);
			rbg.scrollFactor.set();
			add(rbg);
			
			var rtxt = new FlxText(listX + 8, ry + 5, listW - 16, '', 12);
			rtxt.setFormat(Paths.DEFAULT_FONT, 12, 0xFFEAEAEA, LEFT);
			rtxt.scrollFactor.set();
			add(rtxt);
			
			songRows.push({bg: rbg, txt: rtxt, name: ''});
		}
		
		var rx = listX + listW + 14;
		var rw = PANEL_W - (rx - px) - 16;
		
		addBtn(rx, listY, Std.int((rw - 6) * 0.5), 26, '< Diff', () -> cycleDiff(-1));
		addBtn(rx + Std.int((rw + 6) * 0.5), listY, Std.int((rw - 6) * 0.5), 26, 'Diff >', () -> cycleDiff(1));
		
		diffLabel = new FlxText(rx, listY + 36, rw, '', 13);
		diffLabel.setFormat(Paths.DEFAULT_FONT, 13, 0xFFCCCCCC, CENTER);
		diffLabel.scrollFactor.set();
		add(diffLabel);
		
		addBtn(rx, py + PANEL_H - 54, Std.int(rw), 36, 'Load Chart', () -> launchChart(), 0xFF4A7C44, 0xFFFFFFFF);
		if (allowCancel)
		{
			addBtn(px + 16, py + PANEL_H - 54, 120, 36, 'Close', () -> {
				if (onCancel != null) onCancel();
				close();
			});
		}
		
		mods = CharterPickerUtil.scanMods(CharterState.activeModDir);
		var curIdx = mods.indexOf(CharterState.activeModDir);
		if (curIdx >= 0) modIdx = curIdx;
		
		loadSongsForMod();
		
		forEach(basic -> {
			var obj = Std.downcast(basic, flixel.FlxObject);
			if (obj != null) obj.cameras = [pickerCam];
		});
		for (b in buttons)
			b.cameras = [pickerCam];
	}
	
	override public function destroy():Void
	{
		if (pickerCam != null && FlxG.cameras.list.contains(pickerCam)) FlxG.cameras.remove(pickerCam, true);
		super.destroy();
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
		modLabel.text = '$modName (${modIdx + 1}/${mods.length})';
		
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
		diffLabel.text = 'Diff: ${diffs[diffIdx]}';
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
	
	function launchChart():Void
	{
		if (selectedSong == '') return;
		var diff = diffs.length > 0 ? diffs[diffIdx] : 'normal';
		CharterPickerUtil.loadIntoCharter(mods[modIdx], selectedSong, diff);
		
		if (onLoaded != null) onLoaded();
		close();
	}
	
	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		
		if (FlxG.mouse.wheel != 0 && songs.length > MAX_ROWS)
		{
			songScroll = Std.int(FlxMath.bound(songScroll - FlxG.mouse.wheel, 0, songs.length - MAX_ROWS));
			refreshSongRows();
		}
		
		var mp = FlxG.mouse.getScreenPosition(pickerCam);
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
		if (allowCancel && FlxG.keys.justPressed.ESCAPE)
		{
			if (onCancel != null) onCancel();
			close();
		}
	}
}
