package funkin.states;

import funkin.backend.plugins.ModPlugin;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.addons.transition.FlxTransitionableState;
import flixel.group.FlxGroup;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import flixel.tweens.FlxTween;
import flixel.tweens.FlxEase;

import funkin.data.WeekData;
import funkin.objects.Alphabet;

@:nullSafety
class TitleState extends MusicBeatState
{
	public static var initialized:Bool = false;
	public static var closedState:Bool = false;
	
	var transitioning:Bool = false;
	
	var titleText:Null<FlxSprite> = null;
	
	var treeBase:Null<FlxSprite> = null;
	var treeGrass:Null<FlxSprite> = null;
	var treeLeaves:Null<FlxSprite> = null;
	var aiHappy:Null<FlxSprite> = null;
	var sky:Null<FlxSprite> = null;
	var treeback:Null<FlxSprite> = null;
	var treefore:Null<FlxSprite> = null;
	var clouds:Null<FlxSprite> = null;
	var bgsunoverlay:Null<FlxSprite> = null;
	var cube1:Null<FlxSprite> = null;
	var cube2:Null<FlxSprite> = null;
	var logo2:Null<FlxSprite> = null;
	
	public static function init():Void
	{
		FunkinAssets.cache.clearStoredMemory();
		FunkinAssets.cache.clearUnusedMemory();
		
<<<<<<< HEAD
		funkin.scripting.PluginsManager.prepareSignals();
		funkin.scripting.PluginsManager.populate();
		
=======
>>>>>>> upstream/dev
		if (FlxG.save.data.flashing == null && !FlashingState.leftState)
		{
			CoolUtil.setTransSkip();
			FlxG.switchState(FlashingState.new);
		}
	}
	
