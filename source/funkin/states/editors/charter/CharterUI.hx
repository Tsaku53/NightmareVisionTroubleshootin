package funkin.states.editors.charter;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.util.FlxColor;

import funkin.data.Song;
import funkin.states.editors.charter.CharterTypes;

import openfl.geom.Rectangle;

class CharterUIHelper
{
	public static function drawPanel(spr:FlxSprite, w:Int, h:Int, fill:FlxColor):Void
	{
		spr.makeGraphic(w, h, 0xFF151515, true);
		var px = spr.pixels;
		if (w > 2 && h > 2) px.fillRect(new Rectangle(1, 1, w - 2, h - 2), fill);
		spr.dirty = true;
	}
	
	public static function drawBevelOverlay(spr:FlxSprite, w:Int, h:Int):Void
	{
		spr.makeGraphic(w, h, 0x00000000, true);
		var px = spr.pixels;
		px.fillRect(new Rectangle(0, 0, w, 1), 0xFF181818);
		px.fillRect(new Rectangle(0, h - 1, w, 1), 0xFF181818);
		px.fillRect(new Rectangle(0, 0, 1, h), 0xFF181818);
		px.fillRect(new Rectangle(w - 1, 0, 1, h), 0xFF181818);
		if (w > 3 && h > 3)
		{
			px.fillRect(new Rectangle(1, 1, w - 2, 1), 0x22FFFFFF);
		}
		spr.dirty = true;
	}
	
	public static function drawInputFrame(spr:FlxSprite, w:Int, h:Int):Void
	{
		spr.makeGraphic(w, h, 0xFF181818, true);
		var px = spr.pixels;
		if (w > 2 && h > 2) px.fillRect(new Rectangle(1, 1, w - 2, h - 2), 0xFF222222);
		spr.dirty = true;
	}
}

class CharterButton extends FlxGroup
{
	public var bg:FlxSprite;
	
	var frame:FlxSprite;
	
	public var label:FlxText;
	public var onClick:Void->Void;
	public var baseColor:FlxColor;
	public var activeColor:FlxColor;
	public var toggled:Bool = false;
	
	public function new(x:Float, y:Float, w:Int, h:Int, text:String, onClick:Void->Void, color:FlxColor = 0xFF3A3A3A, ?textColor:FlxColor)
	{
		super();
		this.onClick = onClick;
		this.baseColor = color;
		this.activeColor = color.getLightened(0.2);
		
		bg = new FlxSprite(x, y).makeGraphic(w, h, FlxColor.WHITE, true);
		bg.color = baseColor;
		bg.scrollFactor.set();
		
		frame = new FlxSprite(x, y);
		CharterUIHelper.drawBevelOverlay(frame, w, h);
		frame.scrollFactor.set();
		
		var txtCol:FlxColor = textColor != null ? textColor : 0xFFEAEAEA;
		
		label = new FlxText(x + 2, y + (h - 13) * 0.5, w - 4, text, 11);
		label.setFormat(Paths.DEFAULT_FONT, 11, txtCol, CENTER);
		label.scrollFactor.set();
		
		add(bg);
		add(frame);
		add(label);
	}
	
	public function syncParts():Void
	{
		frame.setPosition(bg.x, bg.y);
		label.setPosition(bg.x + 2, bg.y + (bg.height - 13) * 0.5);
	}
	
	public function hitCheck(mx:Float, my:Float, clicked:Bool):Bool
	{
		var over = visible && mx >= bg.x && mx <= bg.x + bg.width && my >= bg.y && my <= bg.y + bg.height;
		var target = toggled ? activeColor : baseColor;
		bg.color = over ? target.getLightened(0.1) : target;
		frame.flipX = toggled;
		frame.flipY = toggled;
		if (over && clicked && onClick != null)
		{
			onClick();
			return true;
		}
		return over;
	}
}

typedef DropdownEntry =
{
	var ?label:String;
	var ?shortcut:String;
	var ?checked:Void->Bool;
	var ?action:Void->Void;
	var ?divider:Bool;
	var ?sliderGet:Void->Float;
	var ?sliderSet:Float->Void;
}

class CharterDropdown extends FlxGroup
{
	public var xPos:Float;
	public var yPos:Float;
	public var widthPx:Int;
	public var heightPx:Int;
	
