package funkin.states.editors;

import haxe.Json;
import haxe.CallStack;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

import flixel.group.FlxContainer;
import flixel.addons.display.FlxGridOverlay;
import flixel.addons.display.FlxBackdrop;
import flixel.addons.effects.FlxSkewedSprite;

import haxe.ui.core.Component;
import haxe.ui.containers.Box;
import haxe.ui.containers.HBox;
import haxe.ui.containers.VBox;
import haxe.ui.containers.ScrollView;
import haxe.ui.components.Button;
import haxe.ui.components.CheckBox;
import haxe.ui.components.DropDown;
import haxe.ui.components.Label;
import haxe.ui.components.NumberStepper;
import haxe.ui.components.TextField;
import haxe.ui.backend.flixel.UIState;

import openfl.display.Shape;
import openfl.geom.Rectangle;

import funkin.objects.Character;

using StringTools;
using funkin.states.editors.ui.ToolKitUtils;

typedef StageJsonData =
{
	var directory:String;
	var defaultZoom:Float;
	var isPixelStage:Bool;
	var boyfriend:Array<Float>;
	var girlfriend:Array<Float>;
	var opponent:Array<Float>;
	var hide_girlfriend:Bool;
	var camera_boyfriend:Array<Float>;
	var camera_opponent:Array<Float>;
	var camera_girlfriend:Array<Float>;
	var camera_speed:Float;
}

typedef StagePropEntry =
{
	var id:String;
	var varName:String;
	var image:String;
	var x:Float;
	var y:Float;
	var scaleX:Float;
	var scaleY:Float;
	var ?skewX:Null<Float>;
	var ?skewY:Null<Float>;
	var ?graphicSizeFactor:Null<Float>;
	var scrollX:Float;
	var scrollY:Float;
	var angle:Float;
	var alpha:Float;
	var zIndex:Int;
	var antialiasing:Bool;
	var flipX:Bool;
	var ?flipY:Null<Bool>;
	var isSolid:Bool;
	var solidW:Int;
	var solidH:Int;
	var solidColor:Int;
	var animPrefix:String;
	var animFps:Int;
	var animLoop:Bool;
	var visible:Bool;
	var fromScript:Bool;
}

enum abstract StageDragMode(Int)
{
	var MOVE = 0;
	var CAM = 1;
	var NONE = 2;
}

enum StageEditorChange
{
	CPropTransform(id:String, oldP:StagePropEntry, newP:StagePropEntry);
	CCharPos(role:String, oldPos:Array<Float>, newPos:Array<Float>);
	CCharCam(role:String, oldPos:Array<Float>, newPos:Array<Float>);
	CStageProps(oldData:StageJsonData, newData:StageJsonData);
	CPropsList(oldList:Array<StagePropEntry>, newList:Array<StagePropEntry>);
}

typedef StageMenuEntry =
{
	var label:String;
	var ?action:Void->Void;
	var ?divider:Bool;
}

class StageEditor extends UIState
{
	public static final MAX_UNDO:Int = 100;

	static final PANEL_W:Float = 430;
	static final TOP_BAR_H:Float = 32;
	static final FPS_SAFE_X:Float = 256;
	static final ROLES:Array<String> = ['boyfriend', 'girlfriend', 'opponent'];

	static final SCRIPT_BEGIN = "// <stage-editor-props>";
	static final SCRIPT_END = "// </stage-editor-props>";
	static final PROP_TAG = "//@prop ";

	static final MIN_ZOOM:Float = 0.08;
	static final MAX_ZOOM:Float = 4.0;

	static final COL_BAR = "background-color: #252629; background-opacity: 0.96; border-bottom: 1px solid #45484E;";
	static final COL_PANEL = "background-color: #262729; background-opacity: 0.90; border: 1px solid #4A4D53; border-radius: 4px;";
	static final COL_POPUP = "background-color: #262729; background-opacity: 0.98; border: 1px solid #555961; border-radius: 4px;";
	static final COL_FLAT = "background-color: #252629; background-opacity: 0.0; border: 0px solid #000000; color: #E4E6EB; font-size: 13px;";
	static final COL_CARD_ON = "background-color: #34373C; background-opacity: 0.95; border: 1px solid #8A9099; border-radius: 3px;";
	static final COL_CARD_OFF = "background-color: #2C2E32; background-opacity: 0.72; border: 1px solid #3E4147; border-radius: 3px;";
	static final COL_CARD_CHAR = "background-color: #28303A; background-opacity: 0.88; border: 1px solid #4A6482; border-radius: 3px;";
	static final COL_GREEN = "background-color: #2E6932; border: 1px solid #4CA652; color: #FFFFFF;";
	static final COL_AMBER = "background-color: #7D7418; border: 1px solid #BFB230; color: #FFFFFF;";
	static final COL_RED = "background-color: #7D2A2A; border: 1px solid #BF4343; color: #FFFFFF;";
	static final COL_CYAN = "background-color: #246F82; border: 1px solid #3BB0CE; color: #FFFFFF;";
	static final COL_ORANGE = "background-color: #9A5524; border: 1px solid #DE823F; color: #FFFFFF;";
	static final COL_MUTED = "background-color: #383B40; border: 1px solid #52565E; color: #CFD3DA;";

