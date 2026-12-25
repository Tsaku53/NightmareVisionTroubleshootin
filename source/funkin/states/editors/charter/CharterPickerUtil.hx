package funkin.states.editors.charter;

import funkin.states.editors.charter.CharterTypes.CharterSettings;
import funkin.states.editors.charter.CharterTypes.CharterUtil;

import haxe.Json;
import haxe.io.Path;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

using StringTools;

class CharterPickerUtil
{
	// to be sure if we use erect nightmare idk
	static final DIFF_ORDER:Array<String> = ['easy', 'normal', 'hard', 'erect', 'nightmare'];
	
	public static function getContentRoot():String
	{
		#if sys
		var bases = ['.'];
		try
		{
			var exeDir = Path.directory(Sys.programPath());
			if (exeDir != null && exeDir.length > 0) bases.push(exeDir);
		}
		catch (_:Dynamic) {}
		
		for (base in bases)
		{
			for (dir in ['$base/content', '$base/assets/content', '$base/mods'])
			{
				if (FileSystem.exists(dir) && FileSystem.isDirectory(dir)) return dir;
			}
		}
		#end
		return 'content';
	}
	
	public static function scanMods(fallback:String = 'NMV-Base-Game'):Array<String>
	{
		var mods:Array<String> = [];
		#if sys
		var root = getContentRoot();
		if (FileSystem.exists(root) && FileSystem.isDirectory(root))
		{
			for (entry in FileSystem.readDirectory(root))
			{
				var songsPath = '$root/$entry/songs';
				if (FileSystem.isDirectory('$root/$entry') && FileSystem.exists(songsPath) && FileSystem.isDirectory(songsPath))
				{
					mods.push(entry);
				}
			}
		}
		#end
		
		mods.sort((a, b) -> Reflect.compare(a.toLowerCase(), b.toLowerCase()));
		if (mods.length == 0) mods.push(fallback);
		return mods;
	}
	
	public static function scanSongs(modName:String):Array<String>
	{
		var songs:Array<String> = [];
		#if sys
		var songsDir = '${getContentRoot()}/$modName/songs';
		if (FileSystem.exists(songsDir) && FileSystem.isDirectory(songsDir))
		{
			for (s in FileSystem.readDirectory(songsDir))
			{
				var dataDir = '$songsDir/$s/data';
				if (FileSystem.isDirectory('$songsDir/$s') && FileSystem.exists(dataDir) && FileSystem.isDirectory(dataDir))
				{
					songs.push(s);
				}
			}
		}
		#end
		songs.sort((a, b) -> Reflect.compare(a.toLowerCase(), b.toLowerCase()));
		return songs;
	}
	
	public static function scanDiffs(modName:String, songName:String):Array<String>
	{
		var diffs:Array<String> = [];
		if (songName == '') return diffs;
		
		#if sys
		var dataDir = '${getContentRoot()}/$modName/songs/$songName/data';
		if (FileSystem.exists(dataDir) && FileSystem.isDirectory(dataDir))
		{
			for (f in FileSystem.readDirectory(dataDir))
			{
				if (!f.endsWith('.json')) continue;
				var base = f.substr(0, f.length - 5);
				if (base == 'meta' || base == 'events') continue;
				diffs.push(base);
			}
		}
		#end
		
		if (diffs.length == 0) diffs.push('normal');
		
		diffs.sort((a, b) -> {
			var ia = DIFF_ORDER.indexOf(a.toLowerCase());
			var ib = DIFF_ORDER.indexOf(b.toLowerCase());
			if (ia >= 0 && ib >= 0) return ia - ib;
			if (ia >= 0) return -1;
			if (ib >= 0) return 1;
			return Reflect.compare(a.toLowerCase(), b.toLowerCase());
		});
		
		return diffs;
	}
	
	public static inline function wrapIndex(val:Int, len:Int):Int
	{
		if (len <= 0) return 0;
		var m = val % len;
		return m < 0 ? m + len : m;
	}
	
	public static function loadIntoCharter(modName:String, songName:String, diff:String):Void
	{
		var baseSongDir = '${getContentRoot()}/$modName/songs/$songName';
		
		#if sys
		var jsonPath = '$baseSongDir/data/$diff.json';
		var metaPath = '$baseSongDir/data/meta.json';
		
		var parsed:Dynamic = FileSystem.exists(jsonPath) ? Json.parse(File.getContent(jsonPath)) : null;
		var meta:Dynamic = FileSystem.exists(metaPath) ? Json.parse(File.getContent(metaPath)) : null;
		
		var isWrapped:Bool = (parsed != null && parsed.song != null);
		var songData:Dynamic = isWrapped ? parsed.song : parsed;
		
		if (songData == null)
		{
			songData =
				{
					song: songName,
					trackSwap: false,
					notes: [],
					events: [],
					bpm: (meta != null && meta.bpm != null) ? meta.bpm : 150,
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
		else
		{
			songData.song = songName;
			if (songData.notes == null) songData.notes = [];
			if (songData.events == null) songData.events = [];
			if (songData.keys == null || songData.keys < 1) songData.keys = 4;
			if (songData.lanes == null || songData.lanes < 1) songData.lanes = 2;
			if (songData.arrowSkins == null || songData.arrowSkins.length == 0) songData.arrowSkins = ['default', 'default'];
			if (Reflect.field(songData, 'trackSwap') == null) Reflect.setField(songData, 'trackSwap', false);
			
			if (songData.needsVoices == null)
			{
				songData.needsVoices = (meta != null && meta.needsVoices != null) ? meta.needsVoices : true;
			}
			if (meta != null && meta.bpm != null && (songData.bpm == null || songData.bpm <= 0))
			{
				songData.bpm = meta.bpm;
			}
		}
		
		CharterSettings.resetLaneConfigs();
		CharterUtil.normalizeSongLanes(cast songData);
		
		CharterState.song = songData;
		CharterState.curSec = 0;
		CharterState.activeModDir = modName;
		CharterState.activeDifficulty = diff;
		CharterState.audioBaseDir = '$baseSongDir/audio';
		CharterState.currentChartPath = jsonPath;
		CharterState.currentEventsPath = '$baseSongDir/data/events.json';
		CharterState.wrapSongJson = (parsed == null) ? true : isWrapped;
		#end
	}
}
