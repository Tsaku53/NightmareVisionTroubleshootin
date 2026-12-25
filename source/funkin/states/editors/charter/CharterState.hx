package funkin.states.editors.charter;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.sound.FlxSound;
import flixel.text.FlxText;
import flixel.util.FlxColor;

import funkin.audio.SyncedFlxSoundGroup.PlayableSong;
import funkin.backend.Conductor;
import funkin.backend.MusicBeatState;
import funkin.data.CharacterData.CharacterParser;
import funkin.data.Song;
import funkin.states.PlayState;
import funkin.states.editors.charter.CharterObjects;
import funkin.states.editors.charter.CharterSubstates;
import funkin.states.editors.charter.CharterTypes;
import funkin.states.editors.charter.CharterUI;

import haxe.Json;
import haxe.io.Path;

import openfl.media.Sound;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.net.FileReference;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

using StringTools;

class CharterState extends MusicBeatState
{
	public static var activeModDir:String = 'NMV-Base-Game';
	public static var activeDifficulty:String = 'normal';
	public static var audioBaseDir:String = '';
	public static var openPickerOnStart:Bool = false;
	public static var openedFromPicker:Bool = false;
	public static var currentChartPath:String = '';
	public static var currentEventsPath:String = '';
	public static var wrapSongJson:Bool = true;
	static var activeInstance:CharterState = null;
	public static var song:Song;
	public static var curSec:Int = 0;
	public static var vortex:Bool = false;
	public static var startTime:Float = 0;
	public static var globalEvents:Array<Array<Dynamic>> = [];
	
	static final QUANT_LIST:Array<Int> = [4, 8, 12, 16, 20, 24, 32, 48, 64, 96, 192];
	
	public var audio:PlayableSong;
	public var ui:CharterUI;
	public var headers:CharterHeaders;
	public var grid:CharterGrid;
	
	public var metronomeOn:Bool = false;
	public var bfHitsound:Bool = false;
	public var dadHitsound:Bool = false;
	public var muteInst:Bool = false;
	public var mutePlayer:Bool = false;
	public var muteOpp:Bool = false;
	public var waveInst:Bool = true;
	public var wavePlayer:Bool = false;
	public var waveOpp:Bool = false;
	
	public var currentType:Int = 0;
	public var selectedNotes:Array<Array<Dynamic>> = [];
	public var selectedEvents:Array<Array<Dynamic>> = [];
	public var selectedGlobalEvents:Array<Array<Dynamic>> = [];
	
	var camBG:FlxCamera;
	var camGrid:FlxCamera;
	var camUI:FlxCamera;
	
	var bg:FlxSprite;
	var charWindows:Array<CharterCharWindow> = [];
	var lastEventCheckTime:Float = -1;
	
	var sustains:FlxTypedGroup<FlxSprite>;
	var notes:FlxTypedGroup<CharterNote>;
	var noteLabels:FlxTypedGroup<FlxText>;
	var events:FlxTypedGroup<CharterEventSpr>;
	var eventLabels:FlxTypedGroup<FlxText>;
	
	var history:CharterHistory;
	var clipboard:Array<ClipboardItem> = [];
	var sectionClipboard:Array<Array<Dynamic>> = [];
	var noteTypes:Array<String> = [];
	var nameToTypeId:Map<String, Null<Int>> = new Map();
	var typeIdToName:Map<Int, String> = new Map();
	var eventDefs:Array<Array<String>> = [];
	
	var quantIndex:Int = 3;
	var playSpeed:Float = 1;
	var panX:Float = 0;
	var pulseTime:Float = 0;
	var lastStep:Int = -1;
	var lastBeat:Int = -1;
	var lastConductorPos:Float = 0;
	var lastClickTime:Float = 0;
	var lastClickEv:Array<Dynamic> = null;
	var lastAutosaveSec:Float = 0;
	
	var bfIcon:String = 'bf';
	var dadIcon:String = 'dad';
	var gfIcon:String = 'gf';
	
	var action:CharterAction = NONE;
	var pressWorld:FlxPoint = FlxPoint.get();
	var dragStarted:Bool = false;
	var dragNoteOrigin:Array<
		{
			data:Array<Dynamic>,
			sec:Int,
			time:Float,
			col:Int,
			spr:CharterNote
		}> = [];
	var dragSustainNote:CharterNote = null;
	var dragSustainOrig:Float = 0;
	var draggingEvent:CharterEventSpr = null;
	var dragEventOrigTime:Float = 0;
	var dragEventOrigY:Float = 0;
	var deletedThisSweep:Array<Array<Dynamic>> = [];
	var pendingFile:FileReference = null;
	var headersDirty:Bool = true;
	var iconCacheKey:String = '';
	
	public var loadedInstName:String = '(none)';
	public var loadedPlayerVocalName:String = '(none)';
	public var loadedOppVocalName:String = '(none)';
	
	override public function create():Void
	{
		super.create();
		
		if (!openPickerOnStart && !openedFromPicker && song == null)
		{
			FlxG.switchState(new CharterPickerState());
			return;
		}
		activeInstance = this;
		
		if (song == null) song = PlayState.SONG;
		if (song == null)
		{
			song =
				{
					song: 'test',
					trackSwap: false,
					notes: [],
					events: [],
					bpm: 150,
					needsVoices: true,
					player1: 'bf',
					player2: 'dad',
					gfVersion: 'gf',
					stage: 'stage',
					speed: 1,
					keys: 4,
					lanes: 2,
					arrowSkins: ['default', 'default']
				};
		}
		
		if (song.keys < 1) song.keys = 4;
		if (song.lanes < 1) song.lanes = 2;
		if (song.bpm <= 0) song.bpm = 150;
		CharterUtil.normalizeSongLanes(song);
		if (song.notes == null) song.notes = [];
		if (song.events == null) song.events = [];
		if (globalEvents == null) globalEvents = [];
		ensureSection(0);
		curSec = Std.int(FlxMath.bound(curSec, 0, song.notes.length - 1));
		
		history = new CharterHistory();
		noteTypes = CharterDefaults.loadNoteTypes(nameToTypeId, typeIdToName);
		eventDefs = CharterDefaults.loadEvents();
		loadGlobalEventsFromDisk();
		
		camBG = new FlxCamera();
		camGrid = new FlxCamera();
		camUI = new FlxCamera();
		camGrid.bgColor.alpha = 0;
		camUI.bgColor.alpha = 0;
		FlxG.cameras.reset(camBG);
		FlxG.cameras.add(camGrid, false);
		FlxG.cameras.add(camUI, false);
		
		bg = new FlxSprite();
		var loadedBg = false;
		#if sys
		var desatPath = 'assets/images/menus/menuDesat.png';
		if (FileSystem.exists(desatPath))
		{
			var bmp = openfl.display.BitmapData.fromFile(desatPath);
			if (bmp != null)
			{
				bg.loadGraphic(bmp);
				loadedBg = true;
			}
		}
		#end
		if (!loadedBg)
		{
			var desat = Paths.image('menus/menuDesat');
			if (desat != null) bg.loadGraphic(desat);
			else bg.makeGraphic(FlxG.width, FlxG.height, 0xFF1E1E1E, true);
		}
		bg.setGraphicSize(FlxG.width, FlxG.height);
		bg.updateHitbox();
		bg.screenCenter();
		bg.color = 0xFF2C2C2C;
		bg.scrollFactor.set();
		bg.cameras = [camBG];
		add(bg);
		
		refreshCharWindows();
		
		add(audio = new PlayableSong());
		reloadAudio();
		
		grid = new CharterGrid();
		grid.layer.cameras = [camGrid];
		grid.camHighlight.cameras = [camGrid];
		grid.waveform.cameras = [camGrid];
		grid.separatorLayer.cameras = [camGrid];
		grid.playheadShade.cameras = [camGrid];
		grid.dummyArrow.cameras = [camGrid];
		grid.strumLine.cameras = [camGrid];
		grid.quantSpr.cameras = [camGrid];
		grid.strumNotes.cameras = [camGrid];
		grid.selectionBox.cameras = [camGrid];
		
		sustains = new FlxTypedGroup<FlxSprite>();
		notes = new FlxTypedGroup<CharterNote>();
		noteLabels = new FlxTypedGroup<FlxText>();
		events = new FlxTypedGroup<CharterEventSpr>();
		eventLabels = new FlxTypedGroup<FlxText>();
		sustains.cameras = [camGrid];
		notes.cameras = [camGrid];
		noteLabels.cameras = [camGrid];
		events.cameras = [camGrid];
		eventLabels.cameras = [camGrid];
		
		add(grid.layer);
		add(grid.camHighlight);
		add(grid.waveform);
		add(grid.separatorLayer);
		add(grid.playheadShade);
		add(grid.dummyArrow);
		add(sustains);
		add(notes);
		add(noteLabels);
		add(events);
		add(eventLabels);
		add(grid.strumLine);
		add(grid.quantSpr);
		add(grid.strumNotes);
		add(grid.selectionBox);
		
		headers = new CharterHeaders(camUI, CharterUI.BAR_Y + CharterUI.BAR_H, () -> toggleLock(), () -> adjustLanes(1), (laneIdx, x, y) -> ui.openLaneMenu(laneIdx, x, y),
			isGlobal -> addEventAtPlayhead(isGlobal));
		headers.isBlocked = () -> {
			var mp = FlxG.mouse.getScreenPosition(camUI);
			var blk = ui != null && ui.isInsideDropdown(mp.x, mp.y);
			mp.put();
			return blk;
		};
		headers.isLaneMuted = laneIdx -> isLaneMuted(laneIdx);
		add(headers);
		
		ui = new CharterUI(this, camUI);
		add(ui);
		
		FlxG.mouse.visible = true;
		Conductor.bpm = CharterUtil.sectionBpm(song, curSec);
		Conductor.mapBPMChanges(song);
		seekTo(CharterUtil.sectionStartTime(song, curSec));
		
		reloadVisuals();
		refreshHeaders();
		syncAudioVolumes();
		syncUI();
		
		if (openPickerOnStart)
		{
			openPickerOnStart = false;
			openPicker(false);
		}
	}
	
	function setGridVisible(val:Bool):Void
	{
		grid.layer.visible = val;
		grid.separatorLayer.visible = val;
		grid.playheadShade.visible = val;
		grid.strumLine.visible = val;
		grid.strumNotes.visible = val;
		grid.waveform.visible = val;
		notes.visible = val;
		sustains.visible = val;
		noteLabels.visible = val;
		events.visible = val;
		eventLabels.visible = val;
	}
	
	public function openPicker(allowCancel:Bool = true):Void
	{
		stopAudio();
		setGridVisible(false);
		openSubState(new CharterPickerSubstate(() -> applyPickedSong(), allowCancel, () -> setGridVisible(true)));
	}
	
	function applyPickedSong():Void
	{
		setGridVisible(true);
		ensureSection(0);
		curSec = 0;
		selectedNotes = [];
		selectedEvents = [];
		selectedGlobalEvents = [];
		history.clear();
		CharterSettings.resetLaneConfigs();
		loadGlobalEventsFromDisk();
		reloadAudio();
		Conductor.bpm = CharterUtil.sectionBpm(song, curSec);
		seekTo(0);
		refreshHeaders();
		reloadVisuals();
		syncAudioVolumes();
		syncUI();
	}
	
	public static function enterSong(fromTime:Float = 0):Void
	{
		if (song == null) return;
		if (activeInstance != null)
		{
			activeInstance.saveAutosave();
			activeInstance.stopAudio();
			if (activeInstance.audio != null && activeInstance.audio.inst != null) activeInstance.audio.inst.stop();
			activeInstance.forEachVocal(s -> s.stop());
		}
		if (FlxG.sound.music != null) FlxG.sound.music.stop();
		#if MODS_ALLOWED
		if (activeModDir != null && activeModDir.length > 0) Mods.currentModDirectory = activeModDir;
		#end
		CharterUtil.normalizeSongLanes(song);
		if (song.notes == null) song.notes = [];
		if (song.events == null) song.events = [];
		if (song.arrowSkins == null || song.arrowSkins.length == 0) song.arrowSkins = ['default', 'default'];
		if (song.keys < 1) song.keys = 4;
		if (song.lanes < 1) song.lanes = 2;
		if (song.bpm <= 0) song.bpm = 150;
		if (song.speed <= 0) song.speed = 1;
		if (song.player1 == null || song.player1.length == 0) song.player1 = 'bf';
		if (song.player2 == null || song.player2.length == 0) song.player2 = 'dad';
		if (song.gfVersion == null || song.gfVersion.length == 0) song.gfVersion = 'gf';
		if (song.stage == null || song.stage.length == 0) song.stage = 'stage';
		var songCopy:Song = Json.parse(Json.stringify(song));
		if (Reflect.field(songCopy, 'trackSwap') == null) Reflect.setField(songCopy, 'trackSwap', false);
		if (songCopy.arrowSkins == null || songCopy.arrowSkins.length == 0) songCopy.arrowSkins = ['default', 'default'];
		if (songCopy.notes == null) songCopy.notes = [];
		for (sec in songCopy.notes)
		{
			if (sec == null) continue;
			if (sec.sectionNotes == null) sec.sectionNotes = [];
			if (Reflect.field(sec, 'mustHitSection') == null) sec.mustHitSection = true;
			if (Reflect.field(sec, 'gfSection') == null) sec.gfSection = false;
			if (Reflect.field(sec, 'altAnim') == null) sec.altAnim = false;
			if (Reflect.field(sec, 'changeBPM') == null) sec.changeBPM = false;
			var beats:Null<Int> = Reflect.field(sec, 'sectionBeats');
			if (beats == null || beats < 1) sec.sectionBeats = 4;
			sec.sectionNotes.sort(CharterUtil.sortTime);
		}
		startTime = fromTime;
		CharterUtil.normalizeSongLanes(songCopy);
		PlayState.SONG = songCopy;
		PlayState.chartingMode = true;
		PlayState.startOnTime = fromTime;
		FlxG.switchState(new PlayState());
	}
	
