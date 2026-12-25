package funkin.states.editors;

import haxe.io.Path;
import haxe.Json;
import haxe.xml.Printer;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

import flixel.group.FlxContainer;
import flixel.graphics.FlxGraphic;
import flixel.math.FlxRect;
import flixel.addons.display.FlxGridOverlay;
import flixel.addons.display.FlxBackdrop;

import haxe.ui.core.Component;
import haxe.ui.containers.Box;
import haxe.ui.containers.HBox;
import haxe.ui.containers.VBox;
import haxe.ui.containers.ScrollView;
import haxe.ui.components.Button;
import haxe.ui.components.CheckBox;
import haxe.ui.components.DropDown;
import haxe.ui.components.HorizontalSlider;
import haxe.ui.components.Label;
import haxe.ui.components.NumberStepper;
import haxe.ui.components.TextField;
import haxe.ui.components.popups.ColorPickerPopup;
import haxe.ui.backend.flixel.UIState;

import openfl.display.BitmapData;
import openfl.net.FileFilter;

import funkin.FunkinAssets;
import funkin.Mods;
import funkin.states.editors.ui.DebugBounds;
import funkin.data.CharacterData.CharacterParser;
import funkin.data.CharacterData.AnimationInfo;
import funkin.objects.HealthIcon;
import funkin.objects.Character;

using StringTools;
using funkin.states.editors.ui.ToolKitUtils;

enum abstract CharacterDragMode(Int)
{
	var POSITION = 0;
	var OFFSET = 1;
	var NONE = 2;
}

enum CharacterEditorChange
{
	CCharEditPosition(oldPos:FlxPoint, newPos:FlxPoint);
	CCharEditCamPosition(oldPos:FlxPoint, newPos:FlxPoint);
	CCharEditScale(oldScale:Float, newScale:Float);
	CCharEditFlipped(newFlipped:Bool);
	CCharEditAntialiasing(newAntialiasing:Bool);
	CCharEditIsPlayer(newIsPlayer:Bool);
	CAnimEditOffset(anim:String, oldOffset:FlxPoint, newOffset:FlxPoint);
	CAnimBulkChange(oldAnims:Array<AnimationInfo>, newAnims:Array<AnimationInfo>);
	CCharClearOffsets(oldOffsets:Map<String, FlxPoint>);
}

typedef AnimDetectSpec =
{
	var target:String;
	var include:Array<String>;
	var secondary:Array<String>;
	var exclude:Array<String>;
	var prefer:Array<String>;
	var fallbackIdle:Bool;
	var defaultLoop:Bool;
}

typedef MenuEntry =
{
	var label:String;
	var ?action:Void->Void;
	var ?divider:Bool;
}

@:bitmap("assets/excluded/images/cursorCross.png")
class Crosshair extends openfl.display.BitmapData {}

class CharacterEditorState extends UIState
{
	public static final MAX_UNDO:Int = 100;

	static final PANEL_W:Float = 438;
	static final TOP_BAR_H:Float = 32;
	static final FPS_SAFE_X:Float = 256;

	static final CANONICAL_ORDER:Array<String> = [
		'idle', 'idle-alt', 'idle-loop', 'danceLeft', 'danceRight',
		'singLEFT', 'singDOWN', 'singUP', 'singRIGHT',
		'singLEFTmiss', 'singDOWNmiss', 'singUPmiss', 'singRIGHTmiss',
		'singLEFT-alt', 'singDOWN-alt', 'singUP-alt', 'singRIGHT-alt',
		'hey', 'scared', 'dodge', 'pre-attack', 'attack', 'hurt',
		'firstDeath', 'deathLoop', 'deathConfirm'
	];

	static final FALSE_POSITIVES:Array<String> = [
		'popup', 'setup', 'backup', 'startup', 'support', 'group',
		'upper', 'dropdown', 'downer', 'bright', 'copyright', 'upright',
		'middle', 'sidle', 'riddle', 'idlewild'
	];

