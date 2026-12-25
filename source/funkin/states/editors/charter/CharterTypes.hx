package funkin.states.editors.charter;

import flixel.util.FlxColor;
import flixel.util.FlxSort;

import funkin.backend.Conductor;
import funkin.data.Song;
import funkin.scripts.FunkinScript;

import haxe.io.Path;

#if sys
import sys.io.File;
#end

using StringTools;

enum abstract CharterAction(Int)
{
	var NONE = 0;
	var BOX_SELECT = 1;
	var NOTE_DRAG = 2;
	var SUSTAIN_DRAG = 3;
	var DELETE_DRAG = 4;
}

typedef NoteEntry =
{
	var sec:Int;
	var data:Array<Dynamic>;
}

typedef SustainEdit =
{
	var note:Array<Dynamic>;
	var oldLen:Float;
	var newLen:Float;
}

typedef NoteMoveEdit =
{
	var note:Array<Dynamic>;
	var oldSec:Int;
	var newSec:Int;
	var oldTime:Float;
	var newTime:Float;
	var oldData:Int;
	var newData:Int;
}

typedef EventMoveEdit =
{
	var event:Array<Dynamic>;
	var oldTime:Float;
	var newTime:Float;
}

typedef TypeEdit =
{
	var note:Array<Dynamic>;
	var oldType:Dynamic;
	var newType:Dynamic;
}

typedef EventContentEdit =
{
	var event:Array<Dynamic>;
	var oldList:Array<Array<Dynamic>>;
	var newList:Array<Array<Dynamic>>;
}

enum CharterChange
{
	AddNotes(entries:Array<NoteEntry>);
	RemoveNotes(entries:Array<NoteEntry>);
	AddEvents(events:Array<Array<Dynamic>>);
	RemoveEvents(events:Array<Array<Dynamic>>);
	AddGlobalEvents(events:Array<Array<Dynamic>>);
	RemoveGlobalEvents(events:Array<Array<Dynamic>>);
	MoveNotes(moves:Array<NoteMoveEdit>);
	MoveEvents(moves:Array<EventMoveEdit>);
	EditSustains(edits:Array<SustainEdit>);
	EditTypes(edits:Array<TypeEdit>);
	EditEventContent(edit:EventContentEdit);
	Bundle(changes:Array<CharterChange>);
}

enum ClipboardItem
{
	CNote(relTime:Float, laneData:Int, sustain:Float, noteType:Dynamic, alreadyShifted:Bool);
	CEvent(relTime:Float, list:Array<Array<Dynamic>>, isGlobal:Bool);
}

typedef CharterLaneConfig =
{
	var type:String;
	var stagePos:String;
	var scale:Float;
	var spacing:Float;
	var hudX:Float;
	var hudY:Float;
	var visible:Bool;
	var usesChartSpeed:Bool;
	var scrollSpeed:Float;
	var vocalSuffix:String;
}

class CharterSettings
{
	public static var laneConfigs:Map<Int, CharterLaneConfig> = new Map();

	public static function defaultLaneConfig(laneIdx:Int):CharterLaneConfig
	{
		return switch (laneIdx)
		{
			case 0:
				{
					type: 'OPPONENT',
					stagePos: 'DAD',
					scale: 1,
					spacing: 1,
					hudX: 0.25,
					hudY: 50,
					visible: true,
					usesChartSpeed: true,
					scrollSpeed: 1,
					vocalSuffix: 'auto'
				};
			case 1:
				{
					type: 'PLAYER',
					stagePos: 'BF',
					scale: 1,
					spacing: 1,
					hudX: 0.75,
					hudY: 50,
					visible: true,
					usesChartSpeed: true,
					scrollSpeed: 1,
					vocalSuffix: 'auto'
				};
			default:
				{
					type: 'ADDITIONAL',
					stagePos: 'GIRLFRIEND',
					scale: 1,
					spacing: 1,
					hudX: 0.5,
					hudY: 50,
					visible: true,
					usesChartSpeed: true,
					scrollSpeed: 1,
					vocalSuffix: 'auto'
				};
		};
	}

	public static function getLaneConfig(laneIdx:Int):CharterLaneConfig
	{
		if (!laneConfigs.exists(laneIdx))
		{
			laneConfigs.set(laneIdx, defaultLaneConfig(laneIdx));
		}
		return laneConfigs.get(laneIdx);
	}

