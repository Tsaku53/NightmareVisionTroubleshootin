package funkin.states.editors.charter;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup;
import flixel.text.FlxText;
import flixel.util.FlxColor;

import funkin.objects.Character;
import funkin.objects.FunkinSprite;
import funkin.objects.HealthIcon;
import funkin.states.editors.charter.CharterTypes;
import funkin.states.editors.charter.CharterUI.CharterButton;
import funkin.states.editors.charter.CharterUI.CharterUIHelper;
import funkin.states.editors.ui.EditorNote;

import haxe.ds.IntMap;

import openfl.display.BitmapData;
import openfl.geom.Rectangle;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

using StringTools;

class CharterCharSprite extends FunkinSprite
{
	public var danceEvery:Int = 2;
	public var singDuration:Float = 4;
	public var restAnim:String = 'idle';
	
	var holdUntil:Float = 0;
	var curTime:Float = 0;
	
	public function new(x:Float = 0, y:Float = 0)
	{
		super(x, y);
		scrollFactor.set();
	}
	
	public function loadFromCharData(name:String, isPlayer:Bool, maxW:Float, maxH:Float):Float
	{
		animOffsets.clear();
		danceEvery = 2;
		singDuration = 4;
		restAnim = 'idle';
		holdUntil = 0;
		curTime = 0;
		
		var temp = new Character(0, 0, name, isPlayer);
		frames = temp.frames;
		flipX = temp.flipX;
		antialiasing = temp.antialiasing;
		danceEvery = Reflect.hasField(temp,
			'danceInterval') ? Std.int(Reflect.field(temp, 'danceInterval')) : (Reflect.hasField(temp, 'danceEveryNumBeats') ? Std.int(Reflect.field(temp, 'danceEveryNumBeats')) : 2);
		singDuration = temp.singDuration;
		
		var jsonScale:Float = Reflect.hasField(temp, 'jsonScale') ? temp.jsonScale : 1;
		var scalableOffsets:Bool = Reflect.hasField(temp, 'scalableOffsets') ? (Reflect.field(temp, 'scalableOffsets') == true) : false;
		
		var anims = temp.animation.getNameList();
		for (animName in anims)
		{
			var src = temp.animation.getByName(animName);
			if (src != null) animation.add(animName, src.frames, src.frameRate, src.looped, src.flipX, src.flipY);
		}
		
		for (cand in ['idle', 'danceLeft', 'danceRight'])
		{
			if (animation.exists(cand))
			{
				restAnim = cand;
				break;
			}
		}
		
		if (animation.exists(restAnim)) animation.play(restAnim, true, false, 0);
		
		var fw = Math.max(1, frameWidth);
		var fh = Math.max(1, frameHeight);
		var fitScale = Math.min(Math.min(maxW / fw, maxH / fh), 0.55);
		
		scale.set(fitScale, fitScale);
		origin.set(0, 0);
		width = fw * fitScale;
		height = fh * fitScale;
		
		var restOffX:Float = 0;
		var restOffY:Float = 0;
		if (temp.animOffsets != null && temp.animOffsets.exists(restAnim))
		{
			var ro = temp.animOffsets.get(restAnim);
			if (ro != null && ro.length >= 2)
			{
				restOffX = ro[0];
				restOffY = ro[1];
			}
		}
		
		var mult = scalableOffsets ? (fitScale / Math.max(0.001, jsonScale)) : fitScale;
		if (temp.animOffsets != null)
		{
			for (k in temp.animOffsets.keys())
			{
				var arr = temp.animOffsets.get(k);
				if (arr != null && arr.length >= 2)
				{
					var ox = (arr[0] - restOffX) * mult;
					var oy = (arr[1] - restOffY) * mult;
					addOffset(k, ox, oy);
				}
			}
		}
		
		playAnim(restAnim, true);
		return fitScale;
	}
	
	public function singFor(animName:String, durationSec:Float):Void
	{
		if (!animation.exists(animName)) return;
		holdUntil = curTime + durationSec;
		playAnimForDuration(animName, durationSec, true);
	}
	
