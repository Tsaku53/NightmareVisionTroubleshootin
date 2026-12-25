package funkin.states.editors.charter;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import flixel.sound.FlxSound;
import flixel.util.FlxColor;

import funkin.audio.SyncedFlxSoundGroup.PlayableSong;
import funkin.backend.Conductor;
import funkin.data.Song;
import funkin.objects.AttachedSprite;
import funkin.objects.note.StrumNote;
import funkin.states.editors.charter.CharterTypes;
import funkin.states.editors.ui.DebugBounds;

import haxe.io.Bytes;

import lime.media.AudioBuffer;

import openfl.geom.Rectangle;

@:access(flixel.sound.FlxSound._sound)
@:access(openfl.media.Sound.__buffer)
class CharterGrid
{
	public static inline var GRID_SIZE:Int = 40;
	public static final ZOOM_LIST:Array<Float> = [0.25, 0.5, 1, 2, 3, 4, 6, 8, 12, 16, 24];
	
	public var curZoom:Int = 2;
	public var zoomFactor(get, never):Float;
	
	function get_zoomFactor():Float return ZOOM_LIST[curZoom];
	
	public var layer:FlxTypedGroup<FlxSprite>;
	public var camHighlight:FlxSprite;
	public var waveform:FlxSprite;
	public var separatorLayer:FlxTypedGroup<FlxSprite>;
	public var playheadShade:FlxSprite;
	public var curGrid:FlxSprite;
	public var prevGrid:FlxSprite;
	public var nextGrid:FlxSprite;
	public var strumLine:FlxSprite;
	public var quantSpr:AttachedSprite;
	public var dummyArrow:FlxSprite;
	public var strumNotes:FlxTypedGroup<StrumNote>;
	public var selectionBox:DebugBounds;
	
	var wavData:Array<Array<Array<Float>>> = [[[], []], [[], []]];
	
	public function new()
	{
		layer = new FlxTypedGroup<FlxSprite>();
		camHighlight = new FlxSprite(0, 0).makeGraphic(1, 1, 0x16FFFFFF, true);
		camHighlight.visible = false;
		
		waveform = new FlxSprite(0, 0);
		waveform.antialiasing = false;
		
		separatorLayer = new FlxTypedGroup<FlxSprite>();
		
		playheadShade = new FlxSprite(0, 0).makeGraphic(1, 1, 0xFF000000, true);
		playheadShade.alpha = 0.42;
		
		strumLine = new FlxSprite(-18, 0).makeGraphic(GRID_SIZE * 8 + 36, 3, FlxColor.WHITE, true);
		
		quantSpr = new AttachedSprite('editors/chart_quant', 'chart_quant');
		quantSpr.animation.addByPrefix('q', 'chart_quant', 0, false);
		quantSpr.animation.play('q', true, false, 0);
		quantSpr.sprTracker = strumLine;
		quantSpr.xAdd = -28;
		quantSpr.yAdd = 8;
		
		dummyArrow = new FlxSprite().makeGraphic(GRID_SIZE, GRID_SIZE, 0x66FFFFFF, true);
		strumNotes = new FlxTypedGroup<StrumNote>();
		
		selectionBox = new DebugBounds();
		selectionBox.negativeSize = true;
		selectionBox.bgAlpha = 0.35;
		selectionBox.color = 0xFF8C72B8;
		selectionBox.kill();
	}
	