	public function exitToMenu():Void
	{
		stopAudio();
		openedFromPicker = false;
		PlayState.chartingMode = false;
		FlxG.switchState(new funkin.states.editors.MasterEditorMenu());
	}
	
	function ensureSection(idx:Int):Void
	{
		if (idx < 0) return;
		while (song.notes.length <= idx)
		{
			song.notes.push(
				{
					sectionNotes: [],
					sectionBeats: 4,
					mustHitSection: true,
					gfSection: false,
					bpm: CharterUtil.sectionBpm(song, song.notes.length - 1),
					changeBPM: false,
					altAnim: false
				});
		}
		if (song.notes[idx].sectionNotes == null) song.notes[idx].sectionNotes = [];
	}
	
	function toArray2D(src:Array<Dynamic>):Array<Array<Dynamic>>
	{
		var out:Array<Array<Dynamic>> = [];
		if (src == null) return out;
		for (item in src)
		{
			if (item != null) out.push(cast item);
		}
		return out;
	}
	
	public function refreshCharWindows():Void
	{
		var needed = Std.int(Math.max(2, song.lanes));
		for (w in charWindows)
		{
			remove(w, true);
			w.destroy();
		}
		charWindows = [];
		
		var onWinClose = () -> {
			CharterSettings.showMascots = false;
			for (cw in charWindows)
				cw.visible = false;
		};
		
		var oppWin = new CharterCharWindow(0, song.player2, false, 16, FlxG.height - CharterCharWindow.WIN_H - 16, 'OPP', onWinClose);
		oppWin.cameras = [camUI];
		oppWin.visible = CharterSettings.showMascots;
		add(oppWin);
		charWindows.push(oppWin);
		
		var bfWin = new CharterCharWindow(1, song.player1, true, FlxG.width - CharterCharWindow.WIN_W - 16, FlxG.height - CharterCharWindow.WIN_H - 16, 'BF', onWinClose);
		bfWin.cameras = [camUI];
		bfWin.visible = CharterSettings.showMascots;
		add(bfWin);
		charWindows.push(bfWin);
		
		for (i in 2...needed)
		{
			var gfWin = new CharterCharWindow(i, song.gfVersion, false, FlxG.width
				- CharterCharWindow.WIN_W
				- 16
				- (i - 1) * (CharterCharWindow.WIN_W + 10),
				FlxG.height
				- CharterCharWindow.WIN_H
				- 16, 'EXTRA ${i + 1}', onWinClose);
			gfWin.cameras = [camUI];
			gfWin.visible = CharterSettings.showMascots;
			add(gfWin);
			charWindows.push(gfWin);
		}
	}
	
	function simulateCharEvents(timeMs:Float):Void
	{
		if (song == null || song.events == null) return;
		
		var oppChar = song.player2;
		var bfChar = song.player1;
		var gfChar = song.gfVersion;
		
		for (ev in song.events)
		{
			var evTime:Float = ev[0];
			if (evTime > timeMs) continue;
			var subEvents:Array<Dynamic> = ev[1];
			if (subEvents == null) continue;
			
			for (se in subEvents)
			{
				var evName:String = Std.string(se[0]);
				if (evName == 'Change Character')
				{
					var target = Std.string(se[1]).toLowerCase().trim();
					var nextChar = Std.string(se[2]).trim();
					if (nextChar.length == 0) continue;
					
					if (target == 'dad' || target == 'opponent' || target == '1') oppChar = nextChar;
					else if (target == 'bf' || target == 'boyfriend' || target == 'player' || target == '0') bfChar = nextChar;
					else if (target == 'gf' || target == 'girlfriend' || target == '2') gfChar = nextChar;
				}
			}
		}
		
		if (charWindows.length > 0 && charWindows[0].charName != oppChar) charWindows[0].setCharacter(oppChar, 'OPP');
		if (charWindows.length > 1 && charWindows[1].charName != bfChar) charWindows[1].setCharacter(bfChar, 'BF');
		for (i in 2...charWindows.length)
		{
			if (charWindows[i].charName != gfChar) charWindows[i].setCharacter(gfChar, 'EXTRA ${i + 1}');
		}
	}
	
	function noteDataToCol(noteData:Int, mustHit:Bool):Int
	{
		if (noteData < song.keys) return noteData + song.keys;
		if (noteData < song.keys * 2) return noteData - song.keys;
		return noteData;
	}
	
	function colToNoteData(col:Int, mustHit:Bool):Int
	{
		if (col < song.keys) return col + song.keys;
		if (col < song.keys * 2) return col - song.keys;
		return col;
	}
	
	function timeToY(t:Float):Float
	{
		var st = CharterUtil.sectionStartTime(song, curSec);
		var dur = CharterUtil.sectionDuration(song, curSec);
		var et = st + dur;
		if (t < st && grid.prevGrid != null)
		{
			var pst = CharterUtil.sectionStartTime(song, curSec - 1);
			var pdur = CharterUtil.sectionDuration(song, curSec - 1);
			if (pdur > 0) return grid.prevGrid.y + ((t - pst) / pdur) * grid.prevGrid.height;
		}
		if (t >= et && grid.nextGrid != null)
		{
			var ndur = CharterUtil.sectionDuration(song, curSec + 1);
			if (ndur > 0) return grid.nextGrid.y + ((t - et) / ndur) * grid.nextGrid.height;
		}
		return grid.getYFromTime(song, curSec, t);
	}
	
	public function getQuant():Int
	{
		return QUANT_LIST[quantIndex];
	}
	
	public function setQuant(q:Int):Void
	{
		var idx = QUANT_LIST.indexOf(q);
		if (idx >= 0) quantIndex = idx;
		var frame = Std.int(FlxMath.bound(quantIndex, 0, Math.max(0, grid.quantSpr.animation.curAnim != null ? grid.quantSpr.animation.curAnim.numFrames
			- 1 : 0)));
		if (grid.quantSpr.animation.curAnim != null) grid.quantSpr.animation.curAnim.curFrame = frame;
		syncUI();
	}
	
	public function getNoteTypes():Array<String>
	{
		return noteTypes;
	}
	
	public function getEventDefs():Array<Array<String>>
	{
		return eventDefs;
	}
	
	public function currentTypeName():String
	{
		var name = typeIdToName.get(currentType);
		if (name == null || name.length == 0) return 'None';
		return name;
	}
	
	public function setNoteType(idx:Int):Void
	{
		currentType = Std.int(FlxMath.bound(idx, 0, noteTypes.length - 1));
		if (selectedNotes.length > 0 && !CharterSettings.editLocked)
		{
			var newName = noteTypes[currentType];
			var edits:Array<TypeEdit> = [];
			for (n in selectedNotes)
			{
				var oldVal:Dynamic = n.length > 3 ? n[3] : '';
				if (oldVal == newName) continue;
				edits.push({note: n, oldType: oldVal, newType: newName});
				n[3] = newName;
			}
			if (edits.length > 0)
			{
				history.push(EditTypes(edits));
				rebuildNotes();
			}
		}
		syncUI();
	}
	
	function toggleLock():Void
	{
		CharterSettings.editLocked = !CharterSettings.editLocked;
		headersDirty = true;
		updateHeaderLayout();
		ui.showToast(CharterSettings.editLocked ? 'Editing Locked' : 'Editing Unlocked');
	}
	
	public function reloadVisuals():Void
	{
		ensureSection(curSec);
		grid.rebuild(song, curSec);
		grid.reloadStrums(song);
		grid.refreshWaveform(song, curSec, audio, waveInst, wavePlayer, waveOpp);
		rebuildNotes();
		rebuildEvents();
		updateCameraX();
		headersDirty = true;
		updateHeaderLayout();
		refreshIcons();
		syncPlayhead();
	}
	
	public function refreshIcons():Void
	{
		var key = '${song.player1}|${song.player2}|${song.gfVersion}';
		if (key != iconCacheKey)
		{
			iconCacheKey = key;
			var p1 = CharacterParser.fetchInfo(song.player1);
			var p2 = CharacterParser.fetchInfo(song.player2);
			var gf = CharacterParser.fetchInfo(song.gfVersion);
			bfIcon = p1 != null && p1.healthicon != null ? p1.healthicon : 'bf';
			dadIcon = p2 != null && p2.healthicon != null ? p2.healthicon : 'dad';
			gfIcon = gf != null && gf.healthicon != null ? gf.healthicon : 'gf';
		}
		var sec = song.notes[curSec];
		headers.syncIcons(bfIcon, dadIcon, gfIcon, sec?.gfSection ?? false, sec?.mustHitSection ?? true);
	}
	
	public function refreshHeaders():Void
	{
		var sec = song.notes[curSec];
		iconCacheKey = '';
		var p1 = CharacterParser.fetchInfo(song.player1);
		var p2 = CharacterParser.fetchInfo(song.player2);
		var gf = CharacterParser.fetchInfo(song.gfVersion);
		bfIcon = p1 != null && p1.healthicon != null ? p1.healthicon : 'bf';
		dadIcon = p2 != null && p2.healthicon != null ? p2.healthicon : 'dad';
		gfIcon = gf != null && gf.healthicon != null ? gf.healthicon : 'gf';
		headers.rebuildLanes(song.lanes, bfIcon, dadIcon, gfIcon, sec?.gfSection ?? false, sec?.mustHitSection ?? true);
		headersDirty = true;
		updateHeaderLayout();
		refreshCharWindows();
	}
	
	function updateCameraX():Void
	{
		var gridW = song.keys * song.lanes * CharterGrid.GRID_SIZE;
		camGrid.scroll.x = (gridW * 0.5 - FlxG.width * 0.5) + panX;
	}
	
	function updateHeaderLayout():Void
	{
		if (!headersDirty || grid.curGrid == null) return;
		headersDirty = false;
		var left = grid.curGrid.x - camGrid.scroll.x;
		var right = left + grid.curGrid.width;
		var laneW = song.keys * CharterGrid.GRID_SIZE;
		headers.syncLayout(CharterUI.BAR_Y + CharterUI.BAR_H, left, right, laneW, CharterSettings.editLocked);
	}
	
	function clearNoteObjects():Void
	{
		sustains.forEach(s -> s?.destroy());
		sustains.clear();
		notes.forEach(n -> n?.destroy());
		notes.clear();
		noteLabels.forEach(t -> t?.destroy());
		noteLabels.clear();
	}
	