	public function dance(beat:Int):Void
	{
		if (curTime < holdUntil) return;
		if (danceEvery > 0 && beat % danceEvery != 0) return;
		
		if (animation.exists('danceLeft') && animation.exists('danceRight')) playAnim((Std.int(beat / Math.max(1, danceEvery)) % 2) == 0 ? 'danceLeft' : 'danceRight', true);
		else if (animation.exists('idle')) playAnim('idle', true);
	}
	
	override public function update(elapsed:Float):Void
	{
		curTime += elapsed;
		super.update(elapsed);
	}
}

class CharterCharWindow extends FlxGroup
{
	public static inline var WIN_W:Int = 220;
	public static inline var WIN_H:Int = 210;
	public static inline var BAR_H:Int = 22;
	
	static final SING_ANIMS:Array<String> = ['singLEFT', 'singDOWN', 'singUP', 'singRIGHT'];
	
	public var laneIndex:Int;
	public var charName:String = '';
	public var sprite:CharterCharSprite;
	public var winX:Float;
	public var winY:Float;
	
	var panel:FlxSprite;
	var header:FlxSprite;
	var titleTxt:FlxText;
	var closeBtn:CharterButton;
	var dragging:Bool = false;
	var dragOffX:Float = 0;
	var dragOffY:Float = 0;
	var isPlayer:Bool;
	var onClose:Void->Void;
	var fitScale:Float = 1;
	
	public function new(laneIndex:Int, charName:String, isPlayer:Bool, x:Float, y:Float, roleLabel:String, onClose:Void->Void)
	{
		super();
		this.laneIndex = laneIndex;
		this.isPlayer = isPlayer;
		this.onClose = onClose;
		this.winX = x;
		this.winY = y;
		
		panel = new FlxSprite(x, y);
		CharterUIHelper.drawPanel(panel, WIN_W, WIN_H, 0xCC181818);
		panel.scrollFactor.set();
		add(panel);
		
		header = new FlxSprite(x + 1, y + 1).makeGraphic(WIN_W - 2, BAR_H, 0xFF2D2D2D, true);
		header.scrollFactor.set();
		add(header);
		
		titleTxt = new FlxText(x + 8, y + 4, WIN_W - 36, '', 11);
		titleTxt.setFormat(Paths.DEFAULT_FONT, 11, 0xFFEAEAEA, LEFT);
		titleTxt.scrollFactor.set();
		add(titleTxt);
		
		closeBtn = new CharterButton(x + WIN_W - 22, y + 2, 19, 18, 'X', () -> {
			if (this.onClose != null) this.onClose();
		}, 0xFF6B2828, 0xFFFFFFFF);
		add(closeBtn);
		
		setCharacter(charName, roleLabel);
	}
	
	public function setCharacter(nextName:String, roleLabel:String):Void
	{
		if (nextName == null || nextName.length == 0) nextName = isPlayer ? 'bf' : 'dad';
		if (sprite != null && charName == nextName)
		{
			titleTxt.text = '$roleLabel: $nextName';
			return;
		}
		if (sprite != null)
		{
			remove(sprite, true);
			sprite.destroy();
			sprite = null;
		}
		charName = nextName;
		titleTxt.text = '$roleLabel: $nextName';
		
		try
		{
			sprite = new CharterCharSprite();
			fitScale = sprite.loadFromCharData(nextName, isPlayer, WIN_W - 24, WIN_H - BAR_H - 24);
			add(sprite);
			syncCharPos();
		}
		catch (_:Dynamic)
		{
			sprite = null;
		}
	}
	
	function syncCharPos():Void
	{
		if (sprite == null) return;
		var drawW = sprite.frameWidth * fitScale;
		var drawH = sprite.frameHeight * fitScale;
		sprite.setPosition(winX + (WIN_W - drawW) * 0.5, winY + BAR_H + (WIN_H - BAR_H - drawH) * 0.5);
	}
	