	public function rebuild(song:Song, curSec:Int):Void
	{
		layer.forEach(s -> s?.destroy());
		layer.clear();
		separatorLayer.forEach(s -> s?.destroy());
		separatorLayer.clear();
		
		var totalCols = song.keys * song.lanes;
		strumLine.makeGraphic(Std.int(GRID_SIZE * totalCols + 36), 3, 0xFFFFFFFF, true);
		strumLine.x = -18;
		
		var rowsPerBeat = Std.int(4 * zoomFactor);
		if (rowsPerBeat < 1) rowsPerBeat = 1;
		
		var curBeats = CharterUtil.sectionBeats(song, curSec);
		var curRows = curBeats * rowsPerBeat;
		var prevRows = CharterUtil.sectionBeats(song, curSec - 1) * rowsPerBeat;
		var nextRows = CharterUtil.sectionBeats(song, curSec + 1) * rowsPerBeat;
		var mustHit = song.notes[curSec]?.mustHitSection ?? true;
		
		curGrid = layer.add(makeChecker(totalCols, curRows, 0, 255));
		prevGrid = null;
		nextGrid = null;
		
		if (curSec > 0)
		{
			prevGrid = layer.add(makeChecker(totalCols, prevRows, 18, 175));
			prevGrid.y = -prevGrid.height;
		}
		if (curSec < song.notes.length - 1)
		{
			nextGrid = layer.add(makeChecker(totalCols, nextRows, 18, 175));
			nextGrid.y = curGrid.height;
		}
		
		var topY = prevGrid != null ? prevGrid.y : 0;
		var fullH = (prevGrid != null ? prevGrid.height : 0) + curGrid.height + (nextGrid != null ? nextGrid.height : 0);
		
		if (CharterSettings.showCamHighlights)
		{
			var focusLane = mustHit ? (song.lanes > 1 ? 1 : 0) : 0;
			camHighlight.visible = true;
			camHighlight.x = focusLane * song.keys * GRID_SIZE;
			camHighlight.y = curGrid.y;
			camHighlight.scale.set(song.keys * GRID_SIZE, curGrid.height);
			camHighlight.updateHitbox();
		}
		else
		{
			camHighlight.visible = false;
		}
		
		for (i in 0...song.lanes + 1)
		{
			var sep = new FlxSprite().makeGraphic(2, 1, FlxColor.WHITE, true);
			sep.x = i * song.keys * GRID_SIZE - 1;
			sep.y = topY;
			sep.scale.y = fullH;
			sep.updateHitbox();
			sep.alpha = (i == 0 || i == song.lanes) ? 0.72 : 0.85;
			separatorLayer.add(sep);
		}
		
		if (CharterSettings.showBeatsSep)
		{
			for (b in 1...curBeats)
			{
				var beatLine = new FlxSprite().makeGraphic(1, 1, 0x66FFFFFF, true);
				beatLine.x = 0;
				beatLine.y = curGrid.y + (curGrid.height / curBeats) * b;
				beatLine.scale.x = curGrid.width;
				beatLine.updateHitbox();
				separatorLayer.add(beatLine);
			}
		}
		
		if (CharterSettings.showSectionsSep)
		{
			var topLine = new FlxSprite().makeGraphic(1, 3, 0xFFFFFFFF, true);
			topLine.x = 0;
			topLine.y = curGrid.y - 1;
			topLine.scale.x = curGrid.width;
			topLine.updateHitbox();
			separatorLayer.add(topLine);
			
			var botLine = new FlxSprite().makeGraphic(1, 2, 0xAAFFFFFF, true);
			botLine.x = 0;
			botLine.y = curGrid.y + curGrid.height - 1;
			botLine.scale.x = curGrid.width;
			botLine.updateHitbox();
			separatorLayer.add(botLine);
		}
		
		syncPlayheadShade();
	}
	
	public function syncPlayheadShade():Void
	{
		if (curGrid == null) return;
		var topY = prevGrid != null ? prevGrid.y : 0;
		var h = strumLine.y - topY;
		if (h <= 0)
		{
			playheadShade.visible = false;
			return;
		}
		playheadShade.visible = true;
		playheadShade.setPosition(0, topY);
		playheadShade.scale.set(curGrid.width, h);
		playheadShade.updateHitbox();
	}
	
	function makeChecker(cols:Int, rows:Int, dim:Int, alpha:Int):FlxSprite
	{
		var spr = new FlxSprite(0, 0).makeGraphic(cols, rows, FlxColor.WHITE, true);
		spr.antialiasing = false;
		spr.setGraphicSize(cols * GRID_SIZE, rows * GRID_SIZE);
		spr.updateHitbox();
		
		var pal = CharterSettings.gridColors();
		var bm = spr.graphic.bitmap;
		
		for (y in 0...bm.height)
		{
			for (x in 0...bm.width)
			{
				var src = ((x + y) % 2 == 0) ? pal.light : pal.dark;
				var r = Std.int(FlxMath.bound(src.red - dim, 0, 255));
				var g = Std.int(FlxMath.bound(src.green - dim, 0, 255));
				var b = Std.int(FlxMath.bound(src.blue - dim, 0, 255));
				bm.setPixel32(x, y, FlxColor.fromRGB(r, g, b, alpha));
			}
		}
		return spr;
	}
	