	public static function resetLaneConfigs():Void
	{
		laneConfigs.clear();
	}
	public static var gridTheme:Int = 0;
	public static var showSectionsSep:Bool = true;
	public static var showBeatsSep:Bool = true;
	public static var showCamHighlights:Bool = true;
	public static var rainbowWave:Bool = false;
	public static var lowDetailWave:Bool = false;
	public static var showMascots:Bool = true;
	public static var editLocked:Bool = false;
	public static var instVol:Float = 1;
	public static var playerVol:Float = 1;
	public static var oppVol:Float = 1;
	public static var hitsoundVol:Float = 1;
	
	public static final themeNames:Array<String> = [
		'Codename Dark',
		'Classic Light',
		'Neutral Slate',
		'ClientPrefs'
	];
	
	public static function gridColors():{light:FlxColor, dark:FlxColor}
	{
		return switch (gridTheme)
		{
			case 1: {light: 0xFFE6E6E6, dark: 0xFFCFCFCF};
			case 2: {light: 0xFF474C59, dark: 0xFF353944};
			case 3: {light: ClientPrefs.editorBoxColors[0], dark: ClientPrefs.editorBoxColors[1]};
			default: {light: 0xFF383838, dark: 0xFF242424};
		};
	}
	
	public static function themeName():String
	{
		return themeNames[gridTheme % themeNames.length];
	}
}

class CharterHistory
{
	public var undoList:Array<CharterChange> = [];
	public var redoList:Array<CharterChange> = [];
	public var maxSteps:Int = 100;
	
	var savedLen:Int = 0;
	var savedBroken:Bool = false;
	
	public var dirty(get, never):Bool;
	
	function get_dirty():Bool
	{
		return savedBroken || undoList.length != savedLen;
	}
	
	public function new() {}
	
	public function push(change:CharterChange):Void
	{
		if (undoList.length < savedLen) savedBroken = true;
		undoList.push(change);
		if (undoList.length > maxSteps)
		{
			undoList.shift();
			savedLen--;
			if (savedLen < 0) savedBroken = true;
		}
		redoList.resize(0);
	}
	
	public function popUndo():Null<CharterChange>
	{
		if (undoList.length == 0) return null;
		var change = undoList.pop();
		redoList.push(change);
		return change;
	}
	
	public function popRedo():Null<CharterChange>
	{
		if (redoList.length == 0) return null;
		var change = redoList.pop();
		undoList.push(change);
		return change;
	}
	
	public function markSaved():Void
	{
		savedLen = undoList.length;
		savedBroken = false;
	}
	
	public function clear():Void
	{
		undoList.resize(0);
		redoList.resize(0);
		savedLen = 0;
		savedBroken = false;
	}
}

class CharterDefaults
{
	public static final baseNoteTypes:Array<String> = [
		'',
		'Alt Animation',
		'Hey!',
		'Hurt Note',
		'GF Sing',
		'No Animation',
		'Ghost Note',
		#if debug 'Test Owner Note' #end
	];
	
	public static function baseEvents():Array<Array<String>>
	{
		return [
			['', 'Nothing.'],
			['Hey!', 'Plays Hey! anim.\nV1: BF, GF, or blank (both).\nV2: Duration (default 0.6s).'],
			['Set GF Speed', 'GF head bop speed.\nV1: Integer divisor (1, 2, 4...).'],
			['Add Camera Zoom', 'Adds camera bump.\nV1: Game zoom (0.015).\nV2: HUD zoom (0.03).'],
			['Play Animation', 'Plays character anim.\nV1: Anim name.\nV2: Dad, BF, GF.'],
			['Camera Follow Pos', 'Locks camera.\nV1: X, V2: Y.\nLeave blank to unlock.'],
			['Alt Idle Animation', 'Adds idle suffix.\nV1: Character.\nV2: Suffix (e.g. -alt).'],
			['Screen Shake', 'V1: Cam (dur, int).\nV2: HUD (dur, int).'],
			['Change Character', 'V1: Dad, BF, GF.\nV2: Character name.'],
			['Change Noteskin', 'V1: Noteskin json.\nV2: Strum ID (0=player, 1=opp).'],
			['Change Scroll Speed', 'V1: Multiplier.\nV2: Duration in seconds.'],
			['Set Property', 'V1: Variable name.\nV2: New value.'],
			['HUD Fade', 'V1: Alpha.\nV2: Duration.'],
			['Camera Fade', 'V1: Alpha.\nV2: Duration.'],
			['Camera Flash', 'V1: Color, Alpha.\nV2: Duration.'],
			['Camera Zoom', 'V1: Zoom mult.\nV2: dur, ease.'],
			['Camera Zoom Chain', 'V1: cam, hud, shake1, shake2.\nV2: count, spacing.'],
			['Screen Shake Chain', 'V1: intCam, intHud.\nV2: count per beat.'],
			['Set Cam Zoom', 'V1: Zoom value.'],
			['Set Cam Pos', 'V1: X, V2: Y.'],
			['Mult SV', 'V1: Scroll velocity mult.'],
			['Constant SV', 'V1: Constant scroll velocity.']
		];
	}
	