	public function sing(dir:Int, sustainLengthMs:Float = 0, stepCrotchetMs:Float = 150):Void
	{
		if (sprite == null) return;
		var d = dir < 0 ? 0 : (dir % 4);
		var baseHold = (stepCrotchetMs * 0.001) * sprite.singDuration;
		var dur = sustainLengthMs > 0 ? Math.max(baseHold, sustainLengthMs * 0.001) : baseHold;
		sprite.singFor(SING_ANIMS[d], dur);
	}
	
	public function onBeat(beat:Int):Void
	{
		if (sprite == null) return;
		sprite.dance(beat);
	}
	
	public function setWinPos(nx:Float, ny:Float):Void
	{
		winX = nx;
		winY = ny;
		panel.setPosition(nx, ny);
		header.setPosition(nx + 1, ny + 1);
		titleTxt.setPosition(nx + 8, ny + 4);
		closeBtn.bg.setPosition(nx + WIN_W - 22, ny + 2);
		closeBtn.syncParts();
		syncCharPos();
	}
	
	public function contains(mx:Float, my:Float):Bool
	{
		return visible && mx >= winX && mx <= winX + WIN_W && my >= winY && my <= winY + WIN_H;
	}
	
	public function handleMouse(mx:Float, my:Float, justPressed:Bool, pressed:Bool):Bool
	{
		if (!visible) return false;
		if (closeBtn.hitCheck(mx, my, justPressed) && justPressed) return true;
		
		if (dragging)
		{
			if (pressed)
			{
				setWinPos(mx - dragOffX, my - dragOffY);
				return true;
			}
			dragging = false;
		}
		
		if (justPressed && mx >= winX && mx <= winX + WIN_W - 24 && my >= winY && my <= winY + BAR_H)
		{
			dragging = true;
			dragOffX = mx - winX;
			dragOffY = my - winY;
			return true;
		}
		
		return contains(mx, my);
	}
}

class CharterFriend extends FlxSprite
{
	var _colors:Array<FlxColor> = [FlxColor.MAGENTA, FlxColor.CYAN, FlxColor.LIME, FlxColor.RED, FlxColor.WHITE];
	var _anims:Array<String> = ['left', 'down', 'up', 'right', 'idle'];
	var _singTimer:Float = 0;
	
	public var offsets:IntMap<Array<Float>> = new IntMap();
	
	public function new(char:String)
	{
		super();
		var basePath = 'images/editors/friends/$char';
		var corePng = Paths.getCorePath('$basePath.png');
		var coreXml = Paths.getCorePath('$basePath.xml');
		var hasPng = FunkinAssets.exists(corePng);
		var hasXml = FunkinAssets.exists(coreXml);
		#if sys
		if (!hasPng && FileSystem.exists('assets/$basePath.png'))
		{
			corePng = 'assets/$basePath.png';
			hasPng = true;
		}
		if (!hasXml && FileSystem.exists('assets/$basePath.xml'))
		{
			coreXml = 'assets/$basePath.xml';
			hasXml = true;
		}
		#end
		if (hasPng)
		{
			if (hasXml)
			{
				var atlas = Paths.getSparrowAtlas(basePath.substr(basePath.indexOf('/') + 1));
				if (atlas != null)
				{
					frames = atlas;
					animation.addByPrefix('idle', 'i', 24);
					animation.addByPrefix('left', 'l', 24, false);
					animation.addByPrefix('down', 'd', 24, false);
					animation.addByPrefix('up', 'u', 24, false);
					animation.addByPrefix('right', 'r', 24, false);
				}
			}
			else
			{
				#if sys
				var bmp = BitmapData.fromFile(corePng);
				if (bmp != null) loadGraphic(bmp);
				#end
			}
			setGraphicSize(100);
			updateHitbox();
			loadOffsets(basePath);
			sing(4);
		}
	}
	
	function loadOffsets(path:String):Void
	{
		#if sys
		var full = Paths.getCorePath('$path.txt');
		if (!FunkinAssets.exists(full))
		{
			if (!FileSystem.exists('assets/$path.txt')) return;
			full = 'assets/$path.txt';
		}
		var lines = File.getContent(full).trim().split('\n');
		for (k => line in lines)
		{
			var vals = line.trim().split(',');
			if (vals.length >= 2)
			{
				offsets.set(k, [Std.parseFloat(vals[0]), Std.parseFloat(vals[1])]);
			}
		}
		#end
	}
	