	public function reloadStrums(song:Song):Void
	{
		strumNotes.clear();
		for (i in 0...(song.keys * song.lanes))
		{
			var note = new StrumNote(0, 0, 0, i % song.keys);
			note.setPosition(GRID_SIZE * i, strumLine.y);
			note.setGraphicSize(GRID_SIZE, GRID_SIZE);
			note.playAnim('static', true);
			note.scrollFactor.set(1, 1);
			note.updateHitbox();
			note.alpha = 0;
			strumNotes.add(note);
		}
	}
	
	public function refreshWaveform(song:Song, curSec:Int, audio:PlayableSong, instOn:Bool, playerOn:Bool, oppOn:Bool):Void
	{
		#if desktop
		var w = Std.int(GRID_SIZE * song.keys * song.lanes);
		var h = Std.int(Math.max(1, curGrid.height));
		waveform.makeGraphic(w, h, 0x00000000, true);
		waveform.x = 0;
		waveform.y = curGrid.y;
		waveform.pixels.fillRect(new Rectangle(0, 0, w, h), 0);
		
		var activeCount = (instOn ? 1 : 0) + (playerOn ? 1 : 0) + (oppOn ? 1 : 0);
		if (activeCount == 0) return;
		
		var st = CharterUtil.sectionStartTime(song, curSec);
		var et = st + CharterUtil.sectionDuration(song, curSec);
		var slotW = w / activeCount;
		var slot = 0;
		
		if (instOn && audio.inst != null)
		{
			drawTrack(audio.inst, slot * slotW, slotW, st, et, 0xBB7A8A9C);
			slot++;
		}
		if (playerOn && audio.playerVocals != null)
		{
			var basic = audio.playerVocals.getFirstAlive();
			if (basic is FlxSound) drawTrack(cast basic, slot * slotW, slotW, st, et, 0xCC00E5D4);
			slot++;
		}
		if (oppOn && audio.opponentVocals != null)
		{
			var basic = audio.opponentVocals.getFirstAlive();
			if (basic is FlxSound) drawTrack(cast basic, slot * slotW, slotW, st, et, 0xCCFF4D88);
		}
		waveform.dirty = true;
		#end
	}
	
	function drawTrack(sound:FlxSound, fromX:Float, width:Float, st:Float, et:Float, col:FlxColor):Void
	{
		var buffer = sound?._sound?.__buffer;
		if (buffer == null || buffer.data == null) return;
		
		wavData[0][0].resize(0);
		wavData[0][1].resize(0);
		wavData[1][0].resize(0);
		wavData[1][1].resize(0);
		
		var bytes = buffer.data.toBytes();
		var rowH = CharterSettings.lowDetailWave ? 2 : 1;
		var steps = Std.int(Math.max(1, waveform.height / rowH));
		extractWave(buffer, bytes, st, et, steps);
		
		var center = fromX + width * 0.5;
		var len = wavData[0][0].length;
		for (i in 0...len)
		{
			var l = (wavData[0][0][i] + wavData[0][1][i]) * 0.5;
			var r = (wavData[1][0][i] + wavData[1][1][i]) * 0.5;
			var amp = Math.min(1, (l + r) * 0.9);
			var barW = amp * width * 0.92;
			if (barW < 1) continue;
			var drawCol = CharterSettings.rainbowWave ? FlxColor.fromHSB((i / Math.max(1, len)) * 360, 0.85, 1, 0.85) : col;
			waveform.pixels.fillRect(new Rectangle(center - barW * 0.5, i * rowH, barW, rowH), drawCol);
		}
	}
	