	override public function create():Void
	{
		init();
		
		initStateScript();
		
		if (!initialized)
		{
			FunkinSound.playMusic(Paths.music('freakyMenu'), 0);
			FlxG.sound.music.fadeIn(4, 0, 0.7);
		}
		
		Conductor.bpm = 102;
		
		sky = new FlxSprite(-10, -79).loadGraphic(Paths.image('menus/TSTitle/sky'));
		sky.scale.set(0.6, 0.6);
		sky.updateHitbox();
		sky.scrollFactor.set(0, 0);
		add(sky);
		
		clouds = new FlxSprite(-1.9, -66.7).loadGraphic(Paths.image('menus/TSTitle/clouds'));
		clouds.scale.set(0.6, 0.6);
		clouds.updateHitbox();
		clouds.scrollFactor.set(0, 0.2);
		
		treeback = new FlxSprite(669, 594.7).loadGraphic(Paths.image('menus/TSTitle/treeback'));
		treeback.scale.set(0.6, 0.6);
		treeback.updateHitbox();
		treeback.scrollFactor.set(0, 0.3);
		add(treeback);
		
		treefore = new FlxSprite(70, 479.1).loadGraphic(Paths.image('menus/TSTitle/treefore'));
		treefore.scale.set(0.6, 0.6);
		treefore.scrollFactor.set(0, 0.4);
		treefore.updateHitbox();
		add(treefore);
		
		add(clouds); // Nuages au-dessus de treefore, mais sous le reste
		
		treeLeaves = new FlxSprite(508.4, -83.2);
		treeLeaves.loadGraphic(Paths.image('menus/TSTitle/treeLeaves'), true, 1388, 496);
		treeLeaves.animation.add('idle', [0, 1, 2, 3], 4, true);
		treeLeaves.animation.play('idle');
		treeLeaves.scale.set(0.6, 0.6);
		treeLeaves.antialiasing = true;
		treeLeaves.updateHitbox();
		treeLeaves.scrollFactor.set(0, 0.4);
		add(treeLeaves);
		
		treeBase = new FlxSprite(608.8, 8.2).loadGraphic(Paths.image('menus/TSTitle/treeBase'));
		treeBase.scale.set(0.6, 0.6);
		treeBase.updateHitbox();
		treeBase.scrollFactor.set(0, 0.4);
		add(treeBase);
		
		treeGrass = new FlxSprite(527.6, 349.8);
		treeGrass.loadGraphic(Paths.image('menus/TSTitle/treeGrass'), true, 1332, 498);
		treeGrass.animation.add('idle', [0, 1], 4, true);
		treeGrass.animation.play('idle');
		treeGrass.scale.set(0.61, 0.61);
		treeGrass.updateHitbox();
		treeGrass.scrollFactor.set(0, 0.5);
		add(treeGrass);
		
		aiHappy = new FlxSprite(792, 147);
		aiHappy.loadGraphic(Paths.image('menus/TSTitle/ai-happy'), true, 560, 580);
		aiHappy.animation.add('idle', [0, 1, 2, 3, 4, 5, 6, 7], 4, true);
		aiHappy.animation.play('idle');
		aiHappy.scale.set(0.61, 0.61);
		aiHappy.updateHitbox();
		aiHappy.scrollFactor.set(0, 0.5);
		add(aiHappy);
		
		cube1 = new FlxSprite(537.5, 233.7).loadGraphic(Paths.image('menus/TSTitle/cube1'));
		cube1.scale.set(0.6, 0.6);
		cube1.updateHitbox();
		cube1.scrollFactor.set(0, 0.6);
		add(cube1);
		
		cube2 = new FlxSprite(1195.5, 492.7).loadGraphic(Paths.image('menus/TSTitle/cube2'));
		cube2.scale.set(0.6, 0.6);
		cube2.updateHitbox();
		cube2.scrollFactor.set(0, 0.6);
		add(cube2);
		
		bgsunoverlay = new FlxSprite(1.8, -78.9).loadGraphic(Paths.image('menus/TSTitle/bgsunoverlay'));
		bgsunoverlay.scale.set(0.6, 0.6);
		bgsunoverlay.alpha = 0.5;
		bgsunoverlay.updateHitbox();
		bgsunoverlay.scrollFactor.set(0, 0.1);
		add(bgsunoverlay);
		
		logo2 = new FlxSprite(22.9, 197.9).loadGraphic(Paths.image('menus/TSTitle/logo2'));
		logo2.scale.set(0.56, 0.56);
		logo2.updateHitbox();
		logo2.scrollFactor.set(0, 0.7);
		add(logo2);
		
		titleText = new FlxSprite(136.5, 598).loadAtlasFrames(Paths.getAtlasFrames('menus/TSTitle/titleEnter'));
		titleText.animation.addByPrefix('idle', "Press Enter to Begin", 24);
		titleText.animation.addByPrefix('press', "ENTER PRESSED", 24);
		titleText.animation.play('idle');
		titleText.updateHitbox();
		titleText.scrollFactor.set(0, 1.0);
		add(titleText);
		
		FlxTween.tween(logo2, {y: logo2.y + 15}, 2, {ease: FlxEase.quadInOut, type: PINGPONG});
		FlxTween.tween(cube1, {y: cube1.y + 10}, 2.5, {ease: FlxEase.quadInOut, type: PINGPONG});
		FlxTween.tween(cube2, {y: cube2.y + 12}, 2.8, {ease: FlxEase.quadInOut, type: PINGPONG});
		FlxTween.tween(clouds, {x: clouds.x + 25}, 4, {ease: FlxEase.quadInOut, type: PINGPONG});
		
		FlxTween.tween(treefore, {angle: 1.5}, 3.5, {ease: FlxEase.quadInOut, type: PINGPONG});
		FlxTween.tween(treeback, {angle: -1}, 4.2, {ease: FlxEase.quadInOut, type: PINGPONG});
		
		FlxG.camera.scroll.y = -100;
		FlxTween.tween(FlxG.camera.scroll, {y: 0}, 2.2, {ease: FlxEase.quadOut});
		
		super.create();
		
		persistentUpdate = true;
		
		FlxG.mouse.visible = false;
		
		initialized = true;
		
		scriptGroup.call('onCreatePost', []);
	}
	
	override function update(elapsed:Float)
	{
		if (FlxG.sound.music != null) Conductor.songPosition = FlxG.sound.music.time;
		
		final pressedEnter:Bool = FlxG.gamepads.lastActive?.justPressed.START || FlxG.keys.justPressed.ENTER || controls.ACCEPT;
		
<<<<<<< HEAD
		if (!transitioning)
=======
		if (skippedIntro)
>>>>>>> upstream/dev
		{
			if (pressedEnter && scriptGroup.call('onEnter', []) != ScriptConstants.STOP_FUNC && !transitioning)
			{
				FlxG.camera.flash(ClientPrefs.flashing ? FlxColor.WHITE : 0x4CFFFFFF, 1);
				transitioning = true;
				
				if (titleText != null)
				{
					titleText.animation.play('press');
				}
				
				FlxG.sound.play(Paths.sound('confirmMenu'), 0.7);
				
				FlxTimer.wait(1, () -> {
					FlxG.switchState(MainMenuState.new);
					closedState = true;
				});
			}
			else if (pressedEnter && transitioning)
			{
				CoolUtil.setTransSkip(true, false);
				FlxG.switchState(MainMenuState.new);
				closedState = true;
			}
		}
		
		super.update(elapsed);
	}
	
	var sickBeats:Int = 0;
	
	override function beatHit()
	{
		super.beatHit();
		
		if (!closedState)
		{
			sickBeats++;
			scriptGroup.set('curBeat', sickBeats);
		}
	}
}