	public function sing(dir:Int):Void
	{
		var idx = (dir < 0 || dir >= _anims.length) ? 4 : dir;
		if (animation.exists(_anims[idx])) animation.play(_anims[idx], true);
		color = _colors[idx];
		_singTimer = idx == 4 ? 0 : 0.45;
		centerOffsets();
		if (offsets.exists(idx))
		{
			var off = offsets.get(idx);
			offset.x += off[0] * scale.x;
			offset.y += off[1] * scale.y;
		}
	}
	
	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (_singTimer > 0)
		{
			_singTimer -= elapsed;
			if (_singTimer <= 0 && (animation.curAnim == null || animation.finished || _singTimer < -0.35))
			{
				sing(4);
			}
		}
	}
}

class CharterNote extends EditorNote
{
	public static final sustainPalette:Array<FlxColor> = [
		0xFFC24B99,
		0xFF00FFFF,
		0xFF12FA05,
		0xFFF9393F
	];
	
	public var secIndex:Int = 0;
	public var isGhost:Bool = false;
	public var hovered:Bool = false;
	public var sustainSpr:FlxSprite;
	public var typeLabel:FlxText;
	public var dragOrigX:Float = 0;
	public var dragOrigY:Float = 0;
	public var dragOrigSus:Float = 0;
	
	public static function sustainColor(dir:Int):FlxColor
	{
		var idx = dir % 4;
		if (idx < 0) idx += 4;
		return sustainPalette[idx];
	}
	
	public function new(strumTime:Float, dir:Int, chartData:Array<Dynamic>, secIndex:Int, lane:Int, keys:Int, gridSize:Int, ghost:Bool = false)
	{
		super(strumTime, dir, null, null, true);
		this.secIndex = secIndex;
		this.isGhost = ghost;
		this.lane = lane;
		this.noteData = dir;
		this.alreadyShifted = true;
		this.chartData = chartData;
		this.sustainLength = chartData[2] ?? 0;
		this.noteType = chartData[3];
		this.mustPress = lane == 1;
		this.player = mustPress ? 0 : 1;
		
		setGraphicSize(gridSize, gridSize);
		updateHitbox();
		if (ghost) alpha = 0.42;
	}
	
	public function syncOverlays():Void
	{
		if (typeLabel != null)
		{
			typeLabel.setPosition(x - 20, y + 8);
			typeLabel.alpha = alpha;
		}
	}
	
	public function applyVisual(isSelected:Bool, pulse:Float, passed:Bool):Void
	{
		selected = isSelected;
		if (isGhost)
		{
			alpha = 0.36;
			color = FlxColor.WHITE;
			if (sustainSpr != null) sustainSpr.alpha = 0.25;
			return;
		}
		alpha = passed ? 0.52 : 1;
		if (sustainSpr != null) sustainSpr.alpha = passed ? 0.42 : 0.92;
		if (isSelected)
		{
			var v = 0.72 + Math.sin(Math.PI * 3 * pulse) * 0.24;
			color = FlxColor.fromRGBFloat(v * 0.85, v * 0.75, 1.0, 0.999);
		}
		else if (hovered)
		{
			color = 0xFFE5EEFF;
		}
		else
		{
			color = FlxColor.WHITE;
		}
	}
	
	public function hitSustainEnd(mx:Float, my:Float):Bool
	{
		if (sustainSpr == null || !sustainSpr.exists)
		{
			return mx >= x && mx <= x + width && my >= y + height - 8 && my <= y + height + 8;
		}
		var endY = sustainSpr.y + sustainSpr.height;
		return mx >= x + 4 && mx <= x + width - 4 && my >= endY - 12 && my <= endY + 12;
	}
}

class CharterEventSpr extends FlxSprite
{
	public static inline var FLAG_W:Int = 30;
	public static inline var FLAG_H:Int = 22;
	