	function extractWave(buffer:AudioBuffer, bytes:Bytes, time:Float, endTime:Float, steps:Int):Void
	{
		#if (lime_cffi && !macro)
		var khz = buffer.sampleRate / 1000;
		var channels = buffer.channels;
		var startIdx = Std.int(Math.max(0, time * khz));
		var totalSamples = Math.max(1, (endTime - time) * khz);
		var perRow = Math.max(1, totalSamples / steps);
		var stride = channels * 2;
		var maxSample = Std.int(bytes.length / stride);
		var div = CharterSettings.lowDetailWave ? 16 : 64;
		
		for (row in 0...steps)
		{
			var rowStart = startIdx + Std.int(row * perRow);
			var rowEnd = startIdx + Std.int((row + 1) * perRow);
			if (rowEnd > maxSample) rowEnd = maxSample;
			
			var lmin = 0.0;
			var lmax = 0.0;
			var rmin = 0.0;
			var rmax = 0.0;
			var step = Std.int(Math.max(1, (rowEnd - rowStart) / div));
			var idx = rowStart;
			
			while (idx < rowEnd)
			{
				var pos = idx * stride;
				if (pos + 2 <= bytes.length)
				{
					var v = bytes.getUInt16(pos);
					if (v > 32767) v -= 65536;
					var s = v / 32768;
					if (s > lmax) lmax = s;
					if (s < lmin) lmin = s;
				}
				if (channels >= 2 && pos + 4 <= bytes.length)
				{
					var v = bytes.getUInt16(pos + 2);
					if (v > 32767) v -= 65536;
					var s = v / 32768;
					if (s > rmax) rmax = s;
					if (s < rmin) rmin = s;
				}
				else
				{
					rmin = lmin;
					rmax = lmax;
				}
				idx += step;
			}
			wavData[0][0].push(Math.abs(lmin));
			wavData[0][1].push(lmax);
			wavData[1][0].push(Math.abs(rmin));
			wavData[1][1].push(rmax);
		}
		#end
	}
	
	public function getYFromTime(song:Song, curSec:Int, time:Float):Float
	{
		var st = CharterUtil.sectionStartTime(song, curSec);
		var dur = CharterUtil.sectionDuration(song, curSec);
		if (dur <= 0) return curGrid.y;
		return curGrid.y + ((time - st) / dur) * curGrid.height;
	}
	
	public function getTimeFromY(song:Song, curSec:Int, yPos:Float):Float
	{
		var st = CharterUtil.sectionStartTime(song, curSec);
		var dur = CharterUtil.sectionDuration(song, curSec);
		if (curGrid.height <= 0) return st;
		return st + ((yPos - curGrid.y) / curGrid.height) * dur;
	}
	
	public function sustainHeight(sustainLength:Float):Int
	{
		var stepMs = Conductor.stepCrotchet;
		if (stepMs <= 0) stepMs = 100;
		var h = Math.floor(FlxMath.remapToRange(sustainLength, 0, stepMs * 16, 0, GRID_SIZE * 16 * zoomFactor) + GRID_SIZE * zoomFactor - GRID_SIZE * 0.5);
		var minH = Std.int((GRID_SIZE * zoomFactor) * 0.5 + GRID_SIZE * 0.5);
		if (h < minH) h = minH;
		return h < 1 ? 1 : h;
	}
	
	public function inNoteBounds(mx:Float, my:Float):Bool
	{
		return curGrid != null && mx >= curGrid.x && mx < curGrid.x + curGrid.width && my >= curGrid.y && my < curGrid.y + curGrid.height;
	}
	
	public function columnAt(mx:Float):Int
	{
		if (curGrid == null) return -99;
		if (mx >= curGrid.x && mx < curGrid.x + curGrid.width)
		{
			return Math.floor((mx - curGrid.x) / GRID_SIZE);
		}
		if (mx >= curGrid.x - 120 && mx < curGrid.x) return -1;
		if (mx >= curGrid.x + curGrid.width && mx < curGrid.x + curGrid.width + 120) return -2;
		return -99;
	}
	
	public function snappedY(my:Float, quant:Int, freeSnap:Bool):Float
	{
		if (freeSnap || curGrid == null) return my;
		var stepPx = (GRID_SIZE * zoomFactor) / (quant / 16);
		return Math.floor((my - curGrid.y) / stepPx) * stepPx + curGrid.y;
	}
	
	public function updateDummy(mx:Float, my:Float, quant:Int, freeSnap:Bool):Void
	{
		if (!inNoteBounds(mx, my))
		{
			dummyArrow.visible = false;
			return;
		}
		dummyArrow.visible = true;
		dummyArrow.x = Math.floor((mx - curGrid.x) / GRID_SIZE) * GRID_SIZE + curGrid.x;
		dummyArrow.y = snappedY(my, quant, freeSnap);
	}
	
	public function destroy():Void
	{
		layer.forEach(s -> s?.destroy());
		separatorLayer.forEach(s -> s?.destroy());
		strumNotes.forEach(s -> s?.destroy());
		camHighlight.destroy();
		waveform.destroy();
		playheadShade.destroy();
		strumLine.destroy();
		quantSpr.destroy();
		dummyArrow.destroy();
		selectionBox.destroy();
	}
}