	function rebuildNotes():Void
	{
		clearNoteObjects();
		var rangeStart = Std.int(Math.max(0, curSec - 1));
		var rangeEnd = Std.int(Math.min(song.notes.length - 1, curSec + 1));
		
		for (s in rangeStart...rangeEnd + 1)
		{
			var sec = song.notes[s];
			if (sec == null || sec.sectionNotes == null) continue;
			var ghost = s != curSec;
			var mh:Bool = Reflect.field(sec, 'mustHitSection') == null ? true : sec.mustHitSection;
			
			for (raw in sec.sectionNotes)
			{
				var arr:Array<Dynamic> = cast raw;
				if (arr == null || arr.length < 3) continue;
				var time:Float = arr[0];
				var rawData:Int = Std.int(arr[1]);
				var susLen:Float = arr[2] != null ? arr[2] : 0;
				var col = noteDataToCol(rawData, mh);
				if (col < 0 || col >= song.keys * song.lanes) continue;
				
				var lane = Math.floor(col / song.keys);
				var dir = col % song.keys;
				var note = new CharterNote(time, dir, arr, s, lane, song.keys, CharterGrid.GRID_SIZE, ghost);
				note.x = col * CharterGrid.GRID_SIZE;
				note.y = timeToY(time);
				
				if (susLen > 0)
				{
					var sh = grid.sustainHeight(susLen);
					var sus = new FlxSprite(note.x + (CharterGrid.GRID_SIZE - 8) * 0.5, note.y + CharterGrid.GRID_SIZE * 0.5);
					sus.makeGraphic(8, sh, CharterNote.sustainColor(dir), true);
					note.sustainSpr = sus;
					sustains.add(sus);
				}
				
				if (arr.length > 3 && arr[3] != null && Std.string(arr[3]).length > 0)
				{
					var tStr = Std.string(arr[3]);
					var tid = nameToTypeId.exists(tStr) ? Std.string(nameToTypeId.get(tStr)) : '?';
					var lbl = new FlxText(note.x - 20, note.y + 8, 80, tid, 10);
					lbl.setFormat(Paths.DEFAULT_FONT, 10, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
					lbl.borderSize = 1;
					note.typeLabel = lbl;
					noteLabels.add(lbl);
				}
				
				note.syncOverlays();
				notes.add(note);
			}
		}
	}
	
	function clearEventObjects():Void
	{
		events.forEach(e -> e?.destroy());
		events.clear();
		eventLabels.forEach(t -> t?.destroy());
		eventLabels.clear();
	}
	
	function rebuildEvents():Void
	{
		clearEventObjects();
		var minSec = Std.int(Math.max(0, curSec - 1));
		var minT = CharterUtil.sectionStartTime(song, minSec);
		var maxSec = curSec + 1;
		var maxT = CharterUtil.sectionStartTime(song, maxSec) + CharterUtil.sectionDuration(song, maxSec);
		var curSt = CharterUtil.sectionStartTime(song, curSec);
		var curEt = curSt + CharterUtil.sectionDuration(song, curSec);
		
		inline function spawnList(src:Array<Dynamic>, isGlobal:Bool):Void
		{
			if (src == null) return;
			for (raw in src)
			{
				var arr:Array<Dynamic> = cast raw;
				if (arr == null || arr.length < 2) continue;
				var t:Float = arr[0];
				if (t < minT || t >= maxT) continue;
				var ghost = (t < curSt || t >= curEt);
				var spr = new CharterEventSpr(arr, isGlobal, ghost);
				spr.x = isGlobal ? (grid.curGrid.width + 6) : (-CharterEventSpr.FLAG_W - 6);
				spr.y = timeToY(t) - CharterEventSpr.FLAG_H * 0.5;
				
				var lbl = new FlxText(0, 0, 190, '', 11);
				lbl.setFormat(Paths.DEFAULT_FONT, 11, FlxColor.WHITE, isGlobal ? LEFT : RIGHT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
				lbl.borderSize = 1;
				spr.label = lbl;
				spr.refreshData();
				spr.syncLabel();
				
				eventLabels.add(lbl);
				events.add(spr);
			}
		}
		
		spawnList(song.events, false);
		spawnList(cast globalEvents, true);
	}
	
	public function openLaneProperties(laneIdx:Int):Void
	{
		openSubState(new CharterLanePropertiesSubstate(this, laneIdx));
	}
	
	public function getAudioBaseDir():String
	{
		#if sys
		var songSlug = song.song.toLowerCase();
		var candidates:Array<String> = [];
		if (audioBaseDir.length > 0) candidates.push(audioBaseDir);
		candidates.push('content/$activeModDir/songs/$songSlug/audio');
		candidates.push('assets/content/$activeModDir/songs/$songSlug/audio');
		candidates.push('mods/$activeModDir/songs/$songSlug/audio');
		try
		{
			var exeDir = Path.directory(Sys.programPath());
			if (exeDir != null && exeDir.length > 0)
			{
				candidates.push('$exeDir/content/$activeModDir/songs/$songSlug/audio');
				candidates.push('$exeDir/assets/content/$activeModDir/songs/$songSlug/audio');
				candidates.push('$exeDir/mods/$activeModDir/songs/$songSlug/audio');
			}
		}
		catch (_:Dynamic) {}
		for (dir in candidates)
		{
			if (FileSystem.exists(dir) && FileSystem.isDirectory(dir)) return dir;
		}
		#end
		return audioBaseDir;
	}
	
	function findFileCaseInsensitive(dir:String, targetName:String):Null<String>
	{
		#if sys
		if (dir.length == 0 || !FileSystem.exists(dir) || !FileSystem.isDirectory(dir)) return null;
		var direct = '$dir/$targetName';
		if (FileSystem.exists(direct)) return direct;
		var lowTarget = targetName.toLowerCase();
		for (entry in FileSystem.readDirectory(dir))
		{
			if (entry.toLowerCase() == lowTarget) return '$dir/$entry';
		}
		#end
		return null;
	}
	
	public function scanVocalFiles():Array<{suffix:String, file:String, fullPath:String}>
	{
		var out:Array<{suffix:String, file:String, fullPath:String}> = [];
		#if sys
		var baseDir = getAudioBaseDir();
		if (baseDir.length == 0 || !FileSystem.exists(baseDir) || !FileSystem.isDirectory(baseDir)) return out;
		var entries = FileSystem.readDirectory(baseDir);
		entries.sort((a, b) -> Reflect.compare(a.toLowerCase(), b.toLowerCase()));
		for (file in entries)
		{
			var low = file.toLowerCase();
			if (!low.startsWith('voices') || !low.endsWith('.ogg')) continue;
			var stem = file.substr(0, file.length - 4);
			var suffix = stem.length > 6 ? stem.substr(6) : '';
			out.push({suffix: suffix, file: file, fullPath: '$baseDir/$file'});
		}
		#end
		return out;
	}
	
	public function getAvailableVocalSuffixes():Array<String>
	{
		var list:Array<String> = ['auto', 'off', ''];
		for (f in scanVocalFiles())
		{
			if (f.suffix.length > 0 && !list.contains(f.suffix)) list.push(f.suffix);
		}
		return list;
	}
	
	public function laneVocalLabel(laneIdx:Int):String
	{
		var s = CharterSettings.getLaneConfig(laneIdx).vocalSuffix;
		if (s == null || s.toLowerCase() == 'auto') return 'auto';
		if (s.toLowerCase() == 'off') return 'off';
		if (s.length == 0) return 'NONE';
		return s;
	}
	
	public function cycleLaneVocalSuffix(laneIdx:Int, delta:Int):Void
	{
		var suffixes = getAvailableVocalSuffixes();
		var cfg = CharterSettings.getLaneConfig(laneIdx);
		var idx = suffixes.indexOf(cfg.vocalSuffix);
		if (idx < 0) idx = 0;
		cfg.vocalSuffix = suffixes[Std.int(MathUtil.euclideanMod(idx + delta, suffixes.length))];
		if (cfg.vocalSuffix.toLowerCase() != 'off' && !song.needsVoices) song.needsVoices = true;
		reloadAudio();
		ui?.showToast('Lane ${laneIdx + 1} vocal: ${laneVocalLabel(laneIdx)}');
	}
	
	public function resolveVocalFileForLane(laneIdx:Int, ?cachedFiles:Array<{suffix:String, file:String, fullPath:String}>, ?overrideSuffix:String):Null<String>
	{
		var files = cachedFiles != null ? cachedFiles : scanVocalFiles();
		var cfg = CharterSettings.getLaneConfig(laneIdx);
		var wanted = (overrideSuffix != null ? overrideSuffix : cfg.vocalSuffix);
		if (wanted == null) wanted = 'auto';
		wanted = wanted.trim();
		var lowWanted = wanted.toLowerCase();
		
		if (lowWanted == 'off') return null;
		
		if (lowWanted != 'auto')
		{
			var cleanSuffix = wanted;
			if (cleanSuffix.length > 0 && !cleanSuffix.startsWith('-') && !cleanSuffix.startsWith('_'))
			{
				cleanSuffix = '-$cleanSuffix';
			}
			var lowSuffix = cleanSuffix.toLowerCase();
			for (f in files)
			{
				if (f.suffix.toLowerCase() == lowSuffix) return f.fullPath;
			}
			if (wanted.length > 0)
			{
				var baseDir = getAudioBaseDir();
				var rawMatch = findFileCaseInsensitive(baseDir, 'Voices$wanted.ogg');
				if (rawMatch != null) return rawMatch;
				if (cleanSuffix != wanted)
				{
					var prefMatch = findFileCaseInsensitive(baseDir, 'Voices$cleanSuffix.ogg');
					if (prefMatch != null) return prefMatch;
				}
			}
			return null;
		}
		
		var charName = switch (laneIdx)
		{
			case 0: song.player1 != null ? song.player1.toLowerCase() : '';
			case 1: song.player2 != null ? song.player2.toLowerCase() : '';
			default: song.gfVersion != null ? song.gfVersion.toLowerCase() : '';
		};
		var baseChar = charName.contains('-') ? charName.split('-')[0] : charName;
		
		var priorities:Array<String> = switch (laneIdx)
		{
			case 0: ['-player', '-bf', '-$charName', '-$baseChar', ''];
			case 1: ['-opp', '-opponent', '-dad', '-$charName', '-$baseChar'];
			default: ['-$charName', '-$baseChar', '-gf'];
		};
		
		for (p in priorities)
		{
			if (p == '-') continue;
			for (f in files)
			{
				if (f.suffix.toLowerCase() == p) return f.fullPath;
			}
		}
		
		if (laneIdx == 0 && files.length == 1) return files[0].fullPath;
		return null;
	}
	
	function forEachVocal(fn:FlxSound->Void):Void
	{
		if (audio == null) return;
		if (audio.playerVocals != null)
		{
			audio.playerVocals.forEachAlive(s -> {
				if (s is FlxSound) fn(cast s);
			});
		}
		if (audio.opponentVocals != null)
		{
			audio.opponentVocals.forEachAlive(s -> {
				if (s is FlxSound) fn(cast s);
			});
		}
	}
	
	function clearVocalGroup(grp:Dynamic):Void
	{
		if (grp == null) return;
		grp.forEachAlive(s -> {
			if (s != null)
			{
				s.stop();
				s.destroy();
			}
		});
		grp.clear();
	}
	
	public function reloadAudio():Void
	{
		var wasPlaying = audio != null && audio.playing;
		var prevTime = audio != null ? audio.time : 0;
		loadedInstName = '(none)';
		loadedPlayerVocalName = song.needsVoices ? '(none found)' : '(disabled - Has Voices off)';
		loadedOppVocalName = song.needsVoices ? '(none found)' : '(disabled - Has Voices off)';
		
		#if sys
		try
		{
			var baseDir = getAudioBaseDir();
			var instPath = findFileCaseInsensitive(baseDir, 'Inst.ogg');
			if (instPath != null)
			{
				var instSound = Sound.fromFile(instPath);
				if (instSound != null)
				{
					loadedInstName = Path.withoutDirectory(instPath);
					if (audio.inst != null) audio.inst.loadEmbedded(instSound, false, false);
					else
					{
						var inst = new FlxSound().loadEmbedded(instSound, false, false);
						audio.inst = inst;
						audio.add(inst);
					}
				}
			}
			else
			{
				var instSound = Paths.inst(song.song);
				if (instSound != null)
				{
					loadedInstName = 'Paths.inst(${song.song})';
					if (audio.inst != null) audio.inst.loadEmbedded(instSound, false, false);
					else
					{
						var inst = new FlxSound().loadEmbedded(instSound, false, false);
						audio.inst = inst;
						audio.add(inst);
					}
				}
			}
			
			clearVocalGroup(audio.playerVocals);
			clearVocalGroup(audio.opponentVocals);
			
			if (song.needsVoices)
			{
				var vocalFiles = scanVocalFiles();
				
				if (audio.playerVocals != null)
				{
					var pPath = resolveVocalFileForLane(0, vocalFiles);
					if (pPath != null)
					{
						var pSound = Sound.fromFile(pPath);
						if (pSound != null)
						{
							audio.playerVocals.add(new FlxSound().loadEmbedded(pSound, false, false));
							loadedPlayerVocalName = Path.withoutDirectory(pPath);
						}
					}
					else if (CharterSettings.getLaneConfig(0).vocalSuffix.toLowerCase() != 'off')
					{
						var fallback = Paths.voices(song.song);
						if (fallback != null)
						{
							audio.playerVocals.add(new FlxSound().loadEmbedded(fallback, false, false));
							loadedPlayerVocalName = 'Paths.voices(${song.song})';
						}
					}
					else
					{
						loadedPlayerVocalName = '(off)';
					}
				}
				
				if (audio.opponentVocals != null)
				{
					var oPath = resolveVocalFileForLane(1, vocalFiles);
					if (oPath != null)
					{
						var oSound = Sound.fromFile(oPath);
						if (oSound != null)
						{
							audio.opponentVocals.add(new FlxSound().loadEmbedded(oSound, false, false));
							loadedOppVocalName = Path.withoutDirectory(oPath);
						}
					}
					else if (CharterSettings.getLaneConfig(1).vocalSuffix.toLowerCase() == 'off')
					{
						loadedOppVocalName = '(off)';
					}
				}
				
				for (i in 2...song.lanes)
				{
					var extraPath = resolveVocalFileForLane(i, vocalFiles);
					if (extraPath == null) continue;
					var extraSound = Sound.fromFile(extraPath);
					if (extraSound == null) continue;
					var targetGrp = CharterSettings.getLaneConfig(i).type == 'PLAYER' ? audio.playerVocals : audio.opponentVocals;
					if (targetGrp != null) targetGrp.add(new FlxSound().loadEmbedded(extraSound, false, false));
				}
			}
		}
		catch (e:Dynamic)
		{
			ui?.showToast('Audio load failed: $e', 0xFFFF8888);
		}
		#end
		
		audio.time = prevTime;
		forEachVocal(s -> {
			if (s.length <= 0 || prevTime < s.length) s.time = prevTime;
		});
		syncAudioVolumes();
		applyPlaySpeed();
		if (wasPlaying)
		{
			audio.play();
			forEachVocal(s -> {
				if (!s.playing && (s.length <= 0 || prevTime < s.length)) s.play(false, prevTime);
			});
		}
		if (grid != null && grid.curGrid != null) grid.refreshWaveform(song, curSec, audio, waveInst, wavePlayer, waveOpp);
	}
	
	function stopAudio():Void
	{
		if (audio == null) return;
		audio.pause();
		forEachVocal(s -> {
			if (s.playing) s.pause();
		});
	}
	
	function togglePause():Void
	{
		if (audio == null) return;
		if (audio.playing)
		{
			stopAudio();
		}
		else
		{
			lastConductorPos = audio.time;
			audio.play();
			syncAudioVolumes();
			applyPlaySpeed();
			forEachVocal(s -> {
				if (!s.playing && (s.length <= 0 || audio.time < s.length)) s.play(false, audio.time);
				else if (Math.abs(s.time - audio.time) > 40 && (s.length <= 0 || audio.time < s.length)) s.time = audio.time;
			});
		}
	}
	
	function seekTo(ms:Float):Void
	{
		if (audio == null) return;
		var maxLen = audio.songLength > 0 ? audio.songLength : CharterUtil.sectionStartTime(song, song.notes.length - 1)
			+ CharterUtil.sectionDuration(song, song.notes.length - 1);
		var clamped = FlxMath.bound(ms, 0, Math.max(0, maxLen));
		audio.time = clamped;
		lastConductorPos = clamped;
		forEachVocal(s -> {
			if (s.length <= 0 || clamped < s.length) s.time = clamped;
		});
		Conductor.songPosition = clamped;
		var newSec = CharterUtil.sectionIndexAt(song, clamped);
		ensureSection(newSec);
		if (newSec != curSec)
		{
			curSec = newSec;
			Conductor.bpm = CharterUtil.sectionBpm(song, curSec);
			reloadVisuals();
		}
		syncPlayhead();
	}
	
	function syncPlayhead():Void
	{
		if (grid == null || grid.curGrid == null || audio == null) return;
		Conductor.songPosition = audio.time;
		grid.strumLine.y = grid.getYFromTime(song, curSec, audio.time);
		camGrid.scroll.y = grid.strumLine.y - FlxG.height * 0.44;
		grid.syncPlayheadShade();
		for (st in grid.strumNotes.members)
		{
			if (st != null) st.y = grid.strumLine.y;
		}
	}
	
	function syncAudioVolumes():Void
	{
		if (audio == null) return;
		if (audio.inst != null) audio.inst.volume = muteInst ? 0 : CharterSettings.instVol;
		if (audio.playerVocals != null)
		{
			var pv = (mutePlayer || !song.needsVoices) ? 0 : CharterSettings.playerVol;
			audio.playerVocals.forEachAlive(s -> {
				if (s is FlxSound) cast(s, FlxSound).volume = pv;
			});
		}
		if (audio.opponentVocals != null)
		{
			var ov = (muteOpp || !song.needsVoices) ? 0 : CharterSettings.oppVol;
			audio.opponentVocals.forEachAlive(s -> {
				if (s is FlxSound) cast(s, FlxSound).volume = ov;
			});
		}
	}
	
	function applyPlaySpeed():Void
	{
		#if FLX_PITCH
		if (audio == null) return;
		if (audio.inst != null) audio.inst.pitch = playSpeed;
		if (audio.playerVocals != null)
		{
			audio.playerVocals.forEachAlive(s -> {
				if (s is FlxSound) cast(s, FlxSound).pitch = playSpeed;
			});
		}
		if (audio.opponentVocals != null)
		{
			audio.opponentVocals.forEachAlive(s -> {
				if (s is FlxSound) cast(s, FlxSound).pitch = playSpeed;
			});
		}
		#end
	}
	
	public function setPlaySpeed(rate:Float):Void
	{
		playSpeed = FlxMath.bound(rate, 0.25, 2);
		applyPlaySpeed();
		syncUI();
	}
	
	public function setVolume(track:String, v:Float):Void
	{
		var clamped = FlxMath.bound(v, 0, 1);
		switch (track)
		{
			case 'inst':
				CharterSettings.instVol = clamped;
			case 'player':
				CharterSettings.playerVol = clamped;
			case 'opp':
				CharterSettings.oppVol = clamped;
			case 'hit':
				CharterSettings.hitsoundVol = clamped;
		}
		syncAudioVolumes();
	}
	
	public function isLaneMuted(laneIdx:Int):Bool
	{
		return switch (laneIdx)
		{
			case 0: muteOpp;
			case 1: mutePlayer;
			default: false;
		};
	}
	
	public function toggleLaneMute(laneIdx:Int):Void
	{
		if (laneIdx == 0) muteOpp = !muteOpp;
		else if (laneIdx == 1) mutePlayer = !mutePlayer;
		syncAudioVolumes();
		refreshIcons();
	}
	
	public function isLaneWave(laneIdx:Int):Bool
	{
		return switch (laneIdx)
		{
			case 0: waveOpp;
			case 1: wavePlayer;
			default: waveInst;
		};
	}
	
	public function toggleLaneWave(laneIdx:Int):Void
	{
		if (laneIdx == 0) waveOpp = !waveOpp;
		else if (laneIdx == 1) wavePlayer = !wavePlayer;
		else waveInst = !waveInst;
		grid.refreshWaveform(song, curSec, audio, waveInst, wavePlayer, waveOpp);
	}
	
	public function toggleWaveform(track:String):Void
	{
		switch (track)
		{
			case 'inst':
				waveInst = !waveInst;
			case 'player':
				wavePlayer = !wavePlayer;
			case 'opp':
				waveOpp = !waveOpp;
		}
		grid.refreshWaveform(song, curSec, audio, waveInst, wavePlayer, waveOpp);
	}
	
	public function toggleVortex():Void
	{
		vortex = !vortex;
		ui.showToast(vortex ? 'Vortex mode ON' : 'Vortex mode OFF');
	}
	
	public function toggleMetronome():Void
	{
		metronomeOn = !metronomeOn;
	}
	
	public function toggleHitsound(isBf:Bool):Void
	{
		if (isBf) bfHitsound = !bfHitsound;
		else dadHitsound = !dadHitsound;
	}
	
	public function toggleHasVoices():Void
	{
		song.needsVoices = !song.needsVoices;
		syncAudioVolumes();
	}
	
	public function toggleViewFlag(flag:String):Void
	{
		switch (flag)
		{
			case 'sec':
				CharterSettings.showSectionsSep = !CharterSettings.showSectionsSep;
			case 'beat':
				CharterSettings.showBeatsSep = !CharterSettings.showBeatsSep;
			case 'cam':
				CharterSettings.showCamHighlights = !CharterSettings.showCamHighlights;
			case 'rainbow':
				CharterSettings.rainbowWave = !CharterSettings.rainbowWave;
			case 'lowwave':
				CharterSettings.lowDetailWave = !CharterSettings.lowDetailWave;
			case 'mascots':
				CharterSettings.showMascots = !CharterSettings.showMascots;
				for (cw in charWindows)
					cw.visible = CharterSettings.showMascots;
		}
		reloadVisuals();
	}
	
	public function setCameraSide(mustHit:Bool):Void
	{
		var sec = song.notes[curSec];
		if (sec == null || sec.mustHitSection == mustHit) return;
		sec.mustHitSection = mustHit;
		reloadVisuals();
	}
	
	public function toggleSectionFlag(flag:String):Void
	{
		var sec = song.notes[curSec];
		if (sec == null) return;
		switch (flag)
		{
			case 'gf':
				sec.gfSection = !sec.gfSection;
			case 'alt':
				sec.altAnim = !sec.altAnim;
			case 'bpm':
				sec.changeBPM = !sec.changeBPM;
				if (sec.changeBPM && sec.bpm <= 0) sec.bpm = CharterUtil.sectionBpm(song, curSec);
				Conductor.bpm = CharterUtil.sectionBpm(song, curSec);
		}
		reloadVisuals();
	}
	
	public function adjustBpm(delta:Float):Void
	{
		song.bpm = Math.max(20, Math.round((song.bpm + delta) * 10) / 10);
		Conductor.bpm = CharterUtil.sectionBpm(song, curSec);
		reloadVisuals();
	}
	
	public function adjustSpeed(delta:Float):Void
	{
		song.speed = Math.max(0.1, Math.round((song.speed + delta) * 100) / 100);
	}
	
	public function adjustKeys(delta:Int):Void
	{
		song.keys = Std.int(FlxMath.bound(song.keys + delta, 1, 9));
		reloadVisuals();
	}
	
	public function adjustLanes(delta:Int):Void
	{
		song.lanes = Std.int(FlxMath.bound(song.lanes + delta, 1, 4));
		refreshHeaders();
		reloadVisuals();
	}
	
	public function zoomBy(delta:Int):Void
	{
		grid.curZoom = Std.int(FlxMath.bound(grid.curZoom + delta, 0, CharterGrid.ZOOM_LIST.length - 1));
		reloadVisuals();
	}
	
	public function resetZoom():Void
	{
		grid.curZoom = 2;
		reloadVisuals();
	}
	
	public function jumpToStart():Void
	{
		seekTo(0);
	}
	
	public function jumpToEnd():Void
	{
		var len = audio != null && audio.songLength > 0 ? audio.songLength : CharterUtil.sectionStartTime(song, song.notes.length - 1);
		seekTo(len);
	}
	
	public function openSongDialog():Void
	{
		openSubState(new CharterSongDialog(this));
	}
	
	public function confirmAction(msg:String, onYes:Void->Void):Void
	{
		openSubState(new CharterConfirmSubstate(msg, onYes));
	}
	
	public function selectAllNotes():Void
	{
		selectedNotes = [];
		for (sec in song.notes)
		{
			if (sec == null || sec.sectionNotes == null) continue;
			for (raw in sec.sectionNotes)
				selectedNotes.push(cast raw);
		}
		ui.showToast('Selected ${selectedNotes.length} notes');
	}
	
	public function selectMeasure():Void
	{
		selectedNotes = toArray2D(song.notes[curSec].sectionNotes);
		ui.showToast('Selected ${selectedNotes.length} notes in section $curSec');
	}
	
	public function selectLaneNotes(laneIdx:Int):Void
	{
		selectedNotes = [];
		var sec = song.notes[curSec];
		if (sec == null) return;
		var mh = sec.mustHitSection;
		for (raw in sec.sectionNotes)
		{
			var arr:Array<Dynamic> = cast raw;
			var col = noteDataToCol(Std.int(arr[1]), mh);
			if (Math.floor(col / song.keys) == laneIdx) selectedNotes.push(arr);
		}
		ui.showToast('Selected ${selectedNotes.length} notes on lane ${laneIdx + 1}');
	}
	
	public function mirrorLane(laneIdx:Int):Void
	{
		if (CharterSettings.editLocked) return;
		var sec = song.notes[curSec];
		if (sec == null) return;
		var mh = sec.mustHitSection;
		var moves:Array<NoteMoveEdit> = [];
		for (raw in sec.sectionNotes)
		{
			var arr:Array<Dynamic> = cast raw;
			var oldData = Std.int(arr[1]);
			var col = noteDataToCol(oldData, mh);
			if (Math.floor(col / song.keys) != laneIdx) continue;
			var dir = col % song.keys;
			var newCol = laneIdx * song.keys + (song.keys - 1 - dir);
			var newData = colToNoteData(newCol, mh);
			moves.push(
				{
					note: arr,
					oldSec: curSec,
					newSec: curSec,
					oldTime: arr[0],
					newTime: arr[0],
					oldData: oldData,
					newData: newData
				});
			arr[1] = newData;
		}
		if (moves.length > 0)
		{
			history.push(MoveNotes(moves));
			rebuildNotes();
		}
	}
	
	public function clearLane(laneIdx:Int):Void
	{
		if (CharterSettings.editLocked) return;
		var sec = song.notes[curSec];
		if (sec == null) return;
		var mh = sec.mustHitSection;
		var removed:Array<NoteEntry> = [];
		var keep:Array<Dynamic> = [];
		for (raw in sec.sectionNotes)
		{
			var arr:Array<Dynamic> = cast raw;
			var col = noteDataToCol(Std.int(arr[1]), mh);
			if (Math.floor(col / song.keys) == laneIdx) removed.push({sec: curSec, data: arr});
			else keep.push(arr);
		}
		if (removed.length > 0)
		{
			sec.sectionNotes = keep;
			history.push(RemoveNotes(removed));
			selectedNotes = selectedNotes.filter(n -> sec.sectionNotes.contains(n));
			rebuildNotes();
		}
	}
	
	public function copySection():Void
	{
		sectionClipboard = [];
		var sec = song.notes[curSec];
		if (sec == null) return;
		var st = CharterUtil.sectionStartTime(song, curSec);
		for (raw in sec.sectionNotes)
		{
			var copy = CharterUtil.copyNote(cast raw);
			copy[0] -= st;
			sectionClipboard.push(copy);
		}
		ui.showToast('Copied section $curSec (${sectionClipboard.length} notes)');
	}
	
	public function pasteSection():Void
	{
		if (CharterSettings.editLocked || sectionClipboard.length == 0) return;
		var st = CharterUtil.sectionStartTime(song, curSec);
		var added:Array<NoteEntry> = [];
		for (c in sectionClipboard)
		{
			var copy = CharterUtil.copyNote(c);
			copy[0] += st;
			song.notes[curSec].sectionNotes.push(copy);
			added.push({sec: curSec, data: copy});
		}
		song.notes[curSec].sectionNotes.sort(CharterUtil.sortTime);
		history.push(AddNotes(added));
		rebuildNotes();
	}
	
	public function clonePrevSection():Void
	{
		if (CharterSettings.editLocked || curSec <= 0) return;
		var prev = song.notes[curSec - 1];
		var prevSt = CharterUtil.sectionStartTime(song, curSec - 1);
		var curSt = CharterUtil.sectionStartTime(song, curSec);
		var added:Array<NoteEntry> = [];
		for (raw in prev.sectionNotes)
		{
			var copy = CharterUtil.copyNote(cast raw);
			copy[0] = (copy[0] - prevSt) + curSt;
			song.notes[curSec].sectionNotes.push(copy);
			added.push({sec: curSec, data: copy});
		}
		if (added.length > 0)
		{
			history.push(AddNotes(added));
			rebuildNotes();
		}
	}
	
	public function swapSection():Void
	{
		if (CharterSettings.editLocked || song.lanes < 2) return;
		var sec = song.notes[curSec];
		var mh = sec.mustHitSection;
		var moves:Array<NoteMoveEdit> = [];
		for (raw in sec.sectionNotes)
		{
			var arr:Array<Dynamic> = cast raw;
			var oldData = Std.int(arr[1]);
			var col = noteDataToCol(oldData, mh);
			if (col >= song.keys * 2) continue;
			var newCol = col < song.keys ? col + song.keys : col - song.keys;
			var newData = colToNoteData(newCol, mh);
			moves.push(
				{
					note: arr,
					oldSec: curSec,
					newSec: curSec,
					oldTime: arr[0],
					newTime: arr[0],
					oldData: oldData,
					newData: newData
				});
			arr[1] = newData;
		}
		if (moves.length > 0)
		{
			history.push(MoveNotes(moves));
			rebuildNotes();
		}
	}
	
	public function shiftSection():Void
	{
		if (CharterSettings.editLocked) return;
		var sec = song.notes[curSec];
		var mh = sec.mustHitSection;
		var moves:Array<NoteMoveEdit> = [];
		for (raw in sec.sectionNotes)
		{
			var arr:Array<Dynamic> = cast raw;
			var oldData = Std.int(arr[1]);
			var col = noteDataToCol(oldData, mh);
			var lane = Math.floor(col / song.keys);
			var dir = (col % song.keys + 1) % song.keys;
			var newCol = lane * song.keys + dir;
			var newData = colToNoteData(newCol, mh);
			moves.push(
				{
					note: arr,
					oldSec: curSec,
					newSec: curSec,
					oldTime: arr[0],
					newTime: arr[0],
					oldData: oldData,
					newData: newData
				});
			arr[1] = newData;
		}
		if (moves.length > 0)
		{
			history.push(MoveNotes(moves));
			rebuildNotes();
		}
	}
	
	public function choirSelection():Void
	{
		if (CharterSettings.editLocked || song.lanes < 2 || selectedNotes.length == 0) return;
		var sec = song.notes[curSec];
		var mh = sec.mustHitSection;
		var added:Array<NoteEntry> = [];
		for (n in selectedNotes)
		{
			var col = noteDataToCol(Std.int(n[1]), mh);
			if (col >= song.keys * 2) continue;
			var otherCol = col < song.keys ? col + song.keys : col - song.keys;
			var copy = CharterUtil.copyNote(n);
			copy[1] = colToNoteData(otherCol, mh);
			sec.sectionNotes.push(copy);
			added.push({sec: curSec, data: copy});
		}
		if (added.length > 0)
		{
			history.push(AddNotes(added));
			rebuildNotes();
		}
	}
	
	public function mirrorSelection(xAxis:Bool, yAxis:Bool):Void
	{
		if (CharterSettings.editLocked || selectedNotes.length == 0) return;
		var sec = song.notes[curSec];
		var mh = sec.mustHitSection;
		var minT = Math.POSITIVE_INFINITY;
		var maxT = Math.NEGATIVE_INFINITY;
		for (n in selectedNotes)
		{
			var t:Float = n[0];
			if (t < minT) minT = t;
			if (t > maxT) maxT = t;
		}
		var moves:Array<NoteMoveEdit> = [];
		for (n in selectedNotes)
		{
			var oldTime:Float = n[0];
			var oldData = Std.int(n[1]);
			var newTime = yAxis ? (minT + (maxT - oldTime)) : oldTime;
			var newData = oldData;
			if (xAxis)
			{
				var col = noteDataToCol(oldData, mh);
				var lane = Math.floor(col / song.keys);
				var dir = song.keys - 1 - (col % song.keys);
				newData = colToNoteData(lane * song.keys + dir, mh);
			}
			moves.push(
				{
					note: n,
					oldSec: curSec,
					newSec: curSec,
					oldTime: oldTime,
					newTime: newTime,
					oldData: oldData,
					newData: newData
				});
			n[0] = newTime;
			n[1] = newData;
		}
		if (moves.length > 0)
		{
			history.push(MoveNotes(moves));
			rebuildNotes();
		}
	}
	
	public function adjustSustain(delta:Int):Void
	{
		if (CharterSettings.editLocked || selectedNotes.length == 0) return;
		var stepMs = Conductor.stepCrotchet > 0 ? Conductor.stepCrotchet : 100;
		var edits:Array<SustainEdit> = [];
		for (n in selectedNotes)
		{
			var oldLen:Float = n[2] != null ? n[2] : 0;
			var newLen = Math.max(0, oldLen + delta * stepMs);
			if (newLen == oldLen) continue;
			edits.push({note: n, oldLen: oldLen, newLen: newLen});
			n[2] = newLen;
		}
		if (edits.length > 0)
		{
			history.push(EditSustains(edits));
			rebuildNotes();
		}
	}
	
	public function clearSection():Void
	{
		if (CharterSettings.editLocked) return;
		var sec = song.notes[curSec];
		if (sec == null || sec.sectionNotes.length == 0) return;
		var removed:Array<NoteEntry> = [for (n in toArray2D(sec.sectionNotes)) {sec: curSec, data: n}];
		sec.sectionNotes = [];
		selectedNotes = [];
		history.push(RemoveNotes(removed));
		rebuildNotes();
	}
	
	public function clearSongNotes():Void
	{
		if (CharterSettings.editLocked) return;
		var removed:Array<NoteEntry> = [];
		for (i => sec in song.notes)
		{
			if (sec == null || sec.sectionNotes == null) continue;
			for (n in toArray2D(sec.sectionNotes))
				removed.push({sec: i, data: n});
			sec.sectionNotes = [];
		}
		selectedNotes = [];
		if (removed.length > 0) history.push(RemoveNotes(removed));
		rebuildNotes();
	}
	
	public function clearEvents():Void
	{
		if (CharterSettings.editLocked) return;
		var evCopy = toArray2D(song.events);
		if (evCopy.length > 0) history.push(RemoveEvents(evCopy));
		song.events = [];
		selectedEvents = [];
		rebuildEvents();
	}
	
	public function deleteStackedNotes():Void
	{
		if (CharterSettings.editLocked) return;
		var removed:Array<NoteEntry> = [];
		for (s => sec in song.notes)
		{
			if (sec == null || sec.sectionNotes == null) continue;
			var seen:Map<String, Bool> = new Map();
			var keep:Array<Dynamic> = [];
			for (raw in sec.sectionNotes)
			{
				var arr:Array<Dynamic> = cast raw;
				var key = '${Math.round(arr[0])}_${Std.int(arr[1])}';
				if (seen.exists(key)) removed.push({sec: s, data: arr});
				else
				{
					seen.set(key, true);
					keep.push(arr);
				}
			}
			sec.sectionNotes = keep;
		}
		if (removed.length > 0)
		{
			history.push(RemoveNotes(removed));
			rebuildNotes();
			ui.showToast('Deleted ${removed.length} stacked notes');
		}
	}
	
	public function copySelection():Void
	{
		clipboard = [];
		var minT = Math.POSITIVE_INFINITY;
		for (n in selectedNotes)
			if (n[0] < minT) minT = n[0];
		for (e in selectedEvents)
			if (e[0] < minT) minT = e[0];
		for (e in selectedGlobalEvents)
			if (e[0] < minT) minT = e[0];
		if (!Math.isFinite(minT)) return;
		
		for (n in selectedNotes)
			clipboard.push(CNote(n[0] - minT, Std.int(n[1]), n[2] ?? 0, n.length > 3 ? n[3] : '', (n.length > 4 && n[4] != null) ? n[4] : true));
		for (e in selectedEvents)
			clipboard.push(CEvent(e[0] - minT, CharterUtil.copyEventList(e[1]), false));
		for (e in selectedGlobalEvents)
			clipboard.push(CEvent(e[0] - minT, CharterUtil.copyEventList(e[1]), true));
			
		ui.showToast('Copied ${clipboard.length} items');
	}
	
	public function cutSelection():Void
	{
		if (CharterSettings.editLocked) return;
		copySelection();
		deleteSelection();
	}
	
	public function pasteSelection():Void
	{
		if (CharterSettings.editLocked || clipboard.length == 0) return;
		var baseT = CharterUtil.quantizeTime(audio.time, getQuant());
		var addedNotes:Array<NoteEntry> = [];
		var addedLocal:Array<Array<Dynamic>> = [];
		var addedGlobal:Array<Array<Dynamic>> = [];
		selectedNotes = [];
		selectedEvents = [];
		selectedGlobalEvents = [];
		
		for (item in clipboard)
		{
			switch (item)
			{
				case CNote(relTime, laneData, sustain, noteType, alreadyShifted):
					var t = baseT + relTime;
					var secIdx = CharterUtil.sectionIndexAt(song, t);
					ensureSection(secIdx);
					var data:Array<Dynamic> = [t, laneData, sustain, noteType, alreadyShifted];
					song.notes[secIdx].sectionNotes.push(data);
					song.notes[secIdx].sectionNotes.sort(CharterUtil.sortTime);
					addedNotes.push({sec: secIdx, data: data});
					selectedNotes.push(data);
				case CEvent(relTime, list, isGlobal):
					var data:Array<Dynamic> = [baseT + relTime, CharterUtil.copyEventList(cast list)];
					if (isGlobal)
					{
						globalEvents.push(data);
						addedGlobal.push(data);
						selectedGlobalEvents.push(data);
					}
					else
					{
						song.events.push(data);
						addedLocal.push(data);
						selectedEvents.push(data);
					}
			}
		}
		
		var bundle:Array<CharterChange> = [];
		if (addedNotes.length > 0) bundle.push(AddNotes(addedNotes));
		if (addedLocal.length > 0) bundle.push(AddEvents(addedLocal));
		if (addedGlobal.length > 0) bundle.push(AddGlobalEvents(addedGlobal));
		if (bundle.length == 1) history.push(bundle[0]);
		else if (bundle.length > 1) history.push(Bundle(bundle));
		
		rebuildNotes();
		rebuildEvents();
	}
	
	public function deleteSelection():Void
	{
		if (CharterSettings.editLocked) return;
		var removedNotes:Array<NoteEntry> = [];
		var removedLocal:Array<Array<Dynamic>> = [];
		var removedGlobal:Array<Array<Dynamic>> = [];
		
		if (selectedNotes.length > 0)
		{
			for (s => sec in song.notes)
			{
				if (sec == null || sec.sectionNotes == null) continue;
				for (n in selectedNotes)
				{
					if (sec.sectionNotes.remove(n)) removedNotes.push({sec: s, data: n});
				}
			}
		}
		for (e in selectedEvents)
		{
			if (song.events.remove(e)) removedLocal.push(e);
		}
		for (e in selectedGlobalEvents)
		{
			if (globalEvents.remove(e)) removedGlobal.push(e);
		}
		
		selectedNotes = [];
		selectedEvents = [];
		selectedGlobalEvents = [];
		
		var bundle:Array<CharterChange> = [];
		if (removedNotes.length > 0) bundle.push(RemoveNotes(removedNotes));
		if (removedLocal.length > 0) bundle.push(RemoveEvents(removedLocal));
		if (removedGlobal.length > 0) bundle.push(RemoveGlobalEvents(removedGlobal));
		if (bundle.length == 1) history.push(bundle[0]);
		else if (bundle.length > 1) history.push(Bundle(bundle));
		
		rebuildNotes();
		rebuildEvents();
	}
	
	function addEventAtPlayhead(isGlobal:Bool):Void
	{
		if (CharterSettings.editLocked)
		{
			ui.showToast('Editing Locked');
			return;
		}
		var t = CharterUtil.quantizeTime(audio.time, getQuant());
		openNewEventAt(t, isGlobal);
	}
	
	function openNewEventAt(time:Float, isGlobal:Bool):Void
	{
		var picker = new CharterEventPicker(eventDefs, chosen -> {
			var evData:Array<Dynamic> = [time, [[chosen, '', '']]];
			if (isGlobal)
			{
				globalEvents.push(evData);
				history.push(AddGlobalEvents([evData]));
				selectedGlobalEvents = [evData];
			}
			else
			{
				song.events.push(evData);
				history.push(AddEvents([evData]));
				selectedEvents = [evData];
			}
			rebuildEvents();
			openSubState(new CharterEventEditor(this, evData, isGlobal));
		});
		openSubState(picker);
	}
	
	public function deleteEventFlag(evData:Array<Dynamic>, isGlobal:Bool):Void
	{
		if (isGlobal)
		{
			if (globalEvents.remove(evData)) history.push(RemoveGlobalEvents([evData]));
			selectedGlobalEvents.remove(evData);
		}
		else
		{
			if (song.events.remove(evData)) history.push(RemoveEvents([evData]));
			selectedEvents.remove(evData);
		}
		rebuildEvents();
	}
	
	public function commitEventEdit(evData:Array<Dynamic>, oldList:Array<Array<Dynamic>>):Void
	{
		var newList = CharterUtil.copyEventList(evData[1]);
		history.push(EditEventContent({event: evData, oldList: oldList, newList: newList}));
		rebuildEvents();
	}
	
	public function doUndo():Void
	{
		var ch = history.popUndo();
		if (ch == null) return;
		applyChange(ch, true);
		rebuildNotes();
		rebuildEvents();
		ui.showToast('Undo');
	}
	
	public function doRedo():Void
	{
		var ch = history.popRedo();
		if (ch == null) return;
		applyChange(ch, false);
		rebuildNotes();
		rebuildEvents();
		ui.showToast('Redo');
	}
	
	function applyChange(change:CharterChange, undo:Bool):Void
	{
		switch (change)
		{
			case AddNotes(entries):
				for (e in entries)
				{
					ensureSection(e.sec);
					if (undo) song.notes[e.sec].sectionNotes.remove(e.data);
					else song.notes[e.sec].sectionNotes.push(e.data);
				}
			case RemoveNotes(entries):
				for (e in entries)
				{
					ensureSection(e.sec);
					if (undo) song.notes[e.sec].sectionNotes.push(e.data);
					else song.notes[e.sec].sectionNotes.remove(e.data);
				}
			case AddEvents(list):
				for (ev in list)
				{
					if (undo) song.events.remove(ev);
					else song.events.push(ev);
				}
			case RemoveEvents(list):
				for (ev in list)
				{
					if (undo) song.events.push(ev);
					else song.events.remove(ev);
				}
			case AddGlobalEvents(list):
				for (ev in list)
				{
					if (undo) globalEvents.remove(ev);
					else globalEvents.push(ev);
				}
			case RemoveGlobalEvents(list):
				for (ev in list)
				{
					if (undo) globalEvents.push(ev);
					else globalEvents.remove(ev);
				}
			case MoveNotes(moves):
				for (m in moves)
				{
					var fromSec = undo ? m.newSec : m.oldSec;
					var toSec = undo ? m.oldSec : m.newSec;
					ensureSection(fromSec);
					ensureSection(toSec);
					if (fromSec != toSec)
					{
						song.notes[fromSec].sectionNotes.remove(m.note);
						song.notes[toSec].sectionNotes.push(m.note);
					}
					m.note[0] = undo ? m.oldTime : m.newTime;
					m.note[1] = undo ? m.oldData : m.newData;
				}
			case MoveEvents(moves):
				for (m in moves)
					m.event[0] = undo ? m.oldTime : m.newTime;
			case EditSustains(edits):
				for (ed in edits)
					ed.note[2] = undo ? ed.oldLen : ed.newLen;
			case EditTypes(edits):
				for (ed in edits)
					ed.note[3] = undo ? ed.oldType : ed.newType;
			case EditEventContent(edit):
				edit.event[1] = CharterUtil.copyEventList(cast(undo ? edit.oldList : edit.newList));
			case Bundle(changes):
				if (undo)
				{
					var i = changes.length - 1;
					while (i >= 0)
					{
						applyChange(changes[i], true);
						i--;
					}
				}
				else
				{
					for (c in changes)
						applyChange(c, false);
				}
		}
	}
	
	function resolveChartSavePath():Null<String>
	{
		#if sys
		if (currentChartPath != null && currentChartPath.length > 0) return currentChartPath;
		var baseAudio = getAudioBaseDir();
		if (baseAudio != null && baseAudio.length > 0)
		{
			var norm = baseAudio.replace('\\', '/');
			if (norm.endsWith('/audio'))
			{
				var songDir = norm.substr(0, norm.length - 6);
				return '$songDir/data/$activeDifficulty.json';
			}
		}
		var slug = song.song.toLowerCase();
		var candidates = [
			'content/$activeModDir/songs/$slug/data/$activeDifficulty.json',
			'assets/content/$activeModDir/songs/$slug/data/$activeDifficulty.json',
			'mods/$activeModDir/songs/$slug/data/$activeDifficulty.json'
		];
		try
		{
			var exeDir = Path.directory(Sys.programPath());
			if (exeDir != null && exeDir.length > 0)
			{
				candidates.push('$exeDir/content/$activeModDir/songs/$slug/data/$activeDifficulty.json');
				candidates.push('$exeDir/assets/content/$activeModDir/songs/$slug/data/$activeDifficulty.json');
				candidates.push('$exeDir/mods/$activeModDir/songs/$slug/data/$activeDifficulty.json');
			}
		}
		catch (_:Dynamic) {}
		for (p in candidates)
		{
			if (FileSystem.exists(p)) return p;
		}
		#end
		return null;
	}
	
	function resolveEventsSavePath():Null<String>
	{
		#if sys
		if (currentEventsPath != null && currentEventsPath.length > 0) return currentEventsPath;
		var chartPath = resolveChartSavePath();
		if (chartPath != null && chartPath.length > 0)
		{
			return Path.join([Path.directory(chartPath), 'events.json']);
		}
		#end
		return null;
	}
	
	public function saveChart():Void
	{
		saveAutosave();
		var payload:Dynamic = wrapSongJson ?
			{song: song} : song;
		var data = Json.stringify(payload, '\t');
		#if sys
		var targetPath = resolveChartSavePath();
		if (targetPath != null && targetPath.length > 0)
		{
			try
			{
				var dir = Path.directory(targetPath);
				if (dir != null && dir.length > 0 && !FileSystem.exists(dir))
				{
					FileSystem.createDirectory(dir);
				}
				File.saveContent(targetPath, data);
				currentChartPath = targetPath;
				history.markSaved();
				ui.showToast('Saved ${Path.withoutDirectory(targetPath)}');
				return;
			}
			catch (e:Dynamic)
			{
				ui.showToast('Save failed: $e', 0xFFFF8888);
				return;
			}
		}
		#end
		pendingFile = new FileReference();
		pendingFile.addEventListener(Event.COMPLETE, _ -> {
			history.markSaved();
			ui.showToast('Chart saved');
			pendingFile = null;
		});
		pendingFile.addEventListener(IOErrorEvent.IO_ERROR, _ -> {
			ui.showToast('Save failed', 0xFFFF8888);
			pendingFile = null;
		});
		pendingFile.save(data, '${song.song.toLowerCase()}.json');
	}
	
	public function saveEvents():Void
	{
		var data = Json.stringify({events: globalEvents}, '\t');
		#if sys
		var targetPath = resolveEventsSavePath();
		if (targetPath != null && targetPath.length > 0)
		{
			try
			{
				var dir = Path.directory(targetPath);
				if (dir != null && dir.length > 0 && !FileSystem.exists(dir))
				{
					FileSystem.createDirectory(dir);
				}
				File.saveContent(targetPath, data);
				currentEventsPath = targetPath;
				ui.showToast('Saved ${Path.withoutDirectory(targetPath)}');
				return;
			}
			catch (e:Dynamic)
			{
				ui.showToast('Events save failed: $e', 0xFFFF8888);
				return;
			}
		}
		#end
		pendingFile = new FileReference();
		pendingFile.addEventListener(Event.COMPLETE, _ -> {
			ui.showToast('Global events saved');
			pendingFile = null;
		});
		pendingFile.addEventListener(IOErrorEvent.IO_ERROR, _ -> {
			ui.showToast('Events save failed', 0xFFFF8888);
			pendingFile = null;
		});
		pendingFile.save(data, 'events.json');
	}
	
	public function loadJson(songName:String):Void
	{
		#if sys
		try
		{
			var clean = songName.toLowerCase();
			var p = Paths.getPath('data/songs/$clean/$clean.json');
			if (!FileSystem.exists(p)) p = Paths.getPath('data/$clean/$clean.json');
			if (FileSystem.exists(p))
			{
				var parsed:Dynamic = Json.parse(File.getContent(p));
				var isWrapped:Bool = (parsed != null && parsed.song != null);
				var loaded:Song = isWrapped ? parsed.song : parsed;
				if (loaded != null)
				{
					currentChartPath = p;
					currentEventsPath = Path.join([Path.directory(p), 'events.json']);
					wrapSongJson = isWrapped;
					song = loaded;
					curSec = 0;
					ensureSection(0);
					selectedNotes = [];
					selectedEvents = [];
					history.clear();
					reloadAudio();
					refreshHeaders();
					reloadVisuals();
					ui.showToast('Loaded $songName');
				}
			}
		}
		catch (e:Dynamic)
		{
			ui.showToast('Load failed', 0xFFFF8888);
		}
		#end
	}
	
	public function loadEventsJson():Void
	{
		loadGlobalEventsFromDisk();
		rebuildEvents();
		ui.showToast('Loaded global events (${globalEvents.length})');
	}
	
	function loadGlobalEventsFromDisk():Void
	{
		#if sys
		var clean = song.song.toLowerCase();
		var candidates = [
			Paths.getPath('data/songs/$clean/events.json'),
			Paths.getPath('data/$clean/events.json')
		];
		#if MODS_ALLOWED
		candidates.unshift(Paths.mods('data/$clean/events.json'));
		candidates.unshift(Paths.mods('${Mods.currentModDirectory}/data/$clean/events.json'));
		#end
		if (currentEventsPath != null && currentEventsPath.length > 0) candidates.unshift(currentEventsPath);
		for (p in candidates)
		{
			if (!FileSystem.exists(p)) continue;
			try
			{
				var parsed:Dynamic = Json.parse(File.getContent(p));
				var evArr:Array<Dynamic> = parsed?.events;
				if (evArr != null)
				{
					currentEventsPath = p;
					globalEvents = toArray2D(evArr);
					return;
				}
			}
			catch (_:Dynamic) {}
		}
		#end
	}
	
	function saveAutosave():Void
	{
		FlxG.save.data.autosave = Json.stringify({song: song});
		FlxG.save.flush();
	}
	
	public function loadAutosave():Void
	{
		if (FlxG.save.data.autosave == null)
		{
			ui.showToast('No autosave found');
			return;
		}
		try
		{
			var parsed:Dynamic = Json.parse(FlxG.save.data.autosave);
			if (parsed?.song != null)
			{
				song = parsed.song;
				curSec = 0;
				ensureSection(0);
				selectedNotes = [];
				selectedEvents = [];
				history.clear();
				refreshHeaders();
				reloadVisuals();
				ui.showToast('Autosave loaded');
			}
		}
		catch (_:Dynamic)
		{
			ui.showToast('Autosave corrupted', 0xFFFF8888);
		}
	}
	
	function playSafeSound(name:String, vol:Float):Void
	{
		if (vol <= 0) return;
		var s = Paths.sound(name);
		if (s != null) FlxG.sound.play(s, vol);
	}
	
	function findNoteAt(mx:Float, my:Float):CharterNote
	{
		var found:CharterNote = null;
		notes.forEachAlive(n -> {
			if (n.isGhost) return;
			if (mx >= n.x && mx <= n.x + n.width && my >= n.y && my <= n.y + n.height) found = n;
		});
		return found;
	}
	
	function findSustainAt(mx:Float, my:Float):CharterNote
	{
		var found:CharterNote = null;
		notes.forEachAlive(n -> {
			if (n.isGhost) return;
			if (n.hitSustainEnd(mx, my)) found = n;
		});
		return found;
	}
	
	function findEventAt(mx:Float, my:Float):CharterEventSpr
	{
		var found:CharterEventSpr = null;
		events.forEachAlive(ev -> {
			if (ev.isGhost) return;
			if (mx >= ev.x && mx <= ev.x + ev.width && my >= ev.y && my <= ev.y + ev.height) found = ev;
		});
		return found;
	}
	
	function addNoteAt(mx:Float, my:Float):Void
	{
		var col = grid.columnAt(mx);
		if (col < 0 || col >= song.keys * song.lanes) return;
		var sy = grid.snappedY(my, getQuant(), FlxG.keys.pressed.SHIFT);
		var t = grid.getTimeFromY(song, curSec, sy);
		var data:Array<Dynamic> = [t, col, 0, noteTypes[currentType], true];
		song.notes[curSec].sectionNotes.push(data);
		song.notes[curSec].sectionNotes.sort(CharterUtil.sortTime);
		selectedNotes = [data];
		history.push(AddNotes([{sec: curSec, data: data}]));
		rebuildNotes();
	}
	
	function handleMouse(blocked:Bool):Void
	{
		var mp = FlxG.mouse.getWorldPosition(camGrid);
		var shift = FlxG.keys.pressed.SHIFT;
		
		notes.forEachAlive(n -> n.hovered = !blocked && !n.isGhost && mp.x >= n.x && mp.x <= n.x + n.width && mp.y >= n.y && mp.y <= n.y + n.height);
		events.forEachAlive(ev -> ev.hovered = !blocked && !ev.isGhost && mp.x >= ev.x && mp.x <= ev.x + ev.width && mp.y >= ev.y && mp.y <= ev.y + ev.height);
		
		if (action == NONE && !blocked)
		{
			grid.updateDummy(mp.x, mp.y, getQuant(), shift);
		}
		else
		{
			grid.dummyArrow.visible = false;
		}
		
		if (FlxG.mouse.wheel != 0 && !blocked)
		{
			var stepMs = Conductor.stepCrotchet > 0 ? Conductor.stepCrotchet : 100;
			seekTo(audio.time - FlxG.mouse.wheel * stepMs * (shift ? 4 : 1));
		}
		
		if (!blocked && FlxG.mouse.justPressedRight && !CharterSettings.editLocked)
		{
			action = DELETE_DRAG;
			deletedThisSweep = [];
		}
		
		if (action == DELETE_DRAG)
		{
			if (FlxG.mouse.pressedRight)
			{
				var hn = findNoteAt(mp.x, mp.y);
				if (hn != null && !deletedThisSweep.contains(hn.chartData))
				{
					deletedThisSweep.push(hn.chartData);
					song.notes[hn.secIndex].sectionNotes.remove(hn.chartData);
					selectedNotes.remove(hn.chartData);
					history.push(RemoveNotes([{sec: hn.secIndex, data: hn.chartData}]));
					rebuildNotes();
				}
				var he = findEventAt(mp.x, mp.y);
				if (he != null && !deletedThisSweep.contains(he.chartData))
				{
					deletedThisSweep.push(he.chartData);
					deleteEventFlag(he.chartData, he.isGlobal);
				}
			}
			else
			{
				action = NONE;
			}
			mp.put();
			return;
		}
		
		if (draggingEvent != null)
		{
			if (FlxG.mouse.pressed)
			{
				var dy = mp.y - pressWorld.y;
				var targetY = grid.snappedY(dragEventOrigY + dy + CharterEventSpr.FLAG_H * 0.5, getQuant(), shift);
				draggingEvent.y = targetY - CharterEventSpr.FLAG_H * 0.5;
				draggingEvent.syncLabel();
			}
			else
			{
				var newTime = grid.getTimeFromY(song, curSec, draggingEvent.y + CharterEventSpr.FLAG_H * 0.5);
				if (Math.abs(newTime - dragEventOrigTime) > 1)
				{
					draggingEvent.chartData[0] = newTime;
					history.push(MoveEvents([{event: draggingEvent.chartData, oldTime: dragEventOrigTime, newTime: newTime}]));
				}
				draggingEvent = null;
				rebuildEvents();
			}
			mp.put();
			return;
		}
		
		if (action == SUSTAIN_DRAG && dragSustainNote != null)
		{
			if (FlxG.mouse.pressed)
			{
				var endT = grid.getTimeFromY(song, curSec, mp.y);
				var newLen = Math.max(0, endT - dragSustainNote.strumTime);
				dragSustainNote.chartData[2] = newLen;
				dragSustainNote.sustainLength = newLen;
				if (dragSustainNote.sustainSpr != null)
				{
					var sh = grid.sustainHeight(newLen);
					dragSustainNote.sustainSpr.setGraphicSize(8, sh);
					dragSustainNote.sustainSpr.updateHitbox();
				}
			}
			else
			{
				var finalLen:Float = dragSustainNote.chartData[2] ?? 0;
				if (Math.abs(finalLen - dragSustainOrig) > 1)
				{
					history.push(EditSustains([{note: dragSustainNote.chartData, oldLen: dragSustainOrig, newLen: finalLen}]));
				}
				dragSustainNote = null;
				action = NONE;
				rebuildNotes();
			}
			mp.put();
			return;
		}
		
		if (action == NOTE_DRAG)
		{
			if (FlxG.mouse.pressed)
			{
				var dx = mp.x - pressWorld.x;
				var dy = mp.y - pressWorld.y;
				var dist = Math.sqrt(dx * dx + dy * dy);
				if (dist > 4) dragStarted = true;
				if (dragStarted)
				{
					var dCol = Math.round((mp.x - pressWorld.x) / CharterGrid.GRID_SIZE);
					var dy = mp.y - pressWorld.y;
					for (orig in dragNoteOrigin)
					{
						var nc = Std.int(FlxMath.bound(orig.col + dCol, 0, song.keys * song.lanes - 1));
						orig.spr.x = nc * CharterGrid.GRID_SIZE;
						orig.spr.y = grid.snappedY(orig.spr.dragOrigY + dy, getQuant(), shift);
						if (orig.spr.sustainSpr != null)
						{
							orig.spr.sustainSpr.setPosition(orig.spr.x + (CharterGrid.GRID_SIZE - 8) * 0.5, orig.spr.y + CharterGrid.GRID_SIZE * 0.5);
						}
						orig.spr.syncOverlays();
					}
				}
			}
			else
			{
				if (dragStarted)
				{
					var moves:Array<NoteMoveEdit> = [];
					for (orig in dragNoteOrigin)
					{
						var nc = Std.int(FlxMath.bound(Math.round(orig.spr.x / CharterGrid.GRID_SIZE), 0, song.keys * song.lanes - 1));
						var nt = Math.max(0, grid.getTimeFromY(song, curSec, orig.spr.y));
						var newSec = CharterUtil.sectionIndexAt(song, nt);
						ensureSection(newSec);
						var newData = colToNoteData(nc, song.notes[newSec].mustHitSection);
						var oldData = Std.int(orig.data[1]);
						if (newSec != orig.sec || Math.abs(nt - orig.time) > 1 || newData != oldData)
						{
							if (newSec != orig.sec)
							{
								song.notes[orig.sec].sectionNotes.remove(orig.data);
								song.notes[newSec].sectionNotes.push(orig.data);
							}
							orig.data[0] = nt;
							orig.data[1] = newData;
							moves.push(
								{
									note: orig.data,
									oldSec: orig.sec,
									newSec: newSec,
									oldTime: orig.time,
									newTime: nt,
									oldData: oldData,
									newData: newData
								});
						}
					}
					if (moves.length > 0) history.push(MoveNotes(moves));
					rebuildNotes();
				}
				dragNoteOrigin = [];
				dragStarted = false;
				action = NONE;
			}
			mp.put();
			return;
		}
		
		if (action == BOX_SELECT)
		{
			if (FlxG.mouse.pressed)
			{
				var w = mp.x - pressWorld.x;
				var h = mp.y - pressWorld.y;
				if (Math.sqrt(w * w + h * h) > 6)
				{
					dragStarted = true;
					grid.selectionBox.revive();
					grid.selectionBox.setPosition(pressWorld.x, pressWorld.y);
					grid.selectionBox.setSize(w, h);
				}
			}
			else
			{
				grid.selectionBox.kill();
				if (dragStarted)
				{
					var x0 = Math.min(pressWorld.x, mp.x);
					var x1 = Math.max(pressWorld.x, mp.x);
					var y0 = Math.min(pressWorld.y, mp.y);
					var y1 = Math.max(pressWorld.y, mp.y);
					if (!shift)
					{
						selectedNotes = [];
						selectedEvents = [];
						selectedGlobalEvents = [];
					}
					notes.forEachAlive(n -> {
						if (n.isGhost) return;
						var cx = n.x + n.width * 0.5;
						var cy = n.y + n.height * 0.5;
						if (cx >= x0 && cx <= x1 && cy >= y0 && cy <= y1 && !selectedNotes.contains(n.chartData)) selectedNotes.push(n.chartData);
					});
					events.forEachAlive(ev -> {
						if (ev.isGhost) return;
						var cx = ev.x + ev.width * 0.5;
						var cy = ev.y + ev.height * 0.5;
						if (cx >= x0 && cx <= x1 && cy >= y0 && cy <= y1)
						{
							var target = ev.isGlobal ? selectedGlobalEvents : selectedEvents;
							if (!target.contains(ev.chartData)) target.push(ev.chartData);
						}
					});
				}
				else if (grid.inNoteBounds(pressWorld.x, pressWorld.y))
				{
					addNoteAt(pressWorld.x, pressWorld.y);
				}
				else
				{
					var col = grid.columnAt(pressWorld.x);
					if (col == -1 || col == -2)
					{
						var t = grid.getTimeFromY(song, curSec, grid.snappedY(pressWorld.y, getQuant(), shift));
						openNewEventAt(t, col == -2);
					}
				}
				dragStarted = false;
				action = NONE;
			}
			mp.put();
			return;
		}
		
		if (!blocked && FlxG.mouse.justPressed)
		{
			if (CharterSettings.editLocked)
			{
				ui.showToast('Editing Locked');
				mp.put();
				return;
			}
			
			pressWorld.set(mp.x, mp.y);
			dragStarted = false;
			
			var ev = findEventAt(mp.x, mp.y);
			if (ev != null)
			{
				var targetList = ev.isGlobal ? selectedGlobalEvents : selectedEvents;
				if (shift)
				{
					if (targetList.contains(ev.chartData)) targetList.remove(ev.chartData);
					else targetList.push(ev.chartData);
				}
				else
				{
					selectedNotes = [];
					selectedEvents = ev.isGlobal ? [] : [ev.chartData];
					selectedGlobalEvents = ev.isGlobal ? [ev.chartData] : [];
				}
				var now = FlxG.game.ticks / 1000;
				if (lastClickEv == ev.chartData && now - lastClickTime < 0.35)
				{
					lastClickEv = null;
					openSubState(new CharterEventEditor(this, ev.chartData, ev.isGlobal));
				}
				else
				{
					lastClickEv = ev.chartData;
					lastClickTime = now;
					draggingEvent = ev;
					dragEventOrigTime = ev.strumTime;
					dragEventOrigY = ev.y;
				}
				mp.put();
				return;
			}
			
			var hitSus = findSustainAt(mp.x, mp.y);
			var hitNote = findNoteAt(mp.x, mp.y);
			if (hitSus != null && hitNote == null)
			{
				dragSustainNote = hitSus;
				dragSustainOrig = hitSus.sustainLength;
				action = SUSTAIN_DRAG;
				mp.put();
				return;
			}
			
			if (hitNote != null)
			{
				if (shift)
				{
					if (selectedNotes.contains(hitNote.chartData)) selectedNotes.remove(hitNote.chartData);
					else selectedNotes.push(hitNote.chartData);
				}
				else if (!selectedNotes.contains(hitNote.chartData))
				{
					selectedNotes = [hitNote.chartData];
					selectedEvents = [];
					selectedGlobalEvents = [];
				}
				dragNoteOrigin = [];
				notes.forEachAlive(n -> {
					if (!n.isGhost && selectedNotes.contains(n.chartData))
					{
						n.dragOrigX = n.x;
						n.dragOrigY = n.y;
						dragNoteOrigin.push(
							{
								data: n.chartData,
								sec: n.secIndex,
								time: n.strumTime,
								col: noteDataToCol(Std.int(n.chartData[1]), song.notes[n.secIndex].mustHitSection),
								spr: n
							});
					}
				});
				action = NOTE_DRAG;
				mp.put();
				return;
			}
			
			action = BOX_SELECT;
		}
		
		mp.put();
	}
	
	function handleKeys():Void
	{
		var ctrl = FlxG.keys.pressed.CONTROL;
		var shift = FlxG.keys.pressed.SHIFT;
		
		if (FlxG.keys.justPressed.ESCAPE)
		{
			if (ui.isPointerBlocking()) ui.closeMenus();
			else openSubState(new CharterPauseSubstate(this));
			return;
		}
		
		if (ctrl && FlxG.keys.pressed.B && FlxG.keys.justPressed.S)
		{
			saveEvents();
			return;
		}
		if (ctrl && FlxG.keys.justPressed.S)
		{
			saveChart();
			return;
		}
		if (ctrl && FlxG.keys.justPressed.Z)
		{
			if (shift) doRedo();
			else doUndo();
			return;
		}
		if (ctrl && FlxG.keys.justPressed.Y)
		{
			doRedo();
			return;
		}
		if (ctrl && FlxG.keys.justPressed.C)
		{
			copySelection();
			return;
		}
		if (ctrl && FlxG.keys.justPressed.V)
		{
			pasteSelection();
			return;
		}
		if (ctrl && FlxG.keys.justPressed.X)
		{
			cutSelection();
			return;
		}
		if (ctrl && FlxG.keys.justPressed.A)
		{
			if (shift) selectMeasure();
			else selectAllNotes();
			return;
		}
		if (ctrl && (FlxG.keys.justPressed.PLUS || FlxG.keys.justPressed.NUMPADPLUS))
		{
			zoomBy(1);
			return;
		}
		if (ctrl && (FlxG.keys.justPressed.MINUS || FlxG.keys.justPressed.NUMPADMINUS))
		{
			zoomBy(-1);
			return;
		}
		if (ctrl && (FlxG.keys.justPressed.ZERO || FlxG.keys.justPressed.NUMPADZERO))
		{
			resetZoom();
			return;
		}
		
		if (FlxG.keys.justPressed.DELETE)
		{
			if (shift) deleteStackedNotes();
			else deleteSelection();
			return;
		}
		if (FlxG.keys.justPressed.BACKSPACE)
		{
			if (history.dirty) confirmAction('Exit without saving?', () -> exitToMenu());
			else exitToMenu();
			return;
		}
		if (FlxG.keys.justPressed.ENTER)
		{
			enterSong(shift ? audio.time : 0);
			return;
		}
		if (FlxG.keys.justPressed.SPACE)
		{
			togglePause();
			return;
		}
		if (FlxG.keys.justPressed.HOME)
		{
			jumpToStart();
			return;
		}
		if (FlxG.keys.justPressed.END)
		{
			jumpToEnd();
			return;
		}
		if (FlxG.keys.justPressed.O)
		{
			setCameraSide(false);
			return;
		}
		if (FlxG.keys.justPressed.P)
		{
			setCameraSide(true);
			return;
		}
		if (FlxG.keys.justPressed.E)
		{
			adjustSustain(1);
			return;
		}
		if (FlxG.keys.justPressed.Q)
		{
			adjustSustain(-1);
			return;
		}
		
		if (shift)
		{
			if (FlxG.keys.pressed.LEFT)
			{
				panX -= 6;
				updateCameraX();
				headersDirty = true;
				updateHeaderLayout();
			}
			if (FlxG.keys.pressed.RIGHT)
			{
				panX += 6;
				updateCameraX();
				headersDirty = true;
				updateHeaderLayout();
			}
			if (FlxG.keys.justPressed.DOWN)
			{
				panX = 0;
				updateCameraX();
				headersDirty = true;
				updateHeaderLayout();
			}
		}
		else if (!ctrl)
		{
			if (FlxG.keys.justPressed.A || FlxG.keys.justPressed.LEFT)
			{
				var targetSec = Std.int(Math.max(0, curSec - 1));
				seekTo(CharterUtil.sectionStartTime(song, targetSec));
			}
			if (FlxG.keys.justPressed.D || FlxG.keys.justPressed.RIGHT)
			{
				var targetSec = curSec + 1;
				ensureSection(targetSec);
				seekTo(CharterUtil.sectionStartTime(song, targetSec));
			}
			var stepMs = Conductor.stepCrotchet > 0 ? Conductor.stepCrotchet : 100;
			if (FlxG.keys.pressed.W || FlxG.keys.pressed.UP) seekTo(audio.time - stepMs * FlxG.elapsed * 20);
			if (FlxG.keys.pressed.S || FlxG.keys.pressed.DOWN) seekTo(audio.time + stepMs * FlxG.elapsed * 20);
		}
		
		if (vortex && !ctrl && !CharterSettings.editLocked)
		{
			var keys = [
				 FlxG.keys.justPressed.ONE, FlxG.keys.justPressed.TWO, FlxG.keys.justPressed.THREE, FlxG.keys.justPressed.FOUR,
				FlxG.keys.justPressed.FIVE, FlxG.keys.justPressed.SIX, FlxG.keys.justPressed.SEVEN, FlxG.keys.justPressed.EIGHT
			];
			for (i => hit in keys)
			{
				if (!hit || i >= song.keys * song.lanes) continue;
				var t = CharterUtil.quantizeTime(audio.time, getQuant());
				var nd = colToNoteData(i, song.notes[curSec].mustHitSection);
				var existing:Array<Dynamic> = null;
				for (raw in song.notes[curSec].sectionNotes)
				{
					var arr:Array<Dynamic> = cast raw;
					if (Math.abs(arr[0] - t) < 4 && Std.int(arr[1]) == nd)
					{
						existing = arr;
						break;
					}
				}
				if (existing != null)
				{
					song.notes[curSec].sectionNotes.remove(existing);
					history.push(RemoveNotes([{sec: curSec, data: existing}]));
				}
				else
				{
					var data:Array<Dynamic> = [t, nd, 0, noteTypes[currentType], true];
					song.notes[curSec].sectionNotes.push(data);
					song.notes[curSec].sectionNotes.sort(CharterUtil.sortTime);
					history.push(AddNotes([{sec: curSec, data: data}]));
				}
				rebuildNotes();
			}
		}
	}
	
	function syncUI():Void
	{
		var bpm = CharterUtil.sectionBpm(song, curSec);
		var secStart = CharterUtil.sectionStartTime(song, curSec);
		var relMs = audio != null ? Math.max(0, audio.time - secStart) : 0;
		var stepFloat = (relMs / (60000 / bpm)) * 4;
		var totalStep = curSec * 16 + Math.floor(stepFloat);
		var totalBeat = totalStep / 4;
		ui.sync(song, curSec, totalStep, totalBeat, getQuant(), grid.zoomFactor, playSpeed, history.dirty);
	}
	
	override public function update(elapsed:Float):Void
	{
		pulseTime += elapsed;
		lastAutosaveSec += elapsed;
		if (lastAutosaveSec > 30)
		{
			lastAutosaveSec = 0;
			saveAutosave();
		}
		
		super.update(elapsed);
		
		if (CharterSettings.showMascots && Math.abs(Conductor.songPosition - lastEventCheckTime) > 1)
		{
			lastEventCheckTime = Conductor.songPosition;
			simulateCharEvents(Conductor.songPosition);
		}
		
		var mpUI = FlxG.mouse.getScreenPosition(camUI);
		var charBlocked = false;
		if (CharterSettings.showMascots)
		{
			for (cw in charWindows)
			{
				if (cw.handleMouse(mpUI.x, mpUI.y, FlxG.mouse.justPressed, FlxG.mouse.pressed))
				{
					charBlocked = true;
					break;
				}
			}
		}
		mpUI.put();
		
		var blocked = charBlocked || ui.consumedClick || ui.isPointerBlocking() || headers.consumedClick || headers.isPointerBlocking();
		handleKeys();
		handleMouse(blocked);
		
		if (audio != null && audio.playing)
		{
			forEachVocal(s -> {
				if (s.length > 0 && audio.time >= s.length) return;
				if (!s.playing) s.play(false, audio.time);
				else if (Math.abs(s.time - audio.time) > 60) s.time = audio.time;
			});
			var newSec = CharterUtil.sectionIndexAt(song, audio.time);
			if (newSec != curSec)
			{
				ensureSection(newSec);
				curSec = newSec;
				Conductor.bpm = CharterUtil.sectionBpm(song, curSec);
				reloadVisuals();
			}
			syncPlayhead();
			
			var stepNow = Math.floor(Conductor.getStep(audio.time));
			var beatNow = Math.floor(Conductor.getBeat(audio.time));
			if (beatNow != lastBeat)
			{
				lastBeat = beatNow;
				if (metronomeOn) playSafeSound('Metronome_Tick', CharterSettings.hitsoundVol * 0.7);
				if (CharterSettings.showMascots)
				{
					for (cw in charWindows)
						cw.onBeat(beatNow);
				}
			}
			var playedSound:Array<Bool> = [for (_ in 0...song.lanes) false];
			notes.forEachAlive(n -> {
				if (n.isGhost) return;
				var hitTime = n.strumTime + 1.6;
				if (hitTime <= audio.time && lastConductorPos <= hitTime && n.noteData > -1)
				{
					var fullData = n.noteData + n.lane * song.keys;
					var strum = grid.strumNotes.members[fullData];
					if (strum != null)
					{
						strum.lastNote = n;
						strum.playAnim('confirm', true);
						strum.resetAnim = (n.sustainLength / 1000) + 0.15;
					}
					if (CharterSettings.showMascots && n.lane >= 0 && n.lane < charWindows.length)
					{
						charWindows[n.lane].sing(n.noteData % 4, n.sustainLength, Conductor.stepCrotchet);
					}
					if (n.lane >= 0 && n.lane < playedSound.length && !playedSound[n.lane] && ((bfHitsound && n.mustPress) || (dadHitsound && !n.mustPress)))
					{
						playSafeSound('hitsound', CharterSettings.hitsoundVol);
						playedSound[n.lane] = true;
					}
				}
			});
			lastConductorPos = audio.time;
		}
		
		var curTime = audio != null ? audio.time : 0;
		notes.forEachAlive(n -> n.applyVisual(selectedNotes.contains(n.chartData), pulseTime, n.strumTime < curTime));
		events.forEachAlive(ev -> {
			var sel = ev.isGlobal ? selectedGlobalEvents.contains(ev.chartData) : selectedEvents.contains(ev.chartData);
			ev.applyVisual(sel, pulseTime);
		});
		
		updateHeaderLayout();
		syncUI();
	}
	
	override public function destroy():Void
	{
		if (activeInstance == this) activeInstance = null;
		FlxG.mouse.visible = false;
		pressWorld.put();
		super.destroy();
	}
}