	public var chartData:Array<Dynamic>;
	public var isGlobal:Bool = false;
	public var strumTime:Float = 0;
	public var eventName:String = '';
	public var eventCount:Int = 1;
	public var val1:String = '';
	public var val2:String = '';
	public var selected:Bool = false;
	public var hovered:Bool = false;
	public var isGhost:Bool = false;
	public var label:FlxText;
	public var dragOrigY:Float = 0;
	
	public function new(data:Array<Dynamic>, isGlobal:Bool, ghost:Bool = false)
	{
		super();
		this.chartData = data;
		this.isGlobal = isGlobal;
		this.isGhost = ghost;
		drawFlag();
		refreshData();
		if (ghost) alpha = 0.4;
	}
	
	function drawFlag():Void
	{
		makeGraphic(FLAG_W, FLAG_H, 0x00000000, true);
		var px = pixels;
		var border:FlxColor = 0xFF222222;
		var fill:FlxColor = isGlobal ? 0xFFB8C4D4 : 0xFFC6C6C6;
		var hi:FlxColor = 0xAAFFFFFF;
		var half:Int = Std.int(FLAG_H * 0.5);
		
		for (y in 0...FLAG_H)
		{
			var dist = Std.int(Math.abs(y - (half - 0.5)));
			var tipLen = Std.int(Math.max(0, half - dist));
			if (!isGlobal)
			{
				var maxX = FLAG_W - 1 - (half - tipLen);
				for (x in 0...maxX + 1)
				{
					var onEdge = (x == 0 || y == 0 || y == FLAG_H - 1 || x == maxX);
					var onHi = (y == 1 && x > 0 && x < maxX) || (x == 1 && y > 0 && y < FLAG_H - 1);
					px.setPixel32(x, y, onEdge ? border : (onHi ? hi : fill));
				}
			}
			else
			{
				var minX = half - tipLen;
				for (x in minX...FLAG_W)
				{
					var onEdge = (x == FLAG_W - 1 || y == 0 || y == FLAG_H - 1 || x == minX);
					var onHi = (y == 1 && x > minX && x < FLAG_W - 1);
					px.setPixel32(x, y, onEdge ? border : (onHi ? hi : fill));
				}
			}
		}
		dirty = true;
	}
	
	public function refreshData():Void
	{
		strumTime = chartData[0];
		var list:Array<Dynamic> = cast chartData[1];
		eventCount = list.length;
		eventName = CharterUtil.eventSummary(list);
		if (eventCount == 1 && list[0] != null)
		{
			val1 = Std.string(list[0][1] ?? '');
			val2 = Std.string(list[0][2] ?? '');
		}
		else
		{
			val1 = '';
			val2 = '';
		}
		if (label != null)
		{
			if (eventCount > 1) label.text = '$eventCount Events: $eventName';
			else
			{
				var extra = (val1.length > 0 || val2.length > 0) ? '\n$val1 / $val2' : '';
				label.text = '$eventName$extra';
			}
		}
	}
	
	public function syncLabel():Void
	{
		if (label == null) return;
		if (isGlobal) label.setPosition(x + FLAG_W + 6, y + 3);
		else label.setPosition(x - 196, y + 3);
		label.alpha = alpha;
	}
	
	public function applyVisual(isSelected:Bool, pulse:Float):Void
	{
		selected = isSelected;
		alpha = isGhost ? 0.35 : 1;
		if (isSelected)
		{
			var v = 0.72 + Math.sin(Math.PI * 3 * pulse) * 0.25;
			color = FlxColor.fromRGBFloat(1, v, 0.55, 0.999);
		}
		else if (hovered)
		{
			color = 0xFFFFFFFF;
		}
		else
		{
			color = 0xFFE8E8E8;
		}
	}
}

class CharterLaneHeader extends FlxGroup
{
	public var laneIndex:Int;
	public var icon:HealthIcon;
	public var optBtn:CharterButton;
	public var focusBg:FlxSprite;
	
	public function setMuted(muted:Bool):Void
	{
		icon.alpha = muted ? 0.38 : 1;
	}
	