	static final RE_RAND = ~/FlxG\.random\.(?:int|float)\(\s*(-?[0-9.]+)\s*,\s*(-?[0-9.]+)\s*\)/;
	static final RE_ONLOAD = ~/function\s+on(?:Load|Create)\s*\([^)]*\)\s*(?::\s*\w+)?\s*\{/;
	static final RE_DECL = ~/(?:^|[;{}\n])[ \t]*(?:var[ \t]+)?([a-zA-Z_]\w*)(?:[ \t]*:[ \t]*[\w<>]+)?[ \t]*=[ \t]*new[ \t]+(BGSprite|FlxSprite|Bopper)[ \t]*\(/g;
	static final RE_BAD_ID = ~/[^a-zA-Z0-9_]/g;

	var activeModDir:String = '';
	var stageId:String = '';
	var stageFolder:String = '';
	var stageData:StageJsonData;
	var props:Array<StagePropEntry> = [];
	var propSprites:Map<String, FlxSprite> = [];
	var propLoaded:Map<String, Bool> = [];
	var scriptOrig:Map<String, StagePropEntry> = [];
	var cardTitleMap:Map<String, Button> = [];
	var charZ:Map<String, Int> = ['girlfriend' => 98, 'opponent' => 99, 'boyfriend' => 100];

	var grid:FlxBackdrop;
	var axisLayer:FlxContainer;
	var worldLayer:FlxContainer;
	var camGizmo:FlxCamera;
	var gizmoCanvas:FlxSprite;
	var gizmoShape:Shape = new Shape();
	var gizmoPts:Array<FlxPoint> = [for (_ in 0...9) FlxPoint.get()];
	var gizmoCenter:FlxPoint = FlxPoint.get();
	var activeHandle:Int = -1;
	var hoveredHandle:Int = -1;
	var dragStartProp:Null<StagePropEntry> = null;
	var dragCenterWorld = FlxPoint.get();
	var dragStartAngle:Float = 0;
	var camPointer:FlxSprite;
	var camHUD:FlxCamera;

	var bfChar:Character;
	var gfChar:Character;
	var dadChar:Character;
	var bfId:String = 'bf';
	var gfId:String = 'gf';
	var dadId:String = 'dad';

	var selectedKind:String = 'prop';
	var selectedId:String = '';
	var expandedId:Null<String> = null;

	var topBar:HBox;
	var headerStatus:Label;
	var stageDropDown:DropDown;
	var infoPanel:VBox;
	var listPanel:VBox;
	var listScroll:ScrollView;
	var listBox:VBox;
	var dragBar:VBox;
	var dragModeLabel:Label;
	var dragMoveBtn:Button;
	var dragCamBtn:Button;
	var dragNoneBtn:Button;

	var zoomStep:NumberStepper;
	var camSpeedStep:NumberStepper;
	var dirField:TextField;
	var pixelChk:CheckBox;
	var hideGfChk:CheckBox;
	var showCharsChk:CheckBox;
	var parallaxChk:CheckBox;

	var openMenu:Null<VBox> = null;
	var activeModal:Null<Box> = null;

	var undoStack:Array<StageEditorChange> = [];
	var redoStack:Array<StageEditorChange> = [];
	var savedUndoIndex:Int = 0;
	var nonUndoDirty:Bool = false;

	var zoomLevel:Float = 0;
	var targetZoom:Float = 1;
	var targetScroll = FlxPoint.get();
	var zoomAnchor = FlxPoint.get();
	var useZoomAnchor:Bool = false;

	var dragMode:StageDragMode = MOVE;
	var draggingObject:Bool = false;
	var draggingCam:Bool = false;
	var isCameraDragging:Bool = false;
	var isTextFieldFocused:Bool = false;
	var soundKeysDisabled:Bool = false;
	var isSyncingUI:Bool = false;
	var showAxisGizmo:Bool = true;
	var showCharacters:Bool = true;
	var useEditorParallax:Bool = true;
	var bgGridVisible:Bool = true;
	var goToPlayState:Bool = false;

	var dragStartMouse = FlxPoint.get();
	var dragStartObjX:Float = 0;
	var dragStartObjY:Float = 0;
	var dragStartCam:Array<Float> = [0, 0];
	var _mouseWorld = FlxPoint.get();
	var _camPt = FlxPoint.get();

	var existingScriptRaw:String = '';
	var scriptFileName:String = 'script.hx';
	var propCounter:Int = 1;
	var lastHeader:String = '';
	var lastDragTxt:String = '';

	public function new(?stage:String, goToPlayState:Bool = false)
	{
		super();
		if (stage != null && stage.trim().length > 0) stageId = stage.trim();
		this.goToPlayState = goToPlayState;
	}

	override function create()
	{
		super.create();

		FlxG.cameras.reset();
		FlxG.cameras.add(camGizmo = new FlxCamera(), false);
		camGizmo.bgColor = 0x0;
		FlxG.cameras.add(camHUD = new FlxCamera(), false);
		camHUD.bgColor = 0x0;
		FlxG.mouse.visible = true;
		root.cameras = [camHUD];

		grid = new FlxBackdrop(FlxGridOverlay.create(100, 100, 200, 200).graphic);
		grid.alpha = 0.35;
		grid.visible = bgGridVisible;
		add(grid);

		axisLayer = new FlxContainer();
		axisLayer.add(new FlxSprite(-10000, -1).makeGraphic(20000, 2, 0x70FF4A4A));
		axisLayer.add(new FlxSprite(-1, -10000).makeGraphic(2, 20000, 0x704AFF6A));
		axisLayer.visible = showAxisGizmo;
		add(axisLayer);

		worldLayer = new FlxContainer();
		add(worldLayer);

		gizmoCanvas = new FlxSprite(0, 0);
		gizmoCanvas.makeGraphic(FlxG.width, FlxG.height, 0x0, true);
		gizmoCanvas.scrollFactor.set(0, 0);
		gizmoCanvas.cameras = [camGizmo];
		add(gizmoCanvas);

		camPointer = new FlxSprite();
		camPointer.makeGraphic(32, 32, 0x0, true);
		camPointer.pixels.fillRect(new Rectangle(14, 0, 4, 32), 0xFFFFB74D);
		camPointer.pixels.fillRect(new Rectangle(0, 14, 32, 4), 0xFFFFB74D);
		camPointer.dirty = true;
		camPointer.visible = false;
		add(camPointer);

		buildTopBar();
		buildInfoPanel();
		buildListPanel();
		buildDragBar();
		layoutUI();

		activeModDir = resolveActiveModDirectory();
		final modStages = getModStagesList(activeModDir);
		if (stageId.length == 0 || !modStages.contains(stageId))
			stageId = modStages.length > 0 ? modStages[0] : '';

		refreshStageDropDown();
		if (stageId.length > 0) loadStage(stageId);
		else createBlankStage();
	}

	function resolveActiveModDirectory():String
	{
		#if MODS_ALLOWED
		final cur = Mods.currentModDirectory;
		if (cur != null && cur.trim().length > 0) return cur.trim();
		#end
		#if sys
		if (FileSystem.exists('content/NMV-Base-Game/data/stages')) return 'NMV-Base-Game';
		if (FileSystem.exists('content'))
			for (e in FileSystem.readDirectory('content'))
				if (FileSystem.isDirectory('content/$e/data/stages')) return e;
		#end
		return '';
	}

	inline function getActiveStagesRoot(modDir:String):String
		return modDir.trim().length > 0 ? 'content/${modDir.trim()}/data/stages' : 'mods/data/stages';

	function getModStagesList(modDir:String):Array<String>
	{
		final list:Array<String> = [];
		#if sys
		final rootPath = getActiveStagesRoot(modDir);
		if (FileSystem.exists(rootPath) && FileSystem.isDirectory(rootPath))
		{
			for (e in FileSystem.readDirectory(rootPath))
			{
				final full = '$rootPath/$e';
				if (FileSystem.isDirectory(full))
				{
					if ((FileSystem.exists('$full/data.json') || FileSystem.exists('$full/script.hx') || FileSystem.exists('$full/scripts.hx')) && !list.contains(e))
						list.push(e);
				}
				else if (e.endsWith('.json'))
				{
					final id = e.withoutExtension();
					if (!list.contains(id)) list.push(id);
				}
			}
		}
		#end
		list.sort((a, b) -> Reflect.compare(a.toLowerCase(), b.toLowerCase()));
		return list;
	}

	inline function addAll(parent:Component, items:Array<Component>)
		for (c in items) parent.addComponent(c);

	inline function place(c:Component, x:Float, y:Float)
	{
		c.horizontalAlign = "left";
		c.verticalAlign = "top";
		c.marginLeft = x;
		c.marginTop = y;
	}

	inline function vcenter(box:Component)
		for (c in box.childComponents) c.verticalAlign = "center";

	inline function mkSpacer():Box
	{
		final sp = new Box();
		sp.percentWidth = 100;
		return sp;
	}

	inline function mkLabel(txt:String, size:Int = 11, col:String = "#CFD3DA"):Label
	{
		final l = new Label();
		l.text = txt;
		l.styleString = 'color: $col; font-size: ${size}px;';
		return l;
	}

	inline function mkBtn(txt:String, w:Float, h:Float, style:String, fn:Void->Void):Button
	{
		final b = new Button();
		b.text = txt;
		if (w > 0) b.width = w;
		if (h > 0) b.height = h;
		b.styleString = style;
		b.onClick = (_) -> fn();
		return b;
	}

	inline function mkRow(gap:Int = 6):HBox
	{
		final r = new HBox();
		r.styleString = 'spacing: $gap;';
		return r;
	}

	inline function mkCol(gap:Int = 4):VBox
	{
		final c = new VBox();
		c.styleString = 'spacing: $gap;';
		return c;
	}

	inline function mkStep(val:Float, step:Float, w:Float, ?min:Float, ?max:Float, ?fn:Float->Void, ?precision:Int):NumberStepper
	{
		final s = new NumberStepper();
		s.width = w;
		s.height = 24;
		s.step = step;
		if (min != null) s.min = min;
		if (max != null) s.max = max;
		if (precision != null) s.precision = precision;
		s.pos = val;
		if (fn != null) s.onChange = (_) -> if (!isSyncingUI) fn(s.pos);
		return s;
	}

	inline function mkField(val:String, w:Float, placeholder:String = ''):TextField
	{
		final tf = new TextField();
		tf.width = w;
		tf.height = 24;
		tf.text = val;
		tf.placeholder = placeholder;
		return tf;
	}

	inline function mkCheck(txt:String, val:Bool, ?fn:Bool->Void):CheckBox
	{
		final cb = new CheckBox();
		cb.text = txt;
		cb.selected = val;
		cb.styleString = "color: #E4E6EB; font-size: 12px;";
		if (fn != null) cb.onChange = (_) -> if (!isSyncingUI) fn(cb.selected);
		return cb;
	}

	inline function mkDrop(w:Float, items:Array<String>, fn:String->Void):DropDown
	{
		final dd = new DropDown();
		dd.width = w;
		dd.height = 24;
		dd.populateList([for (i in items) ToolKitUtils.makeSimpleDropDownItem(i)]);
		dd.onChange = (e) -> if (!isSyncingUI && e.data != null && e.data.isDropDownItem()) fn(e.data.id);
		return dd;
	}

	inline function runSilent(fn:Void->Void)
	{
		final prev = isSyncingUI;
		isSyncingUI = true;
		fn();
		isSyncingUI = prev;
	}

	inline function chkLbl(on:Bool, txt:String):String
		return '${on ? "[x]" : "[ ]"} $txt';

	inline function hovered(comp:Null<Component>):Bool
	{
		if (comp == null || !comp.visible) return false;
		final mx = FlxG.mouse.viewX;
		final my = FlxG.mouse.viewY;
		return mx >= comp.screenLeft && mx <= comp.screenLeft + comp.width && my >= comp.screenTop && my <= comp.screenTop + comp.height;
	}

	inline function cloneStageData(d:StageJsonData):StageJsonData
	{
		return {
			directory: d.directory,
			defaultZoom: d.defaultZoom,
			isPixelStage: d.isPixelStage,
			boyfriend: d.boyfriend.copy(),
			girlfriend: d.girlfriend.copy(),
			opponent: d.opponent.copy(),
			hide_girlfriend: d.hide_girlfriend,
			camera_boyfriend: d.camera_boyfriend.copy(),
			camera_opponent: d.camera_opponent.copy(),
			camera_girlfriend: d.camera_girlfriend.copy(),
			camera_speed: d.camera_speed
		};
	}

	function setSoundKeys(on:Bool)
	{
		FlxG.sound.muteKeys = on ? ClientPrefs.muteKeys : [];
		FlxG.sound.volumeDownKeys = on ? ClientPrefs.volumeDownKeys : [];
		FlxG.sound.volumeUpKeys = on ? ClientPrefs.volumeUpKeys : [];
	}

	function buildTopBar()
	{
		topBar = new HBox();
		topBar.height = TOP_BAR_H;
		topBar.styleString = '$COL_BAR padding-left: ${FPS_SAFE_X}px; padding-right: 8px; spacing: 4;';

		function addMenu(label:String, items:Void->Array<StageMenuEntry>)
		{
			var btn:Button = null;
			btn = mkBtn(label, 0, 26, COL_FLAT, () -> openDropdownMenu(btn, items()));
			topBar.addComponent(btn);
		}

		addMenu('File', () -> [
			{label: 'New Blank Stage', action: createBlankStage},
			{divider: true, label: ''},
			{label: 'Save Stage  (Ctrl+S)', action: () -> saveStage(false)},
			{label: 'Save data.json As...', action: saveDataJsonAs},
			{label: 'Export script.hx As...', action: saveScriptHxAs},
			{divider: true, label: ''},
			{label: 'Exit  (Esc)', action: exitState}
		]);
		addMenu('Edit', () -> [
			{label: 'Undo  (Ctrl+Z)', action: undo},
			{label: 'Redo  (Ctrl+Y)', action: redo},
			{divider: true, label: ''},
			{label: 'Add Sprite', action: () -> addProp(false)},
			{label: 'Add Solid Box', action: () -> addProp(true)},
			{label: 'Duplicate  (Ctrl+D)', action: duplicateSelected},
			{label: 'Delete  (Del)', action: deleteSelected}
		]);
		addMenu('View', () -> [
			{label: 'Focus BF  (1)', action: () -> focusChar(bfChar)},
			{label: 'Focus GF  (2)', action: () -> focusChar(gfChar)},
			{label: 'Focus Dad  (3)', action: () -> focusChar(dadChar)},
			{label: 'Focus Selected  (F)', action: focusSelected},
			{label: 'Fit Stage  (Shift+F)', action: fitStage},
			{divider: true, label: ''},
			{label: chkLbl(showCharacters, 'Show Chars  (H)'), action: toggleCharacters},
			{label: chkLbl(useEditorParallax, 'Parallax  (P)'), action: toggleParallax},
			{label: chkLbl(showAxisGizmo, 'Axis Gizmo  (V)'), action: () -> { showAxisGizmo = !showAxisGizmo; axisLayer.visible = showAxisGizmo; }},
			{label: chkLbl(bgGridVisible, 'BG Grid  (G)'), action: () -> { bgGridVisible = !bgGridVisible; grid.visible = bgGridVisible; }},
			{divider: true, label: ''},
			{label: 'Zoom In  (Wheel / Ctrl++)', action: () -> stepZoom(0.16, false)},
			{label: 'Zoom Out  (Wheel / Ctrl+-)', action: () -> stepZoom(-0.16, false)},
			{label: 'Reset Zoom  (Ctrl+0)', action: () -> setZoom(stageData.defaultZoom)}
		]);

		headerStatus = mkLabel('"$stageId"', 13, "#FFFFFF");
		stageDropDown = mkDrop(185, [], (id) -> if (id != stageId) loadStage(id));
		stageDropDown.onClick = (_) -> refreshStageDropDown();

		addAll(topBar, [
			mkLabel('>', 13, "#90959E"),
			headerStatus,
			mkSpacer(),
			stageDropDown,
			mkBtn('R', 26, 24, COL_MUTED, () -> {
				activeModDir = resolveActiveModDirectory();
				refreshStageDropDown();
				if (stageId.length > 0) loadStage(stageId);
			}),
			mkBtn('Save', 58, 24, COL_GREEN, () -> saveStage(false))
		]);
		vcenter(topBar);
		topBar.cameras = [camHUD];
		root.addComponent(topBar);
	}

	function closeMenu()
	{
		if (openMenu == null) return;
		root.removeComponent(openMenu);
		openMenu = null;
	}

	function openDropdownMenu(anchor:Component, items:Array<StageMenuEntry>)
	{
		if (openMenu != null)
		{
			final same = openMenu.id == 'menu_${anchor.text}';
			closeMenu();
			if (same) return;
		}
		final m = new VBox();
		m.id = 'menu_${anchor.text}';
		m.width = 250;
		m.styleString = '$COL_POPUP padding: 4px; spacing: 2;';
		for (it in items)
		{
			if (it.divider == true)
			{
				final sep = new Box();
				sep.percentWidth = 100;
				sep.height = 1;
				sep.styleString = "background-color: #45484E; margin-top: 2px; margin-bottom: 2px;";
				m.addComponent(sep);
			}
			else m.addComponent(mkBtn(it.label, 240, 24, '$COL_FLAT text-align: left; padding-left: 8px; font-size: 12px;', () -> {
				closeMenu();
				if (it.action != null) it.action();
			}));
		}
		place(m, Math.min(anchor.screenLeft, FlxG.width - m.width - 8), TOP_BAR_H + 2);
		m.cameras = [camHUD];
		root.addComponent(m);
		openMenu = m;
	}

	function buildInfoPanel()
	{
		infoPanel = new VBox();
		infoPanel.width = PANEL_W;
		infoPanel.styleString = '$COL_PANEL padding: 10px; spacing: 8;';

		final zCol = mkCol(2);
		zoomStep = mkStep(0.9, 0.05, 92, MIN_ZOOM, MAX_ZOOM, (v) -> {
			final prev = cloneStageData(stageData);
			stageData.defaultZoom = v;
			setZoom(v);
			pushUndo(CStageProps(prev, cloneStageData(stageData)));
		}, 2);
		addAll(zCol, [mkLabel('Default Zoom'), zoomStep]);

		final csCol = mkCol(2);
		camSpeedStep = mkStep(1.0, 0.1, 92, 0.1, 10.0, (v) -> {
			final prev = cloneStageData(stageData);
			stageData.camera_speed = v;
			pushUndo(CStageProps(prev, cloneStageData(stageData)));
		}, 2);
		addAll(csCol, [mkLabel('Cam Speed'), camSpeedStep]);

		final dCol = mkCol(2);
		dirField = mkField('', 198, 'optional folder');
		dirField.onChange = (_) -> if (!isSyncingUI) { stageData.directory = dirField.text.trim(); nonUndoDirty = true; };
		addAll(dCol, [mkLabel('Directory'), dirField]);

		final r1 = mkRow(10);
		addAll(r1, [zCol, csCol, dCol]);

		pixelChk = mkCheck('Pixel', false, (v) -> {
			final prev = cloneStageData(stageData);
			stageData.isPixelStage = v;
			pushUndo(CStageProps(prev, cloneStageData(stageData)));
		});
		hideGfChk = mkCheck('Hide GF', false, (v) -> {
			final prev = cloneStageData(stageData);
			stageData.hide_girlfriend = v;
			updateCharVisibility();
			pushUndo(CStageProps(prev, cloneStageData(stageData)));
		});
		showCharsChk = mkCheck('Chars', true, (v) -> { showCharacters = v; updateCharVisibility(); });
		parallaxChk = mkCheck('Parallax', true, (v) -> { useEditorParallax = v; applyParallaxAll(); });

		final r2 = mkRow(12);
		addAll(r2, [pixelChk, hideGfChk, showCharsChk, parallaxChk]);

		final r3 = mkRow(5);
		addAll(r3, [
			mkBtn('BF', 48, 22, COL_MUTED, () -> focusChar(bfChar)),
			mkBtn('GF', 48, 22, COL_MUTED, () -> focusChar(gfChar)),
			mkBtn('Dad', 52, 22, COL_MUTED, () -> focusChar(dadChar)),
			mkBtn('Fit', 52, 22, COL_MUTED, fitStage),
			mkBtn('Reset Z', 72, 22, COL_MUTED, () -> setZoom(stageData.defaultZoom)),
			mkBtn('Preview .hx', 104, 22, COL_CYAN, openScriptPreviewModal)
		]);

		addAll(infoPanel, [r1, r2, r3]);
		infoPanel.cameras = [camHUD];
		root.addComponent(infoPanel);
	}

	function buildListPanel()
	{
		listPanel = new VBox();
		listPanel.width = PANEL_W;
		listPanel.styleString = '$COL_PANEL padding: 8px; spacing: 6;';

		listScroll = new ScrollView();
		listScroll.percentWidth = 100;
		listScroll.percentContentWidth = 100;
		listScroll.styleString = "background-opacity: 0.0; border: 0px solid #000000;";

		listBox = new VBox();
		listBox.percentWidth = 100;
		listBox.styleString = "spacing: 6; padding-right: 4px;";
		listScroll.addComponent(listBox);

		final footer = mkRow(6);
		footer.percentWidth = 100;
		addAll(footer, [
			mkBtn('+ Sprite', 198, 28, '$COL_GREEN font-size: 13px;', () -> addProp(false)),
			mkBtn('+ Solid Box', 198, 28, '$COL_CYAN font-size: 13px;', () -> addProp(true))
		]);

		addAll(listPanel, [listScroll, footer]);
		listPanel.cameras = [camHUD];
		root.addComponent(listPanel);
	}

	function buildDragBar()
	{
		dragBar = new VBox();
		dragBar.width = 276;
		dragBar.styleString = "spacing: 4;";

		dragMoveBtn = mkBtn('MOVE', 89, 24, COL_CYAN, () -> setDragMode(MOVE));
		dragCamBtn = mkBtn('CAM', 89, 24, COL_ORANGE, () -> setDragMode(CAM));
		dragNoneBtn = mkBtn('NONE', 89, 24, COL_RED, () -> setDragMode(NONE));
		final row = mkRow(4);
		addAll(row, [dragMoveBtn, dragCamBtn, dragNoneBtn]);

		final box = new Box();
		box.width = 276;
		box.height = 26;
		box.styleString = '$COL_PANEL padding-left: 8px;';
		dragModeLabel = mkLabel('', 11, '#FFFFFF');
		dragModeLabel.verticalAlign = "center";
		box.addComponent(dragModeLabel);

		addAll(dragBar, [row, box]);
		dragBar.cameras = [camHUD];
		root.addComponent(dragBar);
		refreshDragModeUI();
	}

	function layoutUI()
	{
		final listTop = TOP_BAR_H + 142;
		root.left = root.top = 0;
		root.width = FlxG.width;
		root.height = FlxG.height;

		topBar.width = FlxG.width;
		place(topBar, 0, 0);
		place(infoPanel, FlxG.width - PANEL_W - 12, TOP_BAR_H + 10);
		place(listPanel, FlxG.width - PANEL_W - 12, listTop);
		listPanel.height = Math.max(180, FlxG.height - listTop - 22);
		listScroll.height = Math.max(100, listPanel.height - 56);
		place(dragBar, 12, FlxG.height - 78);

		if (activeModal != null)
		{
			activeModal.width = FlxG.width;
			activeModal.height = FlxG.height;
			place(activeModal, 0, 0);
		}
		root.invalidateComponentLayout();
	}

	override function onResize(width:Int, height:Int)
	{
		super.onResize(width, height);
		if (gizmoCanvas != null && FlxG.width > 0 && FlxG.height > 0
			&& (gizmoCanvas.width != FlxG.width || gizmoCanvas.height != FlxG.height))
			gizmoCanvas.makeGraphic(FlxG.width, FlxG.height, 0x0, true);
		layoutUI();
	}

	function refreshDragModeUI()
	{
		dragMoveBtn.opacity = dragMode == MOVE ? 1.0 : 0.42;
		dragCamBtn.opacity = dragMode == CAM ? 1.0 : 0.42;
		dragNoneBtn.opacity = dragMode == NONE ? 1.0 : 0.42;
		lastDragTxt = '';
		updateCamPointer();
	}

	function setDragMode(mode:StageDragMode)
	{
		dragMode = mode;
		refreshDragModeUI();
		FlxG.sound.play(Paths.sound('ui/mouseClick'), 0.6);
	}

	function toggleCharacters()
	{
		showCharacters = !showCharacters;
		runSilent(() -> showCharsChk.selected = showCharacters);
		updateCharVisibility();
	}

	function applyParallaxAll()
	{
		for (p in props)
		{
			final sp = propSprites.get(p.id);
			if (sp != null) sp.scrollFactor.set(useEditorParallax ? p.scrollX : 1, useEditorParallax ? p.scrollY : 1);
		}
	}

	function toggleParallax()
	{
		useEditorParallax = !useEditorParallax;
		runSilent(() -> parallaxChk.selected = useEditorParallax);
		applyParallaxAll();
	}

	function updateCharVisibility()
	{
		if (bfChar != null) bfChar.visible = showCharacters;
		if (dadChar != null) dadChar.visible = showCharacters;
		if (gfChar != null) gfChar.visible = showCharacters && !stageData.hide_girlfriend;
	}

	function defaultStageData():StageJsonData
	{
		return {
			directory: '',
			defaultZoom: 0.77,
			isPixelStage: false,
			boyfriend: [1885, 490],
			girlfriend: [1195, 440],
			opponent: [660, 630],
			hide_girlfriend: false,
			camera_boyfriend: [0, 0],
			camera_opponent: [0, 0],
			camera_girlfriend: [0, 0],
			camera_speed: 1.0
		};
	}

	function writeCrashLog(context:String, err:Dynamic)
	{
		final msg = '[$context] $err\n' + CallStack.toString(CallStack.exceptionStack());
		Sys.println(msg);
		#if sys
		try { File.saveContent('stage_editor_crash.txt', msg); } catch (_:Dynamic) {}
		#end
	}

	function refreshStageDropDown()
	{
		final list = getModStagesList(activeModDir);
		runSilent(() -> {
			stageDropDown.populateList([for (i in list) ToolKitUtils.makeSimpleDropDownItem(i)]);
			if (list.contains(stageId)) stageDropDown.selectItemBy((i) -> i.id == stageId);
			else
			{
				stageDropDown.selectedItem = null;
				stageDropDown.text = stageId;
			}
		});
	}

	function loadStage(id:String)
	{
		try
		{
			stageId = id;
			stageFolder = '${getActiveStagesRoot(activeModDir)}/$id';
			clearProps();
			scriptOrig.clear();
			charZ = ['girlfriend' => 98, 'opponent' => 99, 'boyfriend' => 100];
			stageData = defaultStageData();
			existingScriptRaw = '';
			scriptFileName = 'script.hx';
			expandedId = null;

			#if sys
			var jsonPath = '$stageFolder/data.json';
			if (!FileSystem.exists(jsonPath)) jsonPath = '${getActiveStagesRoot(activeModDir)}/$id.json';
			if (FileSystem.exists(jsonPath))
			{
				final raw:Dynamic = Json.parse(File.getContent(jsonPath));
				if (raw.directory != null) stageData.directory = Std.string(raw.directory);
				if (raw.defaultZoom != null) stageData.defaultZoom = raw.defaultZoom;
				if (raw.isPixelStage != null) stageData.isPixelStage = raw.isPixelStage;
				if (raw.hide_girlfriend != null) stageData.hide_girlfriend = raw.hide_girlfriend;
				if (raw.camera_speed != null) stageData.camera_speed = raw.camera_speed;
				inline function vec(src:Dynamic, dst:Array<Float>)
					if (src != null && src.length >= 2) { dst[0] = src[0]; dst[1] = src[1]; }
				vec(raw.boyfriend, stageData.boyfriend);
				vec(raw.girlfriend, stageData.girlfriend);
				vec(raw.opponent, stageData.opponent);
				vec(raw.camera_boyfriend, stageData.camera_boyfriend);
				vec(raw.camera_opponent, stageData.camera_opponent);
				vec(raw.camera_girlfriend, stageData.camera_girlfriend);
			}

			var sp = '$stageFolder/script.hx';
			if (FileSystem.exists(sp)) scriptFileName = 'script.hx';
			else if (FileSystem.exists(sp = '$stageFolder/scripts.hx')) scriptFileName = 'scripts.hx';
			else sp = '';

			if (sp.length > 0)
			{
				existingScriptRaw = File.getContent(sp);
				parsePropsFromScript(existingScriptRaw);
			}
			#end

			spawnCharacters();
			rebuildAllPropSprites();
			selectedKind = 'char';
			selectedId = 'boyfriend';
			updateSelBounds();
			syncInfoUI();
			rebuildList();
			resetActions();
			setZoom(stageData.defaultZoom, true);
			focusChar(bfChar, true);
		}
		catch (e:Dynamic)
		{
			writeCrashLog('loadStage:$id', e);
			ToolKitUtils.makeNotification('Stage Error', 'Failed to load "$id".', Warning);
		}
	}

	function createBlankStage()
	{
		stageId = 'new-stage';
		stageFolder = '${getActiveStagesRoot(activeModDir)}/$stageId';
		clearProps();
		scriptOrig.clear();
		charZ = ['girlfriend' => 98, 'opponent' => 99, 'boyfriend' => 100];
		stageData = defaultStageData();
		existingScriptRaw = '';
		scriptFileName = 'script.hx';
		expandedId = null;
		selectedKind = 'char';
		selectedId = 'boyfriend';
		spawnCharacters();
		updateSelBounds();
		syncInfoUI();
		rebuildList();
		refreshStageDropDown();
		resetActions();
		nonUndoDirty = true;
		setZoom(stageData.defaultZoom, true);
		focusChar(bfChar, true);
	}

	function spawnCharacters()
	{
		for (c in [bfChar, gfChar, dadChar]) if (c != null) { worldLayer.remove(c, true); c.destroy(); }
		inline function makeChar(id:String, player:Bool, z:Int):Null<Character>
		{
			return try
			{
				final c = new Character(0, 0, id, player);
				c.debugMode = true;
				c.alpha = 0.85;
				c.zIndex = z;
				worldLayer.add(c);
				c;
			}
			catch (_:Dynamic) null;
		}
		gfChar = makeChar(gfId, false, charZ.get('girlfriend'));
		dadChar = makeChar(dadId, false, charZ.get('opponent'));
		bfChar = makeChar(bfId, true, charZ.get('boyfriend'));
		positionCharacters();
		updateCharVisibility();
		sortWorldLayer();
	}

	function positionCharacters()
	{
		for (role in ROLES)
		{
			final c = getChar(role);
			if (c == null) continue;
			final p = getCharPosArray(role);
			final ox = c.positionArray != null && c.positionArray.length >= 2 ? c.positionArray[0] : 0.0;
			final oy = c.positionArray != null && c.positionArray.length >= 2 ? c.positionArray[1] : 0.0;
			c.setPosition(p[0] + ox, p[1] + oy);
		}
	}

	function syncInfoUI()
	{
		runSilent(() -> {
			zoomStep.pos = stageData.defaultZoom;
			camSpeedStep.pos = stageData.camera_speed;
			dirField.text = stageData.directory;
			pixelChk.selected = stageData.isPixelStage;
			hideGfChk.selected = stageData.hide_girlfriend;
			showCharsChk.selected = showCharacters;
			parallaxChk.selected = useEditorParallax;
		});
	}

	function clearProps()
	{
		for (s in propSprites) { worldLayer.remove(s, true); s.destroy(); }
		propSprites.clear();
		propLoaded.clear();
		props.resize(0);
	}

	function rebuildAllPropSprites()
	{
		for (s in propSprites) { worldLayer.remove(s, true); s.destroy(); }
		propSprites.clear();
		propLoaded.clear();
		for (p in props) buildPropSprite(p);
		sortWorldLayer();
	}

	function applySpriteVisual(sp:FlxSprite, p:StagePropEntry, loaded:Bool)
	{
		final gsf = p.graphicSizeFactor != null ? p.graphicSizeFactor : 0.0;
		final mul = gsf > 0 && loaded && !p.isSolid ? gsf : 1.0;
		sp.setPosition(p.x, p.y);
		sp.scale.set(p.scaleX * mul, p.scaleY * mul);
		sp.updateHitbox();
		sp.scrollFactor.set(useEditorParallax ? p.scrollX : 1, useEditorParallax ? p.scrollY : 1);
		sp.angle = p.angle;
		final sk = Std.downcast(sp, FlxSkewedSprite);
		if (sk != null) sk.skew.set(p.skewX ?? 0, p.skewY ?? 0);
		sp.alpha = p.alpha;
		sp.antialiasing = p.antialiasing;
		sp.flipX = p.flipX;
		sp.flipY = p.flipY ?? false;
		sp.visible = p.visible;
		sp.zIndex = p.zIndex;
	}

	function buildPropSprite(p:StagePropEntry):FlxSprite
	{
		final old = propSprites.get(p.id);
		if (old != null) { worldLayer.remove(old, true); old.destroy(); propSprites.remove(p.id); }

		final sp = new FlxSkewedSprite(p.x, p.y);
		var loaded = false;
		if (p.isSolid)
		{
			sp.makeGraphic(Std.int(Math.max(4, p.solidW)), Std.int(Math.max(4, p.solidH)), p.solidColor);
			loaded = true;
		}
		else if (p.image.trim().length > 0)
		{
			final img = p.image.trim();
			try
			{
				if (p.animPrefix.trim().length > 0)
				{
					final atlas = Paths.getSparrowAtlas(img);
					if (atlas != null)
					{
						sp.frames = atlas;
						sp.animation.addByPrefix('idle', p.animPrefix.trim(), p.animFps, p.animLoop);
						sp.animation.play('idle');
						loaded = true;
					}
				}
				if (!loaded)
				{
					final g = Paths.image(img);
					if (g != null) { sp.loadGraphic(g); loaded = true; }
				}
			}
			catch (_:Dynamic) {}
		}
		if (!loaded) sp.makeGraphic(120, 120, 0x66FF00FF);
		propLoaded.set(p.id, loaded);
		applySpriteVisual(sp, p, loaded);
		worldLayer.add(sp);
		propSprites.set(p.id, sp);
		return sp;
	}

	inline function sortWorldLayer()
		worldLayer.sort(SortUtil.sortByZ, flixel.util.FlxSort.ASCENDING);

	function getPropById(id:String):Null<StagePropEntry>
	{
		for (p in props) if (p.id == id) return p;
		return null;
	}

	function cloneProp(p:StagePropEntry):StagePropEntry
	{
		return {
			id: p.id, varName: p.varName, image: p.image,
			x: p.x, y: p.y, scaleX: p.scaleX, scaleY: p.scaleY, skewX: p.skewX ?? 0, skewY: p.skewY ?? 0, graphicSizeFactor: p.graphicSizeFactor,
			scrollX: p.scrollX, scrollY: p.scrollY, angle: p.angle, alpha: p.alpha, zIndex: p.zIndex,
			antialiasing: p.antialiasing, flipX: p.flipX, flipY: p.flipY ?? false,
			isSolid: p.isSolid, solidW: p.solidW, solidH: p.solidH, solidColor: p.solidColor,
			animPrefix: p.animPrefix, animFps: p.animFps, animLoop: p.animLoop,
			visible: p.visible, fromScript: p.fromScript
		};
	}

	function uniquePropName(base:String):String
	{
		var name = '${base}_${propCounter++}';
		while (Lambda.exists(props, (p) -> p.id == name || p.varName == name)) name = '${base}_${propCounter++}';
		return name;
	}

	function addProp(isSolid:Bool)
	{
		final oldList = [for (p in props) cloneProp(p)];
		final id = uniquePropName(isSolid ? 'solid' : 'sprite');
		final entry:StagePropEntry = {
			id: id, varName: id,
			image: isSolid ? '' : 'backgrounds/phillyStreets/phillyHighway',
			x: Math.round(targetScroll.x + FlxG.width * 0.25),
			y: Math.round(targetScroll.y + FlxG.height * 0.25),
			scaleX: 1, scaleY: 1, skewX: 0, skewY: 0, graphicSizeFactor: 0, scrollX: 1, scrollY: 1,
			angle: 0, alpha: 1, zIndex: props.length,
			antialiasing: !stageData.isPixelStage, flipX: false, flipY: false,
			isSolid: isSolid, solidW: 320, solidH: 180, solidColor: 0xFF333642,
			animPrefix: '', animFps: 24, animLoop: true,
			visible: true, fromScript: false
		};
		props.push(entry);
		buildPropSprite(entry);
		sortWorldLayer();
		selectedKind = 'prop';
		selectedId = expandedId = id;
		updateSelBounds();
		rebuildList();
		pushUndo(CPropsList(oldList, [for (p in props) cloneProp(p)]));
	}

	function duplicateSelected()
	{
		if (selectedKind != 'prop') return;
		final src = getPropById(selectedId);
		if (src == null) return;
		final oldList = [for (p in props) cloneProp(p)];
		final copy = cloneProp(src);
		copy.id = copy.varName = uniquePropName(src.isSolid ? 'solid' : 'sprite');
		copy.fromScript = false;
		copy.x += 40;
		copy.y += 40;
		copy.zIndex = src.zIndex + 1;
		props.push(copy);
		buildPropSprite(copy);
		sortWorldLayer();
		selectedId = expandedId = copy.id;
		updateSelBounds();
		rebuildList();
		pushUndo(CPropsList(oldList, [for (p in props) cloneProp(p)]));
	}

	function deleteSelected()
	{
		if (selectedKind != 'prop') return;
		final p = getPropById(selectedId);
		if (p == null) return;
		final oldList = [for (x in props) cloneProp(x)];
		props.remove(p);
		final s = propSprites.get(p.id);
		if (s != null) { worldLayer.remove(s, true); s.destroy(); propSprites.remove(p.id); propLoaded.remove(p.id); }
		if (expandedId == p.id) expandedId = null;
		selectedKind = props.length > 0 ? 'prop' : 'char';
		selectedId = props.length > 0 ? props[0].id : 'boyfriend';
		updateSelBounds();
		rebuildList();
		pushUndo(CPropsList(oldList, [for (x in props) cloneProp(x)]));
	}

	function movePropOrder(id:String, delta:Int)
	{
		final idx = props.indexOf(getPropById(id));
		final target = idx + delta;
		if (idx == -1 || target < 0 || target >= props.length) return;
		final oldList = [for (x in props) cloneProp(x)];
		final a = props[idx];
		final b = props[target];
		final az = a.zIndex;
		a.zIndex = b.zIndex;
		b.zIndex = az == a.zIndex ? az + (delta > 0 ? 1 : -1) : az;
		props[idx] = b;
		props[target] = a;
		final sa = propSprites.get(a.id);
		final sb = propSprites.get(b.id);
		if (sa != null) sa.zIndex = a.zIndex;
		if (sb != null) sb.zIndex = b.zIndex;
		sortWorldLayer();
		rebuildList();
		pushUndo(CPropsList(oldList, [for (x in props) cloneProp(x)]));
	}

	function refreshCardTitle(kind:String, id:String)
	{
		final btn = cardTitleMap.get('$kind:$id');
		if (btn == null) return;
		if (kind == 'char')
		{
			final pos = getCharPosArray(id);
			btn.text = '$id (${Math.round(pos[0])}, ${Math.round(pos[1])})';
		}
		else
		{
			final p = getPropById(id);
			if (p != null) btn.text = '${p.varName} (${Math.round(p.x)}, ${Math.round(p.y)}) [z${p.zIndex}]';
		}
	}

	function rebuildList()
	{
		final prevScroll = listScroll.vscrollPos;
		listBox.removeAllComponents();
		cardTitleMap.clear();

		for (role in ROLES)
		{
			final isSel = selectedKind == 'char' && selectedId == role;
			final pos = getCharPosArray(role);
			final cam = getCharCamArray(role);

			final card = new VBox();
			card.percentWidth = 100;
			card.styleString = '${isSel ? COL_CARD_ON : COL_CARD_CHAR} padding: 6px; spacing: 6;';

			final head = mkRow(4);
			head.percentWidth = 100;
			final tag = mkLabel('C', 12, '#7AB8FF');
			tag.width = 14;
			final title = mkBtn('$role (${Math.round(pos[0])}, ${Math.round(pos[1])})', 0, 24, '$COL_FLAT text-align: left; font-size: 12px; color: #FFFFFF;', () -> {
				selectedKind = 'char';
				selectedId = role;
				updateSelBounds();
				rebuildList();
			});
			title.percentWidth = 100;
			cardTitleMap.set('char:$role', title);
			addAll(head, [tag, title, mkBtn('E', 28, 24, COL_AMBER, () -> { expandedId = expandedId == role ? null : role; rebuildList(); })]);
			vcenter(head);
			card.addComponent(head);

			if (expandedId == role)
			{
				final body = mkCol(6);
				body.styleString = "border-top: 1px solid #4A4D53; padding-top: 6px;";
				final r1 = mkRow(6);
				addAll(r1, [
					mkLabel('X'), mkStep(pos[0], 5, 76, null, null, (v) -> { final o = pos.copy(); pos[0] = v; positionCharacters(); refreshCardTitle('char', role); pushUndo(CCharPos(role, o, pos.copy())); }),
					mkLabel('Y'), mkStep(pos[1], 5, 76, null, null, (v) -> { final o = pos.copy(); pos[1] = v; positionCharacters(); refreshCardTitle('char', role); pushUndo(CCharPos(role, o, pos.copy())); })
				]);
				final r2 = mkRow(6);
				addAll(r2, [
					mkLabel('CamX'), mkStep(cam[0], 5, 72, null, null, (v) -> { final o = cam.copy(); cam[0] = v; pushUndo(CCharCam(role, o, cam.copy())); }),
					mkLabel('CamY'), mkStep(cam[1], 5, 72, null, null, (v) -> { final o = cam.copy(); cam[1] = v; pushUndo(CCharCam(role, o, cam.copy())); })
				]);
				vcenter(r1);
				vcenter(r2);
				addAll(body, [r1, r2]);
				card.addComponent(body);
			}
			listBox.addComponent(card);
		}

		for (p in props)
		{
			final pid = p.id;
			final isSel = selectedKind == 'prop' && selectedId == pid;
			final card = new VBox();
			card.percentWidth = 100;
			card.styleString = '${isSel ? COL_CARD_ON : COL_CARD_OFF} padding: 6px; spacing: 6;';

			final head = mkRow(4);
			head.percentWidth = 100;
			final tag = mkLabel(p.isSolid ? 'B' : (p.fromScript ? 'H' : 'S'), 12, p.isSolid ? '#3BB0CE' : (p.fromScript ? '#E0B04A' : '#4CA652'));
			tag.width = 14;
			final title = mkBtn('${p.varName} (${Math.round(p.x)}, ${Math.round(p.y)}) [z${p.zIndex}]', 0, 24, '$COL_FLAT text-align: left; font-size: 12px; color: ${isSel ? "#FFFFFF" : "#C5C9D0"};', () -> {
				selectedKind = 'prop';
				selectedId = pid;
				updateSelBounds();
				rebuildList();
			});
			title.percentWidth = 100;
			cardTitleMap.set('prop:$pid', title);
			addAll(head, [
				tag, title,
				mkBtn('^', 24, 24, COL_MUTED, () -> movePropOrder(pid, -1)),
				mkBtn('v', 24, 24, COL_MUTED, () -> movePropOrder(pid, 1)),
				mkBtn('E', 26, 24, COL_AMBER, () -> { expandedId = expandedId == pid ? null : pid; rebuildList(); }),
				mkBtn('X', 26, 24, COL_RED, () -> { selectedKind = 'prop'; selectedId = pid; deleteSelected(); })
			]);
			vcenter(head);
			card.addComponent(head);

			if (expandedId == pid)
			{
				final body = mkCol(6);
				body.styleString = "border-top: 1px solid #4A4D53; padding-top: 6px;";

				final nameF = mkField(p.varName, 110, 'varName');
				nameF.disabled = p.fromScript;
				final imgF = mkField(p.isSolid ? '0x' + StringTools.hex(p.solidColor & 0xFFFFFF, 6) : p.image, 250, p.isSolid ? '0xRRGGBB' : 'backgrounds/.../file');
				final rA = mkRow(6);
				addAll(rA, [nameF, imgF]);

				final xS = mkStep(p.x, 5, 68);
				final yS = mkStep(p.y, 5, 68);
				final sxS = mkStep(p.scaleX, 0.05, 60, 0.05, 20, null, 2);
				final syS = mkStep(p.scaleY, 0.05, 60, 0.05, 20, null, 2);
				final rB = mkRow(4);
				addAll(rB, [mkLabel('X'), xS, mkLabel('Y'), yS, mkLabel('S'), sxS, syS]);
				vcenter(rB);

				final scxS = mkStep(p.scrollX, 0.05, 58, -5, 5, null, 2);
				final scyS = mkStep(p.scrollY, 0.05, 58, -5, 5, null, 2);
				final angS = mkStep(p.angle, 1, 56, -360, 360);
				final alpS = mkStep(p.alpha, 0.05, 54, 0, 1, null, 2);
				final zS = mkStep(p.zIndex, 1, 56, -9999, 9999);
				final rC = mkRow(4);
				addAll(rC, [mkLabel('Sc'), scxS, scyS, mkLabel('A'), angS, mkLabel('Al'), alpS, mkLabel('Z'), zS]);
				vcenter(rC);

				final animF = mkField(p.animPrefix, 190, 'Anim prefix (optional)');
				final fpsS = mkStep(p.animFps, 1, 54, 1, 120);
				final loopChk = mkCheck('Loop', p.animLoop);
				final rAnim = mkRow(6);
				addAll(rAnim, [animF, mkLabel('FPS'), fpsS, loopChk]);
				vcenter(rAnim);

				final aaChk = mkCheck('AA', p.antialiasing);
				final fxChk = mkCheck('FX', p.flipX);
				final fyChk = mkCheck('FY', p.flipY ?? false);
				final visChk = mkCheck('Vis', p.visible);
				final rD = mkRow(6);
				addAll(rD, [
					aaChk, fxChk, fyChk, visChk,
					mkBtn('Apply', 84, 24, COL_GREEN, () -> {
						final oldList = [for (x in props) cloneProp(x)];
						if (!p.fromScript)
						{
							final clean = RE_BAD_ID.replace(nameF.text.trim(), '');
							if (clean.length > 0) p.varName = clean;
						}
						if (p.isSolid)
						{
							final parsed = FlxColor.fromString(imgF.text.trim());
							if (parsed != null) p.solidColor = parsed;
						}
						else p.image = imgF.text.trim();
						if (sxS.pos != p.scaleX || syS.pos != p.scaleY) p.graphicSizeFactor = 0.0;
						p.x = xS.pos;
						p.y = yS.pos;
						p.scaleX = sxS.pos;
						p.scaleY = syS.pos;
						p.scrollX = scxS.pos;
						p.scrollY = scyS.pos;
						p.angle = angS.pos;
						p.alpha = alpS.pos;
						p.zIndex = Math.round(zS.pos);
						p.animPrefix = animF.text.trim();
						p.animFps = Math.round(fpsS.pos);
						p.animLoop = loopChk.selected;
						p.antialiasing = aaChk.selected;
						p.flipX = fxChk.selected;
						p.flipY = fyChk.selected;
						p.visible = visChk.selected;
						buildPropSprite(p);
						sortWorldLayer();
						updateSelBounds();
						pushUndo(CPropsList(oldList, [for (x in props) cloneProp(x)]));
						rebuildList();
					})
				]);
				vcenter(rD);

				addAll(body, [rA, rB, rC, rAnim, rD]);
				card.addComponent(body);
			}
			listBox.addComponent(card);
		}
		if (prevScroll > 0) FlxTimer.wait(0, () -> if (listScroll != null) listScroll.vscrollPos = prevScroll);
	}

	inline function getChar(role:String):Null<Character>
		return switch (role) { case 'girlfriend': gfChar; case 'opponent': dadChar; default: bfChar; };

	inline function getCharPosArray(role:String):Array<Float>
		return switch (role) { case 'girlfriend': stageData.girlfriend; case 'opponent': stageData.opponent; default: stageData.boyfriend; };

	inline function getCharCamArray(role:String):Array<Float>
		return switch (role) { case 'girlfriend': stageData.camera_girlfriend; case 'opponent': stageData.camera_opponent; default: stageData.camera_boyfriend; };

	inline function getSelectedSprite():Null<FlxSprite>
		return selectedKind == 'prop' ? propSprites.get(selectedId) : getChar(selectedId);

	function updateSelBounds()
	{
		updateCamPointer();
		drawGizmo();
	}

	function spriteLocalToScreen(sp:FlxSprite, lx:Float, ly:Float, out:FlxPoint):FlxPoint
	{
		final rad = Math.PI / 180;
		final sk = Std.downcast(sp, FlxSkewedSprite);
		final dx = (lx - sp.origin.x) * sp.scale.x;
		final dy = (ly - sp.origin.y) * sp.scale.y;
		final kx = sk != null ? sk.skew.x * rad : 0.0;
		final ky = sk != null ? sk.skew.y * rad : 0.0;
		final tx = dx + dy * Math.tan(kx);
		final ty = dy + dx * Math.tan(ky);
		final c = Math.cos(sp.angle * rad);
		final s = Math.sin(sp.angle * rad);
		final ux = sp.x - sp.offset.x + sp.origin.x - FlxG.camera.scroll.x * sp.scrollFactor.x + tx * c - ty * s;
		final uy = sp.y - sp.offset.y + sp.origin.y - FlxG.camera.scroll.y * sp.scrollFactor.y + tx * s + ty * c;
		final hw = FlxG.camera.width * 0.5;
		final hh = FlxG.camera.height * 0.5;
		final z = FlxG.camera.zoom;
		return out.set((ux - hw) * z + hw, (uy - hh) * z + hh);
	}

	function hitHandle(mx:Float, my:Float):Int
	{
		if (selectedKind != 'prop' || dragMode != MOVE || propSprites.get(selectedId) == null) return -1;
		var best = -1;
		var bestD = 12.0;
		for (i in 0...9)
		{
			final dx = mx - gizmoPts[i].x;
			final dy = my - gizmoPts[i].y;
			final d = Math.sqrt(dx * dx + dy * dy);
			if (d <= bestD) { bestD = d; best = i; }
		}
		return best;
	}

	function drawGizmo()
	{
		gizmoCanvas.pixels.fillRect(gizmoCanvas.pixels.rect, 0);
		final sp = getSelectedSprite();
		if (sp == null || !sp.visible)
		{
			gizmoCanvas.dirty = true;
			return;
		}
		final fw:Float = sp.frameWidth;
		final fh:Float = sp.frameHeight;
		final coords = [
			[0.0, 0.0], [fw * 0.5, 0.0], [fw, 0.0], [fw, fh * 0.5],
			[fw, fh], [fw * 0.5, fh], [0.0, fh], [0.0, fh * 0.5]
		];
		for (i in 0...8) spriteLocalToScreen(sp, coords[i][0], coords[i][1], gizmoPts[i]);
		spriteLocalToScreen(sp, fw * 0.5, fh * 0.5, gizmoCenter);

		var vx = gizmoPts[1].x - gizmoCenter.x;
		var vy = gizmoPts[1].y - gizmoCenter.y;
		var len = Math.sqrt(vx * vx + vy * vy);
		if (len < 1)
		{
			final rad = sp.angle * Math.PI / 180;
			vx = Math.sin(rad);
			vy = -Math.cos(rad);
			len = 1;
		}
		gizmoPts[8].set(gizmoPts[1].x + vx / len * 48, gizmoPts[1].y + vy / len * 48);

		final g = gizmoShape.graphics;
		g.clear();
		g.lineStyle(1.5, 0x3BB0CE, 0.95);
		g.moveTo(gizmoPts[0].x, gizmoPts[0].y);
		g.lineTo(gizmoPts[2].x, gizmoPts[2].y);
		g.lineTo(gizmoPts[4].x, gizmoPts[4].y);
		g.lineTo(gizmoPts[6].x, gizmoPts[6].y);
		g.lineTo(gizmoPts[0].x, gizmoPts[0].y);

		if (selectedKind == 'prop' && dragMode == MOVE)
		{
			g.moveTo(gizmoPts[1].x, gizmoPts[1].y);
			g.lineTo(gizmoPts[8].x, gizmoPts[8].y);
			g.lineStyle(1.5, 0x1A1C20, 1);
			g.beginFill(0x3BB0CE, 0.9);
			g.drawCircle(gizmoCenter.x, gizmoCenter.y, 4);
			g.endFill();

			final skewHold = FlxG.keys.pressed.CONTROL;
			for (i in 0...9)
			{
				final hot = activeHandle == i || hoveredHandle == i;
				final isEdge = i == 1 || i == 3 || i == 5 || i == 7;
				final col = i == 8 ? 0x3BB0CE : (isEdge && skewHold ? 0xFF9F43 : 0xFF7B7B);
				final r = hot ? 7.0 : 5.5;
				g.lineStyle(2, 0xFFFFFF, 1);
				g.beginFill(col, 1);
				g.drawCircle(gizmoPts[i].x, gizmoPts[i].y, r);
				g.endFill();
			}
		}

		gizmoCanvas.pixels.draw(gizmoShape);
		gizmoCanvas.dirty = true;
	}

	function updateCamPointer()
	{
		final show = dragMode == CAM && selectedKind == 'char' && getChar(selectedId) != null;
		camPointer.visible = show;
		if (!show) return;
		final c = getChar(selectedId);
		final mid = c.getMidpoint(_camPt);
		final sc = getCharCamArray(selectedId);
		final cc = c.cameraPosition;
		final x = switch (selectedId)
		{
			case 'boyfriend': mid.x - 100 - cc[0] + sc[0];
			case 'opponent': mid.x + 150 + cc[0] + sc[0];
			default: mid.x + cc[0] + sc[0];
		};
		final y = (selectedId == 'girlfriend' ? mid.y : mid.y - 100) + cc[1] + sc[1];
		final inv = FlxMath.bound(1 / Math.max(MIN_ZOOM, FlxG.camera.zoom), 0.35, 6.0);
		camPointer.scale.set(inv, inv);
		camPointer.setPosition(x - camPointer.width * 0.5, y - camPointer.height * 0.5);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		ToolKitUtils.update();
		isTextFieldFocused = ToolKitUtils.currentFocus != null;

		if (openMenu != null && FlxG.mouse.justPressed && !ToolKitUtils.isHaxeUIHovered(camHUD)) closeMenu();
		if (FlxG.keys.justPressed.ESCAPE)
		{
			if (openMenu != null) closeMenu();
			else if (activeModal != null) closeModal();
			else exitState();
			return;
		}
		if (activeModal != null) return;

		if (FlxG.keys.pressed.CONTROL && FlxG.keys.justPressed.S) saveStage(false);
		else if (!isTextFieldFocused)
		{
			if (FlxG.keys.pressed.CONTROL)
			{
				if (FlxG.keys.justPressed.Z && !FlxG.keys.pressed.SHIFT) undo();
				else if (FlxG.keys.justPressed.Y || (FlxG.keys.pressed.SHIFT && FlxG.keys.justPressed.Z)) redo();
				else if (FlxG.keys.justPressed.D) duplicateSelected();
				else if (FlxG.keys.justPressed.NUMPADPLUS || FlxG.keys.justPressed.PLUS) stepZoom(0.16, false);
				else if (FlxG.keys.justPressed.NUMPADMINUS || FlxG.keys.justPressed.MINUS) stepZoom(-0.16, false);
				else if (FlxG.keys.justPressed.NUMPADZERO || FlxG.keys.justPressed.ZERO) setZoom(stageData.defaultZoom);
			}
			else handleHotkeys();
		}

		handleMouse();
		updateCamera(elapsed);
		updateCamPointer();
		drawGizmo();
		updateHeaderStatus();
		updateDragBarStatus();

		if (isTextFieldFocused != soundKeysDisabled)
		{
			soundKeysDisabled = isTextFieldFocused;
			setSoundKeys(!soundKeysDisabled);
		}
	}

	function handleHotkeys()
	{
		if (FlxG.keys.justPressed.M || FlxG.keys.justPressed.TAB) setDragMode(switch (dragMode) { case MOVE: CAM; case CAM: NONE; case NONE: MOVE; });
		else if (FlxG.keys.justPressed.V) { showAxisGizmo = !showAxisGizmo; axisLayer.visible = showAxisGizmo; }
		else if (FlxG.keys.justPressed.P) toggleParallax();
		else if (FlxG.keys.justPressed.G) { bgGridVisible = !bgGridVisible; grid.visible = bgGridVisible; }
		else if (FlxG.keys.justPressed.H) toggleCharacters();
		else if (FlxG.keys.justPressed.F) { if (FlxG.keys.pressed.SHIFT) fitStage(); else focusSelected(); }
		else if (FlxG.keys.justPressed.ONE) focusChar(bfChar);
		else if (FlxG.keys.justPressed.TWO) focusChar(gfChar);
		else if (FlxG.keys.justPressed.THREE) focusChar(dadChar);
		else if (FlxG.keys.justPressed.DELETE) deleteSelected();

		final step = FlxG.keys.pressed.SHIFT ? 10 : 1;
		final dx = (FlxG.keys.justPressed.RIGHT ? step : 0) - (FlxG.keys.justPressed.LEFT ? step : 0);
		final dy = (FlxG.keys.justPressed.DOWN ? step : 0) - (FlxG.keys.justPressed.UP ? step : 0);
		if (dx == 0 && dy == 0) return;

		if (dragMode == CAM && selectedKind == 'char')
		{
			final cam = getCharCamArray(selectedId);
			final o = cam.copy();
			cam[0] += dx;
			cam[1] += dy;
			pushUndo(CCharCam(selectedId, o, cam.copy()));
		}
		else if (selectedKind == 'prop')
		{
			final p = getPropById(selectedId);
			if (p != null)
			{
				final before = cloneProp(p);
				p.x += dx;
				p.y += dy;
				final sp = propSprites.get(p.id);
				if (sp != null) sp.setPosition(p.x, p.y);
				refreshCardTitle('prop', p.id);
				pushUndo(CPropTransform(p.id, before, cloneProp(p)));
			}
		}
		else
		{
			final pos = getCharPosArray(selectedId);
			final o = pos.copy();
			pos[0] += dx;
			pos[1] += dy;
			positionCharacters();
			refreshCardTitle('char', selectedId);
			pushUndo(CCharPos(selectedId, o, pos.copy()));
		}
	}

	function screenToSpriteLocal(sp:FlxSprite, sx:Float, sy:Float):FlxPoint
	{
		final rad = Math.PI / 180;
		final hw = FlxG.camera.width * 0.5;
		final hh = FlxG.camera.height * 0.5;
		final z = FlxG.camera.zoom;
		final ux = (sx - hw) / z + hw;
		final uy = (sy - hh) / z + hh;
		final rx = ux - (sp.x - sp.offset.x + sp.origin.x - FlxG.camera.scroll.x * sp.scrollFactor.x);
		final ry = uy - (sp.y - sp.offset.y + sp.origin.y - FlxG.camera.scroll.y * sp.scrollFactor.y);
		final c = Math.cos(sp.angle * rad);
		final s = Math.sin(sp.angle * rad);
		final tx = rx * c + ry * s;
		final ty = -rx * s + ry * c;
		final sk = Std.downcast(sp, FlxSkewedSprite);
		final tkx = sk != null ? Math.tan(sk.skew.x * rad) : 0.0;
		final tky = sk != null ? Math.tan(sk.skew.y * rad) : 0.0;
		final det = 1 - tkx * tky;
		final dx = Math.abs(det) > 0.001 ? (tx - ty * tkx) / det : tx;
		final dy = Math.abs(det) > 0.001 ? (ty - tx * tky) / det : ty;
		final scx = Math.abs(sp.scale.x) < 0.0001 ? 0.0001 : sp.scale.x;
		final scy = Math.abs(sp.scale.y) < 0.0001 ? 0.0001 : sp.scale.y;
		return FlxPoint.get(sp.origin.x + dx / scx, sp.origin.y + dy / scy);
	}

	function pickObjectAt(sx:Float, sy:Float):Null<{kind:String, id:String}>
	{
		final candidates:Array<{kind:String, id:String, z:Int, order:Int, sp:FlxSprite}> = [];
		var order = 0;
		for (p in props)
		{
			final sp = propSprites.get(p.id);
			if (sp != null && sp.visible) candidates.push({kind: 'prop', id: p.id, z: sp.zIndex, order: order++, sp: sp});
		}
		if (showCharacters)
			for (role in ROLES)
			{
				final c = getChar(role);
				if (c != null && c.visible) candidates.push({kind: 'char', id: role, z: c.zIndex, order: order++, sp: c});
			}
		candidates.sort((a, b) -> b.z != a.z ? b.z - a.z : b.order - a.order);
		for (it in candidates)
		{
			final lp = screenToSpriteLocal(it.sp, sx, sy);
			final hit = lp.x >= 0 && lp.x <= it.sp.frameWidth && lp.y >= 0 && lp.y <= it.sp.frameHeight;
			lp.put();
			if (hit) return {kind: it.kind, id: it.id};
		}
		return null;
	}

	function handleMouse()
	{
		final safeZoom = Math.max(MIN_ZOOM, FlxG.camera.zoom);
		final mx = FlxG.mouse.viewX;
		final my = FlxG.mouse.viewY;
		final uiHovered = ToolKitUtils.isHaxeUIHovered(camHUD);
		final overPanels = hovered(listScroll) || hovered(listPanel) || hovered(infoPanel) || hovered(topBar) || hovered(dragBar);
		final blocked = openMenu != null || activeModal != null;
		final spacePan = !isTextFieldFocused && FlxG.keys.pressed.SPACE;
		FlxG.mouse.getWorldPosition(FlxG.camera, _mouseWorld);

		hoveredHandle = (!uiHovered && !overPanels && !blocked && activeHandle == -1) ? hitHandle(mx, my) : -1;

		if (FlxG.mouse.justPressed && !uiHovered && !overPanels && !blocked)
		{
			if (spacePan || (dragMode == CAM && selectedKind != 'char')) isCameraDragging = true;
			else if (dragMode == CAM && selectedKind == 'char' && getChar(selectedId) != null)
			{
				draggingCam = true;
				dragStartCam = getCharCamArray(selectedId).copy();
			}
			else if (dragMode == MOVE)
			{
				final h = hitHandle(mx, my);
				if (h != -1)
				{
					final p = getPropById(selectedId);
					final sp = propSprites.get(selectedId);
					if (p != null && sp != null)
					{
						activeHandle = h;
						dragStartProp = cloneProp(p);
						dragStartMouse.set(mx, my);
						dragCenterWorld.set(sp.x - sp.offset.x + sp.origin.x, sp.y - sp.offset.y + sp.origin.y);
						dragStartAngle = Math.atan2(my - gizmoCenter.y, mx - gizmoCenter.x);
					}
				}
				else
				{
					final hit = pickObjectAt(mx, my);
					if (hit != null)
					{
						final changedSel = hit.kind != selectedKind || hit.id != selectedId;
						selectedKind = hit.kind;
						selectedId = hit.id;
						draggingObject = true;
						dragStartMouse.copyFrom(_mouseWorld);
						if (selectedKind == 'prop') dragStartProp = cloneProp(getPropById(selectedId));
						else { final pos = getCharPosArray(selectedId); dragStartObjX = pos[0]; dragStartObjY = pos[1]; }
						if (changedSel) rebuildList();
					}
					else isCameraDragging = true;
				}
			}
			else isCameraDragging = true;
		}
		if ((FlxG.mouse.justPressedMiddle || FlxG.mouse.justPressedRight) && !uiHovered && !overPanels && !blocked)
			isCameraDragging = true;

		if (activeHandle != -1 && FlxG.mouse.pressed && dragStartProp != null)
		{
			final p = getPropById(selectedId);
			final sp = propSprites.get(selectedId);
			if (p != null && sp != null)
			{
				final o = dragStartProp;
				final rad = Math.PI / 180;
				final dx = mx - gizmoCenter.x;
				final dy = my - gizmoCenter.y;
				if (activeHandle == 8)
				{
					var deg = o.angle + (Math.atan2(dy, dx) - dragStartAngle) / rad;
					if (FlxG.keys.pressed.SHIFT) deg = Math.round(deg / 15) * 15;
					p.angle = FlxMath.roundDecimal(((deg + 180) % 360 + 360) % 360 - 180, 1);
				}
				else
				{
					final c = Math.cos(o.angle * rad);
					final s = Math.sin(o.angle * rad);
					final lx = (dx * c + dy * s) / safeZoom;
					final ly = (-dx * s + dy * c) / safeZoom;
					final dsx = dragStartMouse.x - gizmoCenter.x;
					final dsy = dragStartMouse.y - gizmoCenter.y;
					final slx = (dsx * c + dsy * s) / safeZoom;
					final sly = (-dsx * s + dsy * c) / safeZoom;
					final isEdge = activeHandle == 1 || activeHandle == 3 || activeHandle == 5 || activeHandle == 7;
					if (isEdge && FlxG.keys.pressed.CONTROL)
					{
						if (activeHandle == 1 || activeHandle == 5)
						{
							final den = Math.abs(sly) < 8 ? (sly < 0 ? -8 : 8) : sly;
							p.skewX = FlxMath.roundDecimal(FlxMath.bound(Math.atan(Math.tan((o.skewX ?? 0) * rad) + (lx - slx) / den) / rad, -75, 75), 1);
						}
						else
						{
							final den = Math.abs(slx) < 8 ? (slx < 0 ? -8 : 8) : slx;
							p.skewY = FlxMath.roundDecimal(FlxMath.bound(Math.atan(Math.tan((o.skewY ?? 0) * rad) + (ly - sly) / den) / rad, -75, 75), 1);
						}
					}
					else
					{
						var fx = (activeHandle == 1 || activeHandle == 5 || Math.abs(slx) < 6) ? 1.0 : lx / slx;
						var fy = (activeHandle == 3 || activeHandle == 7 || Math.abs(sly) < 6) ? 1.0 : ly / sly;
						if (!isEdge && FlxG.keys.pressed.SHIFT)
						{
							final u = (Math.abs(fx) + Math.abs(fy)) * 0.5;
							fx = fy = u;
						}
						p.scaleX = FlxMath.roundDecimal(FlxMath.bound(o.scaleX * fx, 0.05, 20), 3);
						p.scaleY = FlxMath.roundDecimal(FlxMath.bound(o.scaleY * fy, 0.05, 20), 3);
					}
				}
				applySpriteVisual(sp, p, propLoaded.get(p.id) == true);
				p.x = Math.round(dragCenterWorld.x - sp.origin.x + sp.offset.x);
				p.y = Math.round(dragCenterWorld.y - sp.origin.y + sp.offset.y);
				sp.setPosition(p.x, p.y);
				refreshCardTitle('prop', p.id);
			}
		}
		else if (draggingCam && FlxG.mouse.pressed)
		{
			final cam = getCharCamArray(selectedId);
			cam[0] = Math.round(cam[0] + FlxG.mouse.deltaViewX / safeZoom);
			cam[1] = Math.round(cam[1] + FlxG.mouse.deltaViewY / safeZoom);
		}
		else if (draggingObject && FlxG.mouse.pressed)
		{
			final dx = _mouseWorld.x - dragStartMouse.x;
			final dy = _mouseWorld.y - dragStartMouse.y;
			if (selectedKind == 'prop')
			{
				final p = getPropById(selectedId);
				if (p != null && dragStartProp != null)
				{
					p.x = Math.round(dragStartProp.x + dx);
					p.y = Math.round(dragStartProp.y + dy);
					final sp = propSprites.get(p.id);
					if (sp != null) sp.setPosition(p.x, p.y);
					refreshCardTitle('prop', p.id);
				}
			}
			else
			{
				final pos = getCharPosArray(selectedId);
				pos[0] = Math.round(dragStartObjX + dx);
				pos[1] = Math.round(dragStartObjY + dy);
				positionCharacters();
				refreshCardTitle('char', selectedId);
			}
		}

		final panHeld = FlxG.mouse.pressed || FlxG.mouse.pressedMiddle || FlxG.mouse.pressedRight;
		if (isCameraDragging && panHeld && FlxG.mouse.justMoved)
		{
			targetScroll.x -= FlxG.mouse.deltaViewX / safeZoom;
			targetScroll.y -= FlxG.mouse.deltaViewY / safeZoom;
		}
		if (FlxG.mouse.wheel != 0 && !uiHovered && !overPanels && !blocked)
		{
			final w = FlxMath.bound(FlxG.mouse.wheel, -3, 3);
			if (FlxG.keys.pressed.SHIFT) targetScroll.x -= (110 / safeZoom) * w;
			else stepZoom((FlxG.keys.pressed.ALT ? 0.06 : 0.16) * w, true);
		}

		if (FlxG.mouse.justReleased)
		{
			if (activeHandle != -1)
			{
				final p = getPropById(selectedId);
				if (p != null && dragStartProp != null)
				{
					pushUndo(CPropTransform(p.id, dragStartProp, cloneProp(p)));
					if (expandedId == p.id) rebuildList();
				}
				activeHandle = -1;
				dragStartProp = null;
			}
			if (draggingCam)
			{
				final cam = getCharCamArray(selectedId);
				if (cam[0] != dragStartCam[0] || cam[1] != dragStartCam[1])
				{
					pushUndo(CCharCam(selectedId, dragStartCam.copy(), cam.copy()));
					if (expandedId == selectedId) rebuildList();
				}
				draggingCam = false;
			}
			if (draggingObject)
			{
				if (selectedKind == 'prop')
				{
					final p = getPropById(selectedId);
					if (p != null && dragStartProp != null && (p.x != dragStartProp.x || p.y != dragStartProp.y))
					{
						pushUndo(CPropTransform(p.id, dragStartProp, cloneProp(p)));
						if (expandedId == p.id) rebuildList();
					}
					dragStartProp = null;
				}
				else
				{
					final pos = getCharPosArray(selectedId);
					if (pos[0] != dragStartObjX || pos[1] != dragStartObjY)
					{
						pushUndo(CCharPos(selectedId, [dragStartObjX, dragStartObjY], pos.copy()));
						if (expandedId == selectedId) rebuildList();
					}
				}
				draggingObject = false;
			}
			if (!panHeld) isCameraDragging = false;
		}
		if ((FlxG.mouse.justReleasedMiddle || FlxG.mouse.justReleasedRight) && !panHeld) isCameraDragging = false;
	}

	function stepZoom(delta:Float, atCursor:Bool = false)
	{
		zoomLevel = FlxMath.bound(zoomLevel + delta, -3.65, 2.0);
		targetZoom = FlxMath.bound(Math.pow(2, zoomLevel), MIN_ZOOM, MAX_ZOOM);
		if (atCursor)
		{
			zoomAnchor.set(FlxG.mouse.viewX, FlxG.mouse.viewY);
			useZoomAnchor = true;
		}
		else useZoomAnchor = false;
	}

	inline function setZoom(z:Float, instant:Bool = false)
	{
		targetZoom = FlxMath.bound(z, MIN_ZOOM, MAX_ZOOM);
		zoomLevel = Math.log(targetZoom) / Math.log(2);
		useZoomAnchor = false;
		if (instant) FlxG.camera.zoom = targetZoom;
	}

	function focusSprite(s:Null<FlxSprite>, instant:Bool = false)
	{
		if (s == null) return;
		final sfX = s.scrollFactor.x;
		final sfY = s.scrollFactor.y;
		final mid = s.getMidpoint();
		final hw = FlxG.camera.width * 0.5;
		final hh = FlxG.camera.height * 0.5;
		final cx = (FlxG.width - PANEL_W) * 0.5;
		final cy = TOP_BAR_H + (FlxG.height - TOP_BAR_H) * 0.5;
		final z = Math.max(MIN_ZOOM, targetZoom);
		useZoomAnchor = false;
		if (Math.abs(sfX) > 0.01) targetScroll.x = (mid.x - hw - (cx - hw) / z) / sfX;
		if (Math.abs(sfY) > 0.01) targetScroll.y = (mid.y - hh - (cy - hh) / z) / sfY;
		mid.put();
		if (instant) { FlxG.camera.scroll.copyFrom(targetScroll); FlxG.camera.zoom = targetZoom; }
	}

	function fitStage()
	{
		var minX = Math.POSITIVE_INFINITY;
		var minY = Math.POSITIVE_INFINITY;
		var maxX = Math.NEGATIVE_INFINITY;
		var maxY = Math.NEGATIVE_INFINITY;
		inline function grow(sp:FlxSprite)
		{
			if (sp.x < minX) minX = sp.x;
			if (sp.y < minY) minY = sp.y;
			if (sp.x + sp.width > maxX) maxX = sp.x + sp.width;
			if (sp.y + sp.height > maxY) maxY = sp.y + sp.height;
		}
		for (role in ROLES)
		{
			final c = getChar(role);
			if (c != null && c.visible) grow(c);
		}
		for (p in props)
		{
			if (!p.visible || p.scrollX < 0.75 || p.scrollX > 1.25 || p.scrollY < 0.75 || p.scrollY > 1.25) continue;
			final sp = propSprites.get(p.id);
			if (sp != null) grow(sp);
		}
		if (!Math.isFinite(minX))
			for (sp in propSprites) if (sp.visible) grow(sp);
		if (!Math.isFinite(minX)) return;

		final pad = 120.0;
		final bw = Math.max(100, (maxX - minX) + pad * 2);
		final bh = Math.max(100, (maxY - minY) + pad * 2);
		final vw = Math.max(200, FlxG.width - PANEL_W - 24);
		final vh = Math.max(200, FlxG.height - TOP_BAR_H - 24);
		final fitZ = FlxMath.bound(Math.min(vw / bw, vh / bh), 0.12, 2.0);
		final cx = (minX + maxX) * 0.5;
		final cy = (minY + maxY) * 0.5;
		final sx = vw * 0.5 + 12;
		final sy = TOP_BAR_H + 12 + vh * 0.5;
		final hw = FlxG.camera.width * 0.5;
		final hh = FlxG.camera.height * 0.5;
		setZoom(fitZ);
		targetScroll.set(cx - hw - (sx - hw) / fitZ, cy - hh - (sy - hh) / fitZ);
	}

	inline function focusChar(c:Null<Character>, instant:Bool = false)
		focusSprite(c, instant);

	inline function focusSelected()
		focusSprite(getSelectedSprite(), false);

	function updateCamera(elapsed:Float)
	{
		final safeZoom = Math.max(MIN_ZOOM, FlxG.camera.zoom);
		final spd = (420 * elapsed * (FlxG.keys.pressed.SHIFT ? 2.2 : 1)) / safeZoom;
		if (!isTextFieldFocused && !FlxG.keys.pressed.CONTROL)
		{
			if (FlxG.keys.pressed.E) stepZoom(elapsed * 1.4, true);
			if (FlxG.keys.pressed.Q) stepZoom(-elapsed * 1.4, true);
			if (FlxG.keys.pressed.I) targetScroll.y -= spd;
			else if (FlxG.keys.pressed.K) targetScroll.y += spd;
			if (FlxG.keys.pressed.J) targetScroll.x -= spd;
			else if (FlxG.keys.pressed.L) targetScroll.x += spd;
		}

		final prevZoom = FlxG.camera.zoom;
		final zLerp = FlxMath.getElapsedLerp(0.38, elapsed);
		var nextZoom = FlxMath.lerp(prevZoom, targetZoom, zLerp);
		if (Math.abs(targetZoom - nextZoom) < 0.0005) nextZoom = targetZoom;

		if (useZoomAnchor && Math.abs(nextZoom - prevZoom) > 0.00001)
		{
			final d = (1 / prevZoom) - (1 / nextZoom);
			final hw = FlxG.camera.width * 0.5;
			final hh = FlxG.camera.height * 0.5;
			final sx = (zoomAnchor.x - hw) * d;
			final sy = (zoomAnchor.y - hh) * d;
			FlxG.camera.scroll.x += sx;
			FlxG.camera.scroll.y += sy;
			targetScroll.x += sx;
			targetScroll.y += sy;
		}
		if (nextZoom == targetZoom) useZoomAnchor = false;

		final sLerp = FlxMath.getElapsedLerp(isCameraDragging ? 0.72 : 0.45, elapsed);
		FlxG.camera.scroll.set(
			FlxMath.lerp(FlxG.camera.scroll.x, targetScroll.x, sLerp),
			FlxMath.lerp(FlxG.camera.scroll.y, targetScroll.y, sLerp)
		);
		FlxG.camera.zoom = nextZoom;
	}

	function updateHeaderStatus()
	{
		final modTag = activeModDir.length > 0 ? '[$activeModDir] ' : '';
		final pct = Std.int(Math.round(FlxG.camera.zoom * 100));
		final txt = '${hasUnsavedChanges() ? "* " : ""}$modTag"$stageId" (${props.length})  |  $pct%';
		if (txt != lastHeader) headerStatus.text = lastHeader = txt;
	}

	function updateDragBarStatus()
	{
		final name = switch (dragMode) { case MOVE: 'MOVE'; case CAM: 'CAM'; case NONE: 'NONE'; };
		final txt = '$name [M]  |  ${Math.round(_mouseWorld.x)}, ${Math.round(_mouseWorld.y)}';
		if (txt != lastDragTxt) dragModeLabel.text = lastDragTxt = txt;
	}

	inline function hasUnsavedChanges():Bool
		return undoStack.length != savedUndoIndex || nonUndoDirty;

	function pushUndo(change:StageEditorChange)
	{
		if (isSyncingUI) return;
		if (undoStack.length < savedUndoIndex) savedUndoIndex = -1;
		undoStack.push(change);
		redoStack.resize(0);
		while (undoStack.length > MAX_UNDO)
		{
			undoStack.shift();
			savedUndoIndex = savedUndoIndex > 0 ? savedUndoIndex - 1 : -1;
		}
	}

	function resetActions()
	{
		undoStack.resize(0);
		redoStack.resize(0);
		savedUndoIndex = 0;
		nonUndoDirty = false;
	}

	function undo()
	{
		if (undoStack.length == 0) return;
		final ch = undoStack.pop();
		redoStack.push(ch);
		applyHistory(ch, true);
	}

	function redo()
	{
		if (redoStack.length == 0) return;
		final ch = redoStack.pop();
		undoStack.push(ch);
		applyHistory(ch, false);
	}

	function applyHistory(change:StageEditorChange, isUndo:Bool)
	{
		switch (change)
		{
			case CPropTransform(id, o, n):
				final p = getPropById(id);
				final src = isUndo ? o : n;
				if (p != null)
				{
					p.x = src.x;
					p.y = src.y;
					p.scaleX = src.scaleX;
					p.scaleY = src.scaleY;
					p.skewX = src.skewX ?? 0;
					p.skewY = src.skewY ?? 0;
					p.angle = src.angle;
					final sp = propSprites.get(id);
					if (sp != null) applySpriteVisual(sp, p, propLoaded.get(id) == true);
				}
			case CCharPos(role, o, n):
				final dst = getCharPosArray(role);
				final src = isUndo ? o : n;
				dst[0] = src[0];
				dst[1] = src[1];
				positionCharacters();
			case CCharCam(role, o, n):
				final dst = getCharCamArray(role);
				final src = isUndo ? o : n;
				dst[0] = src[0];
				dst[1] = src[1];
			case CStageProps(o, n):
				stageData = cloneStageData(isUndo ? o : n);
				updateCharVisibility();
				syncInfoUI();
			case CPropsList(o, n):
				props = [for (x in (isUndo ? o : n)) cloneProp(x)];
				rebuildAllPropSprites();
		}
		updateSelBounds();
		rebuildList();
		FlxG.sound.play(Paths.sound('ui/openPopup'), 0.45);
	}

	function stripComments(src:String):String
	{
		final out = new StringBuf();
		var i = 0;
		var quote = 0;
		final len = src.length;
		while (i < len)
		{
			final c = src.charCodeAt(i);
			final n = i + 1 < len ? src.charCodeAt(i + 1) : 0;
			if (quote != 0)
			{
				out.addChar(c);
				if (c == 92 && i + 1 < len) { out.addChar(n); i += 2; continue; }
				if (c == quote) quote = 0;
				i++;
				continue;
			}
			if (c == 39 || c == 34) { quote = c; out.addChar(c); i++; continue; }
			if (c == 47 && n == 47) { while (i < len && src.charCodeAt(i) != 10) i++; continue; }
			if (c == 47 && n == 42)
			{
				i += 2;
				while (i < len)
				{
					if (i + 1 < len && src.charCodeAt(i) == 42 && src.charCodeAt(i + 1) == 47) { i += 2; break; }
					if (src.charCodeAt(i) == 10) out.addChar(10);
					i++;
				}
				continue;
			}
			out.addChar(c);
			i++;
		}
		return out.toString();
	}

	function findMatchingDelim(src:String, openIdx:Int, openC:Int, closeC:Int):Int
	{
		var depth = 0;
		var quote = 0;
		var i = openIdx;
		final len = src.length;
		while (i < len)
		{
			final c = src.charCodeAt(i);
			if (quote != 0)
			{
				if (c == 92) { i += 2; continue; }
				if (c == quote) quote = 0;
				i++;
				continue;
			}
			if (c == 39 || c == 34) { quote = c; i++; continue; }
			if (c == openC) depth++;
			else if (c == closeC && --depth == 0) return i;
			i++;
		}
		return -1;
	}

	function splitArgs(raw:String):Array<String>
	{
		final out:Array<String> = [];
		var start = 0;
		var depth = 0;
		var quote = 0;
		var i = 0;
		final len = raw.length;
		while (i < len)
		{
			final c = raw.charCodeAt(i);
			if (quote != 0)
			{
				if (c == 92) { i += 2; continue; }
				if (c == quote) quote = 0;
				i++;
				continue;
			}
			if (c == 39 || c == 34) quote = c;
			else if (c == 40 || c == 91 || c == 123) depth++;
			else if (c == 41 || c == 93 || c == 125) depth--;
			else if (c == 44 && depth == 0) { out.push(raw.substr(start, i - start).trim()); start = i + 1; }
			i++;
		}
		final last = raw.substr(start).trim();
		if (last.length > 0 || out.length > 0) out.push(last);
		return out;
	}

	function parseStr(raw:String):String
	{
		final s = raw.trim();
		if (s.length >= 2 && ((s.startsWith("'") && s.endsWith("'")) || (s.startsWith('"') && s.endsWith('"'))))
			return s.substr(1, s.length - 2);
		return '';
	}

	function parseNum(raw:String):Null<Float>
	{
		var s = raw.trim();
		if (s.length == 0 || s.startsWith("'") || s.startsWith('"')) return null;
		if (RE_RAND.match(s))
		{
			final a = Std.parseFloat(RE_RAND.matched(1));
			final b = Std.parseFloat(RE_RAND.matched(2));
			if (!Math.isNaN(a) && !Math.isNaN(b)) return FlxMath.roundDecimal((a + b) * 0.5, 2);
		}
		if (s.startsWith('.')) s = '0$s';
		else if (s.startsWith('-.')) s = '-0' + s.substr(1);
		final n = Std.parseFloat(s);
		return Math.isNaN(n) ? null : n;
	}

	function parseFirstAnim(raw:String):String
	{
		final s = raw.trim();
		if (!s.startsWith('[') || !s.endsWith(']')) return '';
		final items = splitArgs(s.substr(1, s.length - 2));
		return items.length > 0 ? parseStr(items[0]) : '';
	}

	function extractOnLoadBody(cleanSrc:String):String
	{
		if (!RE_ONLOAD.match(cleanSrc)) return cleanSrc;
		final mp = RE_ONLOAD.matchedPos();
		final openIdx = mp.pos + mp.len - 1;
		final closeIdx = findMatchingDelim(cleanSrc, openIdx, 123, 125);
		return closeIdx > openIdx ? cleanSrc.substr(openIdx + 1, closeIdx - openIdx - 1) : cleanSrc;
	}

	function parsePropsFromScript(src:String)
	{
		var strippedMeta = src;
		final sIdx = src.indexOf(SCRIPT_BEGIN);
		final eIdx = src.indexOf(SCRIPT_END);
		final savedProps:Array<StagePropEntry> = [];
		if (sIdx != -1 && eIdx != -1 && eIdx > sIdx)
		{
			for (line in src.substr(sIdx, eIdx - sIdx).split('\n'))
			{
				final t = line.trim();
				if (!t.startsWith(PROP_TAG)) continue;
				try
				{
					final rawObj:Dynamic = Json.parse(t.substr(PROP_TAG.length));
					final parsed:StagePropEntry = cast rawObj;
					if (rawObj.graphicSizeFactor == null) parsed.graphicSizeFactor = 0.0;
					if (rawObj.flipY == null) parsed.flipY = false;
					if (rawObj.skewX == null) parsed.skewX = 0.0;
					if (rawObj.skewY == null) parsed.skewY = 0.0;
					parsed.fromScript = false;
					savedProps.push(parsed);
					propCounter++;
				}
				catch (_:Dynamic) {}
			}
			strippedMeta = src.substr(0, sIdx) + src.substr(eIdx + SCRIPT_END.length);
		}

		final body = extractOnLoadBody(stripComments(strippedMeta));
		for (pair in [{g: 'gfGroup', r: 'girlfriend'}, {g: 'dadGroup', r: 'opponent'}, {g: 'boyfriendGroup', r: 'boyfriend'}])
		{
			final rz = new EReg('(?:^|[;\\n])[ \\t]*' + pair.g + '\\.zIndex[ \\t]*=[ \\t]*(-?\\d+)', '');
			if (rz.match(body))
			{
				final z = Std.parseInt(rz.matched(1));
				if (z != null) charZ.set(pair.r, z);
			}
		}

		final map:Map<String, StagePropEntry> = [];
		final order:Array<String> = [];
		var orderZ = 0;
		var pos = 0;
		while (RE_DECL.matchSub(body, pos))
		{
			final v = RE_DECL.matched(1);
			final cls = RE_DECL.matched(2);
			final mp = RE_DECL.matchedPos();
			final openIdx = mp.pos + mp.len - 1;
			final closeIdx = findMatchingDelim(body, openIdx, 40, 41);
			pos = closeIdx > openIdx ? closeIdx + 1 : mp.pos + mp.len;
			if (closeIdx <= openIdx) continue;

			final args = splitArgs(body.substr(openIdx + 1, closeIdx - openIdx - 1));
			var img = '';
			var x = 0.0;
			var y = 0.0;
			var scx = 1.0;
			var scy = 1.0;
			var anim = '';
			var loop = false;

			if (cls == 'BGSprite')
			{
				img = args.length > 0 ? parseStr(args[0]) : '';
				x = args.length > 1 ? (parseNum(args[1]) ?? 0) : 0;
				y = args.length > 2 ? (parseNum(args[2]) ?? 0) : 0;
				scx = args.length > 3 ? (parseNum(args[3]) ?? 1) : 1;
				scy = args.length > 4 ? (parseNum(args[4]) ?? scx) : scx;
				if (args.length > 5) anim = parseFirstAnim(args[5]);
				if (args.length > 6) loop = args[6] == 'true';
			}
			else
			{
				x = args.length > 0 ? (parseNum(args[0]) ?? 0) : 0;
				y = args.length > 1 ? (parseNum(args[1]) ?? 0) : 0;
			}

			if (!map.exists(v)) order.push(v);
			map.set(v, {
				id: v, varName: v, image: img, x: x, y: y,
				scaleX: 1, scaleY: 1, skewX: 0, skewY: 0, graphicSizeFactor: 0.0, scrollX: scx, scrollY: scy,
				angle: 0, alpha: 1, zIndex: orderZ++,
				antialiasing: !stageData.isPixelStage, flipX: false, flipY: false,
				isSolid: false, solidW: 120, solidH: 120, solidColor: 0xFF666677,
				animPrefix: anim, animFps: 24, animLoop: loop,
				visible: true, fromScript: true
			});
		}

		for (v in order)
		{
			final p = map.get(v);
			final mImg = new EReg(v + '\\.(?:loadGraphic\\(\\s*Paths\\.image|frames\\s*=\\s*Paths\\.getSparrowAtlas|loadAtlas)\\(\\s*[\'"]([^\'"]+)[\'"]', '');
			if (mImg.match(body)) p.image = mImg.matched(1);

			final mSolid = new EReg(v + '(?:\\s*=\\s*[^;\\n]*)?\\.makeGraphic\\(\\s*([^,]+)\\s*,\\s*([^,]+)\\s*,\\s*([^)\\s]+)', '');
			if (mSolid.match(body))
			{
				final w = parseNum(mSolid.matched(1));
				final h = parseNum(mSolid.matched(2));
				final col = FlxColor.fromString(mSolid.matched(3).trim());
				p.isSolid = true;
				if (w != null) p.solidW = Std.int(w);
				if (h != null) p.solidH = Std.int(h);
				if (col != null) p.solidColor = col;
			}

			final mAnim = new EReg(v + '\\.(?:animation\\.)?add(?:Anim)?ByPrefix\\(\\s*[\'"][^\'"]+[\'"]\\s*,\\s*[\'"]([^\'"]+)[\'"]\\s*(?:,\\s*([0-9]+))?\\s*(?:,\\s*(true|false))?', '');
			if (mAnim.match(body))
			{
				p.animPrefix = mAnim.matched(1);
				final fps = mAnim.matched(2) != null ? Std.parseInt(mAnim.matched(2)) : null;
				if (fps != null) p.animFps = fps;
				if (mAnim.matched(3) != null) p.animLoop = mAnim.matched(3) == 'true';
			}

			final mPos = new EReg(v + '\\.setPosition\\(\\s*([^,]+)\\s*,\\s*([^)]+)\\)', '');
			if (mPos.match(body)) { final nx = parseNum(mPos.matched(1)); final ny = parseNum(mPos.matched(2)); if (nx != null) p.x = nx; if (ny != null) p.y = ny; }
			final mScale = new EReg(v + '\\.scale\\.set\\(\\s*([^,]+)\\s*,\\s*([^)]+)\\)', '');
			if (mScale.match(body)) { final sx = parseNum(mScale.matched(1)); final sy = parseNum(mScale.matched(2)); if (sx != null) p.scaleX = sx; if (sy != null) p.scaleY = sy; }
			final mSkew = new EReg(v + '\\.skew\\.set\\(\\s*([^,]+)\\s*,\\s*([^)]+)\\)', '');
			if (mSkew.match(body)) { final kx = parseNum(mSkew.matched(1)); final ky = parseNum(mSkew.matched(2)); if (kx != null) p.skewX = kx; if (ky != null) p.skewY = ky; }
			final mScroll = new EReg(v + '\\.scrollFactor\\.set\\(\\s*([^,]+)\\s*,\\s*([^)]+)\\)', '');
			if (mScroll.match(body)) { final sx = parseNum(mScroll.matched(1)); final sy = parseNum(mScroll.matched(2)); if (sx != null) p.scrollX = sx; if (sy != null) p.scrollY = sy; }

			inline function axisVal(prop:String, setter:Float->Void)
			{
				final r = new EReg('(?:^|[;\\n])[ \\t]*' + v + '\\.' + prop + '[ \\t]*=[ \\t]*([^;\\n]+)', '');
				if (r.match(body)) { final val = parseNum(r.matched(1)); if (val != null) setter(val); }
			}
			axisVal('x', (v2) -> p.x = v2);
			axisVal('y', (v2) -> p.y = v2);
			axisVal('scale\\.x', (v2) -> p.scaleX = v2);
			axisVal('scale\\.y', (v2) -> p.scaleY = v2);
			axisVal('scrollFactor\\.x', (v2) -> p.scrollX = v2);
			axisVal('scrollFactor\\.y', (v2) -> p.scrollY = v2);
			axisVal('angle', (v2) -> p.angle = v2);
			axisVal('alpha', (v2) -> p.alpha = v2);
			axisVal('zIndex', (v2) -> p.zIndex = Math.round(v2));

			inline function boolVal(prop:String, setter:Bool->Void)
			{
				final r = new EReg('(?:^|[;\\n])[ \\t]*' + v + '\\.' + prop + '[ \\t]*=[ \\t]*(true|false)', '');
				if (r.match(body)) setter(r.matched(1) == 'true');
			}
			boolVal('flipX', (b) -> p.flipX = b);
			boolVal('flipY', (b) -> p.flipY = b);
			boolVal('antialiasing', (b) -> p.antialiasing = b);
			boolVal('visible', (b) -> p.visible = b);

			final mGS = new EReg(v + '\\.setGraphicSize\\(\\s*(?:Std\\.int\\(\\s*)?([^,\\n)]+)', '');
			if (mGS.match(body))
			{
				final expr = mGS.matched(1).trim();
				final mulA = new EReg('([0-9]*\\.?[0-9]+)\\s*\\*\\s*' + v + '\\.width', '');
				final mulB = new EReg(v + '\\.width\\s*\\*\\s*([0-9]*\\.?[0-9]+)', '');
				if (mulA.match(expr)) { final f = parseNum(mulA.matched(1)); if (f != null) p.graphicSizeFactor = f; }
				else if (mulB.match(expr)) { final f = parseNum(mulB.matched(1)); if (f != null) p.graphicSizeFactor = f; }
			}

			if (p.image.trim().length > 0 || p.isSolid)
			{
				props.push(p);
				scriptOrig.set(p.id, cloneProp(p));
			}
		}

		for (sp in savedProps) props.push(sp);
		props.sort((a, b) -> Reflect.compare(a.zIndex, b.zIndex));
	}

	function upsertPropLine(src:String, v:String, fieldPattern:String, stmt:String, insertPos:Int):String
	{
		final r = new EReg('(^|\\n)([ \\t]*' + v + '\\.' + fieldPattern + '[^;\\n]*;)', '');
		if (r.match(src)) return r.replace(src, '$1' + r.matched(2).substr(0, r.matched(2).indexOf(v)) + stmt);
		return src.substr(0, insertPos) + '\n\t' + stmt + src.substr(insertPos);
	}

	function patchScriptProps(src:String):String
	{
		var out = src;
		for (p in props)
		{
			if (!p.fromScript) continue;
			final o = scriptOrig.get(p.id);
			if (o == null) continue;
			final v = p.varName;

			final rCtor = new EReg('(^|\\n)([ \\t]*(?:var[ \\t]+)?' + v + '(?:[ \\t]*:[ \\t]*[\\w<>]+)?[ \\t]*=[ \\t]*new[ \\t]+(BGSprite|FlxSprite|Bopper)[ \\t]*\\()', '');
			if (!rCtor.match(out)) continue;
			final mp = rCtor.matchedPos();
			final cls = rCtor.matched(3);
			final openIdx = mp.pos + mp.len - 1;
			final closeIdx = findMatchingDelim(out, openIdx, 40, 41);
			if (closeIdx <= openIdx) continue;

			final args = splitArgs(out.substr(openIdx + 1, closeIdx - openIdx - 1));
			var ctorDirty = false;
			if (cls == 'BGSprite')
			{
				if (p.image != o.image && args.length > 0) { args[0] = "'${p.image}'"; ctorDirty = true; }
				if (p.x != o.x) { while (args.length < 2) args.push('0'); args[1] = '${p.x}'; ctorDirty = true; }
				if (p.y != o.y) { while (args.length < 3) args.push('0'); args[2] = '${p.y}'; ctorDirty = true; }
				if (p.scrollX != o.scrollX || p.scrollY != o.scrollY)
				{
					while (args.length < 5) args.push('1');
					args[3] = '${p.scrollX}';
					args[4] = '${p.scrollY}';
					ctorDirty = true;
				}
				if (p.animPrefix != o.animPrefix || p.animLoop != o.animLoop)
				{
					while (args.length < 5) args.push(args.length == 3 ? '${p.scrollX}' : '${p.scrollY}');
					while (args.length < 7) args.push(args.length == 5 ? 'null' : 'false');
					args[5] = p.animPrefix.trim().length > 0 ? "['" + p.animPrefix.trim() + "']" : 'null';
					args[6] = '${p.animLoop}';
					ctorDirty = true;
				}
			}
			else
			{
				if (p.x != o.x) { while (args.length < 1) args.push('0'); args[0] = '${p.x}'; ctorDirty = true; }
				if (p.y != o.y) { while (args.length < 2) args.push('0'); args[1] = '${p.y}'; ctorDirty = true; }
			}

			if (ctorDirty)
				out = out.substr(0, openIdx + 1) + args.join(', ') + out.substr(closeIdx);

			final semiIdx = out.indexOf(';', openIdx);
			final insertAt = semiIdx != -1 ? semiIdx + 1 : out.length;

			if (cls != 'BGSprite' && (p.scrollX != o.scrollX || p.scrollY != o.scrollY))
				out = upsertPropLine(out, v, 'scrollFactor\\.set', '$v.scrollFactor.set(${p.scrollX}, ${p.scrollY});', insertAt);
			if (cls != 'BGSprite' && p.image != o.image && !p.isSolid)
			{
				final rImg = new EReg('(' + v + '\\.(?:loadGraphic\\(\\s*Paths\\.image|frames\\s*=\\s*Paths\\.getSparrowAtlas|loadAtlas)\\(\\s*)[\'"][^\'"]+[\'"]', '');
				if (rImg.match(out)) out = rImg.replace(out, '$1' + "'${p.image}'");
			}
			if (p.scaleX != o.scaleX || p.scaleY != o.scaleY || (p.graphicSizeFactor == 0 && (o.graphicSizeFactor ?? 0) > 0))
			{
				if ((o.graphicSizeFactor ?? 0) > 0 && p.graphicSizeFactor == 0)
				{
					final rGS = new EReg('\\n?[ \\t]*' + v + '\\.setGraphicSize\\([^\\n]*;?', '');
					if (rGS.match(out)) out = rGS.replace(out, '');
				}
				final at = out.indexOf(';', openIdx);
				out = upsertPropLine(out, v, 'scale\\.set', '$v.scale.set(${p.scaleX}, ${p.scaleY}); $v.updateHitbox();', at != -1 ? at + 1 : insertAt);
			}
			inline function syncField(changed:Bool, pat:String, stmt:String)
			{
				if (!changed) return;
				final at = out.indexOf(';', openIdx);
				out = upsertPropLine(out, v, pat, stmt, at != -1 ? at + 1 : insertAt);
			}
			syncField(p.zIndex != o.zIndex, 'zIndex', '$v.zIndex = ${p.zIndex};');
			syncField(p.angle != o.angle, 'angle', '$v.angle = ${p.angle};');
			syncField((p.skewX ?? 0) != (o.skewX ?? 0) || (p.skewY ?? 0) != (o.skewY ?? 0), 'skew\\.set', '$v.skew.set(${p.skewX ?? 0}, ${p.skewY ?? 0});');
			syncField(p.alpha != o.alpha, 'alpha', '$v.alpha = ${p.alpha};');
			syncField(p.flipX != o.flipX, 'flipX', '$v.flipX = ${p.flipX};');
			syncField((p.flipY ?? false) != (o.flipY ?? false), 'flipY', '$v.flipY = ${p.flipY ?? false};');
			syncField(p.antialiasing != o.antialiasing, 'antialiasing', '$v.antialiasing = ${p.antialiasing};');
			syncField(p.visible != o.visible, 'visible', '$v.visible = ${p.visible};');
		}
		return out;
	}

	function buildScriptPropsBlock():String
	{
		final custom = [for (p in props) if (!p.fromScript) p];
		if (custom.length == 0) return '';
		final lines:Array<String> = [SCRIPT_BEGIN];
		for (p in custom)
		{
			lines.push(PROP_TAG + Json.stringify(p));
			final v = p.varName;
			if (p.isSolid)
				lines.push('\tvar $v = new FlxSprite(${p.x}, ${p.y}).makeGraphic(${p.solidW}, ${p.solidH}, 0xFF${StringTools.hex(p.solidColor & 0xFFFFFF, 6)});');
			else if (p.animPrefix.trim().length > 0)
			{
				lines.push('\tvar $v = new BGSprite(\'${p.image}\', ${p.x}, ${p.y}, ${p.scrollX}, ${p.scrollY}, [\'${p.animPrefix}\'], ${p.animLoop});');
				if (p.animFps != 24) lines.push('\t$v.animation.curAnim.frameRate = ${p.animFps};');
			}
			else lines.push('\tvar $v = new BGSprite(\'${p.image}\', ${p.x}, ${p.y}, ${p.scrollX}, ${p.scrollY});');
			if (p.scaleX != 1 || p.scaleY != 1) lines.push('\t$v.scale.set(${p.scaleX}, ${p.scaleY});\n\t$v.updateHitbox();');
			if ((p.skewX ?? 0) != 0 || (p.skewY ?? 0) != 0) lines.push('\t$v.skew.set(${p.skewX ?? 0}, ${p.skewY ?? 0});');
			if (p.angle != 0) lines.push('\t$v.angle = ${p.angle};');
			if (p.alpha != 1) lines.push('\t$v.alpha = ${p.alpha};');
			if (p.flipX) lines.push('\t$v.flipX = true;');
			if (p.flipY == true) lines.push('\t$v.flipY = true;');
			if (!p.antialiasing) lines.push('\t$v.antialiasing = false;');
			if (!p.visible) lines.push('\t$v.visible = false;');
			lines.push('\t$v.zIndex = ${p.zIndex};');
			lines.push('\tadd($v);');
		}
		lines.push(SCRIPT_END);
		return lines.join('\n');
	}

	function buildMergedScript():String
	{
		final block = buildScriptPropsBlock();
		var base = existingScriptRaw;
		final sIdx = base.indexOf(SCRIPT_BEGIN);
		final eIdx = base.indexOf(SCRIPT_END);
		if (sIdx != -1 && eIdx != -1 && eIdx > sIdx)
			base = base.substr(0, sIdx).rtrim() + '\n' + base.substr(eIdx + SCRIPT_END.length).ltrim();
		base = patchScriptProps(base);

		if (block.length == 0) return base;
		if (base.trim().length == 0) return 'function onLoad()\n{\n$block\n}\n';
		if (RE_ONLOAD.match(base))
		{
			final mp = RE_ONLOAD.matchedPos();
			final openIdx = mp.pos + mp.len - 1;
			return base.substr(0, openIdx + 1) + '\n' + block + '\n' + base.substr(openIdx + 1);
		}
		return 'function onLoad()\n{\n$block\n}\n\n' + base;
	}

	function buildDataJsonString():String
		return Json.stringify({
			"directory": stageData.directory,
			"defaultZoom": stageData.defaultZoom,
			"isPixelStage": stageData.isPixelStage,
			"boyfriend": stageData.boyfriend,
			"girlfriend": stageData.girlfriend,
			"opponent": stageData.opponent,
			"hide_girlfriend": stageData.hide_girlfriend,
			"camera_boyfriend": stageData.camera_boyfriend,
			"camera_opponent": stageData.camera_opponent,
			"camera_girlfriend": stageData.camera_girlfriend,
			"camera_speed": stageData.camera_speed
		}, "\t");

	function syncScriptOrigins()
	{
		scriptOrig.clear();
		for (p in props) if (p.fromScript) scriptOrig.set(p.id, cloneProp(p));
	}

	function saveStage(silent:Bool)
	{
		#if sys
		try
		{
			final folder = stageFolder.length > 0 ? stageFolder : '${getActiveStagesRoot(activeModDir)}/$stageId';
			if (!FileSystem.exists(folder)) FileSystem.createDirectory(folder);
			File.saveContent('$folder/data.json', buildDataJsonString());
			existingScriptRaw = buildMergedScript();
			File.saveContent('$folder/$scriptFileName', existingScriptRaw);
			syncScriptOrigins();
			savedUndoIndex = undoStack.length;
			nonUndoDirty = false;
			refreshStageDropDown();
			if (!silent)
			{
				FlxG.sound.play(Paths.sound('ui/success'));
				ToolKitUtils.makeNotification('Save Stage', 'Saved $folder/data.json & $scriptFileName', Success);
			}
		}
		catch (_:Dynamic)
		{
			ToolKitUtils.makeNotification('Save Error', 'Failed to write stage files.', Warning);
		}
		#else
		saveDataJsonAs();
		#end
	}

	function saveDataJsonAs()
	{
		FileUtil.saveFile(buildDataJsonString(), 'data.json', (_) -> {
			savedUndoIndex = undoStack.length;
			nonUndoDirty = false;
			ToolKitUtils.makeNotification('Save As', 'Saved data.json.', Success);
		}, () -> {});
	}

	function saveScriptHxAs()
	{
		existingScriptRaw = buildMergedScript();
		FileUtil.saveFile(existingScriptRaw, scriptFileName, (_) -> {
			syncScriptOrigins();
			savedUndoIndex = undoStack.length;
			nonUndoDirty = false;
			ToolKitUtils.makeNotification('Save As', 'Saved $scriptFileName.', Success);
		}, () -> {});
	}

	function closeModal()
	{
		if (activeModal == null) return;
		root.removeComponent(activeModal);
		activeModal = null;
	}

	function openScriptPreviewModal()
	{
		closeMenu();
		closeModal();
		final overlay = new Box();
		overlay.width = FlxG.width;
		overlay.height = FlxG.height;
		place(overlay, 0, 0);
		overlay.styleString = "background-color: #000000; background-opacity: 0.58;";
		overlay.cameras = [camHUD];

		final win = new VBox();
		win.width = 720;
		win.height = 440;
		place(win, (FlxG.width - 720) * 0.5, (FlxG.height - 440) * 0.5);
		win.styleString = '$COL_POPUP padding: 14px; spacing: 8;';

		final sv = new ScrollView();
		sv.percentWidth = 100;
		sv.percentHeight = 100;
		sv.percentContentWidth = 100;
		final lbl = mkLabel(buildMergedScript(), 11, '#CFD3DA');
		lbl.percentWidth = 100;
		sv.addComponent(lbl);

		addAll(win, [mkLabel('Nightmare Vision $scriptFileName preview', 16, '#FFFFFF'), sv, mkBtn('Close', 90, 26, COL_RED, closeModal)]);
		overlay.addComponent(win);
		root.addComponent(overlay);
		activeModal = overlay;
	}

	function exitState()
	{
		inline function leave()
		{
			if (goToPlayState) FlxG.switchState(PlayState.new);
			else { FlxG.switchState(funkin.states.editors.MasterEditorMenu.new); FunkinSound.playMusic(Paths.music('freakyMenu')); }
			FlxG.mouse.visible = false;
		}
		if (!hasUnsavedChanges()) { leave(); return; }
		ToolKitUtils.openPrompt('You have unsaved changes. Exit anyway?', 'Unsaved Changes', 'yesno', (b) -> {
			if (b.toString().contains('yes')) leave();
		});
	}

	override function startOutro(onOutroComplete:() -> Void)
	{
		soundKeysDisabled = false;
		setSoundKeys(true);
		super.startOutro(onOutroComplete);
	}

	override function destroy()
	{
		clearProps();
		for (c in [bfChar, gfChar, dadChar]) if (c != null) { worldLayer.remove(c, true); c.destroy(); }
		for (pt in gizmoPts) pt.put();
		gizmoCenter.put();
		dragCenterWorld.put();
		targetScroll.put();
		zoomAnchor.put();
		dragStartMouse.put();
		_mouseWorld.put();
		_camPt.put();
		super.destroy();
	}
}