	var panel:FlxSprite;
	var rows:Array<
		{
			entry:DropdownEntry,
			y:Float,
			h:Int,
			hl:FlxSprite,
			chk:FlxSprite,
			valTxt:FlxText,
			track:FlxSprite,
			fill:FlxSprite,
			knob:FlxSprite
		}> = [];
	var draggingSlider:Int = -1;
	var onClose:Void->Void;
	
	public function new(x:Float, y:Float, widthPx:Int, entries:Array<DropdownEntry>, onClose:Void->Void)
	{
		super();
		this.onClose = onClose;
		this.widthPx = widthPx;
		
		var calcH:Int = 8;
		for (e in entries)
		{
			if (e.divider) calcH += 9;
			else if (e.sliderGet != null) calcH += 36;
			else calcH += 22;
		}
		this.heightPx = calcH;
		this.xPos = FlxMath.bound(x, 2, FlxG.width - widthPx - 2);
		this.yPos = FlxMath.bound(y, 2, FlxG.height - heightPx - 2);
		
		panel = new FlxSprite(xPos, yPos);
		CharterUIHelper.drawPanel(panel, widthPx, heightPx, 0xFF2B2B2B);
		panel.scrollFactor.set();
		add(panel);
		
		var curY:Float = yPos + 4;
		for (e in entries)
		{
			if (e.divider)
			{
				var line = new FlxSprite(xPos + 6, curY + 3).makeGraphic(widthPx - 12, 1, 0xFF424242, true);
				line.scrollFactor.set();
				add(line);
				var hi = new FlxSprite(xPos + 6, curY + 4).makeGraphic(widthPx - 12, 1, 0x55FFFFFF, true);
				hi.scrollFactor.set();
				add(hi);
				curY += 9;
				continue;
			}
			
			if (e.sliderGet != null)
			{
				var title = new FlxText(xPos + 10, curY + 2, widthPx - 64, e.label, 11);
				title.setFormat(Paths.DEFAULT_FONT, 11, 0xFFEAEAEA, LEFT);
				title.scrollFactor.set();
				add(title);
				
				var pct = new FlxText(xPos + widthPx - 54, curY + 2, 44, '${Math.round(e.sliderGet() * 100)}%', 11);
				pct.setFormat(Paths.DEFAULT_FONT, 11, 0xFFEAEAEA, RIGHT);
				pct.scrollFactor.set();
				add(pct);
				
				var tw = widthPx - 22;
				var tx = xPos + 11;
				var ty = curY + 20;
				var track = new FlxSprite(tx, ty);
				CharterUIHelper.drawInputFrame(track, tw, 8);
				track.scrollFactor.set();
				add(track);
				
				var fill = new FlxSprite(tx + 1, ty + 1).makeGraphic(1, 6, 0xFF6B7B8E, true);
				fill.scrollFactor.set();
				add(fill);
				
				var knob = new FlxSprite(tx, ty - 2).makeGraphic(10, 12, 0xFF222222, true);
				knob.pixels.fillRect(new Rectangle(1, 1, 8, 10), 0xFFE8E8E8);
				knob.dirty = true;
				knob.scrollFactor.set();
				add(knob);
				
				var rec =
					{
						entry: e,
						y: curY,
						h: 36,
						hl: null,
						chk: null,
						valTxt: pct,
						track: track,
						fill: fill,
						knob: knob
					};
				syncSlider(rec);
				rows.push(rec);
				curY += 36;
				continue;
			}
			
			var hl = new FlxSprite(xPos + 3, curY).makeGraphic(widthPx - 6, 22, 0xFF9EA8B8, true);
			hl.scrollFactor.set();
			hl.visible = false;
			add(hl);
			
			var chk:FlxSprite = null;
			var labelX = xPos + 10;
			if (e.checked != null)
			{
				var box = new FlxSprite(xPos + 8, curY + 4);
				CharterUIHelper.drawInputFrame(box, 13, 13);
				box.scrollFactor.set();
				add(box);
				
				chk = new FlxSprite(xPos + 8, curY + 4).makeGraphic(13, 13, 0x00000000, true);
				var pts = [[3, 6], [4, 7], [5, 8], [6, 7], [7, 6], [8, 5], [9, 4], [3, 7], [4, 8], [5, 9], [6, 8], [7, 7], [8, 6], [9, 5]];
				for (p in pts)
					chk.pixels.setPixel32(p[0], p[1], 0xFFEAEAEA);
				chk.dirty = true;
				chk.scrollFactor.set();
				chk.visible = e.checked();
				add(chk);
				labelX = xPos + 27;
			}
			
			var rightW = e.shortcut != null ? 88 : 12;
			var lbl = new FlxText(labelX, curY + 4, widthPx - (labelX - xPos) - rightW, e.label, 11);
			lbl.setFormat(Paths.DEFAULT_FONT, 11, 0xFFEAEAEA, LEFT);
			lbl.scrollFactor.set();
			add(lbl);
			
			if (e.shortcut != null)
			{
				var sc = new FlxText(xPos + widthPx - 92, curY + 4, 84, e.shortcut, 11);
				sc.setFormat(Paths.DEFAULT_FONT, 11, 0xFF9A9A9A, RIGHT);
				sc.scrollFactor.set();
				add(sc);
			}
			
			rows.push(
				{
					entry: e,
					y: curY,
					h: 22,
					hl: hl,
					chk: chk,
					valTxt: null,
					track: null,
					fill: null,
					knob: null
				});
			curY += 22;
		}
	}
	