	public function new(laneIndex:Int, iconName:String, onOptions:Int->Float->Float->Void)
	{
		super();
		this.laneIndex = laneIndex;
		
		focusBg = new FlxSprite(0, 0).makeGraphic(120, 66, 0x22FFFFFF, true);
		focusBg.scrollFactor.set();
		add(focusBg);
		
		icon = new HealthIcon(iconName);
		icon.scrollFactor.set();
		add(icon);
		
		optBtn = new CharterButton(0, 0, 74, 18, 'Options v', () -> {
			onOptions(laneIndex, optBtn.bg.x, optBtn.bg.y + optBtn.bg.height + 2);
		});
		add(optBtn);
	}
	
	public function setPositionCentered(centerX:Float, topY:Float, widthPx:Float):Void
	{
		focusBg.setGraphicSize(Std.int(Math.max(40, widthPx)), 68);
		focusBg.updateHitbox();
		focusBg.setPosition(centerX - focusBg.width * 0.5, topY);
		
		icon.setGraphicSize(0, 42);
		icon.updateHitbox();
		icon.setPosition(centerX - icon.width * 0.5, topY + 2);
		
		var bx = centerX - optBtn.bg.width * 0.5;
		var by = topY + 46;
		optBtn.bg.setPosition(bx, by);
		optBtn.syncParts();
	}
}

@:access(funkin.objects.HealthIcon.updateOffset)
class CharterHeaders extends FlxGroup
{
	public var isBlocked:Void->Bool;
	public var isLaneMuted:Int->Bool;
	public var stripBG:FlxSprite;
	public var stripLine:FlxSprite;
	public var lockBg:FlxSprite;
	public var lockIcon:FlxSprite;
	public var lockBtn:CharterButton;
	public var localTitle:FlxText;
	public var globalTitle:FlxText;
	public var addLocalBtn:CharterButton;
	public var addGlobalBtn:CharterButton;
	public var createLaneBtn:CharterButton;
	public var createPlusSpr:FlxSprite;
	public var laneHeaders:Array<CharterLaneHeader> = [];
	public var cam:FlxCamera;
	public var consumedClick:Bool = false;
	
	var onLaneOptions:Int->Float->Float->Void;
	var onToggleLock:Void->Void;
	var onCreateLane:Void->Void;
	var onAddEvent:Bool->Void;
	