	public static function loadNoteTypes(nameToId:Map<String, Null<Int>>, idToName:Map<Int, String>):Array<String>
	{
		nameToId.clear();
		idToName.clear();
		var out:Array<String> = [];
		var idx:Int = 0;
		
		for (t in baseNoteTypes)
		{
			out.push(t);
			nameToId.set(t, idx);
			idToName.set(idx, t);
			idx++;
		}
		
		var dirs:Array<String> = [Paths.getPath('data/notetypes/'), Paths.getPath('notetypes/')];
		#if MODS_ALLOWED
		dirs.push(Paths.mods('data/notetypes/'));
		dirs.push(Paths.mods(Mods.currentModDirectory + '/data/notetypes/'));
		dirs.push(Paths.mods('notetypes/'));
		dirs.push(Paths.mods(Mods.currentModDirectory + '/notetypes/'));
		for (mod in Mods.globalMods)
		{
			dirs.push(Paths.mods(mod + '/data/notetypes/'));
			dirs.push(Paths.mods(mod + '/notetypes/'));
		}
		#end
		
		for (dir in dirs)
		{
			if (!FunkinAssets.exists(dir)) continue;
			for (file in FunkinAssets.readDirectory(dir))
			{
				var full = Path.join([dir, file]);
				if (FunkinAssets.isDirectory(full)) continue;
				for (ext in FunkinScript.H_EXTS)
				{
					if (!file.endsWith(ext)) continue;
					var clean = file.substr(0, file.length - ext.length - 1);
					if (nameToId.exists(clean)) continue;
					out.push(clean);
					nameToId.set(clean, idx);
					idToName.set(idx, clean);
					idx++;
				}
			}
		}
		
		return out;
	}
	
	public static function loadEvents():Array<Array<String>>
	{
		var events = baseEvents();
		#if MODS_ALLOWED
		var seen:Map<String, Bool> = new Map();
		for (ev in events)
			seen.set(ev[0], true);
			
		var dirs:Array<String> = [
			Paths.mods('data/events/'),
			Paths.mods(Mods.currentModDirectory + '/data/events/'),
			Paths.mods('events/'),
			Paths.mods(Mods.currentModDirectory + '/events/')
		];
		for (mod in Mods.globalMods)
		{
			dirs.push(Paths.mods(mod + '/data/events/'));
			dirs.push(Paths.mods(mod + '/events/'));
		}
		
		var exts = ['.txt', '.hx', '.hxs', '.hscript'];
		for (dir in dirs)
		{
			if (!FunkinAssets.exists(dir)) continue;
			for (file in FunkinAssets.readDirectory(dir))
			{
				var full = Path.join([dir, file]);
				if (FunkinAssets.isDirectory(full) || file == 'readme.txt') continue;
				for (ext in exts)
				{
					if (!file.endsWith(ext)) continue;
					var name = file.substr(0, file.length - ext.length);
					if (seen.exists(name)) break;
					seen.set(name, true);
					var desc = 'Scripted event';
					#if sys
					if (ext == '.txt') desc = File.getContent(full);
					#end
					events.push([name, desc]);
					break;
				}
			}
		}
		#end
		return events;
	}
	