	static final RE_DIGITS_4 = ~/\d{4}$/;
	static final RE_DIGITS = ~/\d+$/;
	static final RE_CAMEL_1 = ~/([a-z0-9])([A-Z])/g;
	static final RE_CAMEL_2 = ~/([A-Z]+)([A-Z][a-z])/g;
	static final RE_CAMEL_3 = ~/([A-Z]{2,})([a-z]{2,})/g;
	static final RE_NON_ALNUM = ~/[^a-zA-Z0-9]+/g;
	static final RE_BAD_FILE = ~/[<>:"\/\\|?*]+/g;
	static final RE_BAD_DIR = ~/[<>:"|?*]+/g;
	static final RE_SPACES = ~/[\s]+/g;
	static final RE_IMG_ATTR = ~/imagePath="[^"]*"/;

	static var cachedDetectSpecs:Null<Array<AnimDetectSpec>> = null;

	static final COL_BAR = "background-color: #252629; background-opacity: 0.96; border-bottom: 1px solid #45484E;";
	static final COL_PANEL = "background-color: #262729; background-opacity: 0.90; border: 1px solid #4A4D53; border-radius: 4px;";
	static final COL_POPUP = "background-color: #262729; background-opacity: 0.98; border: 1px solid #555961; border-radius: 4px;";
	static final COL_BTN_FLAT = "background-color: #252629; background-opacity: 0.0; border: 0px solid #000000; color: #E4E6EB; font-size: 13px;";
	static final COL_CARD_ON = "background-color: #34373C; background-opacity: 0.95; border: 1px solid #8A9099; border-radius: 3px;";
	static final COL_CARD_OFF = "background-color: #2C2E32; background-opacity: 0.72; border: 1px solid #3E4147; border-radius: 3px;";
	static final COL_CARD_BAD = "background-color: #3B2628; background-opacity: 0.92; border: 1px solid #A83A3A; border-radius: 3px;";
	static final COL_BTN_GREEN = "background-color: #2E6932; border: 1px solid #4CA652; color: #FFFFFF;";
	static final COL_BTN_AMBER = "background-color: #7D7418; border: 1px solid #BFB230; color: #FFFFFF;";
	static final COL_BTN_RED = "background-color: #7D2A2A; border: 1px solid #BF4343; color: #FFFFFF;";
	static final COL_BTN_CYAN = "background-color: #246F82; border: 1px solid #3BB0CE; color: #FFFFFF;";
	static final COL_BTN_ORANGE = "background-color: #9A5524; border: 1px solid #DE823F; color: #FFFFFF;";
	static final COL_BTN_MUTED = "background-color: #383B40; border: 1px solid #52565E; color: #CFD3DA;";

	var undoStack:Array<CharacterEditorChange> = [];
	var redoStack:Array<CharacterEditorChange> = [];
	var savedUndoIndex:Int = 0;
	var nonUndoDirty:Bool = false;

	var bgLayer:FlxContainer;
	var axisLayer:FlxContainer;
	var silhouettes:FlxContainer;
	var grid:FlxBackdrop;
	var charLayer:FlxContainer;

	var character:Null<Character> = null;
	var healthIcon:HealthIcon;
	var cameraPointer:FlxSprite;
	var pointerBounds:DebugBounds;
	var characterBounds:DebugBounds;
	var camHUD:FlxCamera;

	var ghostAnims:Array<String> = [];
	var ghostSprites:Map<String, Character> = [];
	var ghostAlpha:Float = 0.4;
	var ghostBlend:Bool = false;
	var ghostInFront:Bool = false;

	var topBar:HBox;
	var animHeaderLabel:Label;
	var lastHeaderText:String = '';
	var lastHeaderBad:Bool = false;
	var charDropDown:DropDown;
	var propsPanel:VBox;
	var animsPanel:VBox;
	var animScroll:ScrollView;
	var animListBox:VBox;
	var dragBar:VBox;
	var dragModeLabel:Label;
	var dragPosBtn:Button;
	var dragOffBtn:Button;
	var dragNoneBtn:Button;

	var propX:NumberStepper;
	var propY:NumberStepper;
	var propScale:NumberStepper;
	var propCamX:NumberStepper;
	var propCamY:NumberStepper;
	var propFlipX:CheckBox;
	var propAA:CheckBox;
	var propTestAs:DropDown;
	var propBgMode:DropDown;

	var openMenu:Null<VBox> = null;
	var activeModal:Null<Box> = null;

	var cardMap:Map<String, VBox> = [];
	var cardLabelMap:Map<String, Button> = [];
	var cardGhostMap:Map<String, Button> = [];
	var expandedAnim:Null<String> = null;

	var characterId:String = 'bf';
<<<<<<< HEAD
	var currentCharacterPath:Null<String> = null;
	public var characterFakeAnim:String = '';

	final dadPos = FlxPoint.get(100, 100);
	final bfPos = FlxPoint.get(770, 100);
	final gfPos = FlxPoint.get(400, 130);

	var zoomLevel:Float = 0;
	var targetZoom:Float = 1;
	var targetScroll = FlxPoint.get(0, 0);

	var dragMode:CharacterDragMode = OFFSET;
	var bgMode:String = 'Stage';
	var draggingCharacter:Bool = false;
	var isOffsetRightDragging:Bool = false;
=======
	var characterPath:String = 'characters/bf';
	
	final dadPos = new FlxPoint(100, 100);
	final bfPos = new FlxPoint(770, 100);
	
>>>>>>> upstream/dev
	var isCameraDragging:Bool = false;
	var wasDraggingCursor:Bool = false;
	var isTextFieldFocused:Bool = false;
	var soundKeysDisabled:Bool = false;
	var isSyncingUI:Bool = false;
	var playAnimOnOffset:Bool = false;
	var showAxisGizmo:Bool = true;
	var showCameraPointer:Bool = true;
	var showSilhouettes:Bool = true;

	var draggingOffset = FlxPoint.get();
	var dragStartOffset = FlxPoint.get();
	var dragStartCharPos = FlxPoint.get();
	var dragStartCamPos = FlxPoint.get();
	var dragStartAnim:String = '';
	var _mouseWorld = FlxPoint.get();
	var _charRect = FlxRect.get();
	var clipboard = FlxPoint.get();
	var hasClipboard:Bool = false;
	var goToPlayState:Bool = false;
<<<<<<< HEAD

=======
	
	var _disableFocusLater:Bool = false;
	
>>>>>>> upstream/dev
	public function new(?char:String, goToPlayState:Bool = false)
	{
		super();
		if (char != null) characterId = char;
		this.goToPlayState = goToPlayState;
	}

	override function create()
	{
		super.create();

		FlxG.cameras.reset();
		FlxG.cameras.add(camHUD = new FunkinCamera(), false);
		camHUD.bgColor = 0x0;
		FlxG.mouse.visible = true;
		root.cameras = [camHUD];

		buildBG();
		buildAxisGizmo();
		buildSilhouettes();

		charLayer = new FlxContainer();
		add(charLayer);

		characterBounds = new DebugBounds(null);
		characterBounds.visible = false;
		characterBounds.color = FlxColor.RED;
		add(characterBounds);

		healthIcon = new HealthIcon();
		healthIcon.visible = false;
		add(healthIcon);

		cameraPointer = new FlxSprite().loadGraphic(FlxGraphic.fromClass(Crosshair));
		cameraPointer.antialiasing = false;
		cameraPointer.setGraphicSize(40, 40);
		cameraPointer.updateHitbox();
		add(cameraPointer);

		pointerBounds = new DebugBounds(cameraPointer);
		pointerBounds.alpha = 0;
		add(pointerBounds);

		buildTopBar();
		buildPropsPanel();
		buildAnimsPanel();
		buildDragBar();
		layoutUI();

		spawnCharacter();
		refreshCharDropDown();
		focusOnCharacter(true);
	}

	function buildBG()
	{
<<<<<<< HEAD
=======
		// i want this to only show up on unsaved changes but i think id ahve to do a bit of refactoring for that to work nice
		ToolKitUtils.openPrompt('Are you sure you want to exit? There may be unsaved changes.', 'Exiting Menu', 'yesno', (button) -> {
			if (button.toString().contains('yes') || button.toString().contains('apply'))
			{
				if (goToPlayState)
				{
					FlxG.switchState(PlayState.new);
				}
				else
				{
					FlxG.switchState(funkin.states.editors.MasterEditorMenu.new);
					FunkinSound.playMusic(Paths.music('freakyMenu'));
				}
				FlxG.mouse.visible = false;
			}
		});
	}
	
	public function buildUI()
	{
		root.cameras = [camHUD]; // this tells every single component to use this camera
		
		uiElements = new CharEditorUI();
		add(uiElements);
		
		uiElements.characterDialogBox.bindDialogToView(); // so u cant push it off screen
		
		uiElements.toolBar.exitMenuButton.onClick = (ui) -> {
			exitState();
		}
		
		uiElements.toolBar.redoButton.onClick = (ui) -> {
			triggerClipboardAction(false);
		}
		uiElements.toolBar.undoButton.onClick = (ui) -> {
			triggerClipboardAction(true);
		}
		
		uiElements.toolBar.toggleCharBounds.onClick = (ui) -> {
			characterBounds.visible = !characterBounds.visible;
			characterBounds.target = character;
		}
		
		uiElements.toolBar.helpButton.onClick = (ui) -> {
			uiElements.legendWindow?.destroy();
			uiElements.spawnLegend();
		}
		
		uiElements.toolBar.findComponent('stageBGCheckbox', CheckBox).onChange = (ui) -> {
			bgLayer.visible = ui.value.toBool();
			
			if (bgLayer.visible)
			{
				uiElements.toolBar.gridBGCheckbox.value = false;
				grid.visible = false;
			}
		}
		
		uiElements.toolBar.showSilhouettes.onChange = (ui) -> {
			silhouettes.visible = ui.value.toBool();
		}
		
		uiElements.toolBar.gridBGCheckbox.onChange = (ui) -> {
			final val = ui.value.toBool();
			if (val)
			{
				uiElements.toolBar.stageBGCheckbox.value = false;
				bgLayer.visible = false;
			}
			
			grid.visible = val;
		}
		
		uiElements.toolBar.bgView.findComponent('bgColour', ColorPickerPopup).onChange = (ui) -> {
			final newColour = FlxColor.fromString(ui.value.toString());
			if (FlxG.camera.bgColor != newColour)
			{
				uiElements.toolBar.findComponent('stageBGCheckbox', CheckBox).value = false;
				uiElements.toolBar.gridBGCheckbox.value = false;
			}
			
			FlxG.camera.bgColor = newColour;
		}
		
		uiElements.toolBar.refreshCharButton.onClick = (ui) -> {
			refreshCharDropDown();
			spawnCharacter(true);
		}
		
		uiElements.toolBar.isPlayerCheckBox.onChange = (ui) -> {
			character.isPlayer = ui.value.toBool();
			character.flipX = (character.originalFlipX != character.isPlayer);
			
			positionCharacter();
		}
		
		uiElements.toolBar.isPlayerCheckBox.onClick = (ui) -> {
			addUndoAction(CHANGED_CHECKBOX, uiElements.toolBar.isPlayerCheckBox, !uiElements.toolBar.isPlayerCheckBox.value);
		}
		
		// opened the dropdown
		uiElements.toolBar.characterDropdown.onClick = (ui) -> {
			refreshCharDropDown();
		}
		
		// we selected a new char
		uiElements.toolBar.characterDropdown.onChange = (ui) -> {
			if (ui.data.isDropDownItem())
			{
				characterId = ui.data.id;
				characterPath = CharacterParser.findCharacterPath(ui.data.id);
				
				spawnCharacter();
				
				resetActions();
			}
		}
		
		uiElements.toolBar.saveCharacterButton.onClick = (ui) -> {
			saveCharToFile();
		}
		
		uiElements.animationList.onClick = (ui) -> {
			if (uiElements.animationList.animationList.selectedItem != null)
			{
				final anim = uiElements.animationList.animationList.selectedItem.id;
				if (character.hasAnim(anim))
				{
					character.playAnim(anim);
				}
				else
				{
					FlxG.sound.play(Paths.sound('ui/error'));
				}
			}
			_disableFocusLater = true;
		}
		
		uiElements.toolBar.loadTemplateButton.onClick = (ui) -> {
			if (character == null)
			{
				character = new Character(0, 0, 'dad');
				charLayer.add(character);
			}
			
			character.loadFile(templateCharacterFile);
			
			positionCharacter();
			
			character.debugMode = true;
			
			character.recalculateDanceIdle();
			character.dance();
			
			characterId = 'dad';
			
			updateAnimList();
			updateDialogBox();
			resetActions();
		}
		
		// GHOST SETTINGS
		var slider = uiElements.toolBar.ghostSettings.findComponent('ghostAlphaSlider', Slider);
		if (slider != null)
		{
			slider.onChange = (ui) -> {
				if (characterGhost != null)
				{
					characterGhost.alpha = ui.value.toFloat();
				}
			}
			
			slider.onDragStart = (ui) -> {
				addUndoAction(MOVED_SLIDER, slider, slider.value);
			}
		}
		
		var killGhostButton = uiElements.toolBar.ghostSettings.findComponent('killGhost', Button);
		if (killGhostButton != null)
		{
			killGhostButton.onClick = (ui) -> {
				killGhostButton.disabled = true;
				characterGhost = FlxDestroyUtil.destroy(characterGhost);
			}
		}
		
		var ghostEnabledButton = uiElements.toolBar.ghostSettings.findComponent('enableGhost', Button);
		if (ghostEnabledButton != null)
		{
			ghostEnabledButton.onClick = (ui) -> {
				if (killGhostButton != null) killGhostButton.disabled = false;
				spawnGhost();
			}
		}
		
		var ghostBlend = uiElements.toolBar.ghostSettings.findComponent('ghostBlend', CheckBox);
		if (ghostBlend != null)
		{
			ghostBlend.onChange = (ui) -> {
				if (characterGhost != null)
				{
					final offset = ui.value.toBool() ? 125 : 0;
					
					characterGhost.colorTransform.redOffset = offset;
					characterGhost.colorTransform.greenOffset = offset;
					characterGhost.colorTransform.blueOffset = offset;
				}
			}
			
			ghostBlend.onClick = (ui) -> {
				addUndoAction(CHANGED_CHECKBOX, ghostBlend, !ghostBlend.value);
			}
		}
		
		uiElements.toolBar.ghostInFront.onClick = (ui) -> {
			updateGhostLayering();
			addUndoAction(CHANGED_CHECKBOX, uiElements.toolBar.ghostInFront, !uiElements.toolBar.ghostInFront.value);
		}
		
		// dialogebox stuff
		
		uiElements.characterDialogBox.danceEveryStepper.onChange = (ui) -> {
			character.danceEveryNumBeats = ui.value.toInt();
		}
		
		uiElements.characterDialogBox.flipXCheckbox.onChange = (ui) -> {
			if (character.originalFlipX == ui.value.toBool()) return;
			character.originalFlipX = !character.originalFlipX;
			character.flipX = (character.originalFlipX != character.isPlayer);
		}
		
		uiElements.characterDialogBox.vSliceSusCheckbox.onChange = (ui) -> {
			character.vSliceSustains = ui.value.toBool();
		}
		
		uiElements.characterDialogBox.ghostEnabledCheckbox.onChange = (ui) -> {
			character.ghostsEnabled = ui.value.toBool();
		}
		
		uiElements.characterDialogBox.antialiasingCheckbox.onChange = (ui) -> {
			character.noAntialiasing = !ui.value.toBool();
			character.antialiasing = !character.noAntialiasing;
		}
		
		uiElements.characterDialogBox.scaledOffsetsCheckbox.onChange = (ui) -> {
			character.scalableOffsets = ui.value.toBool();
		}
		
		for (i in [uiElements.characterDialogBox.flipXCheckbox, uiElements.characterDialogBox.vSliceSusCheckbox, uiElements.characterDialogBox.ghostEnabledCheckbox, uiElements.characterDialogBox.antialiasingCheckbox, uiElements.characterDialogBox.scaledOffsetsCheckbox, uiElements.characterDialogBox.flipXAnimCheckbox, uiElements.characterDialogBox.flipYAnimCheckbox, uiElements.characterDialogBox.animationLoopCheckbox])
		{
			i.onClick = (ui) -> {
				addUndoAction(CHANGED_CHECKBOX, i, !i.value);
			}
		}
		
		uiElements.characterDialogBox.scaleStepper.onChange = (ui) -> {
			final newScale = ui.value.toFloat();
			character.scale.set(newScale, newScale);
			character.updateHitbox();
			character.jsonScale = newScale;
		}
		
		uiElements.characterDialogBox.singLengthStepper.onChange = (ui) -> {
			character.singDuration = ui.value.toFloat();
		}
		
		uiElements.characterDialogBox.characterXStepper.onChange = (ui) -> {
			character.positionArray[0] = ui.value.toFloat();
			positionCharacter();
		}
		
		uiElements.characterDialogBox.characterYStepper.onChange = (ui) -> {
			character.positionArray[1] = ui.value.toFloat();
			positionCharacter();
		}
		
		uiElements.characterDialogBox.characterCamXStepper.onChange = (ui) -> {
			character.cameraPosition[0] = ui.value.toFloat();
		}
		
		uiElements.characterDialogBox.characterCamYStepper.onChange = (ui) -> {
			character.cameraPosition[1] = ui.value.toFloat();
		}
		
		uiElements.characterDialogBox.healthColourPicker.onChange = (ui) -> {
			final colour = FlxColor.fromString(ui.value.toString());
			character.healthColour = colour;
			
			var bgColour = FlxColor.interpolate(0xFF3D3F41, colour, 0.1);
			
			uiElements.characterDialogBox.iconDisplay.backgroundColor = cast bgColour;
		}
		
		uiElements.characterDialogBox.clearGameoverOptions.onClick = (ui) -> {
			uiElements.characterDialogBox.gameoverCharTextField.value = '';
			uiElements.characterDialogBox.gameoverConfirmDeathSoundTextField.value = '';
			uiElements.characterDialogBox.gameoverLoopDeathSoundTextField.value = '';
			uiElements.characterDialogBox.gameoverInitialDeathSoundTextField.value = '';
			@:privateAccess
			{
				uiElements.characterDialogBox.gameoverInitialDeathSoundTextField.focus = false;
				uiElements.characterDialogBox.gameoverConfirmDeathSoundTextField.focus = false;
				uiElements.characterDialogBox.gameoverLoopDeathSoundTextField.focus = false;
				uiElements.characterDialogBox.gameoverInitialDeathSoundTextField.focus = false;
			}
		}
		
		uiElements.characterDialogBox.gameoverCharTextField.onChange = (ui) -> {
			var val:String = uiElements.characterDialogBox.gameoverCharTextField.value;
			
			character.gameoverCharacter = val.trim().length == 0 ? null : val.trim();
		}
		
		uiElements.characterDialogBox.gameoverConfirmDeathSoundTextField.onChange = (ui) -> {
			var val:String = uiElements.characterDialogBox.gameoverConfirmDeathSoundTextField.value;
			
			character.gameoverConfirmDeathSound = val.trim().length == 0 ? null : val.trim();
		}
		
		uiElements.characterDialogBox.gameoverInitialDeathSoundTextField.onChange = (ui) -> {
			var val:String = uiElements.characterDialogBox.gameoverInitialDeathSoundTextField.value;
			
			character.gameoverInitialDeathSound = val.trim().length == 0 ? null : val.trim();
		}
		
		uiElements.characterDialogBox.gameoverLoopDeathSoundTextField.onChange = (ui) -> {
			var val:String = uiElements.characterDialogBox.gameoverLoopDeathSoundTextField.value;
			
			character.gameoverLoopDeathSound = val.trim().length == 0 ? null : val.trim();
		}
		
		uiElements.characterDialogBox.healthIconTextField.onChange = (ui) -> {
			character.healthIcon = uiElements.characterDialogBox.healthIconTextField.value;
			updateHealthIcon();
		}
		
		uiElements.characterDialogBox.getIconColourButton.onClick = (ui) -> {
			final newColour = CoolUtil.dominantColor(healthIcon);
			uiElements.characterDialogBox.healthColourPicker.value = newColour;
			character.healthColour = newColour;
		}
		
		uiElements.characterDialogBox.reloadCharacterImageButton.onClick = (ui) -> {
			reloadCharacter();
		}
		
		uiElements.characterDialogBox.removeAnimationButton.onClick = (ui) -> {
			if (uiElements.characterDialogBox.animationsDropdown.selectedItem == null
				|| !uiElements.characterDialogBox.animationsDropdown.selectedItem.isDropDownItem()) return;
				
			final anim = uiElements.characterDialogBox.animationsDropdown.selectedItem.id;
			
			var destroyedAllAnims:Bool = false;
			
			if (character.hasAnim(anim))
			{
				// jank but removeAnim would crash //im just gonna leave this as is
				@:privateAccess
				if (Lambda.count(character.animation._animations) == 1)
				{
					character.animation.destroyAnimations();
					destroyedAllAnims = true;
				}
				else
				{
					character.removeAnim(anim);
				}
			}
			
			var previousIndex = -1;
			for (k => i in character.animations)
			{
				if (i.anim == anim)
				{
					character.animations.remove(i);
					character.animOffsets.remove(i.anim);
					previousIndex = k;
					FlxG.sound.play(Paths.sound('ui/success'));
					
					ToolKitUtils.makeNotification('Animation Removal', 'Animation "$anim" successfully removed', Success);
					
					break;
				}
			}
			
			if (previousIndex != -1 && character.animations.length != 0)
			{
				final index = FlxMath.wrap(previousIndex, 0, character.animations.length - 1);
				character.playAnim(character.animations[index].anim);
				uiElements.animationList.animationList.selectItemBy((item) -> return item.id == character.getAnimName());
				uiElements.characterDialogBox.animationsDropdown.selectItemBy((item) -> return item.id == character.getAnimName());
			}
			
			if (destroyedAllAnims)
			{
				fillAnimationFields();
			}
			
			updateAnimList();
		}
		
		uiElements.characterDialogBox.addAnimationButton.onClick = (ui) -> {
			//
			final animName = uiElements.characterDialogBox.animationNameTextField.value;
			final prefix = uiElements.characterDialogBox.animationPrefixTextField.value;
			final indicesTxt = uiElements.characterDialogBox.animationIndicesTextField.getTextInput().text.trim().split(',');
			final flipX = uiElements.characterDialogBox.flipXAnimCheckbox.value;
			final flipY = uiElements.characterDialogBox.flipYAnimCheckbox.value;
			
			final indices:Array<Int> = [];
			
			if (indicesTxt.length > 1)
			{
				for (i in 0...indicesTxt.length)
				{
					var index:Int = Std.parseInt(indicesTxt[i]);
					if (indicesTxt[i] != null && indicesTxt[i] != '' && !Math.isNaN(index) && index > -1)
					{
						indices.push(index);
					}
				}
			}
			
			var hadAnim = false;
			var previousOffsets:Array<Int> = [0, 0];
			
			for (anim in character.animations)
			{
				if (anim.anim == animName)
				{
					previousOffsets = anim.offsets;
					if (character.hasAnim(animName))
					{
						@:privateAccess
						{
							character.removeAnim(animName);
							character.animation._curAnim = null; // ok
						}
						hadAnim = true;
					}
					character.animations.remove(anim);
					break;
				}
			}
			
			final newAnim:AnimationInfo =
				{
					anim: animName,
					name: prefix,
					fps: Math.round(uiElements.characterDialogBox.animationFramerateStepper.value),
					loop: uiElements.characterDialogBox.animationLoopCheckbox.selected,
					indices: indices,
					offsets: previousOffsets,
					flipX: flipX,
					flipY: flipY
				};
				
			addAnim(newAnim.anim, newAnim.name, newAnim.fps, newAnim.loop, newAnim.indices, newAnim.flipX, newAnim.flipY);
			character.animations.push(newAnim);
			character.addOffset(newAnim.anim, newAnim.offsets[0], newAnim.offsets[1]);
			
			if (character.hasAnim(animName))
			{
				FlxG.sound.play(Paths.sound('ui/success'));
				
				character.playAnim(animName, true);
				
				ToolKitUtils.makeNotification('Animation Addition', 'Successfully ' + (hadAnim ? 'updated' : 'added') + ' "$animName" to character.', Success);
			}
			else
			{
				FlxG.sound.play(Paths.sound('ui/warn'));
				ToolKitUtils.makeNotification('Animation Addition', 'Could not add "$animName" to character.', Warning);
			}
			
			updateAnimList();
			
			uiElements.characterDialogBox.animationsDropdown.selectItemBy((item) -> return item.id == animName);
			uiElements.animationList.animationList.selectItemBy((item) -> return item.id == animName);
		}
		
		uiElements.characterDialogBox.animationsDropdown.onChange = (ui) -> {
			if (ui.data.isDropDownItem()) fillAnimationFields(ui.data.id);
		}
	}
	
	function triggerClipboardAction(isUndo:Bool = true)
	{
		if (undoActions.length == 0 && redoActions.length == 0) return;
		
		final arrayToUse = isUndo ? undoActions : redoActions;
		
		final action = arrayToUse.shift();
		
		if (action == null) return;
		
		var popupText = '';
		switch (action.type)
		{
			case DRAGGED:
				var obj = action.object.toFlxSprite();
				
				if (obj == pointerBounds.target)
				{
					if (isUndo) addRedoAction(action.type, obj, [for (i in character.cameraPosition) i]);
					else addUndoAction(action.type, obj, [for (i in character.cameraPosition) i]);
					
					character.cameraPosition[0] = action.value[0];
					character.cameraPosition[1] = action.value[1];
					
					uiElements.characterDialogBox.characterCamXStepper.value = character.cameraPosition[0];
					uiElements.characterDialogBox.characterCamYStepper.value = character.cameraPosition[1];
					
					popupText = 'Changed Camera Position to ${character.cameraPosition}';
				}
				else if (obj == character)
				{
					if (isUndo) addRedoAction(action.type, obj, [character.animOffset.x, character.animOffset.y]);
					else addUndoAction(action.type, obj, [character.animOffset.x, character.animOffset.y]);
					
					character.animOffset.x = action.value[0];
					character.animOffset.y = action.value[1];
					
					updateCurrentAnimOffsets();
					
					popupText = 'Changed Character offset to ${character.animOffset}';
				}
				
			case MOVED_SLIDER:
				if (isUndo) addRedoAction(action.type, action.object, action.object.toSlider().value);
				else addUndoAction(action.type, action.object, action.object.toSlider().value);
				
				action.object.toSlider().value = action.value;
				popupText = 'Changed (${action.object.toSlider().id}) to ${Math.round(action.value * 100)}%';
				
			case CHANGED_CHECKBOX:
				if (isUndo) addRedoAction(action.type, action.object, action.object.toCheckbox().value);
				else addUndoAction(action.type, action.object, action.object.toCheckbox().value);
				
				action.object.toCheckbox().value = action.value;
				popupText = 'Changed (${action.object.toCheckbox().id}) to ${action.value}';
				
			default:
		}
		
		uiElements.toolBar.undoButton.disabled = undoActions.length == 0;
		uiElements.toolBar.redoButton.disabled = redoActions.length == 0;
		
		FlxG.sound.play(Paths.sound('ui/openPopup'), 0.5);
		
		ToolKitUtils.makeNotification((isUndo ? 'Undo' : 'Redo') + ' Action', popupText, Info);
	}
	
	function resetActions()
	{
		while (undoActions.length > 0)
		{
			var undo = undoActions.pop();
			undo = null;
		}
		
		while (redoActions.length > 0)
		{
			var redo = redoActions.pop();
			redo = null;
		}
		
		uiElements.toolBar.undoButton.disabled = true;
		uiElements.toolBar.redoButton.disabled = true;
	}
	
	function addUndoAction(type:UndoType, object:UndoData, value:Dynamic)
	{
		undoActions.unshift({value: value, object: object, type: type});
		
		uiElements.toolBar.undoButton.disabled = false;
		
		while (undoActions.length > MAX_REMEMBERED_ACTIONS)
		{
			var undo = undoActions.pop();
			undo = null;
		}
	}
	
	function addRedoAction(type:UndoType, object:UndoData, value:Dynamic) // THIS MAY BE WEIRD>?
	{
		redoActions.unshift({value: value, object: object, type: type});
		
		uiElements.toolBar.redoButton.disabled = false;
		
		while (redoActions.length > MAX_REMEMBERED_ACTIONS)
		{
			var undo = redoActions.pop();
			undo = null;
		}
	}
	
	function updateHealthIcon()
	{
		if (character == null) return;
		
		healthIcon.changeIcon(character.healthIcon);
		uiElements.setHealthIcon(healthIcon.frame);
	}
	
	public function buildBG()
	{
		if (bgLayer != null) return;
		
>>>>>>> upstream/dev
		grid = new FlxBackdrop(FlxGridOverlay.create(100, 100, 200, 200).graphic);
		grid.visible = false;
		add(grid);

		bgLayer = new FlxContainer();
		add(bgLayer);

		bgLayer.add(new BGSprite('stageback', -600, -200, 0.9, 0.9));

		var stageFront = new BGSprite('stagefront', -650, 600, 0.9, 0.9);
		stageFront.setGraphicSize(Std.int(stageFront.width * 1.1));
		stageFront.updateHitbox();
		bgLayer.add(stageFront);
	}

	function buildAxisGizmo()
	{
		axisLayer = new FlxContainer();
		axisLayer.add(new FlxSprite(-2500, -1).makeGraphic(5000, 2, 0x70FF4A4A));
		axisLayer.add(new FlxSprite(-1, -2500).makeGraphic(2, 5000, 0x704AFF6A));
		axisLayer.visible = showAxisGizmo;
		add(axisLayer);
	}

	function buildSilhouettes()
	{
		silhouettes = new FlxContainer();
		add(silhouettes);
		for (entry in [
			{id: 'gf', pos: gfPos, player: false, alpha: 0.14},
			{id: 'dad', pos: dadPos, player: false, alpha: 0.2},
			{id: 'bf', pos: bfPos, player: true, alpha: 0.2}
		])
		{
			try
			{
<<<<<<< HEAD
				var c = new Character(entry.pos.x, entry.pos.y, entry.id, entry.player);
				c.active = false;
				c.x += c.positionArray[0];
				c.y += c.positionArray[1];
				c.color = 0xFF000000;
				c.alpha = entry.alpha;
				silhouettes.add(c);
			}
			catch (_:Dynamic) {}
		}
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
		var sp = new Box();
		sp.percentWidth = 100;
		return sp;
	}

	inline function mkDivider():Box
	{
		var sep = new Box();
		sep.percentWidth = 100;
		sep.height = 1;
		sep.styleString = "background-color: #45484E; margin-top: 2px; margin-bottom: 2px;";
		return sep;
	}

	inline function mkLabel(txt:String, size:Int = 11, col:String = "#CFD3DA"):Label
	{
		var l = new Label();
		l.text = txt;
		l.styleString = 'color: $col; font-size: ${size}px;';
		return l;
	}

	inline function mkBtn(txt:String, w:Float, h:Float, style:String, fn:Void->Void):Button
	{
		var b = new Button();
		b.text = txt;
		if (w > 0) b.width = w;
		if (h > 0) b.height = h;
		b.styleString = style;
		b.onClick = (_) -> fn();
		return b;
	}

	inline function mkRow(gap:Int = 6):HBox
	{
		var r = new HBox();
		r.styleString = 'spacing: ${gap};';
		return r;
	}

	inline function mkCol(gap:Int = 4):VBox
	{
		var c = new VBox();
		c.styleString = 'spacing: ${gap};';
		return c;
	}

	inline function mkStep(val:Float, step:Float, w:Float, ?min:Float, ?max:Float, ?fn:Float->Void, ?precision:Int):NumberStepper
	{
		var s = new NumberStepper();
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
		var tf = new TextField();
		tf.width = w;
		tf.height = 24;
		tf.text = val;
		tf.placeholder = placeholder;
		return tf;
	}

	inline function mkCheck(txt:String, val:Bool, ?fn:Bool->Void):CheckBox
	{
		var cb = new CheckBox();
		cb.text = txt;
		cb.selected = val;
		cb.styleString = "color: #E4E6EB; font-size: 12px;";
		if (fn != null) cb.onChange = (_) -> if (!isSyncingUI) fn(cb.selected);
		return cb;
	}

	inline function mkDrop(w:Float, items:Array<String>, fn:String->Void):DropDown
	{
		var dd = new DropDown();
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

	inline function parseColor(v:Dynamic):Null<FlxColor>
		return v != null ? FlxColor.fromString(Std.string(v)) : null;

	inline function trimOrNull(s:String):Null<String>
	{
		final t = s.trim();
		return t.length > 0 ? t : null;
	}

	inline function chkLbl(on:Bool, txt:String):String
		return '${on ? "[x]" : "[ ]"} $txt';

	inline function syncFlip()
		if (character != null) character.flipX = character.originalFlipX != character.isPlayer;

	inline function notifyDone(title:String, msg:String)
	{
		FlxG.sound.play(Paths.sound('ui/success'));
		ToolKitUtils.makeNotification(title, msg, Success);
	}

	inline function markSaved()
	{
		savedUndoIndex = undoStack.length;
		nonUndoDirty = false;
	}

	function setSoundKeys(enabled:Bool)
	{
		FlxG.sound.muteKeys = enabled ? ClientPrefs.muteKeys : [];
		FlxG.sound.volumeDownKeys = enabled ? ClientPrefs.volumeDownKeys : [];
		FlxG.sound.volumeUpKeys = enabled ? ClientPrefs.volumeUpKeys : [];
	}

	function editCharVec(axis:Int, v:Float, isCam:Bool)
	{
		if (character == null) return;
		final arr = isCam ? character.cameraPosition : character.positionArray;
		if (arr[axis] == v) return;
		final old = FlxPoint.get(arr[0], arr[1]);
		arr[axis] = v;
		if (!isCam) positionCharacter();
		final next = FlxPoint.get(arr[0], arr[1]);
		pushUndo(isCam ? CCharEditCamPosition(old, next) : CCharEditPosition(old, next));
	}

	function mkVecRow(title:String, isCam:Bool):{col:VBox, x:NumberStepper, y:NumberStepper}
	{
		var col = mkCol(2);
		col.addComponent(mkLabel(title));
		var row = mkRow(4);
		var sx = mkStep(0, 1, 86, null, null, (v) -> editCharVec(0, v, isCam));
		var sy = mkStep(0, 1, 86, null, null, (v) -> editCharVec(1, v, isCam));
		var comma = mkLabel(',', 13);
		comma.verticalAlign = "center";
		addAll(row, [sx, comma, sy]);
		col.addComponent(row);
		return {col: col, x: sx, y: sy};
	}

	function buildTopBar()
	{
		topBar = new HBox();
		topBar.height = TOP_BAR_H;
		topBar.styleString = '$COL_BAR padding-left: ${FPS_SAFE_X}px; padding-right: 8px; spacing: 4;';

		function addMenu(label:String, items:Void->Array<MenuEntry>)
		{
			var btn:Button = null;
			btn = mkBtn(label, 0, 26, COL_BTN_FLAT, () -> openDropdownMenu(btn, items()));
			topBar.addComponent(btn);
		}

		addMenu('File', () -> [
			{label: 'New Template', action: loadTemplate},
			{divider: true, label: ''},
			{label: 'Save  (Ctrl+S)', action: () -> saveJson(false)},
			{label: 'Save As...  (Ctrl+Shift+S)', action: saveJsonAs},
			{label: 'Export Codename XML  (Ctrl+Alt+S)', action: exportCodenameXML},
			{divider: true, label: ''},
			{label: 'Exit  (Esc)', action: exitState}
		]);
		addMenu('Edit', () -> [
			{label: 'Copy Offset  (Ctrl+C)', action: copyOffset},
			{label: 'Paste Offset  (Ctrl+V)', action: pasteOffset},
			{divider: true, label: ''},
			{label: 'Undo  (Ctrl+Z)', action: undo},
			{label: 'Redo  (Ctrl+Y)', action: redo},
			{divider: true, label: ''},
			{label: 'Auto-Detect Missing  (Ctrl+D)', action: () -> autoDetectAnimations(false, true)},
			{label: 'Rebuild All Anims  (Ctrl+Shift+D)', action: () -> autoDetectAnimations(true, true)},
			{divider: true, label: ''},
			{label: 'Edit Character Info...', action: openInfoModal},
			{label: 'Edit Sprite / Atlas...', action: () -> openSpriteModal(false)},
			{label: 'Import PNG as Sprite...', action: () -> openSpriteModal(true)}
		]);
		addMenu('Offsets', () -> [
			{label: 'Move Left  (1px)', action: () -> changeOffset(-1, 0)},
			{label: 'Move Up  (1px)', action: () -> changeOffset(0, -1)},
			{label: 'Move Down  (1px)', action: () -> changeOffset(0, 1)},
			{label: 'Move Right  (1px)', action: () -> changeOffset(1, 0)},
			{divider: true, label: ''},
			{label: 'Move Extra Left  (5px)', action: () -> changeOffset(-5, 0)},
			{label: 'Move Extra Up  (5px)', action: () -> changeOffset(0, -5)},
			{label: 'Move Extra Down  (5px)', action: () -> changeOffset(0, 5)},
			{label: 'Move Extra Right  (5px)', action: () -> changeOffset(5, 0)},
			{divider: true, label: ''},
			{label: 'Clear All Offsets  (Ctrl+R)', action: clearAllOffsets}
		]);
		addMenu('View', () -> [
			{label: chkLbl(characterBounds.visible, 'Character Hitbox  (B)'), action: () -> { characterBounds.visible = !characterBounds.visible; characterBounds.target = character; }},
			{label: chkLbl(showCameraPointer, 'Camera Crosshair  (N)'), action: () -> { showCameraPointer = !showCameraPointer; cameraPointer.visible = showCameraPointer; }},
			{label: chkLbl(showAxisGizmo, 'Axis Gizmo  (V)'), action: () -> { showAxisGizmo = !showAxisGizmo; axisLayer.visible = showAxisGizmo; }},
			{label: chkLbl(showSilhouettes, 'Position Guides'), action: () -> { showSilhouettes = !showSilhouettes; silhouettes.visible = showSilhouettes; }},
			{divider: true, label: ''},
			{label: 'Focus Character  (F)', action: () -> focusOnCharacter(false)},
			{label: 'Zoom In  (Ctrl++)', action: () -> stepZoom(0.25)},
			{label: 'Zoom Out  (Ctrl+-)', action: () -> stepZoom(-0.25)},
			{label: 'Reset Zoom  (Ctrl+0)', action: resetZoom},
			{divider: true, label: ''},
			{label: 'BG Color & Ghost Settings...', action: openViewModal}
		]);
		addMenu('Animation', () -> [
			{label: 'Play Current  (Space)', action: () -> characterFakeAnim.length > 0 ? playAnimation(characterFakeAnim, true) : dance()},
			{label: 'Pause  (P)', action: () -> if (character != null && !character.isAnimNull()) character.pauseAnim()},
			{label: 'Prev Anim  (W)', action: () -> cycleAnimation(-1)},
			{label: 'Next Anim  (S)', action: () -> cycleAnimation(1)},
			{divider: true, label: ''},
			{label: chkLbl(playAnimOnOffset, 'Play On Offset  (O)'), action: () -> playAnimOnOffset = !playAnimOnOffset},
			{label: 'Toggle Ghost  (G)', action: () -> toggleGhost(characterFakeAnim)},
			{label: 'Clear Ghosts  (Shift+G)', action: clearGhosts}
		]);

		animHeaderLabel = mkLabel('""', 13, "#FFFFFF");
		charDropDown = mkDrop(165, [], (id) -> {
			if (id == characterId) return;
			characterId = id;
			spawnCharacter();
			focusOnCharacter(false);
		});
		charDropDown.onClick = (_) -> refreshCharDropDown();

		addAll(topBar, [
			mkLabel('>', 13, "#90959E"),
			animHeaderLabel,
			mkSpacer(),
			charDropDown,
			mkBtn('R', 26, 24, COL_BTN_MUTED, () -> { refreshCharDropDown(); spawnCharacter(true); }),
			mkBtn('Save', 58, 24, COL_BTN_GREEN, () -> saveJson(false))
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

	function openDropdownMenu(anchor:Component, items:Array<MenuEntry>)
	{
		if (openMenu != null)
		{
			final wasSame = openMenu.id == 'menu_${anchor.text}';
			closeMenu();
			if (wasSame) return;
		}

		var m = new VBox();
		m.id = 'menu_${anchor.text}';
		m.width = 250;
		m.styleString = '$COL_POPUP padding: 4px; spacing: 2;';

		for (item in items)
		{
			if (item.divider == true) m.addComponent(mkDivider());
			else m.addComponent(mkBtn(item.label, 240, 24, '$COL_BTN_FLAT text-align: left; padding-left: 8px; font-size: 12px;', () -> {
				closeMenu();
				if (item.action != null) item.action();
			}));
		}

		place(m, Math.min(anchor.screenLeft, FlxG.width - m.width - 8), TOP_BAR_H + 2);
		m.cameras = [camHUD];
		root.addComponent(m);
		openMenu = m;
	}

	function buildPropsPanel()
	{
		propsPanel = new VBox();
		propsPanel.width = PANEL_W;
		propsPanel.styleString = '$COL_PANEL padding: 10px; spacing: 8;';

		var posVec = mkVecRow('Position (X, Y)', false);
		propX = posVec.x;
		propY = posVec.y;

		var scaleCol = mkCol(2);
		propScale = mkStep(1, 0.05, 86, 0.05, 10, (v) -> {
			if (character == null || Math.abs(character.jsonScale - v) < 0.0001) return;
			final old = character.jsonScale;
			character.jsonScale = v;
			character.scale.set(v, v);
			character.updateHitbox();
			pushUndo(CCharEditScale(old, v));
		}, 2);
		addAll(scaleCol, [mkLabel('Scale'), propScale]);

		var btnCol = mkCol(4);
		btnCol.verticalAlign = "bottom";
		addAll(btnCol, [
			mkBtn('Edit Info', 120, 22, COL_BTN_MUTED, openInfoModal),
			mkBtn('Edit Sprite', 120, 22, COL_BTN_MUTED, () -> openSpriteModal(false))
		]);

		var r1 = mkRow(8);
		addAll(r1, [posVec.col, scaleCol, btnCol]);

		var camVec = mkVecRow('Camera Position (X, Y)', true);
		propCamX = camVec.x;
		propCamY = camVec.y;

		var chkCol = mkCol(4);
		chkCol.verticalAlign = "bottom";
		propFlipX = mkCheck('Flipped?', false, (v) -> {
			if (character == null || character.originalFlipX == v) return;
			character.originalFlipX = v;
			syncFlip();
			pushUndo(CCharEditFlipped(v));
		});
		propAA = mkCheck('Antialiased?', true, (v) -> {
			if (character == null || character.antialiasing == v) return;
			character.noAntialiasing = !v;
			character.antialiasing = v;
			for (g in ghostSprites) g.antialiasing = v;
			pushUndo(CCharEditAntialiasing(v));
		});
		addAll(chkCol, [propFlipX, propAA]);

		var r2 = mkRow(8);
		addAll(r2, [camVec.col, chkCol]);

		var testCol = mkCol(2);
		propTestAs = mkDrop(200, ['BOYFRIEND', 'DAD'], (val) -> {
			if (character == null) return;
			final nextPlayer = val == 'BOYFRIEND';
			if (character.isPlayer == nextPlayer) return;
			character.isPlayer = nextPlayer;
			syncFlip();
			positionCharacter();
			pushUndo(CCharEditIsPlayer(nextPlayer));
		});
		addAll(testCol, [mkLabel('Test Character As...'), propTestAs]);

		var bgCol = mkCol(2);
		propBgMode = mkDrop(200, ['Stage', 'Grid', 'Solid'], applyBgMode);
		addAll(bgCol, [mkLabel('Background'), propBgMode]);

		var r3 = mkRow(12);
		addAll(r3, [testCol, bgCol]);

		addAll(propsPanel, [r1, r2, r3]);
		propsPanel.cameras = [camHUD];
		root.addComponent(propsPanel);
	}

	function buildAnimsPanel()
	{
		animsPanel = new VBox();
		animsPanel.width = PANEL_W;
		animsPanel.styleString = '$COL_PANEL padding: 8px; spacing: 6;';

		animScroll = new ScrollView();
		animScroll.percentWidth = 100;
		animScroll.percentHeight = 100;
		animScroll.percentContentWidth = 100;
		animScroll.styleString = "background-opacity: 0.0; border: 0px solid #000000;";

		animListBox = new VBox();
		animListBox.percentWidth = 100;
		animListBox.styleString = "spacing: 6; padding-right: 4px;";
		animScroll.addComponent(animListBox);

		var footer = mkRow(6);
		footer.percentWidth = 100;
		addAll(footer, [
			mkBtn('+', 344, 28, '$COL_BTN_GREEN font-size: 16px;', addNewEmptyAnim),
			mkBtn('Auto', 66, 28, COL_BTN_MUTED, () -> autoDetectAnimations(false, true))
		]);

		addAll(animsPanel, [animScroll, footer]);
		animsPanel.cameras = [camHUD];
		root.addComponent(animsPanel);
	}

	function buildDragBar()
	{
		dragBar = new VBox();
		dragBar.width = 236;
		dragBar.styleString = "spacing: 4;";

		var row = mkRow(4);
		dragPosBtn = mkBtn('POS', 76, 24, COL_BTN_ORANGE, () -> setDragMode(POSITION));
		dragOffBtn = mkBtn('OFFSET', 76, 24, COL_BTN_CYAN, () -> setDragMode(OFFSET));
		dragNoneBtn = mkBtn('NONE', 76, 24, COL_BTN_RED, () -> setDragMode(NONE));
		addAll(row, [dragPosBtn, dragOffBtn, dragNoneBtn]);

		var labelBox = new Box();
		labelBox.width = 236;
		labelBox.height = 26;
		labelBox.styleString = '$COL_PANEL padding-left: 8px;';
		dragModeLabel = mkLabel('', 12, '#FFFFFF');
		dragModeLabel.verticalAlign = "center";
		labelBox.addComponent(dragModeLabel);

		addAll(dragBar, [row, labelBox]);
		dragBar.cameras = [camHUD];
		root.addComponent(dragBar);
		refreshDragModeUI();
	}

	function layoutUI()
	{
		final animTop = TOP_BAR_H + 200;
		final panelX = FlxG.width - PANEL_W - 12;

		root.left = root.top = 0;
		root.width = FlxG.width;
		root.height = FlxG.height;

		topBar.width = FlxG.width;
		place(topBar, 0, 0);
		place(propsPanel, panelX, TOP_BAR_H + 10);
		place(animsPanel, panelX, animTop);
		animsPanel.height = Math.max(180, FlxG.height - animTop - 22);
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
		layoutUI();
	}

	function refreshDragModeUI()
	{
		final name = switch (dragMode) { case POSITION: 'POSITION'; case OFFSET: 'OFFSET'; case NONE: 'NONE'; };
		dragModeLabel.text = 'Drag Mode: $name [M]';
		dragPosBtn.opacity = dragMode == POSITION ? 1.0 : 0.42;
		dragOffBtn.opacity = dragMode == OFFSET ? 1.0 : 0.42;
		dragNoneBtn.opacity = dragMode == NONE ? 1.0 : 0.42;
	}

	function setDragMode(mode:CharacterDragMode)
	{
		dragMode = mode;
		refreshDragModeUI();
		FlxG.sound.play(Paths.sound('ui/mouseClick'), 0.6);
	}

	function applyBgMode(mode:String)
	{
		bgMode = mode;
		bgLayer.visible = mode == 'Stage';
		grid.visible = mode == 'Grid';
	}

	function applyCardVisual(anim:AnimationInfo)
	{
		final k = anim.anim;
		final valid = character.hasAnim(k);
		final sel = k == characterFakeAnim;
		final off = safeOffsets(anim);
		final card = cardMap.get(k);
		if (card != null) card.styleString = '${valid ? (sel ? COL_CARD_ON : COL_CARD_OFF) : COL_CARD_BAD} padding: 6px; spacing: 6;';
		final btn = cardLabelMap.get(k);
		if (btn != null)
		{
			btn.text = '$k (${off[0]}, ${off[1]})';
			btn.styleString = '$COL_BTN_FLAT text-align: left; font-size: 12px; color: ${valid ? (sel ? "#FFFFFF" : "#C5C9D0") : "#F29797"};';
		}
		final gb = cardGhostMap.get(k);
		if (gb != null)
		{
			gb.styleString = ghostAnims.contains(k) ? COL_BTN_CYAN : COL_BTN_MUTED;
			gb.disabled = !valid;
		}
	}

	function rebuildAnimRows()
	{
		animListBox.removeAllComponents();
		cardMap.clear();
		cardLabelMap.clear();
		cardGhostMap.clear();
		if (character == null) return;

		for (anim in character.animations)
		{
			final animKey = anim.anim;
			final valid = character.hasAnim(animKey);
			final off = safeOffsets(anim);

			var card = new VBox();
			card.percentWidth = 100;

			var head = mkRow(4);
			head.percentWidth = 100;

			var iconLbl = mkLabel(valid ? '>' : '!', 13, valid ? '#4CAF50' : '#EF5350');
			iconLbl.width = 14;
			var titleBtn = mkBtn('', 0, 24, '', () -> playAnimation(animKey, true));
			titleBtn.percentWidth = 100;
			var ghostBtn = mkBtn('G', 28, 24, COL_BTN_MUTED, () -> toggleGhost(animKey));
			var editBtn = mkBtn('E', 28, 24, COL_BTN_AMBER, () -> {
				expandedAnim = expandedAnim == animKey ? null : animKey;
				rebuildAnimRows();
			});
			var delBtn = mkBtn('X', 28, 24, COL_BTN_RED, () -> removeAnimation(animKey));
			addAll(head, [iconLbl, titleBtn, ghostBtn, editBtn, delBtn]);
			vcenter(head);
			card.addComponent(head);

			if (expandedAnim == animKey)
			{
				var body = mkCol(6);
				body.styleString = "border-top: 1px solid #4A4D53; padding-top: 6px;";

				var nameF = mkField(anim.anim, 135, 'Anim Name');
				var prefF = mkField(anim.name ?? '', 225, 'XML Prefix');
				var rA = mkRow(6);
				addAll(rA, [nameF, prefF]);

				var oxStep = mkStep(off[0], 1, 68);
				var oyStep = mkStep(off[1], 1, 68);
				var fpsStep = mkStep(anim.fps, 1, 64, 1, 120);
				var loopChk = mkCheck('Loop', !!anim.loop);
				var fxChk = mkCheck('FlipX', anim.flipX ?? false);
				var fyChk = mkCheck('FlipY', anim.flipY ?? false);
				var rB = mkRow(6);
				addAll(rB, [mkLabel('X'), oxStep, mkLabel('Y'), oyStep, mkLabel('FPS'), fpsStep, loopChk]);
				vcenter(rB);

				var idxF = mkField(anim.indices != null && anim.indices.length > 0 ? anim.indices.join(', ') : '', 190, 'Indices (e.g. 0,1,2 or 0..5)');
				var rC = mkRow(6);
				addAll(rC, [idxF, fxChk, fyChk]);
				vcenter(rC);

				var rD = mkRow(6);
				addAll(rD, [
					mkBtn('Apply', 90, 24, COL_BTN_GREEN, () -> applyInlineAnimEdit(animKey, nameF.text, prefF.text, Math.round(oxStep.pos), Math.round(oyStep.pos), Math.round(fpsStep.pos), loopChk.selected, fxChk.selected, fyChk.selected, idxF.text)),
					mkBtn('Guess Prefix', 110, 24, COL_BTN_MUTED, () -> {
						final guessed = guessPrefixForAnimName(nameF.text.trim(), getAnimPrefixesFromSprite(character), []);
						if (guessed != null) prefF.text = guessed;
						else ToolKitUtils.makeNotification('Auto-Prefix', 'No matching prefix found.', Warning);
					})
				]);

				addAll(body, [rA, rB, rC, rD]);
				card.addComponent(body);
			}

			animListBox.addComponent(card);
			cardMap.set(animKey, card);
			cardLabelMap.set(animKey, titleBtn);
			cardGhostMap.set(animKey, ghostBtn);
			applyCardVisual(anim);
		}
	}

	function refreshCardStyles()
		if (character != null) for (a in character.animations) applyCardVisual(a);

	function closeModal()
	{
		if (activeModal == null) return;
		root.removeComponent(activeModal);
		activeModal = null;
	}

	function createModalShell(title:String, w:Float, h:Float):{rootBox:Box, body:VBox}
	{
		closeMenu();
		closeModal();

		var overlay = new Box();
		overlay.width = FlxG.width;
		overlay.height = FlxG.height;
		place(overlay, 0, 0);
		overlay.styleString = "background-color: #000000; background-opacity: 0.58;";
		overlay.cameras = [camHUD];

		var win = new VBox();
		win.width = w;
		win.height = h;
		place(win, (FlxG.width - w) * 0.5, (FlxG.height - h) * 0.5);
		win.styleString = '$COL_POPUP padding: 14px; spacing: 10;';

		var hdr = mkRow(8);
		hdr.percentWidth = 100;
		hdr.addComponent(mkLabel(title, 18, "#FFFFFF"));

		var body = mkCol(8);
		body.percentWidth = 100;
		body.percentHeight = 100;

		addAll(win, [hdr, body]);
		overlay.addComponent(win);
		root.addComponent(overlay);
		activeModal = overlay;
		return {rootBox: overlay, body: body};
	}

	function openInfoModal()
	{
		if (character == null) return;
		final modal = createModalShell('Edit Character Info', 680, 360);

		var iconF = mkField(character.healthIcon ?? 'face', 165, 'icon name');
		var swatch = new Box();
		swatch.width = 165;
		swatch.height = 24;
		swatch.styleString = "border: 1px solid #5A5E66; border-radius: 3px;";
		inline function setSwatch(col:Int) swatch.backgroundColor = col & 0xFFFFFF;
		setSwatch(character.healthColour);

		var picker = new ColorPickerPopup();
		picker.width = 165;
		picker.value = character.healthColour;
		picker.onChange = (e) -> {
			final c = parseColor(e.value);
			if (c != null) setSwatch(c);
		};

		var danceStep = mkStep(character.danceEveryNumBeats, 1, 90, 1, 16);
		var left = mkCol(6);
		addAll(left, [
			mkLabel('Health Icon'), iconF, swatch,
			mkBtn('Auto Icon Color', 165, 24, COL_BTN_MUTED, () -> {
				healthIcon.changeIcon(iconF.text.trim());
				final c:Int = CoolUtil.dominantColor(healthIcon);
				picker.value = c;
				setSwatch(c);
			}),
			mkLabel('Dance Every (beats)'), danceStep
		]);

		var singStep = mkStep(character.singDuration, 0.1, 90, 0, 50, null, 2);
		var scaledChk = mkCheck('Scaled Offsets?', character.scalableOffsets);
		var vsliceChk = mkCheck('VSlice Sustains?', character.vSliceSustains);
		var mid = mkCol(6);
		addAll(mid, [mkLabel('Icon Color'), picker, mkLabel('Sing Duration'), singStep, scaledChk, vsliceChk]);

		var goCharF = mkField(character.gameoverCharacter ?? '', 215, 'gameover character');
		var goInitF = mkField(character.gameoverInitialDeathSound ?? '', 215, 'initial death sound');
		var goLoopF = mkField(character.gameoverLoopDeathSound ?? '', 215, 'loop death sound');
		var goConfF = mkField(character.gameoverConfirmDeathSound ?? '', 215, 'confirm death sound');
		var right = mkCol(6);
		addAll(right, [
			mkLabel('Game Over Options'), goCharF, goInitF, goLoopF, goConfF,
			mkBtn('Clear Game Over', 215, 24, COL_BTN_MUTED, () -> goCharF.text = goInitF.text = goLoopF.text = goConfF.text = '')
		]);

		var cols = mkRow(14);
		cols.percentWidth = 100;
		cols.percentHeight = 100;
		addAll(cols, [left, mid, right]);

		var footer = mkRow(8);
		footer.percentWidth = 100;
		addAll(footer, [
			mkSpacer(),
			mkBtn('Close', 100, 28, COL_BTN_RED, closeModal),
			mkBtn('Save & Close', 120, 28, COL_BTN_GREEN, () -> {
				character.healthIcon = iconF.text.trim();
				final parsedCol = parseColor(picker.value);
				if (parsedCol != null) character.healthColour = parsedCol;
				character.singDuration = singStep.pos;
				character.danceEveryNumBeats = Math.round(danceStep.pos);
				character.scalableOffsets = scaledChk.selected;
				character.vSliceSustains = vsliceChk.selected;
				character.gameoverCharacter = trimOrNull(goCharF.text);
				character.gameoverInitialDeathSound = trimOrNull(goInitF.text);
				character.gameoverLoopDeathSound = trimOrNull(goLoopF.text);
				character.gameoverConfirmDeathSound = trimOrNull(goConfF.text);
				healthIcon.changeIcon(character.healthIcon);
				nonUndoDirty = true;
				closeModal();
				ToolKitUtils.makeNotification('Character Info', 'Updated character properties.', Success);
			})
		]);

		addAll(modal.body, [cols, footer]);
	}

	function openSpriteModal(autoBrowse:Bool = false)
	{
		if (character == null) return;
		final modal = createModalShell('Edit Sprite / Atlas', 600, 480);

		final firstSheet = character.imageFile != null && character.imageFile.trim().length > 0
			? character.imageFile.split(',')[0].trim().replace('\\', '/')
			: '';
		final initialFolder = firstSheet.contains('/') ? firstSheet.directory() : 'characters';

		var pendingPngPath:Null<String> = null;
		var pendingAtlasPath:Null<String> = null;
		var pendingW:Int = 0;
		var pendingH:Int = 0;

		var imgF = mkField(character.imageFile ?? '', 568, 'characters/BOYFRIEND');
		var statusBox = new VBox();
		statusBox.percentWidth = 100;
		statusBox.styleString = "background-color: #1F2023; border: 1px solid #45484E; border-radius: 3px; padding: 8px; spacing: 3;";
		var pngInfoLbl = mkLabel('', 11, '#B8BDC7');
		var atlasInfoLbl = mkLabel('', 11, '#8D939E');
		addAll(statusBox, [pngInfoLbl, atlasInfoLbl]);

		var folderF = mkField(initialFolder, 210, 'characters');
		var nameF = mkField('', 348, 'my_character');
		var folderCol = mkCol(2);
		addAll(folderCol, [mkLabel('Folder (under images/)'), folderF]);
		var nameCol = mkCol(2);
		addAll(nameCol, [mkLabel('Sprite Name'), nameF]);
		var namesRow = mkRow(10);
		addAll(namesRow, [folderCol, nameCol]);

		var genXmlChk = mkCheck('Gen 1-frame XML if no atlas', true);
		var prefixF = mkField('idle', 160, 'idle');
		var staticRow = mkRow(8);
		addAll(staticRow, [genXmlChk, mkLabel('Prefix:'), prefixF]);
		vcenter(staticRow);

		var appendChk = mkCheck('Append as multi-sheet', false);
		var autoDetectChk = mkCheck('Auto-detect animations', true);
		var optsRow = mkRow(14);
		addAll(optsRow, [appendChk, autoDetectChk]);

		var targetLbl = mkLabel('', 11, '#9BA1AB');
		var pickAtlasBtn:Button = null;
		var clearImportBtn:Button = null;
		var applyImportBtn:Button = null;

		function refreshImportUI()
		{
			final hasPng = pendingPngPath != null && pendingPngPath.length > 0;
			final hasAtlas = pendingAtlasPath != null && pendingAtlasPath.length > 0;
			final target = resolveImportTarget(folderF.text, nameF.text);

			if (!hasPng)
			{
				pngInfoLbl.text = 'No PNG selected. Click "Import PNG..." to browse for a sprite.';
				pngInfoLbl.styleString = 'color: #B8BDC7; font-size: 11px;';
				atlasInfoLbl.text = 'Atlas: auto-detects matching .xml / .json / .txt in the same folder.';
				atlasInfoLbl.styleString = 'color: #8D939E; font-size: 11px;';
=======
				if (FlxG.keys.justPressed.S) saveCharToFile(FlxG.keys.pressed.SHIFT);
				
				if (FlxG.keys.justPressed.X && redoActions.length > 0)
				{
					triggerClipboardAction(false);
				}
				else if (FlxG.keys.justPressed.Z && undoActions.length > 0)
				{
					triggerClipboardAction(true);
				}
>>>>>>> upstream/dev
			}
			else
			{
				final dimTxt = pendingW > 0 && pendingH > 0 ? ' (${pendingW}x${pendingH})' : '';
				pngInfoLbl.text = 'PNG: ${pendingPngPath.withoutDirectory()}$dimTxt';
				pngInfoLbl.styleString = 'color: #7BE082; font-size: 11px;';
				if (hasAtlas)
				{
					atlasInfoLbl.text = 'Atlas: ${pendingAtlasPath.withoutDirectory()}  |  ${describeAtlasFormat(pendingAtlasPath)}';
					atlasInfoLbl.styleString = 'color: #6FD3EC; font-size: 11px;';
				}
				else if (genXmlChk.selected)
				{
					final pref = prefixF.text.trim().length > 0 ? prefixF.text.trim() : 'idle';
					atlasInfoLbl.text = 'Atlas: None found  |  Will generate 1-frame Sparrow XML ("${pref}0000")';
					atlasInfoLbl.styleString = 'color: #F2D06B; font-size: 11px;';
				}
				else
				{
					atlasInfoLbl.text = 'Atlas: None found  |  Pick an atlas or enable XML generation.';
					atlasInfoLbl.styleString = 'color: #F29797; font-size: 11px;';
				}
			}

			var overwriteWarn = '';
			#if sys
			if (target.destPng.length > 0 && FileSystem.exists(target.destPng) && (!hasPng || !isSameFile(pendingPngPath, target.destPng)))
				overwriteWarn = '  (will overwrite existing)';
			#end
			targetLbl.text = target.rel.length > 0 ? 'Target: ${target.destPng}$overwriteWarn' : 'Target: ${target.root}/';
			targetLbl.styleString = 'color: ${overwriteWarn.length > 0 ? "#F2D06B" : "#9BA1AB"}; font-size: 11px;';

			genXmlChk.disabled = hasAtlas;
			prefixF.disabled = hasAtlas || !genXmlChk.selected;
			pickAtlasBtn.disabled = !hasPng;
			clearImportBtn.disabled = !hasPng;
			applyImportBtn.disabled = !hasPng || target.name.length == 0 || (!hasAtlas && !genXmlChk.selected);
		}

		function browsePng()
		{
			FileUtil.browseForFile({
				title: 'Import Character Sprite PNG',
				typeFilter: [new FileFilter('PNG Images', '*.png')]
			}, (path:String) -> {
				if (activeModal != modal.rootBox) return;
				pendingPngPath = path;
				pendingAtlasPath = findCompanionAtlas(path);
				final size = getPngSize(path);
				pendingW = size != null ? size.w : 0;
				pendingH = size != null ? size.h : 0;
				nameF.text = sanitizeSpriteName(path);
				refreshImportUI();
			});
		}

		pickAtlasBtn = mkBtn('Pick Atlas...', 120, 26, COL_BTN_MUTED, () -> {
			FileUtil.browseForFile({
				title: 'Select Companion Atlas (XML / JSON / TXT)',
				typeFilter: [new FileFilter('Atlas Data', '*.xml;*.json;*.txt')]
			}, (path:String) -> {
				if (activeModal != modal.rootBox) return;
				pendingAtlasPath = path;
				refreshImportUI();
			});
		});
		clearImportBtn = mkBtn('Clear', 68, 26, COL_BTN_MUTED, () -> {
			pendingPngPath = pendingAtlasPath = null;
			pendingW = pendingH = 0;
			nameF.text = '';
			refreshImportUI();
		});
		var pickRow = mkRow(8);
		addAll(pickRow, [mkBtn('Import PNG...', 130, 26, COL_BTN_CYAN, browsePng), pickAtlasBtn, clearImportBtn]);

		for (f in [folderF, nameF, prefixF]) f.onChange = (_) -> refreshImportUI();
		genXmlChk.onChange = (_) -> refreshImportUI();

		applyImportBtn = mkBtn('Import & Apply', 134, 28, COL_BTN_GREEN, () -> {
			if (pendingPngPath != null && importPngAsSprite(pendingPngPath, pendingAtlasPath, folderF.text, nameF.text, genXmlChk.selected, prefixF.text, appendChk.selected, autoDetectChk.selected))
				closeModal();
		});
		var footer = mkRow(8);
		addAll(footer, [
			applyImportBtn,
			mkBtn('Reload', 90, 28, COL_BTN_MUTED, () -> { reloadCharacter(imgF.text, false); closeModal(); }),
			mkBtn('Reload + Auto', 118, 28, COL_BTN_AMBER, () -> { reloadCharacter(imgF.text, true); closeModal(); }),
			mkBtn('Auto Missing', 110, 28, COL_BTN_MUTED, () -> { autoDetectAnimations(false, false); closeModal(); }),
			mkBtn('Close', 68, 28, COL_BTN_RED, closeModal)
		]);

		addAll(modal.body, [
			mkLabel('Image File Path (relative to images/)'), imgF,
			mkLabel('Loaded frame prefixes: ${getAnimPrefixesFromSprite(character).length}', 11, '#A0A4AB'),
			mkDivider(),
			mkLabel('Import PNG as Sprite', 13, '#FFFFFF'),
			pickRow, statusBox, namesRow, staticRow, optsRow, targetLbl, footer
		]);

		refreshImportUI();
		if (autoBrowse) browsePng();
	}

	function resolveImportTarget(subFolder:String, spriteName:String)
	{
		final cleanDir = sanitizeSubFolder(subFolder);
		final cleanName = sanitizeSpriteName(spriteName);
		final rootDir = getImportImagesRoot();
		final destDir = cleanDir.length > 0 ? Path.join([rootDir, cleanDir]) : rootDir;
		final destPng = cleanName.length > 0 ? Path.join([destDir, '$cleanName.png']).replace('\\', '/') : '';
		final rel = cleanName.length > 0 ? (cleanDir.length > 0 ? '$cleanDir/$cleanName' : cleanName) : '';
		return {dir: cleanDir, name: cleanName, root: rootDir, destDir: destDir, destPng: destPng, rel: rel};
	}

	function getModSubDir(sub:String):String
	{
		#if MODS_ALLOWED
		final mod = Mods.currentModDirectory;
		final hasMod = mod != null && mod.length > 0;
		return hasMod
			? Paths.mods(sub.length > 0 ? '$mod/$sub' : mod)
			: Paths.mods(sub);
		#else
		return Paths.getCorePath(sub);
		#end
	}

	inline function getImportImagesRoot():String
		return getModSubDir('images');

	function isPathInActiveMod(path:Null<String>):Bool
	{
		#if (MODS_ALLOWED && sys)
		if (path == null || path.length == 0) return false;
		final norm = (p:String) -> {
			var s = Path.normalize(p);
			try { if (FileSystem.exists(p)) s = FileSystem.fullPath(p); } catch (_:Dynamic) {}
			s = s.replace('\\', '/').toLowerCase();
			while (s.endsWith('/')) s = s.substr(0, s.length - 1);
			return s;
		};
		final rootNorm = norm(getModSubDir(''));
		final targetNorm = norm(path);
		return targetNorm == rootNorm || targetNorm.startsWith('$rootNorm/');
		#else
		return false;
		#end
	}

	function getModSavePath(charName:String, ext:String):String
	{
		#if sys
		final dataDir = getModSubDir('data/characters');
		final charDir = getModSubDir('characters');
		final targetDir = (!FileSystem.exists(dataDir) && FileSystem.exists(charDir)) ? charDir : dataDir;
		return Path.join([targetDir, '$charName$ext']).replace('\\', '/');
		#else
		return '$charName$ext';
		#end
	}

	function sanitizeSpriteName(raw:String):String
	{
		var s = raw.trim().replace('\\', '/');
		if (s.toLowerCase().endsWith('.png')) s = s.substr(0, s.length - 4);
		return RE_SPACES.replace(RE_BAD_FILE.replace(s.withoutDirectory(), ''), '_').trim();
	}

	function sanitizeSubFolder(raw:String):String
	{
		final parts:Array<String> = [];
		for (p in raw.trim().replace('\\', '/').split('/'))
		{
			final clean = RE_BAD_DIR.replace(p.trim(), '');
			if (clean.length > 0 && clean != '.' && clean != '..') parts.push(clean);
		}
		return parts.join('/');
	}

	function findCompanionAtlas(pngPath:String):Null<String>
	{
		#if sys
		final base = pngPath.withoutExtension();
		for (ext in ['.xml', '.json', '.txt'])
			if (FileSystem.exists(base + ext)) return base + ext;
		#end
		return null;
	}

	function describeAtlasFormat(path:Null<String>):String
	{
		if (path == null || path.length == 0) return 'Static PNG';
		final ext = path.extension().toLowerCase();
		return switch (ext)
		{
			case 'xml': 'Sparrow XML';
			case 'json': 'Aseprite JSON';
			case 'txt': 'Packer TXT';
			default: ext.toUpperCase();
		};
	}

	function getPngSize(path:String):Null<{w:Int, h:Int}>
	{
		#if sys
		try
		{
			final bmp = BitmapData.fromFile(path);
			if (bmp == null) return null;
			final res = {w: bmp.width, h: bmp.height};
			bmp.dispose();
			return res;
		}
		catch (_:Dynamic) {}
		#end
		return null;
	}

	inline function escapeXmlAttr(s:String):String
		return s.replace('&', '&amp;').replace('"', '&quot;').replace('<', '&lt;').replace('>', '&gt;');

	function buildStaticSparrowXml(pngFileName:String, prefix:String, w:Int, h:Int):String
	{
		final safeImg = escapeXmlAttr(pngFileName);
		final safePrefix = escapeXmlAttr(prefix.trim().length > 0 ? prefix.trim() : 'idle');
		return '<?xml version="1.0" encoding="utf-8"?>\n'
			+ '<TextureAtlas imagePath="$safeImg">\n'
			+ '\t<SubTexture name="${safePrefix}0000" x="0" y="0" width="$w" height="$h" />\n'
			+ '</TextureAtlas>\n';
	}

	function isSameFile(a:String, b:String):Bool
	{
		#if sys
		try
		{
			if (FileSystem.exists(a) && FileSystem.exists(b))
				return FileSystem.fullPath(a).replace('\\', '/').toLowerCase() == FileSystem.fullPath(b).replace('\\', '/').toLowerCase();
		}
		catch (_:Dynamic) {}
		return Path.normalize(a).toLowerCase() == Path.normalize(b).toLowerCase();
		#else
		return a == b;
		#end
	}

	function invalidateSpriteCache(relKey:String)
	{
		final trimmed = relKey.trim();
		if (trimmed.length == 0) return;
		final resolved = Paths.getPath('images/$trimmed.png', null, true);
		final keys = [resolved, resolved.replace('\\', '/'), Paths.getCorePath('images/$trimmed.png')];
		#if MODS_ALLOWED
		keys.push(Paths.mods('images/$trimmed.png'));
		if (Mods.currentModDirectory != null && Mods.currentModDirectory.length > 0)
			keys.push(Paths.mods('${Mods.currentModDirectory}/images/$trimmed.png'));
		#end
		@:privateAccess
		for (k in keys)
		{
			Paths.tempAtlasFramesCache.remove(k);
			Paths.tempAtlasFramesCache.remove(k.withoutExtension());
			FunkinAssets.cache.removeFromCache(k, false);
			FlxG.bitmap._cache.remove(k);
		}
	}

	function importPngAsSprite(pngSrc:String, atlasSrc:Null<String>, subFolder:String, spriteName:String, genStaticXml:Bool, staticPrefix:String, appendMulti:Bool, autoDetect:Bool):Bool
	{
		#if !sys
		ToolKitUtils.makeNotification('Import PNG', 'Direct PNG import requires a desktop build.', Warning);
		return false;
		#else
		if (character == null) return false;
		final t = resolveImportTarget(subFolder, spriteName);
		if (t.name.length == 0)
		{
			ToolKitUtils.makeNotification('Import PNG', 'Please enter a valid sprite name.', Warning);
			return false;
		}
		if (!FileSystem.exists(pngSrc))
		{
			ToolKitUtils.makeNotification('Import PNG', 'PNG file not found.', Warning);
			return false;
		}

		try
		{
			if (!FileSystem.exists(t.destDir)) FileSystem.createDirectory(t.destDir);
			if (!isSameFile(pngSrc, t.destPng)) File.saveBytes(t.destPng, File.getBytes(pngSrc));

			var usedFormat = 'Static PNG';
			if (atlasSrc != null && atlasSrc.length > 0 && FileSystem.exists(atlasSrc))
			{
				final ext = atlasSrc.extension().toLowerCase();
				final destAtlas = Path.join([t.destDir, '${t.name}.$ext']);
				if (!isSameFile(atlasSrc, destAtlas))
				{
					if (ext == 'xml')
					{
						var xmlText = File.getContent(atlasSrc);
						if (RE_IMG_ATTR.match(xmlText))
							xmlText = RE_IMG_ATTR.replace(xmlText, 'imagePath="${escapeXmlAttr('${t.name}.png')}"');
						File.saveContent(destAtlas, xmlText);
					}
					else File.saveBytes(destAtlas, File.getBytes(atlasSrc));
				}
				usedFormat = describeAtlasFormat(atlasSrc);
			}
			else if (genStaticXml)
			{
				final size = getPngSize(t.destPng);
				if (size == null || size.w <= 0 || size.h <= 0)
				{
					ToolKitUtils.makeNotification('Import PNG', 'Could not read PNG dimensions.', Warning);
					return false;
				}
				File.saveContent(Path.join([t.destDir, '${t.name}.xml']), buildStaticSparrowXml('${t.name}.png', staticPrefix, size.w, size.h));
				usedFormat = 'Generated Sparrow XML (${size.w}x${size.h})';
			}
			else
			{
				ToolKitUtils.makeNotification('Import PNG', 'No atlas selected and XML generation is off.', Warning);
				return false;
			}

			invalidateSpriteCache(t.rel);
			var nextImageFile = t.rel;
			if (appendMulti && character.imageFile != null && character.imageFile.trim().length > 0)
			{
				final existing = [for (part in character.imageFile.split(',')) if (part.trim().length > 0) part.trim()];
				if (!existing.contains(t.rel)) existing.push(t.rel);
				nextImageFile = existing.join(',');
			}
			if (!appendMulti || !isPathInActiveMod(currentCharacterPath))
			{
				characterId = t.name;
				currentCharacterPath = findExistingCharacterPath(characterId, '.json') ?? getModSavePath(characterId, '.json');
			}

			reloadCharacter(nextImageFile, autoDetect, !appendMulti);
			refreshCharDropDown();
			focusOnCharacter(false);
			notifyDone('Import PNG', 'Imported "$characterId" (${t.rel}, $usedFormat).');
			return true;
		}
		catch (e:Dynamic)
		{
			FlxG.sound.play(Paths.sound('ui/error'));
			ToolKitUtils.makeNotification('Import Failed', '$e', Warning);
			return false;
		}
		#end
	}

	function openViewModal()
	{
		final modal = createModalShell('BG Color & Ghost Settings', 360, 250);

		var cp = new ColorPickerPopup();
		cp.value = FlxG.camera.bgColor;
		cp.onChange = (e) -> {
			final c = parseColor(e.value);
			if (c != null) FlxG.camera.bgColor = c;
			applyBgMode('Solid');
			runSilent(() -> propBgMode.selectItemBy((i) -> i.id == 'Solid'));
		};

		var slider = new HorizontalSlider();
		slider.width = 320;
		slider.min = 0.05;
		slider.max = 1.0;
		slider.pos = ghostAlpha;
		slider.onChange = (_) -> {
			ghostAlpha = slider.pos;
			for (g in ghostSprites) g.alpha = ghostAlpha;
		};

		var footer = mkRow(8);
		addAll(footer, [mkBtn('Clear Ghosts', 120, 26, COL_BTN_MUTED, clearGhosts), mkBtn('Close', 90, 26, COL_BTN_RED, closeModal)]);

		addAll(modal.body, [
			mkLabel('Solid Background Color'), cp,
			mkLabel('Ghost Alpha'), slider,
			mkCheck('Ghost Blend Highlight', ghostBlend, (v) -> {
				ghostBlend = v;
				for (g in ghostSprites) setGhostTint(g, v);
			}),
			mkCheck('Ghost In Front', ghostInFront, (v) -> {
				ghostInFront = v;
				updateGhostLayering();
			}),
			footer
		]);
	}

	inline function hasUnsavedChanges():Bool
		return undoStack.length != savedUndoIndex || nonUndoDirty;

	function releaseChange(change:CharacterEditorChange)
	{
		switch (change)
		{
			case CCharEditPosition(a, b) | CCharEditCamPosition(a, b) | CAnimEditOffset(_, a, b):
				a.put();
				b.put();
			case CCharClearOffsets(oldMap):
				for (p in oldMap) p.put();
			default:
		}
	}

	function pushUndo(change:CharacterEditorChange)
	{
		if (isSyncingUI) { releaseChange(change); return; }
		if (undoStack.length < savedUndoIndex) savedUndoIndex = -1;
		undoStack.push(change);
		for (c in redoStack) releaseChange(c);
		redoStack.resize(0);
		while (undoStack.length > MAX_UNDO)
		{
			releaseChange(undoStack.shift());
			savedUndoIndex = savedUndoIndex > 0 ? savedUndoIndex - 1 : -1;
		}
	}

	function resetActions()
	{
		for (c in undoStack) releaseChange(c);
		for (c in redoStack) releaseChange(c);
		undoStack.resize(0);
		redoStack.resize(0);
		markSaved();
	}

	function undo()
	{
		if (draggingCharacter || undoStack.length == 0) return;
		final ch = undoStack.pop();
		redoStack.push(ch);
		applyHistory(ch, true);
	}

	function redo()
	{
		if (draggingCharacter || redoStack.length == 0) return;
		final ch = redoStack.pop();
		undoStack.push(ch);
		applyHistory(ch, false);
	}

	function applyHistory(change:CharacterEditorChange, isUndo:Bool)
	{
		if (character == null) return;
		switch (change)
		{
			case CCharEditPosition(oldP, newP):
				final p = isUndo ? oldP : newP;
				character.positionArray[0] = p.x;
				character.positionArray[1] = p.y;
				positionCharacter();
				syncPropsUI();
			case CCharEditCamPosition(oldP, newP):
				final p = isUndo ? oldP : newP;
				character.cameraPosition[0] = p.x;
				character.cameraPosition[1] = p.y;
				syncPropsUI();
			case CCharEditScale(oldS, newS):
				final s = isUndo ? oldS : newS;
				character.jsonScale = s;
				character.scale.set(s, s);
				character.updateHitbox();
				syncPropsUI();
			case CCharEditFlipped(newF):
				character.originalFlipX = isUndo ? !newF : newF;
				syncFlip();
				syncPropsUI();
			case CCharEditAntialiasing(newAA):
				final aa = isUndo ? !newAA : newAA;
				character.noAntialiasing = !aa;
				character.antialiasing = aa;
				for (g in ghostSprites) g.antialiasing = aa;
				syncPropsUI();
			case CCharEditIsPlayer(newP):
				character.isPlayer = isUndo ? !newP : newP;
				syncFlip();
				positionCharacter();
				syncPropsUI();
			case CAnimEditOffset(anim, oldO, newO):
				final o = isUndo ? oldO : newO;
				setAnimOffsets(anim, Math.round(o.x), Math.round(o.y));
				if (playAnimOnOffset && characterFakeAnim == anim) playAnimation(anim, false);
			case CAnimBulkChange(oldA, newA):
				applyAnimationSet(isUndo ? oldA : newA, characterFakeAnim);
			case CCharClearOffsets(oldMap):
				if (isUndo) for (k => o in oldMap) setAnimOffsets(k, Math.round(o.x), Math.round(o.y));
				else for (a in character.animations) setAnimOffsets(a.anim, 0, 0);
		}
		FlxG.sound.play(Paths.sound('ui/openPopup'), 0.45);
	}

	function syncPropsUI()
	{
		if (character == null) return;
		runSilent(() -> {
			propX.pos = character.positionArray[0];
			propY.pos = character.positionArray[1];
			propScale.pos = character.jsonScale;
			propCamX.pos = character.cameraPosition[0];
			propCamY.pos = character.cameraPosition[1];
			propFlipX.selected = character.originalFlipX;
			propAA.selected = !character.noAntialiasing;
			propTestAs.selectItemBy((i) -> i.id == (character.isPlayer ? 'BOYFRIEND' : 'DAD'));
			propBgMode.selectItemBy((i) -> i.id == bgMode);
		});
	}

	inline function safeOffsets(a:AnimationInfo):Array<Int>
		return a.offsets != null && a.offsets.length >= 2 ? [Std.int(a.offsets[0]), Std.int(a.offsets[1])] : [0, 0];

	function getAnimOffsets(name:String):Array<Int>
	{
		if (character != null)
			for (a in character.animations) if (a.anim == name) return safeOffsets(a);
		return [0, 0];
	}

	function setAnimOffsets(name:String, x:Int, y:Int)
	{
		if (character == null) return;
		character.addOffset(name, x, y);
		for (a in character.animations) if (a.anim == name) { a.offsets = [x, y]; break; }
		if (!character.isAnimNull() && character.getAnimName() == name) character.animOffset.set(x, y);
		final g = ghostSprites.get(name);
		if (g != null) { g.addOffset(name, x, y); g.animOffset.set(x, y); }
		final lbl = cardLabelMap.get(name);
		if (lbl != null) lbl.text = '$name ($x, $y)';
	}

	function changeOffset(dx:Int, dy:Int)
	{
		if (character == null || characterFakeAnim.length == 0 || !character.hasAnim(characterFakeAnim)) return;
		final cur = getAnimOffsets(characterFakeAnim);
		final nx = cur[0] - dx;
		final ny = cur[1] - dy;
		pushUndo(CAnimEditOffset(characterFakeAnim, FlxPoint.get(cur[0], cur[1]), FlxPoint.get(nx, ny)));
		setAnimOffsets(characterFakeAnim, nx, ny);
		if (playAnimOnOffset) playAnimation(characterFakeAnim, false);
	}

	function copyOffset()
	{
		if (character == null || characterFakeAnim.length == 0) return;
		final o = getAnimOffsets(characterFakeAnim);
		clipboard.set(o[0], o[1]);
		hasClipboard = true;
		ToolKitUtils.makeNotification('Copy Offset', 'Copied $characterFakeAnim [${o[0]}, ${o[1]}]', Info);
	}

	function pasteOffset()
	{
		if (!hasClipboard || character == null || !character.hasAnim(characterFakeAnim)) return;
		final cur = getAnimOffsets(characterFakeAnim);
		final nx = Math.round(clipboard.x);
		final ny = Math.round(clipboard.y);
		if (cur[0] == nx && cur[1] == ny) return;
		pushUndo(CAnimEditOffset(characterFakeAnim, FlxPoint.get(cur[0], cur[1]), FlxPoint.get(nx, ny)));
		setAnimOffsets(characterFakeAnim, nx, ny);
	}

	function clearAllOffsets()
	{
		if (character == null || character.animations.length == 0) return;
		final oldMap:Map<String, FlxPoint> = [];
		for (a in character.animations)
		{
			final o = safeOffsets(a);
			oldMap.set(a.anim, FlxPoint.get(o[0], o[1]));
			setAnimOffsets(a.anim, 0, 0);
		}
		pushUndo(CCharClearOffsets(oldMap));
		ToolKitUtils.makeNotification('Offsets', 'Cleared all animation offsets.', Info);
	}

	inline function makeAnimEntry(anim:String, prefix:String, ?ex:AnimationInfo, defaultLoop:Bool = false):AnimationInfo
	{
		return {
			anim: anim,
			name: prefix,
			fps: ex != null ? ex.fps : 24,
			loop: ex != null ? !!ex.loop : defaultLoop,
			indices: [],
			offsets: ex != null ? safeOffsets(ex) : [0, 0],
			flipX: ex != null ? (ex.flipX ?? false) : false,
			flipY: ex != null ? (ex.flipY ?? false) : false
		};
	}

	function addNewEmptyAnim()
	{
		if (character == null) return;
		var name = 'newAnim';
		var n = 1;
		while (Lambda.exists(character.animations, (a) -> a.anim == name)) name = 'newAnim${n++}';
		final prev = snapshotAnimations();
		final prefixes = getAnimPrefixesFromSprite(character);
		final entry = makeAnimEntry(name, prefixes.length > 0 ? prefixes[0] : '');
		addAnimTo(character, entry.anim, entry.name, entry.fps, entry.loop, entry.indices, false, false);
		character.animations.push(entry);
		character.addOffset(entry.anim, 0, 0);
		expandedAnim = characterFakeAnim = entry.anim;
		rebuildAnimRows();
		playAnimation(entry.anim, false);
		pushUndo(CAnimBulkChange(prev, snapshotAnimations()));
	}

	function removeAnimation(anim:String)
	{
		if (character == null) return;
		final prev = snapshotAnimations();
		removeGhost(anim);
		if (character.hasAnim(anim))
		{
			@:privateAccess
			if (Lambda.count(character.animation._animations) == 1) clearSpriteAnims(character);
			else character.removeAnim(anim);
		}
		var idx = -1;
		for (i => a in character.animations) if (a.anim == anim) { idx = i; character.animations.remove(a); character.animOffsets.remove(anim); break; }
		if (idx == -1) return;
		if (expandedAnim == anim) expandedAnim = null;
		pushUndo(CAnimBulkChange(prev, snapshotAnimations()));
		characterFakeAnim = character.animations.length > 0 ? character.animations[FlxMath.wrap(idx, 0, character.animations.length - 1)].anim : '';
		rebuildAnimRows();
		if (characterFakeAnim.length > 0) playAnimation(characterFakeAnim, false);
	}

	function applyInlineAnimEdit(oldKey:String, rawName:String, rawPrefix:String, ox:Int, oy:Int, fps:Int, loop:Bool, flipX:Bool, flipY:Bool, rawIndices:String)
	{
		final newName = rawName.trim();
		if (newName.length == 0 || character == null) return;
		final prev = snapshotAnimations();
		final prefix = rawPrefix.trim().length > 0 ? rawPrefix : (guessPrefixForAnimName(newName, getAnimPrefixesFromSprite(character), []) ?? '');
		final indices = parseIndices(rawIndices);

		var updated = false;
		final out:Array<AnimationInfo> = [];
		for (a in character.animations)
		{
			if (a.anim == oldKey)
			{
				out.push({anim: newName, name: prefix, fps: fps, loop: loop, indices: indices, offsets: [ox, oy], flipX: flipX, flipY: flipY});
				updated = true;
			}
			else if (a.anim != newName) out.push(cloneAnim(a));
		}
		if (!updated) return;

		if (oldKey != newName && ghostAnims.contains(oldKey)) removeGhost(oldKey);
		expandedAnim = characterFakeAnim = newName;
		applyAnimationSet(out, newName);
		pushUndo(CAnimBulkChange(prev, snapshotAnimations()));
		FlxG.sound.play(Paths.sound(character.hasAnim(newName) ? 'ui/success' : 'ui/warn'));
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

		if (FlxG.keys.pressed.CONTROL && FlxG.keys.justPressed.S)
		{
			if (FlxG.keys.pressed.ALT) exportCodenameXML();
			else if (FlxG.keys.pressed.SHIFT) saveJsonAs();
			else saveJson(false);
		}
		else if (!isTextFieldFocused)
		{
			if (FlxG.keys.pressed.CONTROL)
			{
				if (FlxG.keys.justPressed.Z && !FlxG.keys.pressed.SHIFT) undo();
				else if (FlxG.keys.justPressed.Y || (FlxG.keys.pressed.SHIFT && FlxG.keys.justPressed.Z)) redo();
				else if (FlxG.keys.justPressed.C) copyOffset();
				else if (FlxG.keys.justPressed.V) pasteOffset();
				else if (FlxG.keys.justPressed.R) clearAllOffsets();
				else if (FlxG.keys.justPressed.D) autoDetectAnimations(FlxG.keys.pressed.SHIFT, true);
				else if (FlxG.keys.justPressed.NUMPADPLUS || FlxG.keys.justPressed.PLUS) stepZoom(0.25);
				else if (FlxG.keys.justPressed.NUMPADMINUS || FlxG.keys.justPressed.MINUS) stepZoom(-0.25);
				else if (FlxG.keys.justPressed.NUMPADZERO || FlxG.keys.justPressed.ZERO) resetZoom();
			}
			else handleHotkeys();
		}

		handleMouse(elapsed);
		updateCamera(elapsed);
		syncGhosts();
		positionPointer();
		updateHeaderStatus();

		if (isTextFieldFocused != soundKeysDisabled)
		{
			soundKeysDisabled = isTextFieldFocused;
			setSoundKeys(!soundKeysDisabled);
		}
	}

	function handleHotkeys()
	{
		if (FlxG.keys.justPressed.W) cycleAnimation(-1);
		else if (FlxG.keys.justPressed.S) cycleAnimation(1);
		else if (FlxG.keys.justPressed.SPACE) { if (FlxG.keys.pressed.SHIFT) dance(); else playAnimation(characterFakeAnim, true); }
		else if (FlxG.keys.justPressed.P && character != null && !character.isAnimNull()) character.pauseAnim();
		else if (FlxG.keys.justPressed.F) focusOnCharacter(false);
		else if (FlxG.keys.justPressed.V) { showAxisGizmo = !showAxisGizmo; axisLayer.visible = showAxisGizmo; }
		else if (FlxG.keys.justPressed.B) { characterBounds.visible = !characterBounds.visible; characterBounds.target = character; }
		else if (FlxG.keys.justPressed.N) { showCameraPointer = !showCameraPointer; cameraPointer.visible = showCameraPointer; }
		else if (FlxG.keys.justPressed.O) playAnimOnOffset = !playAnimOnOffset;
		else if (FlxG.keys.justPressed.M || FlxG.keys.justPressed.TAB) setDragMode(switch (dragMode) { case OFFSET: POSITION; case POSITION: NONE; case NONE: OFFSET; });
		else if (FlxG.keys.justPressed.G) { if (FlxG.keys.pressed.SHIFT) clearGhosts(); else toggleGhost(characterFakeAnim); }

		if (character != null && !character.isAnimNull() && (FlxG.keys.justPressed.Z || FlxG.keys.justPressed.X))
		{
			character.pauseAnim();
			character.animCurFrame = FlxMath.wrap(character.animCurFrame + (FlxG.keys.justPressed.Z ? -1 : 1), 0, Std.int(Math.max(0, character.getAnimNumFrames() - 1)));
		}

		final step = FlxG.keys.pressed.SHIFT ? 5 : 1;
		if (FlxG.keys.justPressed.LEFT) changeOffset(-step, 0);
		else if (FlxG.keys.justPressed.RIGHT) changeOffset(step, 0);
		if (FlxG.keys.justPressed.UP) changeOffset(0, -step);
		else if (FlxG.keys.justPressed.DOWN) changeOffset(0, step);

		final sfx = FlxG.keys.pressed.ALT ? 'miss' : (FlxG.keys.pressed.SHIFT ? '-alt' : '');
		if (FlxG.keys.justPressed.ONE) playAnimation(sfx == '-alt' ? 'idle-alt' : 'idle', true);
		else if (FlxG.keys.justPressed.TWO) playAnimation('singLEFT$sfx', true);
		else if (FlxG.keys.justPressed.THREE) playAnimation('singDOWN$sfx', true);
		else if (FlxG.keys.justPressed.FOUR) playAnimation('singUP$sfx', true);
		else if (FlxG.keys.justPressed.FIVE) playAnimation('singRIGHT$sfx', true);
	}

	function handleMouse(elapsed:Float)
	{
		final safeZoom = Math.max(0.05, FlxG.camera.zoom);
		final uiHovered = ToolKitUtils.isHaxeUIHovered(camHUD);
		if (character != null) _charRect.set(character.x, character.y, character.width, character.height);
		else _charRect.set(0, 0, 0, 0);

		FlxG.mouse.getWorldPosition(FlxG.camera, _mouseWorld);
		final overPointer = showCameraPointer && character != null && !uiHovered && FlxG.mouse.overlaps(pointerBounds.target, pointerBounds.target.getDefaultCamera());
		pointerBounds.alpha = FlxMath.lerp(pointerBounds.alpha, overPointer || wasDraggingCursor ? 1 : 0, FlxMath.getElapsedLerp(0.4, elapsed));

		inline function beginOffsetDrag()
		{
			draggingOffset.set(0, 0);
			dragStartAnim = characterFakeAnim;
			final o = getAnimOffsets(dragStartAnim);
			dragStartOffset.set(o[0], o[1]);
		}

		if (FlxG.mouse.justPressed && !uiHovered && character != null)
		{
			if (overPointer)
			{
				wasDraggingCursor = true;
				dragStartCamPos.set(character.cameraPosition[0], character.cameraPosition[1]);
			}
			else if (dragMode != NONE && _charRect.containsPoint(_mouseWorld))
			{
				draggingCharacter = true;
				beginOffsetDrag();
				dragStartCharPos.set(character.positionArray[0], character.positionArray[1]);
			}
			else isCameraDragging = true;
		}
		if (FlxG.mouse.justPressedMiddle && !uiHovered) isCameraDragging = true;
		if (FlxG.mouse.justPressedRight && !uiHovered && !wasDraggingCursor && !draggingCharacter && character != null && character.hasAnim(characterFakeAnim))
		{
			isOffsetRightDragging = true;
			beginOffsetDrag();
		}

		if (wasDraggingCursor && FlxG.mouse.pressed && character != null)
		{
			character.cameraPosition[0] += (FlxG.mouse.deltaViewX / safeZoom) * (character.isPlayer ? -1 : 1);
			character.cameraPosition[1] += FlxG.mouse.deltaViewY / safeZoom;
			syncPropsUI();
		}

		inline function previewOffsetDrag()
		{
			draggingOffset.x += FlxG.mouse.deltaViewX / safeZoom;
			draggingOffset.y += FlxG.mouse.deltaViewY / safeZoom;
			final sx = character.scalableOffsets ? Math.max(0.01, Math.abs(character.scale.x)) : 1;
			final sy = character.scalableOffsets ? Math.max(0.01, Math.abs(character.scale.y)) : 1;
			setAnimOffsets(dragStartAnim, Math.round(dragStartOffset.x - draggingOffset.x / sx), Math.round(dragStartOffset.y - draggingOffset.y / sy));
		}

		if (draggingCharacter && FlxG.mouse.pressed && character != null)
		{
			if (dragMode == OFFSET) previewOffsetDrag();
			else if (dragMode == POSITION)
			{
				draggingOffset.x += FlxG.mouse.deltaViewX / safeZoom;
				draggingOffset.y += FlxG.mouse.deltaViewY / safeZoom;
				character.positionArray[0] = FlxMath.roundDecimal(dragStartCharPos.x + draggingOffset.x, 2);
				character.positionArray[1] = FlxMath.roundDecimal(dragStartCharPos.y + draggingOffset.y, 2);
				positionCharacter();
				syncPropsUI();
			}
		}
		else if (isOffsetRightDragging && FlxG.mouse.pressedRight && character != null) previewOffsetDrag();

		if (isCameraDragging && (FlxG.mouse.pressed || FlxG.mouse.pressedMiddle) && FlxG.mouse.justMoved)
		{
			targetScroll.x -= FlxG.mouse.deltaViewX / safeZoom;
			targetScroll.y -= FlxG.mouse.deltaViewY / safeZoom;
		}
		if (FlxG.mouse.wheel != 0 && !uiHovered) stepZoom(0.25 * FlxG.mouse.wheel);

		if (FlxG.mouse.justReleased)
		{
			if (wasDraggingCursor && character != null)
			{
				if (dragStartCamPos.x != character.cameraPosition[0] || dragStartCamPos.y != character.cameraPosition[1])
					pushUndo(CCharEditCamPosition(dragStartCamPos.clone(), FlxPoint.get(character.cameraPosition[0], character.cameraPosition[1])));
				wasDraggingCursor = false;
			}
			if (draggingCharacter && character != null)
			{
				if (dragMode == OFFSET) commitDragOffset();
				else if (dragMode == POSITION && (dragStartCharPos.x != character.positionArray[0] || dragStartCharPos.y != character.positionArray[1]))
					pushUndo(CCharEditPosition(dragStartCharPos.clone(), FlxPoint.get(character.positionArray[0], character.positionArray[1])));
				draggingCharacter = false;
				draggingOffset.set(0, 0);
			}
			if (!FlxG.mouse.pressedMiddle) isCameraDragging = false;
		}
		if (FlxG.mouse.justReleasedMiddle && !FlxG.mouse.pressed) isCameraDragging = false;
		if (FlxG.mouse.justReleasedRight && isOffsetRightDragging)
		{
			if (character != null) commitDragOffset();
			isOffsetRightDragging = false;
			draggingOffset.set(0, 0);
		}
	}

	function commitDragOffset()
	{
		final cur = getAnimOffsets(dragStartAnim);
		if (Math.round(dragStartOffset.x) == cur[0] && Math.round(dragStartOffset.y) == cur[1]) return;
		pushUndo(CAnimEditOffset(dragStartAnim, dragStartOffset.clone(), FlxPoint.get(cur[0], cur[1])));
		if (playAnimOnOffset) playAnimation(dragStartAnim, false);
	}

	inline function stepZoom(delta:Float)
	{
		zoomLevel = FlxMath.bound(zoomLevel + delta, -3.5, 1.75);
		targetZoom = FlxMath.bound(Math.pow(2, zoomLevel), 0.1, 3.5);
	}

	inline function resetZoom() { zoomLevel = 0; targetZoom = 1; }

	function focusOnCharacter(instant:Bool)
	{
		if (character == null) return;
		final mid = character.getMidpoint();
		targetScroll.set(mid.x - (FlxG.width - PANEL_W) * 0.5, mid.y - FlxG.height * 0.5);
		mid.put();
		if (instant) { FlxG.camera.scroll.copyFrom(targetScroll); FlxG.camera.zoom = targetZoom; }
	}

	function updateCamera(elapsed:Float)
	{
		final safeZoom = Math.max(0.05, FlxG.camera.zoom);
		final pan = (240 * elapsed * (FlxG.keys.pressed.SHIFT ? 2 : 1)) / safeZoom;
		if (!isTextFieldFocused && !FlxG.keys.pressed.CONTROL)
		{
			if (FlxG.keys.pressed.E) stepZoom(elapsed * 1.4);
			if (FlxG.keys.pressed.Q) stepZoom(-elapsed * 1.4);
			if (FlxG.keys.pressed.I) targetScroll.y -= pan;
			else if (FlxG.keys.pressed.K) targetScroll.y += pan;
			if (FlxG.keys.pressed.J) targetScroll.x -= pan;
			else if (FlxG.keys.pressed.L) targetScroll.x += pan;
		}
		final sLerp = FlxMath.getElapsedLerp(0.35, elapsed);
		FlxG.camera.scroll.set(
			FlxMath.lerp(FlxG.camera.scroll.x, targetScroll.x, sLerp),
			FlxMath.lerp(FlxG.camera.scroll.y, targetScroll.y, sLerp)
		);
		FlxG.camera.zoom = FlxMath.lerp(FlxG.camera.zoom, targetZoom, FlxMath.getElapsedLerp(0.125, elapsed));
	}

	function updateHeaderStatus()
	{
		final prefix = hasUnsavedChanges() ? '* ' : '';
		final isBad = character != null && characterFakeAnim.length > 0 && !character.hasAnim(characterFakeAnim);
		final curF = character != null ? character.animCurFrame : 0;
		final maxF = character != null ? Std.int(Math.max(0, character.getAnimNumFrames() - 1)) : 0;
		final gStr = ghostAnims.length > 0 ? ' [G:${ghostAnims.length}]' : '';
		final text = isBad
			? '$prefix"$characterFakeAnim" (INVALID)'
			: '$prefix"$characterFakeAnim" ($curF/$maxF)$gStr  |  ${FlxMath.roundDecimal(FlxG.camera.zoom, 2)}x';
		if (text != lastHeaderText) animHeaderLabel.text = lastHeaderText = text;
		if (isBad != lastHeaderBad)
		{
			lastHeaderBad = isBad;
			animHeaderLabel.styleString = 'font-size: 13px; color: ${isBad ? "#F29797" : "#FFFFFF"};';
		}
	}

	function playAnimation(anim:String, playErr:Bool = true)
	{
		if (character == null || anim == null || anim.length == 0) return;
		characterFakeAnim = anim;
		if (character.hasAnim(anim))
		{
			character.playAnim(anim, true);
			character.color = FlxColor.WHITE;
		}
		else
		{
			for (a in character.animations) if (character.hasAnim(a.anim)) { character.playAnim(a.anim, true); character.pauseAnim(); break; }
			character.color = 0xFFEF0202;
			if (playErr) FlxG.sound.play(Paths.sound('ui/error'));
		}
<<<<<<< HEAD
		refreshCardStyles();
=======
		
		if (_disableFocusLater)
		{
			_disableFocusLater = false;
			ToolKitUtils.forceUnfocus();
		}
>>>>>>> upstream/dev
	}

	function cycleAnimation(delta:Int)
	{
		if (character == null || character.animations.length == 0) return;
		var idx = 0;
		for (i in 0...character.animations.length) if (character.animations[i].anim == characterFakeAnim) { idx = i; break; }
		playAnimation(character.animations[FlxMath.wrap(idx + delta, 0, character.animations.length - 1)].anim, false);
	}
<<<<<<< HEAD

	function dance()
	{
		if (character == null) return;
=======
	
	function updateCurrentAnimOffsets()
	{
		final offsets = [Std.int(character.animOffset.x), Std.int(character.animOffset.y)];
		
		character.addOffset(character.getAnimName(), offsets[0], offsets[1]);
		
		for (i in character.animations)
		{
			if (i.anim == character.getAnimName())
			{
				i.offsets[0] = offsets[0];
				i.offsets[1] = offsets[1];
				break;
			}
		}
		
		final text = character.getAnimName() + ': $offsets';
		
		uiElements.animationList.animationList.selectedItem.text = text;
		
		// call the freaking setter DIE
		uiElements.animationList.animationList.dataSource = uiElements.animationList.animationList.dataSource;
	}
	
	function controlOffsets(elapsed:Float):Bool
	{
		if (FlxG.mouse.pressedRight && !FlxG.mouse.pressedMiddle)
		{
			if (FlxG.mouse.justPressedRight)
			{
				addUndoAction(DRAGGED, character, [character.animOffset.x, character.animOffset.y]);
			}
			character.animOffset.x -= FlxG.mouse.deltaViewX;
			character.animOffset.y -= FlxG.mouse.deltaViewY;
			
			return true;
		}
		
		if (isTextFieldFocused) return false;
		
		final moveDistance = FlxG.keys.pressed.SHIFT ? 10 : 1;
		
		if (FlxG.keys.justPressed.LEFT)
		{
			character.animOffset.x += moveDistance;
			return true;
		}
		else if (FlxG.keys.justPressed.DOWN)
		{
			character.animOffset.y -= moveDistance;
			return true;
		}
		else if (FlxG.keys.justPressed.UP)
		{
			character.animOffset.y += moveDistance;
			return true;
		}
		else if (FlxG.keys.justPressed.RIGHT)
		{
			character.animOffset.x -= moveDistance;
			return true;
		}
		
		return false;
	}
	
	override function startOutro(onOutroComplete:() -> Void)
	{
		FlxG.sound.muteKeys = ClientPrefs.muteKeys;
		FlxG.sound.volumeDownKeys = ClientPrefs.volumeDownKeys;
		FlxG.sound.volumeUpKeys = ClientPrefs.volumeUpKeys;
		
		super.startOutro(onOutroComplete);
	}
	
	function playSings()
	{
		final isAlt = FlxG.keys.pressed.SHIFT;
		final isCtrl = FlxG.keys.pressed.CONTROL;
		
		inline function playSing(anim)
		{
			if (isAlt || isCtrl) anim = anim + (isCtrl ? 'miss' : '-alt');
			
			if (!character.hasAnim(anim)) return;
			
			character.playAnim(anim, true);
			uiElements.animationList.animationList.selectItemBy((item) -> return item.id == anim);
			_disableFocusLater = true;
		}
		
		if (FlxG.keys.justPressed.A)
		{
			playSing('singLEFT');
		}
		else if (FlxG.keys.justPressed.W)
		{
			playSing('singUP');
		}
		else if (FlxG.keys.justPressed.S)
		{
			playSing('singDOWN');
		}
		else if (FlxG.keys.justPressed.D)
		{
			playSing('singRIGHT');
		}
		else if (FlxG.keys.justPressed.SPACE)
		{
			dance();
		}
		
		if (character.isAnimNull()) return;
		
		if ((FlxG.keys.justPressed.Z || FlxG.keys.justPressed.X))
		{
			character.pauseAnim();
			character.animCurFrame = FlxMath.wrap(character.animCurFrame + (FlxG.keys.justPressed.Z ? -1 : 1), 0, character.getAnimNumFrames() - 1);
		}
		
		if (FlxG.keys.justPressed.C)
		{
			character.playAnim(character.getAnimName(), true);
		}
	}
	
	function controlCamera(elapsed:Float)
	{
		if (FlxG.keys.pressed.E && FlxG.camera.zoom < 3)
		{
			FlxG.camera.zoom += elapsed * FlxG.camera.zoom;
		}
		if (FlxG.keys.pressed.Q && FlxG.camera.zoom > 0.1)
		{
			FlxG.camera.zoom -= elapsed * FlxG.camera.zoom;
		}
		
		final speedMult = FlxG.keys.pressed.SHIFT ? 2 : 1;
		
		if (FlxG.keys.pressed.I)
		{
			FlxG.camera.scroll.y -= 200 * elapsed * speedMult;
		}
		else if (FlxG.keys.pressed.K)
		{
			FlxG.camera.scroll.y += 200 * elapsed * speedMult;
		}
		
		if (FlxG.keys.pressed.J)
		{
			FlxG.camera.scroll.x -= 200 * elapsed * speedMult;
		}
		if (FlxG.keys.pressed.L)
		{
			FlxG.camera.scroll.x += 200 * elapsed * speedMult;
		}
		
		if (FlxG.mouse.justReleasedMiddle) isCameraDragging = false;
		
		if (ToolKitUtils.isHaxeUIHovered(camHUD) && !isCameraDragging) return;
		
		if (FlxG.mouse.justPressedMiddle)
		{
			isCameraDragging = true;
			FlxG.sound.play(Paths.sound('ui/mouseMiddleClick'));
		}
		
		if (FlxG.mouse.pressedMiddle && FlxG.mouse.justMoved)
		{
			FlxG.camera.scroll.x -= FlxG.mouse.deltaViewX * speedMult;
			FlxG.camera.scroll.y -= FlxG.mouse.deltaViewY * speedMult;
		}
		
		if (FlxG.mouse.wheel != 0)
		{
			FlxG.camera.zoom += FlxG.mouse.wheel * (0.1 * FlxG.camera.zoom);
		}
		
		FlxG.camera.zoom = FlxMath.bound(FlxG.camera.zoom, 0.1, 6);
	}
	
	function refreshCharDropDown() // rewrite this
	{
		var characterList:Array<String> = [];
		
		#if MODS_ALLOWED
		var dir = Paths.listAllFilesInDirectory('data/characters/');
		for (i in Paths.listAllFilesInDirectory('characters/'))
			dir.push(i);
			
		for (file in dir)
		{
			if (file.endsWith('.json') || file.endsWith('.xml'))
			{
				var charToCheck:String = file.withoutDirectory().withoutExtension();
				
				if (!characterList.contains(charToCheck)) characterList.push(charToCheck);
			}
		}
		#else
		characterList = CoolUtil.coolTextFile(Paths.txt('characterList'));
		#end
		
		uiElements.toolBar.characterDropdown.populateList([for (i in characterList) ToolKitUtils.makeSimpleDropDownItem(i)]);
		uiElements.toolBar.characterDropdown.dataSource.sort(null, ASCENDING);
	}
	
	function updateDialogBox()
	{
		if (character == null) return;
		
		uiElements.characterDialogBox.flipXCheckbox.selected = character.originalFlipX;
		uiElements.characterDialogBox.vSliceSusCheckbox.selected = character.vSliceSustains;
		uiElements.characterDialogBox.ghostEnabledCheckbox.selected = character.ghostsEnabled;
		uiElements.characterDialogBox.antialiasingCheckbox.value = !character.noAntialiasing;
		uiElements.characterDialogBox.scaledOffsetsCheckbox.value = character.scalableOffsets;
		
		uiElements.characterDialogBox.healthColourPicker.value = character.healthColour;
		
		uiElements.characterDialogBox.scaleStepper.value = character.jsonScale;
		uiElements.characterDialogBox.singLengthStepper.value = character.singDuration;
		uiElements.characterDialogBox.characterXStepper.value = character.positionArray[0];
		uiElements.characterDialogBox.characterYStepper.value = character.positionArray[1];
		
		uiElements.characterDialogBox.characterCamXStepper.value = character.cameraPosition[0];
		uiElements.characterDialogBox.characterCamYStepper.value = character.cameraPosition[1];
		
		uiElements.characterDialogBox.imageFileTextField.value = character.imageFile;
		uiElements.characterDialogBox.healthIconTextField.value = character.healthIcon;
		
		uiElements.characterDialogBox.danceEveryStepper.value = character.danceEveryNumBeats;
		
		updateHealthIcon();
		
		// extra tab
		uiElements.characterDialogBox.gameoverCharTextField.value = character.gameoverCharacter ?? '';
		uiElements.characterDialogBox.gameoverConfirmDeathSoundTextField.value = character.gameoverConfirmDeathSound ?? '';
		uiElements.characterDialogBox.gameoverInitialDeathSoundTextField.value = character.gameoverInitialDeathSound ?? '';
		uiElements.characterDialogBox.gameoverLoopDeathSoundTextField.value = character.gameoverLoopDeathSound ?? '';
		
		// animations tab
		uiElements.characterDialogBox.animationsDropdown.selectItemBy((item) -> return item.id == character.getAnimName());
		
		fillAnimationFields(character.getAnimName());
		
		// this isnt dialogbox!
		
		uiElements.animationList.animationList.selectItemBy((item) -> return item.id == character.getAnimName());
		
		uiElements.toolBar.isPlayerCheckBox.selected = character.isPlayer;
	}
	
	function fillAnimationFields(?animationName:String)
	{
		var anim:Null<AnimationInfo> = null;
		
		if (animationName != null)
		{
			for (i in character.animations)
			{
				if (i.anim == animationName)
				{
					anim = i;
					break;
				}
			}
		}
		
		final animName = anim?.anim ?? '';
		final prefix = anim?.name ?? '';
		final indices = anim?.indices ?? [];
		final loops = anim?.loop ?? false;
		final framerate = anim?.fps ?? 24;
		
		final flipX = anim?.flipX ?? false;
		final flipY = anim?.flipY ?? false;
		
		uiElements.characterDialogBox.animationNameTextField.value = animName;
		uiElements.characterDialogBox.animationPrefixTextField.value = prefix;
		uiElements.characterDialogBox.animationIndicesTextField.value = (indices.length > 0 ? indices.join(',') : '');
		uiElements.characterDialogBox.animationLoopCheckbox.value = loops;
		uiElements.characterDialogBox.animationFramerateStepper.value = framerate;
		
		uiElements.characterDialogBox.flipXAnimCheckbox.value = flipX;
		uiElements.characterDialogBox.flipYAnimCheckbox.value = flipY;
	}
	
	inline function dance()
	{
		if (character == null) return;
		
>>>>>>> upstream/dev
		character.debugMode = false;
		character.dance(true);
		character.debugMode = true;
		character.color = FlxColor.WHITE;
		if (!character.isAnimNull()) characterFakeAnim = character.getAnimName();
		refreshCardStyles();
	}

	inline function setGhostTint(g:Character, blend:Bool)
	{
		final off = blend ? 125 : 0;
		g.colorTransform.redOffset = g.colorTransform.greenOffset = g.colorTransform.blueOffset = off;
	}

	function poseGhost(g:Character, anim:String)
	{
		if (!g.hasAnim(anim)) return;
		g.playAnim(anim, true);
		g.pauseAnim();
		g.animCurFrame = Std.int(Math.max(0, g.getAnimNumFrames() - 1));
	}

	function toggleGhost(anim:String)
	{
		if (character == null || anim.length == 0) return;
		if (ghostAnims.contains(anim)) { removeGhost(anim); refreshCardStyles(); return; }
		if (!character.hasAnim(anim)) return;
		addGhost(anim);
		refreshCardStyles();
	}

	function addGhost(anim:String)
	{
		if (character == null || ghostSprites.exists(anim)) return;
		var g = try new Character(characterId, character.isPlayer) catch (_:Dynamic) new Character('bf', character.isPlayer);
		g.debugMode = true;
		g.loadAtlas(character.imageFile);
		clearSpriteAnims(g);
		for (i in character.animations)
		{
			addAnimTo(g, i.anim, i.name, i.fps, !!i.loop, i.indices, i.flipX ?? false, i.flipY ?? false);
			final o = safeOffsets(i);
			g.addOffset(i.anim, o[0], o[1]);
		}
		g.setPosition(character.x, character.y);
		g.scale.copyFrom(character.scale);
		g.updateHitbox();
		g.flipX = character.flipX;
		g.antialiasing = character.antialiasing;
		g.color = 0xFFAEAEAE;
		g.alpha = ghostAlpha;
		setGhostTint(g, ghostBlend);
		poseGhost(g, anim);
		g.zIndex = ghostInFront ? 10 : -1;
		charLayer.add(g);
		ghostAnims.push(anim);
		ghostSprites.set(anim, g);
		updateGhostLayering();
	}

	function removeGhost(anim:String)
	{
		ghostAnims.remove(anim);
		final g = ghostSprites.get(anim);
		if (g == null) return;
		charLayer.remove(g, true);
		g.destroy();
		ghostSprites.remove(anim);
	}

	function clearGhosts()
	{
		for (g in ghostSprites) { charLayer.remove(g, true); g.destroy(); }
		ghostSprites.clear();
		ghostAnims.resize(0);
		refreshCardStyles();
	}

	function rebuildActiveGhosts()
	{
		if (ghostAnims.length == 0 || character == null) return;
		final saved = ghostAnims.copy();
		clearGhosts();
		for (a in saved) if (character.hasAnim(a)) addGhost(a);
	}

	function syncGhosts()
	{
		if (character == null || ghostAnims.length == 0) return;
		for (anim => g in ghostSprites)
		{
			g.setPosition(character.x, character.y);
			g.flipX = character.flipX;
			g.antialiasing = character.antialiasing;
			if (g.scale.x != character.scale.x || g.scale.y != character.scale.y)
			{
				g.scale.copyFrom(character.scale);
				g.updateHitbox();
				poseGhost(g, anim);
			}
		}
	}

	function updateGhostLayering()
	{
		if (character != null) character.zIndex = 0;
		for (g in ghostSprites) g.zIndex = ghostInFront ? 10 : -1;
		charLayer.sort(SortUtil.sortByZ, flixel.util.FlxSort.ASCENDING);
	}

	#if (MODS_ALLOWED && sys)
	function collectFiles(dir:String, out:Array<String>)
	{
		if (!FileSystem.exists(dir) || !FileSystem.isDirectory(dir)) return;
		for (entry in FileSystem.readDirectory(dir))
		{
			final full = Path.join([dir, entry]);
			if (FileSystem.isDirectory(full)) collectFiles(full, out);
			else out.push(full);
		}
	}
	#end

	function listCharacterFiles():Array<String>
	{
		#if (MODS_ALLOWED && sys)
		final out:Array<String> = [];
		collectFiles(getModSubDir('data/characters'), out);
		collectFiles(getModSubDir('characters'), out);
		return out;
		#else
		return Paths.listAllFilesInDirectory('data/characters/').concat(Paths.listAllFilesInDirectory('characters/'));
		#end
	}

	function refreshCharDropDown()
	{
		var list:Array<String> = [];
		#if MODS_ALLOWED
		for (f in listCharacterFiles())
		{
			final low = f.toLowerCase();
			if (low.endsWith('.json') || low.endsWith('.xml'))
			{
				final id = f.withoutDirectory().withoutExtension();
				if (!list.contains(id)) list.push(id);
			}
		}
		#else
		list = CoolUtil.coolTextFile(Paths.txt('characterList'));
		#end
		runSilent(() -> {
			charDropDown.populateList([for (i in list) ToolKitUtils.makeSimpleDropDownItem(i)]);
			if (list.length > 0) charDropDown.dataSource.sort(null, ASCENDING);
			if (list.contains(characterId)) charDropDown.selectItemBy((i) -> i.id == characterId);
			else
			{
				charDropDown.selectedItem = null;
				charDropDown.text = characterId;
			}
		});
	}

	function spawnCharacter(reload:Bool = false)
	{
		final isOpp = (characterId != 'bf' && !characterId.startsWith('bf-') && !characterId.endsWith('-player') && !characterId.endsWith('-playable') && !characterId.endsWith('-dead'))
			|| characterId.endsWith('-opponent') || characterId.startsWith('gf-') || characterId.endsWith('-gf') || characterId == 'gf';

		clearGhosts();
		expandedAnim = null;
		final isPlayer = reload && character != null ? character.isPlayer : !isOpp;

		try
		{
			if (character == null)
			{
				character = new Character(characterId, isPlayer);
				character.zIndex = 0;
				character.debugMode = true;
				charLayer.add(character);
			}
			else
			{
				character.isPlayer = isPlayer;
				character.loadFile(CharacterParser.fetchInfo(characterId));
				character.zIndex = 0;
			}
		}
		catch (_:Dynamic)
		{
			FlxG.sound.play(Paths.sound('ui/error'));
			ToolKitUtils.makeNotification('Load Error', 'Could not load "$characterId".', Warning);
			return;
		}

		if (!reload && character.isPlayerInEditor != null && isPlayer != character.isPlayerInEditor)
		{
			character.isPlayer = !character.isPlayer;
			syncFlip();
		}
		character.alternatingDance = null;
		character.color = FlxColor.WHITE;
		characterBounds.target = character;
		currentCharacterPath = findExistingCharacterPath(characterId, '.json');
		characterFakeAnim = character.animations.length > 0 ? character.animations[0].anim : '';
		resetActions();
		positionCharacter();
		syncPropsUI();
		rebuildAnimRows();
		if (character.animations.length == 0) autoDetectAnimations(true, false);
		FlxTimer.wait(0, () -> {
			if (character == null) return;
			if (characterFakeAnim.length > 0) playAnimation(characterFakeAnim, false);
			else dance();
		});
	}

	function loadTemplate()
	{
		if (character == null) { character = new Character(0, 0, 'dad'); charLayer.add(character); }
		clearGhosts();
		expandedAnim = null;
		character.loadFile({
			animations: [
				{anim: 'idle', name: 'Dad idle dance', fps: 24, loop: false, indices: [], offsets: [0, 0]},
				{anim: 'singLEFT', name: 'Dad Sing Note LEFT', fps: 24, loop: false, indices: [], offsets: [0, 0]},
				{anim: 'singDOWN', name: 'Dad Sing Note DOWN', fps: 24, loop: false, indices: [], offsets: [0, 0]},
				{anim: 'singUP', name: 'Dad Sing Note UP', fps: 24, loop: false, indices: [], offsets: [0, 0]},
				{anim: 'singRIGHT', name: 'Dad Sing Note RIGHT', fps: 24, loop: false, indices: [], offsets: [0, 0]}
			],
			no_antialiasing: false, image: 'characters/DADDY_DEAREST', position: [0, 0],
			healthicon: 'face', flip_x: false, vslice_sustains: false, healthbar_colour: FlxColor.GRAY,
			camera_position: [0, 0], sing_duration: 6.1, scale: 1, dance_every: 2, scalableOffsets: true
		});
		character.debugMode = true;
		character.recalculateDanceIdle();
		characterId = 'dad';
		currentCharacterPath = null;
		characterFakeAnim = 'idle';
		positionCharacter();
		syncPropsUI();
		rebuildAnimRows();
		refreshCharDropDown();
		playAnimation('idle', false);
		resetActions();
		nonUndoDirty = true;
		focusOnCharacter(false);
	}

	function reloadCharacter(rawPath:String, forceAutoDetect:Bool, replaceAllOnAuto:Bool = true)
	{
		final p = rawPath.trim();
		if (p.length == 0 || character == null) return;
		for (sheet in p.split(',')) invalidateSpriteCache(sheet);
		final prevAnims = snapshotAnimations();
		final prevImage = character.imageFile;
		character.imageFile = p;
		try { character.loadAtlas(p); }
		catch (_:Dynamic)
		{
			character.imageFile = prevImage;
			ToolKitUtils.makeNotification('Reload Failed', 'Could not load "$p".', Warning);
			return;
		}
		clearSpriteAnims(character);
		var valid = 0;
		for (a in prevAnims)
		{
			addAnimTo(character, a.anim, a.name, a.fps, !!a.loop, a.indices, a.flipX ?? false, a.flipY ?? false);
			if (character.hasAnim(a.anim)) valid++;
		}
		character.recalculateDanceIdle();
		rebuildActiveGhosts();
		nonUndoDirty = true;
		if (forceAutoDetect || valid == 0)
		{
			autoDetectAnimations(replaceAllOnAuto || valid == 0, false);
			character.updateHitbox();
			return;
		}
		rebuildAnimRows();
		if (characterFakeAnim.length > 0) playAnimation(characterFakeAnim, false);
		else dance();
		character.updateHitbox();
		ToolKitUtils.makeNotification('Sprite Reloaded', 'Loaded "$p" ($valid/${prevAnims.length} valid).', valid < prevAnims.length ? Warning : Success);
	}

	inline function positionCharacter()
	{
		if (character == null) return;
		final p = character.isPlayer ? bfPos : dadPos;
		character.setPosition(p.x + character.positionArray[0], p.y + character.positionArray[1]);
	}

	inline function positionPointer()
	{
		if (character == null) return;
		final mid = character.getMidpoint();
		cameraPointer.setPosition(
			mid.x + (character.isPlayer ? -(100 + character.cameraPosition[0]) : 100 + character.cameraPosition[0]) - cameraPointer.width * 0.5,
			mid.y - 100 + character.cameraPosition[1] - cameraPointer.height * 0.5
		);
		mid.put();
	}

	inline function clearSpriteAnims(target:Character)
		@:privateAccess { target.animation.destroyAnimations(); target.animation._curAnim = null; }

	function addAnimTo(target:Character, name:String, prefix:String, fps:Int, loops:Bool, ?indices:Array<Int>, fx:Bool = false, fy:Bool = false)
	{
		if (indices != null && indices.length > 0) target.addAnimByIndices(name, prefix, indices, fps, loops, fx, fy);
		else target.addAnimByPrefix(name, prefix, fps, loops, fx, fy);
		if (!target.hasAnim(name)) target.addOffset(name, 0, 0);
	}

	inline function cloneAnim(a:AnimationInfo):AnimationInfo
	{
		return {
			anim: a.anim, name: a.name, fps: a.fps, loop: !!a.loop,
			indices: a.indices != null ? a.indices.copy() : [],
			offsets: safeOffsets(a), flipX: a.flipX ?? false, flipY: a.flipY ?? false
		};
	}

	inline function snapshotAnimations():Array<AnimationInfo>
		return character == null ? [] : [for (a in character.animations) cloneAnim(a)];

	function applyAnimationSet(anims:Array<AnimationInfo>, ?keepAnim:String)
	{
		if (character == null) return;
		clearSpriteAnims(character);
		character.animations = [];
		character.animOffsets.clear();
		for (a in anims)
		{
<<<<<<< HEAD
			final c = cloneAnim(a);
			addAnimTo(character, c.anim, c.name, c.fps, c.loop, c.indices, c.flipX, c.flipY);
			character.animations.push(c);
			character.addOffset(c.anim, c.offsets[0], c.offsets[1]);
		}
		character.recalculateDanceIdle();
		rebuildActiveGhosts();
		rebuildAnimRows();
		if (keepAnim != null && keepAnim.length > 0 && Lambda.exists(character.animations, (a) -> a.anim == keepAnim)) playAnimation(keepAnim, false);
		else if (character.animations.length > 0) playAnimation(character.animations[0].anim, false);
		else dance();
=======
			characterGhost = new Character(characterId, character.isPlayer);
			
			charLayer.insert(0, characterGhost);
			characterGhost.debugMode = true;
			characterGhost.useRenderTexture = true;
		}
		
		characterGhost.loadAtlas(character.imageFile);
		
		inline function addGhostAnim(name:String, prefix:String, fps:Int, loops:Bool, ?indices:Array<Int>, ?flipX:Bool, ?flipY:Bool)
		{
			flipX ??= false;
			flipY ??= false;
			if (indices != null && indices.length != 0) characterGhost.addAnimByIndices(name, prefix, indices, fps, loops, flipX, flipY);
			else characterGhost.addAnimByPrefix(name, prefix, fps, loops, flipX, flipY);
			
			if (!characterGhost.hasAnim(name)) characterGhost.addOffset(name, 0, 0);
		}
		
		for (i in character.animations)
		{
			addGhostAnim(i.anim, i.name, i.fps, i.loop, i.indices, i.flipX, i.flipY);
		}
		
		characterGhost.x = character.x;
		characterGhost.y = character.y;
		
		characterGhost.scale.copyFrom(character.scale);
		
		characterGhost.flipX = character.flipX;
		
		// this part isnt final...
		characterGhost.playAnim(character.getAnimName());
		characterGhost.pauseAnim();
		characterGhost.animCurFrame = character.animCurFrame;
		
		characterGhost.offset.copyFrom(character.offset);
		characterGhost.spriteOffset.copyFrom(character.spriteOffset);
		characterGhost.animOffset.copyFrom(character.animOffset);
		
		characterGhost.alpha = uiElements.toolBar.ghostAlphaSlider.value;
		updateGhostLayering();
		// copy highlight
		
		final offset = uiElements.toolBar.ghostBlend.value ? 125 : 0;
		
		characterGhost.colorTransform.redOffset = offset;
		characterGhost.colorTransform.greenOffset = offset;
		characterGhost.colorTransform.blueOffset = offset;
>>>>>>> upstream/dev
	}

	function parseIndices(raw:String):Array<Int>
	{
		final out:Array<Int> = [];
		if (raw == null || raw.trim().length == 0) return out;
		for (part in raw.split(','))
		{
			final tok = part.trim();
			if (tok.length == 0) continue;
			final sep = tok.contains('..') ? '..' : (tok.contains('-') ? '-' : null);
			if (sep != null)
			{
				final b = tok.split(sep);
				final s = b.length == 2 ? Std.parseInt(b[0].trim()) : null;
				final e = b.length == 2 ? Std.parseInt(b[1].trim()) : null;
				if (s != null && e != null && s >= 0 && e >= 0)
				{
					final st = s <= e ? 1 : -1;
					var i = s;
					while (true) { out.push(i); if (i == e) break; i += st; }
					continue;
				}
			}
			final v = Std.parseInt(tok);
			if (v != null && v >= 0) out.push(v);
		}
		return out;
	}
<<<<<<< HEAD

	function getAnimPrefixesFromSprite(sprite:Character):Array<String>
	{
		final out:Array<String> = [];
		if (sprite == null || sprite.frames == null || sprite.frames.frames == null) return out;
		for (fr in sprite.frames.frames)
		{
			if (fr == null || fr.name == null) continue;
			final raw = fr.name.endsWith('.png') ? fr.name.substr(0, fr.name.length - 4) : fr.name;
			var p = RE_DIGITS_4.match(raw) ? RE_DIGITS_4.replace(raw, '') : RE_DIGITS.replace(raw, '');
			if (p.length == 0) p = raw;
			if (!out.contains(p)) out.push(p);
=======
	
	function saveCharToFile(dialog:Bool = true)
	{
		final json =
			{
				"animations": character.animations,
				"image": character.imageFile,
				"scale": character.jsonScale,
				"sing_duration": character.singDuration,
				"healthicon": character.healthIcon,
				"position": character.positionArray,
				"camera_position": character.cameraPosition,
				"flip_x": character.originalFlipX,
				"vslice_sustains": character.vSliceSustains,
				"ghosts_enabled": character.ghostsEnabled,
				"no_antialiasing": character.noAntialiasing,
				"healthbar_colour": character.healthColour,
				"scalableOffsets": character.scalableOffsets,
				"dance_every": character.danceEveryNumBeats,
				"_editor_isPlayer": character.isPlayer,
				
				"gameover_character": character.gameoverCharacter,
				"gameover_intial_sound": character.gameoverInitialDeathSound,
				"gameover_loop_sound": character.gameoverLoopDeathSound,
				"gameover_confirm_sound": character.gameoverConfirmDeathSound
			};
			
		final dataToSave:String = Json.stringify(json, "\t");
		
		if (dataToSave.length > 0)
		{
			if (dialog)
			{
				function onFileSave(path:String)
				{
					final char = path.withoutDirectory().withoutExtension();
					
					// sets current dropdown/selected character to the newly saved file
					// but ONLY if its within ur mod directory, that way it doesnt mess up dropdown stuff
					if (path.contains(Mods.currentModDirectory))
					{
						characterId = char;
						characterPath = CharacterParser.findCharacterPath(char);
						uiElements.toolBar.characterDropdown.id = uiElements.toolBar.characterDropdown.text = char;
					}
					
					ToolKitUtils.makeNotification('Character File Saving', 'Character ($char) was successfully saved.', Success);
					FlxG.sound.play(Paths.sound('ui/success'));
				}
				
				function onFileCancel()
				{
					ToolKitUtils.makeNotification('Character File Saving', 'Character saving was canceled.', Info);
					FlxG.sound.play(Paths.sound('ui/warn'));
				}
				
				FileUtil.saveFile(dataToSave, '$characterId.json', onFileSave, onFileCancel);
			}
			else
			{
				ToolKitUtils.makeNotification('Character File Saving', 'Character ($characterId) was successfully saved.', Success);
				FlxG.sound.play(Paths.sound('ui/success'));
				
				FileUtil.saveFileToPath(dataToSave, characterPath);
			}
>>>>>>> upstream/dev
		}
		out.sort((a, b) -> {
			final d = a.length - b.length;
			if (d != 0) return d;
			final am = a.toLowerCase().contains('miss');
			final bm = b.toLowerCase().contains('miss');
			return am == bm ? 0 : (am ? 1 : -1);
		});
		return out;
	}

	function splitTokens(s:String):Array<String>
	{
		s = RE_CAMEL_1.replace(s, '$1 $2');
		s = RE_CAMEL_2.replace(s, '$1 $2');
		s = RE_CAMEL_3.replace(s, '$1 $2');
		s = RE_NON_ALNUM.replace(s, ' ').toLowerCase().trim();
		return s.length == 0 ? [] : s.split(' ');
	}

	function matchKw(tokens:Array<String>, lower:String, kw:String, sub:Bool):Int
	{
		if (tokens.contains(kw)) return 100;
		if (!sub || kw.length < 2) return 0;
		for (bad in FALSE_POSITIVES) if (lower.contains(bad)) return 0;
		return lower.contains(kw) ? 30 : 0;
	}

	function findBestPrefix(prefixes:Array<String>, used:Array<String>, spec:AnimDetectSpec):Null<String>
	{
		for (sub in [false, true])
		{
			var best:Null<String> = null;
			var bestScore:Float = -1;
			for (p in prefixes)
			{
				if (used.contains(p)) continue;
				final toks = splitTokens(p);
				if (toks.length == 0) continue;
				var blocked = false;
				for (ex in spec.exclude) if (toks.contains(ex)) { blocked = true; break; }
				if (blocked) continue;
				final low = p.toLowerCase();
				var incScore = 0;
				for (inc in spec.include) { final s = matchKw(toks, low, inc, sub); if (s > incScore) incScore = s; }
				if (incScore <= 0 && spec.fallbackIdle)
					for (ai in ['dance', 'dancing']) { final s = matchKw(toks, low, ai, false); if (s > 0) { incScore = s - 25; break; } }
				if (incScore <= 0) continue;
				var secScore = 0;
				if (spec.secondary.length > 0)
				{
					for (sec in spec.secondary) { final s = matchKw(toks, low, sec, sub); if (s > secScore) secScore = s; }
					if (secScore <= 0) continue;
				}
				var total:Float = incScore + secScore - p.length * 0.1;
				for (pref in spec.prefer) if (toks.contains(pref)) total += 20;
				if (total > bestScore) { bestScore = total; best = p; }
			}
			if (best != null) return best;
		}
		return null;
	}

	static function sp(t:String, inc:String, sec:String = '', exc:String = '', pref:String = '', idle:Bool = false, loop:Bool = false):AnimDetectSpec
	{
		return {
			target: t,
			include: inc.length > 0 ? inc.split(',') : [],
			secondary: sec.length > 0 ? sec.split(',') : [],
			exclude: exc.length > 0 ? exc.split(',') : [],
			prefer: pref.length > 0 ? pref.split(',') : [],
			fallbackIdle: idle,
			defaultLoop: loop
		};
	}

	static function getDetectSpecs():Array<AnimDetectSpec>
	{
		if (cachedDetectSpecs != null) return cachedDetectSpecs;
		final sx = 'miss,alt,death,dead,loop,end,dance,dancing,attack,dodge,hurt,scared,hey';
		return cachedDetectSpecs = [
			sp('singLEFTmiss', 'left', 'miss', 'alt,dance,dancing', 'sing,note'),
			sp('singDOWNmiss', 'down', 'miss', 'alt,dance,dancing', 'sing,note'),
			sp('singUPmiss', 'up', 'miss', 'alt,dance,dancing', 'sing,note'),
			sp('singRIGHTmiss', 'right', 'miss', 'alt,dance,dancing', 'sing,note'),
			sp('singLEFT-alt', 'left', 'alt', 'miss,dance,dancing', 'sing,note'),
			sp('singDOWN-alt', 'down', 'alt', 'miss,dance,dancing', 'sing,note'),
			sp('singUP-alt', 'up', 'alt', 'miss,dance,dancing', 'sing,note'),
			sp('singRIGHT-alt', 'right', 'alt', 'miss,dance,dancing', 'sing,note'),
			sp('danceLeft', 'dance,dancing', 'left', 'miss,alt,note,sing', 'dance'),
			sp('danceRight', 'dance,dancing', 'right', 'miss,alt,note,sing', 'dance'),
			sp('singLEFT', 'left', '', sx, 'sing,note,pose'),
			sp('singDOWN', 'down', '', sx, 'sing,note,pose'),
			sp('singUP', 'up', '', sx, 'sing,note,pose'),
			sp('singRIGHT', 'right', '', sx, 'sing,note,pose'),
			sp('idle-alt', 'idle', 'alt', 'miss,loop,death,dead,left,right,up,down', 'idle,alt'),
			sp('idle-loop', 'idle', 'loop', 'miss,alt,death,dead,left,right,up,down', 'idle,loop', false, true),
			sp('deathLoop', 'death,dead', 'loop', 'confirm,start,first', 'death,loop', false, true),
			sp('deathConfirm', 'death,dead', 'confirm', 'loop,start,first', 'death,confirm'),
			sp('firstDeath', 'dies,die,death,dead', '', 'loop,confirm', 'first,dies,death'),
			sp('scared', 'scared,shaking,shake,fear,afraid', '', 'miss,death,dead', 'scared,fear'),
			sp('hey', 'hey,cheer,peace,victory', '', 'miss,death,dead', 'hey,cheer'),
			sp('pre-attack', 'attack', 'pre', 'miss,death', 'pre,attack'),
			sp('attack', 'attack,shoot,slash,punch,kick', '', 'pre,miss,death', 'attack'),
			sp('dodge', 'dodge,evade', '', 'miss,death', 'dodge'),
			sp('hurt', 'hurt,damage,pain', '', 'miss,death', 'hurt'),
			sp('idle', 'idle,stand,breath,wait,bop', '', 'miss,alt,loop,death,dead,shake,shaking,scared,left,right,up,down,start,end', 'idle', true)
		];
	}

	function guessPrefixForAnimName(name:String, prefixes:Array<String>, used:Array<String>):Null<String>
	{
		final low = name.toLowerCase();
		for (spec in getDetectSpecs()) if (spec.target.toLowerCase() == low) return findBestPrefix(prefixes, used, spec);
		return findBestPrefix(prefixes, used, sp(name, splitTokens(name).join(','), '', '', '', false, low.contains('loop')));
	}

	function autoDetectAnimations(replaceAll:Bool, autoSave:Bool)
	{
		if (character == null) return;
		final prefixes = getAnimPrefixesFromSprite(character);
		if (prefixes.length == 0) { ToolKitUtils.makeNotification('Auto-Detect', 'No atlas frames found.', Warning); return; }

		final prev = snapshotAnimations();
		final existing:Map<String, AnimationInfo> = [for (a in prev) a.anim => a];
		final used:Array<String> = [];
		final out:Array<AnimationInfo> = [];
		final danceHits:Map<String, String> = [];
		var added = 0;
		var fixed = 0;
		var addedDance = false;

		if (!replaceAll)
		{
			for (a in prev)
			{
				if (character.hasAnim(a.anim)) { out.push(cloneAnim(a)); if (a.name != null && !used.contains(a.name)) used.push(a.name); }
				else
				{
					final c = cloneAnim(a);
					final fix = guessPrefixForAnimName(a.anim, prefixes, used);
					if (fix != null) { c.name = fix; used.push(fix); fixed++; }
					out.push(c);
				}
			}
		}

		for (spec in getDetectSpecs())
		{
			if (!replaceAll && existing.exists(spec.target)) continue;
			if (spec.target == 'danceLeft' || spec.target == 'danceRight')
			{
				final m = findBestPrefix(prefixes, used, spec);
				if (m != null) danceHits.set(spec.target, m);
				if (danceHits.exists('danceLeft') && danceHits.exists('danceRight') && !addedDance)
				{
					addedDance = true;
					for (dk in ['danceLeft', 'danceRight'])
					{
						final p = danceHits.get(dk);
						used.push(p);
						out.push(makeAnimEntry(dk, p, replaceAll ? existing.get(dk) : null));
						added++;
					}
				}
				continue;
			}
			if (spec.target == 'idle' && addedDance) continue;
			final m = findBestPrefix(prefixes, used, spec);
			if (m == null) continue;
			used.push(m);
			out.push(makeAnimEntry(spec.target, m, replaceAll ? existing.get(spec.target) : null, spec.defaultLoop));
			added++;
		}

		if (added == 0 && fixed == 0) { ToolKitUtils.makeNotification('Auto-Detect', 'All detectable animations already mapped.', Info); return; }

		final indexed = [for (i in 0...out.length) {idx: i, a: out[i]}];
		indexed.sort((x, y) -> {
			final rx = CANONICAL_ORDER.indexOf(x.a.anim);
			final ry = CANONICAL_ORDER.indexOf(y.a.anim);
			final dx = (rx >= 0 ? rx : 999) - (ry >= 0 ? ry : 999);
			return dx != 0 ? dx : x.idx - y.idx;
		});
		applyAnimationSet([for (it in indexed) it.a], characterFakeAnim);
		pushUndo(CAnimBulkChange(prev, snapshotAnimations()));
		var msg = replaceAll ? 'Detected $added anim(s).' : 'Added $added, repaired $fixed anim(s).';
		if (autoSave && findExistingCharacterPath(characterId, '.json') != null && saveJson(true)) msg += ' Saved directly.';
		notifyDone('Auto-Detect', msg);
	}

	function findExistingCharacterPath(charName:String, ext:String):Null<String>
	{
		#if sys
		final lowExt = ext.toLowerCase();
		for (f in listCharacterFiles())
		{
			final n = f.replace('\\', '/');
			if (n.toLowerCase().endsWith(lowExt) && n.withoutDirectory().withoutExtension() == charName && FileSystem.exists(n))
				return n;
		}
		#end
		return null;
	}

	function getDirectSavePath(ext:String):Null<String>
	{
		#if (MODS_ALLOWED && sys)
		if (ext == '.json' && currentCharacterPath != null && isPathInActiveMod(currentCharacterPath) && currentCharacterPath.toLowerCase().endsWith('.json'))
			return currentCharacterPath;
		return findExistingCharacterPath(characterId, ext) ?? getModSavePath(characterId, ext);
		#elseif sys
		if (ext == '.json' && currentCharacterPath != null && currentCharacterPath.toLowerCase().endsWith('.json'))
			return currentCharacterPath;
		return findExistingCharacterPath(characterId, ext);
		#else
		return null;
		#end
	}

	#if sys
	function tryWriteFile(path:String, content:String):Bool
	{
		try
		{
			final dir = Path.directory(path);
			if (dir != null && dir.length > 0 && !FileSystem.exists(dir)) FileSystem.createDirectory(dir);
			File.saveContent(path, content);
			return true;
		}
		catch (_:Dynamic) return false;
	}
	#end

	function buildJsonData():String
	{
		return Json.stringify({
			"animations": character.animations,
			"image": character.imageFile,
			"scale": character.jsonScale,
			"sing_duration": character.singDuration,
			"healthicon": character.healthIcon,
			"position": character.positionArray,
			"camera_position": character.cameraPosition,
			"flip_x": character.originalFlipX,
			"vslice_sustains": character.vSliceSustains,
			"no_antialiasing": character.noAntialiasing,
			"healthbar_colour": character.healthColour,
			"scalableOffsets": character.scalableOffsets,
			"dance_every": character.danceEveryNumBeats,
			"_editor_isPlayer": character.isPlayer,
			"gameover_character": character.gameoverCharacter,
			"gameover_intial_sound": character.gameoverInitialDeathSound,
			"gameover_loop_sound": character.gameoverLoopDeathSound,
			"gameover_confirm_sound": character.gameoverConfirmDeathSound
		}, "\t");
	}

	function saveJson(silent:Bool):Bool
	{
		if (character == null) return false;
		final data = buildJsonData();
		#if sys
		final path = getDirectSavePath('.json');
		if (path != null && tryWriteFile(path, data))
		{
			currentCharacterPath = path;
			markSaved();
			refreshCharDropDown();
			if (!silent) notifyDone('Save', 'Saved "$characterId" to "$path".');
			return true;
		}
		#end
		saveJsonAs();
		return false;
	}

	function saveJsonAs()
	{
		if (character == null) return;
		FileUtil.saveFile(buildJsonData(), '$characterId.json', (path:String) -> {
			characterId = path.withoutDirectory().withoutExtension();
			currentCharacterPath = path;
			markSaved();
			refreshCharDropDown();
			notifyDone('Save As', 'Saved "$characterId".');
		}, () -> {
			FlxG.sound.play(Paths.sound('ui/warn'));
			ToolKitUtils.makeNotification('Save As', 'Canceled.', Info);
		});
	}

	function exportCodenameXML()
	{
		if (character == null) return;
		final xml = Xml.createElement('character');
		xml.set('sprite', character.imageFile.replace('characters/', ''));
		xml.set('x', Std.string(character.positionArray[0]));
		xml.set('y', Std.string(character.positionArray[1]));
		xml.set('camx', Std.string(character.cameraPosition[0]));
		xml.set('camy', Std.string(character.cameraPosition[1]));
		if (character.jsonScale != 1) xml.set('scale', Std.string(character.jsonScale));
		if (character.originalFlipX) xml.set('flipX', 'true');
		if (character.noAntialiasing) xml.set('antialiasing', 'false');
		xml.set('icon', character.healthIcon ?? 'face');
		xml.set('color', '#' + StringTools.hex(character.healthColour & 0xFFFFFF, 6));
		if (character.singDuration != 4) xml.set('holdTime', Std.string(character.singDuration));
		if (character.isPlayer) xml.set('isPlayer', 'true');
		for (a in character.animations)
		{
			final ax = Xml.createElement('anim');
			final o = safeOffsets(a);
			ax.set('name', a.anim);
			ax.set('anim', a.name);
			ax.set('x', Std.string(o[0]));
			ax.set('y', Std.string(o[1]));
			ax.set('fps', Std.string(a.fps));
			ax.set('loop', !!a.loop ? 'true' : 'false');
			if (a.indices != null && a.indices.length > 0) ax.set('indices', a.indices.join(','));
			xml.addChild(ax);
		}
		final out = '<!DOCTYPE codename-engine-character>\n' + Printer.print(xml, true);
		#if sys
		final path = getDirectSavePath('.xml');
		if (path != null && tryWriteFile(path, out))
		{
			notifyDone('XML Export', 'Exported "$characterId.xml".');
			return;
		}
		#end
		FileUtil.saveFile(out, '$characterId.xml', (p:String) -> ToolKitUtils.makeNotification('XML Export', 'Exported "${p.withoutDirectory()}".', Success), () -> {});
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
		clearGhosts();
		resetActions();
		for (p in [dadPos, bfPos, gfPos, targetScroll, draggingOffset, dragStartOffset, dragStartCharPos, dragStartCamPos, _mouseWorld, clipboard]) p.put();
		_charRect.put();
		super.destroy();
		FunkinAssets.cache.clearStoredMemory();
		FunkinAssets.cache.clearUnusedMemory();
	}
<<<<<<< HEAD
}
=======
	
	final templateCharacterFile:CharacterInfo =
		{
			animations: [
				{
					loop: false,
					offsets: [
						0,
						0
					],
					fps: 24,
					anim: "idle",
					indices: [],
					name: "Dad idle dance"
				},
				{
					offsets: [
						0,
						0
					],
					indices: [],
					fps: 24,
					anim: "singLEFT",
					loop: false,
					name: "Dad Sing Note LEFT"
				},
				{
					offsets: [
						0,
						0
					],
					indices: [],
					fps: 24,
					anim: "singDOWN",
					loop: false,
					name: "Dad Sing Note DOWN"
				},
				{
					offsets: [
						0,
						0
					],
					indices: [],
					fps: 24,
					anim: "singUP",
					loop: false,
					name: "Dad Sing Note UP"
				},
				{
					offsets: [
						0,
						0
					],
					indices: [],
					fps: 24,
					anim: "singRIGHT",
					loop: false,
					name: "Dad Sing Note RIGHT"
				}
			],
			no_antialiasing: false,
			image: "characters/DADDY_DEAREST",
			position: [
				0,
				0
			],
			healthicon: "face",
			flip_x: false,
			vslice_sustains: false,
			ghosts_enabled: true,
			healthbar_colour: FlxColor.GRAY,
			camera_position: [
				0,
				0
			],
			sing_duration: 6.1,
			scale: 1,
			dance_every: 2,
			scalableOffsets: true
		};
}
>>>>>>> upstream/dev