	public function new(cam:FlxCamera, topY:Float, onToggleLock:Void->Void, onCreateLane:Void->Void, onLaneOptions:Int->Float->Float->Void, onAddEvent:Bool->Void)
	{
		super();
		this.cam = cam;
		this.cameras = [cam];
		this.onToggleLock = onToggleLock;
		this.onCreateLane = onCreateLane;
		this.onLaneOptions = onLaneOptions;
		this.onAddEvent = onAddEvent;
		
		stripBG = new FlxSprite(0, topY).makeGraphic(FlxG.width, 72, 0xCC121212, true);
		stripBG.scrollFactor.set();
		add(stripBG);
		
		stripLine = new FlxSprite(0, topY + 72).makeGraphic(FlxG.width, 1, 0xFF3A3A3A, true);
		stripLine.scrollFactor.set();
		add(stripLine);
		
		lockIcon = new FlxSprite(0, topY + 8);
		drawLockSprite(false);
		lockIcon.scrollFactor.set();
		add(lockIcon);
		
		lockBtn = new CharterButton(0, topY + 46, 86, 18, 'Unlocked', onToggleLock);
		add(lockBtn);
		
		createPlusSpr = new FlxSprite(0, topY + 10);
		drawPlusSprite();
		createPlusSpr.scrollFactor.set();
		add(createPlusSpr);
		
		createLaneBtn = new CharterButton(0, topY + 46, 86, 18, 'Create New', onCreateLane);
		add(createLaneBtn);
		
		localTitle = new FlxText(0, 0, 180, 'Local Events\n(Only This Difficulty)', 11);
		localTitle.setFormat(Paths.DEFAULT_FONT, 11, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		localTitle.borderSize = 1;
		localTitle.scrollFactor.set();
		add(localTitle);
		
		addLocalBtn = new CharterButton(0, 0, 96, 18, '+ Local Event', () -> onAddEvent(false));
		add(addLocalBtn);
		
		globalTitle = new FlxText(0, 0, 180, 'Global Events\n(All Difficulties)', 11);
		globalTitle.setFormat(Paths.DEFAULT_FONT, 11, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		globalTitle.borderSize = 1;
		globalTitle.scrollFactor.set();
		add(globalTitle);
		
		addGlobalBtn = new CharterButton(0, 0, 102, 18, '+ Global Event', () -> onAddEvent(true));
		add(addGlobalBtn);
	}
	
	function drawLockSprite(locked:Bool):Void
	{
		lockIcon.makeGraphic(32, 34, 0x00000000, true);
		var px = lockIcon.pixels;
		var shackleCol:FlxColor = locked ? 0xFFC6C6C6 : 0xFF909090;
		var bodyCol:FlxColor = locked ? 0xFFD06060 : 0xFFC6C6C6;
		px.fillRect(new Rectangle(8, locked ? 4 : 2, 16, 3), 0xFF222222);
		px.fillRect(new Rectangle(9, locked ? 5 : 3, 14, 2), shackleCol);
		px.fillRect(new Rectangle(8, locked ? 4 : 2, 3, 12), 0xFF222222);
		px.fillRect(new Rectangle(9, locked ? 5 : 3, 2, 11), shackleCol);
		if (locked)
		{
			px.fillRect(new Rectangle(21, 4, 3, 12), 0xFF222222);
			px.fillRect(new Rectangle(21, 5, 2, 11), shackleCol);
		}
		else
		{
			px.fillRect(new Rectangle(21, 2, 3, 7), 0xFF222222);
			px.fillRect(new Rectangle(21, 3, 2, 6), shackleCol);
		}
		px.fillRect(new Rectangle(4, 14, 24, 19), 0xFF222222);
		px.fillRect(new Rectangle(5, 15, 22, 17), bodyCol);
		px.fillRect(new Rectangle(5, 15, 22, 1), 0x88FFFFFF);
		px.fillRect(new Rectangle(14, 20, 4, 4), 0xFF222222);
		px.fillRect(new Rectangle(15, 24, 2, 4), 0xFF222222);
		lockIcon.dirty = true;
	}
	
	function drawPlusSprite():Void
	{
		createPlusSpr.makeGraphic(30, 30, 0x00000000, true);
		var px = createPlusSpr.pixels;
		px.fillRect(new Rectangle(10, 2, 10, 26), 0xFF222222);
		px.fillRect(new Rectangle(2, 10, 26, 10), 0xFF222222);
		px.fillRect(new Rectangle(11, 3, 8, 24), 0xFF56B856);
		px.fillRect(new Rectangle(3, 11, 24, 8), 0xFF56B856);
		px.fillRect(new Rectangle(11, 3, 8, 2), 0x66FFFFFF);
		px.fillRect(new Rectangle(3, 11, 8, 2), 0x66FFFFFF);
		createPlusSpr.dirty = true;
	}
	
	public function rebuildLanes(lanes:Int, bfIcon:String, dadIcon:String, gfIcon:String, isGF:Bool, mustHit:Bool):Void
	{
		for (lh in laneHeaders)
		{
			remove(lh, true);
			lh.destroy();
		}
		laneHeaders = [];
		
		for (i in 0...lanes)
		{
			var iconName = switch (i)
			{
				case 0: (isGF && !mustHit) ? gfIcon : dadIcon;
				case 1: (isGF && mustHit) ? gfIcon : bfIcon;
				default: gfIcon;
			};
			var hdr = new CharterLaneHeader(i, iconName, onLaneOptions);
			hdr.icon.updateOffset = false;
			add(hdr);
			laneHeaders.push(hdr);
		}
	}
	
	public function syncIcons(bfIcon:String, dadIcon:String, gfIcon:String, isGF:Bool, mustHit:Bool):Void
	{
		for (i => lh in laneHeaders)
		{
			var iconName = switch (i)
			{
				case 0: (isGF && !mustHit) ? gfIcon : dadIcon;
				case 1: (isGF && mustHit) ? gfIcon : bfIcon;
				default: gfIcon;
			};
			lh.icon.updateOffset = false;
			lh.icon.changeIcon(iconName);
			lh.setMuted(isLaneMuted != null && isLaneMuted(i));
			lh.focusBg.visible = (CharterSettings.showCamHighlights && ((mustHit && i == 1) || (!mustHit && i == 0)));
		}
	}
	
	public function syncLayout(topY:Float, gridScreenLeft:Float, gridScreenRight:Float, laneScreenWidth:Float, locked:Bool):Void
	{
		var laneCount = laneHeaders.length;
		for (i => lh in laneHeaders)
		{
			var center = gridScreenLeft + (i + 0.5) * laneScreenWidth;
			lh.setPositionCentered(center, topY + 2, laneScreenWidth);
		}
		
		var lockCenter = Math.max(54, gridScreenLeft - 58);
		lockIcon.setPosition(lockCenter - lockIcon.width * 0.5, topY + 8);
		lockBtn.bg.setPosition(lockCenter - lockBtn.bg.width * 0.5, topY + 48);
		lockBtn.label.text = locked ? 'Locked' : 'Unlocked';
		lockBtn.toggled = locked;
		lockBtn.syncParts();
		drawLockSprite(locked);
		
		var addCenter = Math.min(FlxG.width - 54, gridScreenRight + 58);
		createPlusSpr.setPosition(addCenter - createPlusSpr.width * 0.5, topY + 10);
		createLaneBtn.bg.setPosition(addCenter - createLaneBtn.bg.width * 0.5, topY + 48);
		createLaneBtn.syncParts();
		
		var eventY = FlxG.height * 0.5 - 78;
		localTitle.setPosition(Math.max(4, gridScreenLeft - 188), eventY);
		addLocalBtn.bg.setPosition(localTitle.x + (180 - addLocalBtn.bg.width) * 0.5, eventY + 34);
		addLocalBtn.syncParts();
		
		globalTitle.setPosition(Math.min(FlxG.width - 184, gridScreenRight + 8), eventY);
		addGlobalBtn.bg.setPosition(globalTitle.x + (180 - addGlobalBtn.bg.width) * 0.5, eventY + 34);
		addGlobalBtn.syncParts();
		if (laneCount == 0) return;
	}
	
	public function isPointerBlocking():Bool
	{
		var mp = FlxG.mouse.getScreenPosition(cam);
		var onStrip = mp.y >= stripBG.y && mp.y <= stripBG.y + stripBG.height;
		var onLocal = mp.x >= addLocalBtn.bg.x && mp.x <= addLocalBtn.bg.x + addLocalBtn.bg.width && mp.y >= addLocalBtn.bg.y && mp.y <= addLocalBtn.bg.y
			+ addLocalBtn.bg.height;
		var onGlobal = mp.x >= addGlobalBtn.bg.x && mp.x <= addGlobalBtn.bg.x + addGlobalBtn.bg.width && mp.y >= addGlobalBtn.bg.y && mp.y <= addGlobalBtn.bg.y
			+ addGlobalBtn.bg.height;
		mp.put();
		return onStrip || onLocal || onGlobal;
	}
	
	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		consumedClick = false;
		if (isBlocked != null && isBlocked()) return;
		var mp = FlxG.mouse.getScreenPosition(cam);
		var clicked = FlxG.mouse.justPressed;
		
		if (lockBtn.hitCheck(mp.x, mp.y, clicked) && clicked) consumedClick = true;
		if (createLaneBtn.hitCheck(mp.x, mp.y, clicked) && clicked) consumedClick = true;
		if (addLocalBtn.hitCheck(mp.x, mp.y, clicked) && clicked) consumedClick = true;
		if (addGlobalBtn.hitCheck(mp.x, mp.y, clicked) && clicked) consumedClick = true;
		for (lh in laneHeaders)
		{
			if (lh.optBtn.hitCheck(mp.x, mp.y, clicked) && clicked) consumedClick = true;
		}
		mp.put();
	}
}