	function syncSlider(r:
		{
			entry:DropdownEntry,
			y:Float,
			h:Int,
			hl:FlxSprite,
			chk:FlxSprite,
			valTxt:FlxText,
			track:FlxSprite,
			fill:FlxSprite,
			knob:FlxSprite
		}):Void
	{
		var v = FlxMath.bound(r.entry.sliderGet(), 0, 1);
		r.valTxt.text = '${Math.round(v * 100)}%';
		var fw = Std.int(Math.max(0, (r.track.width - 2) * v));
		r.fill.scale.set(Math.max(1, fw), 1);
		r.fill.updateHitbox();
		r.fill.visible = fw > 0;
		r.knob.x = r.track.x + (r.track.width - r.knob.width) * v;
	}
	
	public function contains(mx:Float, my:Float):Bool
	{
		return mx >= xPos && mx <= xPos + widthPx && my >= yPos && my <= yPos + heightPx;
	}
	
	public function handleMouse(mx:Float, my:Float, justPressed:Bool, pressed:Bool):Bool
	{
		if (draggingSlider >= 0)
		{
			if (pressed)
			{
				var r = rows[draggingSlider];
				var v = FlxMath.bound((mx - r.track.x) / r.track.width, 0, 1);
				r.entry.sliderSet(v);
				syncSlider(r);
				return true;
			}
			draggingSlider = -1;
		}
		
		var inside = contains(mx, my);
		for (i => r in rows)
		{
			if (r.entry.sliderGet != null)
			{
				syncSlider(r);
				if (justPressed && mx >= r.track.x - 4 && mx <= r.track.x + r.track.width + 4 && my >= r.y && my <= r.y + r.h)
				{
					draggingSlider = i;
					var v = FlxMath.bound((mx - r.track.x) / r.track.width, 0, 1);
					r.entry.sliderSet(v);
					syncSlider(r);
					return true;
				}
				continue;
			}
			
			var over = inside && my >= r.y && my < r.y + r.h;
			if (r.hl != null) r.hl.visible = over;
			if (r.chk != null && r.entry.checked != null) r.chk.visible = r.entry.checked();
			
			if (over && justPressed && r.entry.action != null)
			{
				r.entry.action();
				if (r.entry.checked == null)
				{
					if (onClose != null) onClose();
				}
				else if (r.chk != null)
				{
					r.chk.visible = r.entry.checked();
				}
				return true;
			}
		}
		
		return inside;
	}
}

class CharterUI extends FlxGroup
{
	public static inline var BAR_Y:Int = 22;
	public static inline var BAR_H:Int = 26;
	
	public var cam:FlxCamera;
	public var statusText:FlxText;
	public var toastText:FlxText;
	public var consumedClick:Bool = false;
	