	public static function collectCharacters():Array<String>
	{
		var list:Array<String> = [];
		var seen:Map<String, Bool> = new Map();
		
		if (FunkinAssets.exists(Paths.txt('characterList')))
		{
			for (c in CoolUtil.coolTextFile(Paths.txt('characterList')))
			{
				var clean = c.trim();
				if (clean.length > 0 && !seen.exists(clean))
				{
					seen.set(clean, true);
					list.push(clean);
				}
			}
		}
		
		var dirs:Array<String> = [
			Paths.getCorePath('data/characters/'),
			Paths.getCorePath('characters/')
		];
		#if MODS_ALLOWED
		dirs.push(Paths.mods('data/characters/'));
		dirs.push(Paths.mods(Mods.currentModDirectory + '/data/characters/'));
		dirs.push(Paths.mods('characters/'));
		dirs.push(Paths.mods(Mods.currentModDirectory + '/characters/'));
		for (mod in Mods.globalMods)
		{
			dirs.push(Paths.mods(mod + '/data/characters/'));
			dirs.push(Paths.mods(mod + '/characters/'));
		}
		#end
		
		for (dir in dirs)
		{
			if (!FunkinAssets.exists(dir)) continue;
			for (file in FunkinAssets.readDirectory(dir))
			{
				var full = Path.join([dir, file]);
				if (FunkinAssets.isDirectory(full)) continue;
				if (!file.endsWith('.json') && !file.endsWith('.xml')) continue;
				var trimLen = file.endsWith('.xml') ? 4 : 5;
				var name = file.substr(0, file.length - trimLen);
				if (name.endsWith('-dead') || seen.exists(name)) continue;
				seen.set(name, true);
				list.push(name);
			}
		}
		
		if (list.length == 0) list = ['bf', 'dad', 'gf'];
		return list;
	}
	
	public static function collectStages():Array<String>
	{
		var list:Array<String> = [];
		var seen:Map<String, Bool> = new Map();
		
		if (FunkinAssets.exists(Paths.txt('stageList')))
		{
			for (s in CoolUtil.coolTextFile(Paths.txt('stageList')))
			{
				var clean = s.trim();
				if (clean.length > 0 && !seen.exists(clean))
				{
					seen.set(clean, true);
					list.push(clean);
				}
			}
		}
		
		var dirs:Array<String> = [
			Paths.getCorePath('data/stages/'),
			Paths.getCorePath('stages/')
		];
		#if MODS_ALLOWED
		dirs.push(Paths.mods('data/stages/'));
		dirs.push(Paths.mods(Mods.currentModDirectory + '/data/stages/'));
		dirs.push(Paths.mods('stages/'));
		dirs.push(Paths.mods(Mods.currentModDirectory + '/stages/'));
		for (mod in Mods.globalMods)
		{
			dirs.push(Paths.mods(mod + '/data/stages/'));
			dirs.push(Paths.mods(mod + '/stages/'));
		}
		#end
		
		for (dir in dirs)
		{
			if (!FunkinAssets.exists(dir)) continue;
			for (file in FunkinAssets.readDirectory(dir))
			{
				if (!file.contains('.'))
				{
					if (!seen.exists(file))
					{
						seen.set(file, true);
						list.push(file);
					}
				}
				else if (file.endsWith('.json'))
				{
					var name = file.substr(0, file.length - 5);
					if (!seen.exists(name))
					{
						seen.set(name, true);
						list.push(name);
					}
				}
			}
		}
		
		if (list.length == 0) list.push('stage');
		return list;
	}
}

class CharterUtil
{
	public static function normalizeSongLanes(song:Song):Void
	{
		if (song == null || song.notes == null) return;
		final keys:Int = song.keys > 0 ? song.keys : 4;
		for (sec in song.notes)
		{
			if (sec == null || sec.sectionNotes == null) continue;
			final mhField:Dynamic = Reflect.field(sec, 'mustHitSection');
			final mustHit:Bool = mhField == null ? true : cast mhField;
			for (raw in sec.sectionNotes)
			{
				final arr:Array<Dynamic> = cast raw;
				if (arr == null || arr.length < 3) continue;
				final rawData:Int = Std.int(arr[1]);
				if (rawData < 0) continue;
				final shifted:Bool = arr.length > 4 && arr[4] == true;
				if (!shifted)
				{
					var fixedData:Int = rawData;
					if (!mustHit)
					{
						if (rawData < keys) fixedData = rawData + keys;
						else if (rawData < keys * 2) fixedData = rawData - keys;
					}
					arr[1] = fixedData;
					if (arr.length <= 3 || arr[3] == null) arr[3] = '';
					arr[4] = true;
				}
			}
		}
	}