	var topBar:FlxSprite;
	var menuButtons:Array<
		{
			id:String,
			x:Float,
			w:Int,
			btn:CharterButton
		}> = [];
	var noteTypeBadge:FlxText;
	var snapButtons:Array<{val:Int, btn:CharterButton}> = [];
	var speedTrack:FlxSprite;
	var speedFill:FlxSprite;
	var speedKnob:FlxSprite;
	var speedLabel:FlxText;
	var draggingSpeed:Bool = false;
	
	var ignoreClickThisFrame:Bool = false;
	var openMenuId:String = '';
	var dropdown:CharterDropdown = null;
	var toastTimer:Float = 0;
	var state:CharterState;
	
	public function new(state:CharterState, cam:FlxCamera)
	{
		super();
		this.state = state;
		this.cam = cam;
		this.cameras = [cam];
		
		topBar = new FlxSprite(0, BAR_Y);
		CharterUIHelper.drawPanel(topBar, FlxG.width, BAR_H, 0xFF2A2A2A);
		topBar.scrollFactor.set();
		add(topBar);
		
		var bx:Float = 6;
		bx = addMenu('file', 'File', bx, 44);
		bx = addMenu('edit', 'Edit', bx, 44);
		bx = addMenu('chart', 'Chart', bx, 52);
		bx = addMenu('view', 'View', bx, 48);
		bx = addMenu('song', 'Song', bx, 48);
		bx = addMenu('note', 'Note >', bx, 58);
		
		noteTypeBadge = new FlxText(bx + 6, BAR_Y + 6, 220, '(0) Default Note', 11);
		noteTypeBadge.setFormat(Paths.DEFAULT_FONT, 11, 0xFFEAEAEA, LEFT);
		noteTypeBadge.scrollFactor.set();
		add(noteTypeBadge);
		
		var rightX:Float = FlxG.width - 178;
		addMenu('snap', 'Snap >', rightX - 166, 56);
		
		var quickSnaps = [12, 16, 20];
		for (i => q in quickSnaps)
		{
			var qx = rightX - 106 + i * 32;
			var qb = new CharterButton(qx, BAR_Y + 3, 30, BAR_H - 6, '$q', () -> state.setQuant(q));
			snapButtons.push({val: q, btn: qb});
			add(qb);
		}
		
		speedLabel = new FlxText(rightX - 2, BAR_Y + 6, 74, 'Speed 1.0x', 11);
		speedLabel.setFormat(Paths.DEFAULT_FONT, 11, 0xFFEAEAEA, RIGHT);
		speedLabel.scrollFactor.set();
		add(speedLabel);
		
		speedTrack = new FlxSprite(rightX + 76, BAR_Y + 9);
		CharterUIHelper.drawInputFrame(speedTrack, 92, 8);
		speedTrack.scrollFactor.set();
		add(speedTrack);
		
		speedFill = new FlxSprite(speedTrack.x + 1, speedTrack.y + 1).makeGraphic(1, 6, 0xFF6B7B8E, true);
		speedFill.scrollFactor.set();
		add(speedFill);
		
		speedKnob = new FlxSprite(speedTrack.x, speedTrack.y - 2).makeGraphic(10, 12, 0xFF222222, true);
		speedKnob.pixels.fillRect(new Rectangle(1, 1, 8, 10), 0xFFE8E8E8);
		speedKnob.dirty = true;
		speedKnob.scrollFactor.set();
		add(speedKnob);
		
		statusText = new FlxText(FlxG.width - 260, BAR_Y + BAR_H + 80, 248, '', 13);
		statusText.setFormat(Paths.DEFAULT_FONT, 13, FlxColor.WHITE, RIGHT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		statusText.borderSize = 1;
		statusText.scrollFactor.set();
		add(statusText);
		
		toastText = new FlxText(FlxG.width - 320, FlxG.height - 32, 308, '', 13);
		toastText.setFormat(Paths.DEFAULT_FONT, 13, FlxColor.WHITE, RIGHT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		toastText.borderSize = 1;
		toastText.scrollFactor.set();
		toastText.alpha = 0;
		add(toastText);
	}
	
	function addMenu(id:String, label:String, x:Float, w:Int):Float
	{
		var btn = new CharterButton(x, BAR_Y + 3, w, BAR_H - 6, label, () -> toggleMenu(id, x, BAR_Y + BAR_H));
		menuButtons.push(
			{
				id: id,
				x: x,
				w: w,
				btn: btn
			});
		add(btn);
		return x + w + 3;
	}
	
	public function toggleMenu(menuId:String, anchorX:Float, anchorY:Float):Void
	{
		if (openMenuId == menuId && dropdown != null)
		{
			closeMenus();
			consumedClick = true;
			return;
		}
		openMenuId = menuId;
		clearDropdown();
		var entries = buildMenuEntries(menuId);
		if (entries.length > 0)
		{
			var dropW = menuId == 'snap' ? 110 : 265;
			dropdown = new CharterDropdown(anchorX, anchorY, dropW, entries, () -> closeMenus());
			add(dropdown);
		}
		syncMenuHighlights();
		consumedClick = true;
	}
	
	public function hasOpenDropdown():Bool
	{
		return dropdown != null;
	}
	
	public function isInsideDropdown(mx:Float, my:Float):Bool
	{
		return dropdown != null && dropdown.contains(mx, my);
	}
	
	public function openLaneMenu(laneIdx:Int, x:Float, y:Float):Void
	{
		var id = 'lane_$laneIdx';
		ignoreClickThisFrame = true;
		consumedClick = true;
		if (openMenuId == id)
		{
			closeMenus();
			return;
		}
		openMenuId = id;
		clearDropdown();

		var entries:Array<DropdownEntry> = [
			{label: 'Waveforms', checked: () -> state.isLaneWave(laneIdx), action: () -> state.toggleLaneWave(laneIdx)},
			{label: 'Mute ${laneLabel(laneIdx)}', checked: () -> state.isLaneMuted(laneIdx), action: () -> state.toggleLaneMute(laneIdx)},
			{divider: true},
			{label: 'Hitsounds', sliderGet: () -> CharterSettings.hitsoundVol, sliderSet: v -> state.setVolume('hit', v)},
			{
				label: '${laneLabel(laneIdx)} Volume',
				sliderGet: () -> laneIdx == 1 ? CharterSettings.playerVol : (laneIdx == 0 ? CharterSettings.oppVol : CharterSettings.instVol),
				sliderSet: v -> state.setVolume(laneIdx == 1 ? 'player' : (laneIdx == 0 ? 'opp' : 'inst'), v)
			},
			{divider: true},
			{label: 'Vocal: ${state.laneVocalLabel(laneIdx)}', action: () -> state.openLaneProperties(laneIdx)},
			{label: 'Edit', action: () -> state.openLaneProperties(laneIdx)},
			{label: 'Select Lane Notes', action: () -> state.selectLaneNotes(laneIdx)},
			{label: 'Mirror Lane X', action: () -> state.mirrorLane(laneIdx)},
			{label: 'Clear Lane in Section', action: () -> state.clearLane(laneIdx)},
			{divider: true},
			{label: 'Delete', action: () -> state.adjustLanes(-1)}
		];
		dropdown = new CharterDropdown(x, y, 200, entries, () -> closeMenus());
		add(dropdown);
		syncMenuHighlights();
	}
	
	function laneLabel(idx:Int):String
	{
		return switch (idx)
		{
			case 0: 'Opp';
			case 1: 'BF';
			default: 'Lane ${idx + 1}';
		};
	}
	
	function buildMenuEntries(id:String):Array<DropdownEntry>
	{
		return switch (id)
		{
			case 'file': [
					{label: 'Save', shortcut: 'Ctrl+S', action: () -> state.saveChart()},
					{label: 'Save Global Events', shortcut: 'Ctrl+B+S', action: () -> state.saveEvents()},
					{divider: true},
					{label: 'Load Chart JSON', action: () -> state.openPicker(true)},
					{label: 'Load Global Events', action: () -> state.loadEventsJson()},
					{label: 'Load Autosave', action: () -> state.loadAutosave()},
					{divider: true},
					{label: 'Exit', shortcut: 'Bksp', action: () -> state.exitToMenu()}
				];
			case 'edit': [
					{label: 'Undo', shortcut: 'Ctrl+Z', action: () -> state.doUndo()},
					{label: 'Redo', shortcut: 'Ctrl+Y', action: () -> state.doRedo()},
					{divider: true},
					{label: 'Copy', shortcut: 'Ctrl+C', action: () -> state.copySelection()},
					{label: 'Paste', shortcut: 'Ctrl+V', action: () -> state.pasteSelection()},
					{divider: true},
					{label: 'Cut', shortcut: 'Ctrl+X', action: () -> state.cutSelection()},
					{label: 'Delete', shortcut: 'Del', action: () -> state.deleteSelection()},
					{label: 'Delete Stacked Notes', shortcut: 'Shift+Del', action: () -> state.deleteStackedNotes()}
				];
			case 'chart': [
					{label: 'Playtest', shortcut: 'Enter', action: () -> CharterState.enterSong()},
					{label: 'Playtest here', shortcut: 'Shift+Enter', action: () -> CharterState.enterSong(state.audio.time)},
					{divider: true},
					{label: 'Vortex mode (1-8)', checked: () -> CharterState.vortex, action: () -> state.toggleVortex()},
					{label: 'Metronome', checked: () -> state.metronomeOn, action: () -> state.toggleMetronome()},
					{label: 'Hitsound BF', checked: () -> state.bfHitsound, action: () -> state.toggleHitsound(true)},
					{label: 'Hitsound Opp', checked: () -> state.dadHitsound, action: () -> state.toggleHitsound(false)},
					{divider: true},
					{label: 'Edit chart data...', action: () -> state.openSongDialog()},
					{label: 'Copy Section', action: () -> state.copySection()},
					{label: 'Paste Section', action: () -> state.pasteSection()},
					{label: 'Clone Prev Section', action: () -> state.clonePrevSection()},
					{label: 'Swap Lanes', action: () -> state.swapSection()},
					{label: 'Shift Lanes', action: () -> state.shiftSection()},
					{label: 'Choir', action: () -> state.choirSelection()},
					{label: 'Mirror X / Mirror Y', action: () -> state.mirrorSelection(true, false)},
					{label: 'Mirror Y', action: () -> state.mirrorSelection(false, true)},
					{divider: true},
					{label: 'Clear Section', action: () -> state.clearSection()},
					{label: 'Clear All Notes', action: () -> state.confirmAction('Clear all notes?', () -> state.clearSongNotes())},
					{label: 'Clear All Events', action: () -> state.confirmAction('Clear all local events?', () -> state.clearEvents())}
				];
			case 'view': [
					{label: 'Zoom in', shortcut: 'Ctrl+[+]', action: () -> state.zoomBy(1)},
					{label: 'Zoom out', shortcut: 'Ctrl+[-]', action: () -> state.zoomBy(-1)},
					{label: 'Reset Zoom', shortcut: 'Ctrl+[0]', action: () -> state.resetZoom()},
					{divider: true},
					{label: 'Show Sections Separator', checked: () -> CharterSettings.showSectionsSep, action: () -> state.toggleViewFlag('sec')},
					{label: 'Show Beats Separator', checked: () -> CharterSettings.showBeatsSep, action: () -> state.toggleViewFlag('beat')},
					{label: 'Show Camera Highlights', checked: () -> CharterSettings.showCamHighlights, action: () -> state.toggleViewFlag('cam')},
					{label: 'Show Characters', checked: () -> CharterSettings.showMascots, action: () -> state.toggleViewFlag('mascots')},
					{divider: true},
					{label: 'Wave: Inst', checked: () -> state.waveInst, action: () -> state.toggleWaveform('inst')},
					{label: 'Wave: BF', checked: () -> state.wavePlayer, action: () -> state.toggleWaveform('player')},
					{label: 'Wave: Opp', checked: () -> state.waveOpp, action: () -> state.toggleWaveform('opp')},
					{label: 'Rainbow Waveforms', checked: () -> CharterSettings.rainbowWave, action: () -> state.toggleViewFlag('rainbow')},
					{label: 'Low Detail Waveforms', checked: () -> CharterSettings.lowDetailWave, action: () -> state.toggleViewFlag('lowwave')}
				];
			case 'song': [
					{label: 'Go back to the start', shortcut: 'Home', action: () -> state.jumpToStart()},
					{label: 'Go forward to the end', shortcut: 'End', action: () -> state.jumpToEnd()},
					{divider: true},
					{
						label: 'Camera on Opponent',
						shortcut: 'O',
						checked: () -> !(CharterState.song.notes[CharterState.curSec]?.mustHitSection ?? true),
						action: () -> state.setCameraSide(false)
					},
					{
						label: 'Camera on Player',
						shortcut: 'P',
						checked: () -> (CharterState.song.notes[CharterState.curSec]?.mustHitSection ?? true),
						action: () -> state.setCameraSide(true)
					},
					{label: 'GF Section', checked: () -> (CharterState.song.notes[CharterState.curSec]?.gfSection ?? false), action: () -> state.toggleSectionFlag('gf')},
					{label: 'Alt Animation', checked: () -> (CharterState.song.notes[CharterState.curSec]?.altAnim ?? false), action: () -> state.toggleSectionFlag('alt')},
					{label: 'Change BPM', checked: () -> (CharterState.song.notes[CharterState.curSec]?.changeBPM ?? false), action: () -> state.toggleSectionFlag('bpm')},
					{divider: true},
					{label: 'Has Voices', checked: () -> CharterState.song.needsVoices, action: () -> state.toggleHasVoices()},
					{label: 'Reload Audio', action: () -> state.reloadAudio()},
					{divider: true},
					{label: 'Instrumental', sliderGet: () -> CharterSettings.instVol, sliderSet: v -> state.setVolume('inst', v)},
					{label: 'Player Voices', sliderGet: () -> CharterSettings.playerVol, sliderSet: v -> state.setVolume('player', v)},
					{label: 'Opponent Voices', sliderGet: () -> CharterSettings.oppVol, sliderSet: v -> state.setVolume('opp', v)},
					{label: 'Hitsounds', sliderGet: () -> CharterSettings.hitsoundVol, sliderSet: v -> state.setVolume('hit', v)}
				];
			case 'note':
				var list:Array<DropdownEntry> = [
					{label: 'Add sustain length', shortcut: 'E', action: () -> state.adjustSustain(1)},
					{label: 'Subtract sustain length', shortcut: 'Q', action: () -> state.adjustSustain(-1)},
					{divider: true},
					{label: 'Select all', shortcut: 'Ctrl+A', action: () -> state.selectAllNotes()},
					{label: 'Select measure', shortcut: 'Ctrl+Shift+A', action: () -> state.selectMeasure()},
					{divider: true}
				];
				for (i => tName in state.getNoteTypes())
				{
					var disp = tName.length == 0 ? 'Default Note' : tName;
					var idx = i;
					list.push(
						{
							label: '($idx) $disp',
							checked: () -> state.currentType == idx,
							action: () -> state.setNoteType(idx)
						});
				}
				list;
			case 'snap':
				var snaps = [4, 8, 12, 16, 20, 24, 32, 48, 64, 96, 192];
				[for (q in snaps)
					{
						label: '${q}th',
						checked: () -> state.getQuant() == q,
						action: () -> state.setQuant(q)
					}];
			default: [];
		};
	}
	
	function clearDropdown():Void
	{
		if (dropdown != null)
		{
			remove(dropdown, true);
			dropdown.destroy();
			dropdown = null;
		}
	}
	
	public function closeMenus():Void
	{
		openMenuId = '';
		clearDropdown();
		syncMenuHighlights();
	}
	
	function syncMenuHighlights():Void
	{
		for (m in menuButtons)
			m.btn.toggled = (m.id == openMenuId);
	}
	
	public function showToast(msg:String, color:FlxColor = 0xFFFFFFFF):Void
	{
		toastText.text = msg;
		toastText.color = color;
		toastText.alpha = 1;
		toastTimer = 2.0;
	}
	
	public function isPointerBlocking():Bool
	{
		var mp = FlxG.mouse.getScreenPosition(cam);
		var onBar = mp.y >= BAR_Y && mp.y <= BAR_Y + BAR_H;
		var onDrop = dropdown != null && dropdown.contains(mp.x, mp.y);
		mp.put();
		return onBar || onDrop || draggingSpeed || dropdown != null;
	}
	
	public function sync(song:Song, curSec:Int, step:Int, beat:Float, quant:Int, zoom:Float, rate:Float, dirty:Bool):Void
	{
		var mark = dirty ? '* ' : '';
		var beatDisp = Math.floor(beat * 100) / 100;
		var timeSig = '${CharterUtil.sectionBeats(song, curSec)}/4';
		var bpmNow = CharterUtil.sectionBpm(song, curSec);
		
		statusText.text = '$mark${CharterUtil.formatTimeMs(state.audio.time)} / ${CharterUtil.formatTimeMs(state.audio.songLength)}\n'
			+ 'Step: $step\n'
			+ 'Beat: $beatDisp\n'
			+ 'Measure: $curSec\n'
			+ 'BPM: $bpmNow\n'
			+ 'Time Signature: $timeSig';
			
		var ntName = state.currentTypeName();
		noteTypeBadge.text = '(${state.currentType}) ${ntName == "None" ? "Default Note" : ntName}';
		
		for (sb in snapButtons)
			sb.btn.toggled = (sb.val == quant);
			
		var norm = FlxMath.bound((rate - 0.25) / 1.75, 0, 1);
		speedLabel.text = 'Speed ${Math.round(rate * 100) / 100}x';
		var fw = Std.int(Math.max(0, (speedTrack.width - 2) * norm));
		speedFill.scale.set(Math.max(1, fw), 1);
		speedFill.updateHitbox();
		speedFill.visible = fw > 0;
		speedKnob.x = speedTrack.x + (speedTrack.width - speedKnob.width) * norm;
	}
	
	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		consumedClick = false;

		if (toastTimer > 0)
		{
			toastTimer -= elapsed;
			if (toastTimer < 0.5) toastText.alpha = Math.max(0, toastTimer / 0.5);
		}

		if (ignoreClickThisFrame)
		{
			ignoreClickThisFrame = false;
			consumedClick = true;
			return;
		}

		var mp = FlxG.mouse.getScreenPosition(cam);
		var justPressed = FlxG.mouse.justPressed;
		var pressed = FlxG.mouse.pressed;

		if (draggingSpeed)
		{
			if (pressed)
			{
				var norm = FlxMath.bound((mp.x - speedTrack.x) / speedTrack.width, 0, 1);
				state.setPlaySpeed(0.25 + norm * 1.75);
				consumedClick = true;
			}
			else
			{
				draggingSpeed = false;
			}
		}
		else if (justPressed && mp.x >= speedTrack.x - 4 && mp.x <= speedTrack.x + speedTrack.width + 4 && mp.y >= BAR_Y && mp.y <= BAR_Y + BAR_H)
		{
			draggingSpeed = true;
			var norm = FlxMath.bound((mp.x - speedTrack.x) / speedTrack.width, 0, 1);
			state.setPlaySpeed(0.25 + norm * 1.75);
			consumedClick = true;
		}

		if (dropdown != null)
		{
			var used = dropdown.handleMouse(mp.x, mp.y, justPressed, pressed);
			if (used && justPressed) consumedClick = true;
			else if (!used && justPressed)
			{
				var hitTopBtn = false;
				for (m in menuButtons)
				{
					if (m.btn.hitCheck(mp.x, mp.y, true))
					{
						hitTopBtn = true;
						consumedClick = true;
						break;
					}
				}
				if (!hitTopBtn)
				{
					for (sb in snapButtons)
					{
						if (sb.btn.hitCheck(mp.x, mp.y, true))
						{
							closeMenus();
							hitTopBtn = true;
							consumedClick = true;
							break;
						}
					}
				}
				if (!hitTopBtn)
				{
					closeMenus();
					consumedClick = true;
				}
			}
		}
		else
		{
			for (m in menuButtons)
			{
				if (m.btn.hitCheck(mp.x, mp.y, justPressed) && justPressed)
				{
					consumedClick = true;
					break;
				}
			}
			for (sb in snapButtons)
			{
				if (sb.btn.hitCheck(mp.x, mp.y, justPressed) && justPressed)
				{
					consumedClick = true;
					break;
				}
			}
		}

		if (mp.y >= BAR_Y && mp.y <= BAR_Y + BAR_H && justPressed) consumedClick = true;
		
		mp.put();
	}
}