	public static function copyNote(n:Array<Dynamic>):Array<Dynamic>
	{
		var shifted:Bool = (n.length > 4 && n[4] != null) ? n[4] : true;
		var nType:Dynamic = n.length > 3 ? n[3] : '';
		return [n[0], n[1], n[2], nType, shifted];
	}
	
	public static function copyEventList(list:Array<Dynamic>):Array<Array<Dynamic>>
	{
		var out:Array<Array<Dynamic>> = [];
		for (item in list)
		{
			var arr:Array<Dynamic> = cast item;
			out.push([arr[0], arr[1], arr[2]]);
		}
		return out;
	}
	
	public static function copyEvent(e:Array<Dynamic>):Array<Dynamic>
	{
		return [e[0], copyEventList(e[1])];
	}
	
	public static function sortTime(a:Array<Dynamic>, b:Array<Dynamic>):Int
	{
		return FlxSort.byValues(FlxSort.ASCENDING, a[0], b[0]);
	}
	
	public static function formatTime(ms:Float):String
	{
		var clamped = Math.max(0, ms);
		var totalSec = Std.int(clamped / 1000);
		var mins = Std.int(totalSec / 60);
		var secs = totalSec % 60;
		return '$mins:' + (secs < 10 ? '0' : '') + '$secs';
	}
	
	public static function formatTimeMs(ms:Float):String
	{
		var clamped = Std.int(Math.max(0, ms));
		var millis = clamped % 1000;
		var totalSec = Std.int(clamped / 1000);
		var secs = totalSec % 60;
		var mins = Std.int(totalSec / 60);
		var mStr = mins < 10 ? '0$mins' : '$mins';
		var sStr = secs < 10 ? '0$secs' : '$secs';
		var msStr = millis < 10 ? '00$millis' : (millis < 100 ? '0$millis' : '$millis');
		return '$mStr:$sStr.$msStr';
	}
	
	public static function sectionBeats(song:Song, sec:Int):Int
	{
		if (song == null || sec < 0 || sec >= song.notes.length) return 4;
		var beats:Null<Int> = song.notes[sec].sectionBeats;
		return (beats == null || beats < 1) ? 4 : beats;
	}
	
	public static function sectionBpm(song:Song, sec:Int):Float
	{
		var bpm:Float = song.bpm;
		if (sec < 0) return bpm;
		var limit = sec < song.notes.length ? sec : song.notes.length - 1;
		for (i in 0...limit + 1)
		{
			if (song.notes[i] != null && song.notes[i].changeBPM && song.notes[i].bpm > 0)
			{
				bpm = song.notes[i].bpm;
			}
		}
		return bpm;
	}
	
	public static function sectionDuration(song:Song, sec:Int):Float
	{
		return sectionBeats(song, sec) * (60000 / sectionBpm(song, sec));
	}
	
	public static function sectionStartTime(song:Song, sec:Int):Float
	{
		var bpm:Float = song.bpm;
		var pos:Float = 0;
		for (i in 0...sec)
		{
			var s = song.notes[i];
			if (s != null && s.changeBPM && s.bpm > 0) bpm = s.bpm;
			pos += sectionBeats(song, i) * (60000 / bpm);
		}
		return pos;
	}
	
	public static function sectionIndexAt(song:Song, time:Float):Int
	{
		if (time <= 0) return 0;
		var bpm:Float = song.bpm;
		var pos:Float = 0;
		var i:Int = 0;
		while (i < 9999)
		{
			var s = song.notes[i];
			if (s != null && s.changeBPM && s.bpm > 0) bpm = s.bpm;
			pos += sectionBeats(song, i) * (60000 / bpm);
			if (pos > time) return i;
			i++;
		}
		return 0;
	}
	
	public static function quantizeTime(time:Float, quant:Int):Float
	{
		var stepBeat = 1 / (quant / 4);
		return Conductor.beatToSeconds(MathUtil.quantize(Conductor.getBeat(time), stepBeat));
	}
	
	public static function eventSummary(list:Array<Dynamic>):String
	{
		var parts:Array<String> = [];
		for (item in list)
		{
			var arr:Array<Dynamic> = cast item;
			var name = Std.string(arr[0]);
			parts.push(name.length > 0 ? name : 'Empty');
		}
		return parts.join(', ');
	}
}
