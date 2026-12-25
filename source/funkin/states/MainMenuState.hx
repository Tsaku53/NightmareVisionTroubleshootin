package funkin.states;

import funkin.backend.macro.GitMacro;

import flixel.FlxCamera;
import flixel.addons.display.FlxBackdrop;
import flixel.FlxG;
import flixel.FlxObject;
import flixel.FlxSprite;
import flixel.effects.FlxFlicker;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.input.keyboard.FlxKey;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;

import funkin.data.*;
import funkin.states.options.*;
import funkin.states.*;
import funkin.states.editors.MasterEditorMenu;

class MainMenuState extends MusicBeatState
{
<<<<<<< HEAD
    public static var curSelected:Int = 0;
    
    final debugKeys:Array<FlxKey> = ClientPrefs.copyKey(ClientPrefs.keyBinds.get('debug_1'));
    
    var optionShit:Array<String> = ['story', 'free', 'opt', 'extras', 'credits'];
    var optionTexts:Array<String> = ['STORY MODE', 'FREE PLAY', 'OPTIONS', 'EXTRAS', 'CREDITS'];
    
    var canInteract:Bool = false;
    
    var menuItems:Null<FlxTypedGroup<FlxSprite>> = null;
    var menuTexts:Null<FlxTypedGroup<FlxText>> = null;
    
    var curTheme:String;
    var themeColor:FlxColor;
    
    public static var introJouee:Bool = false;
    
    var bg:Null<FlxSprite> = null;
    var virusBop:Null<FlxSprite> = null;
    
    var bgBaseX:Float = 0;
    var bgBaseY:Float = 0;
    var charBaseX:Float = 0;
    var charBaseY:Float = 0;
    var introTimer:Float = 0;
    var waveTime:Float = 0;
    
    override function create()
    {
        #if MODS_ALLOWED
        Mods.pushGlobalMods();
        #end
        
        DiscordClient.changePresence("In the Menus");
        
        FlxG.cameras.reset();
        
        persistentUpdate = persistentDraw = true;
        
        FlxG.mouse.visible = true;
        
        initStateScript();
        
        var themes:Array<String> = ['Ai', 'Nitro', 'Torrent'];
        curTheme = themes[FlxG.random.int(0, themes.length - 1)];
        
        switch (curTheme)
        {
            case 'Ai':
                themeColor = 0xFFFF66B2;
            case 'Nitro':
                themeColor = 0xFF00CCFF;
            case 'Torrent':
                themeColor = 0xFFFF9900;
            default:
                themeColor = FlxColor.WHITE;
        }
        
        bg = new FlxSprite(0, 0).loadGraphic(Paths.image('menus/TSMainMenu/' + curTheme + '/menuBG' + curTheme));
        bg.scrollFactor.set();
        bg.alpha = 0.6; 
        bg.scale.set(1.05, 1.05); 
        add(bg);
        
        var checkaboard:FlxBackdrop = new FlxBackdrop(Paths.image('menus/TSMainMenu/' + curTheme + '/checkaboard'));
        checkaboard.scrollFactor.set();
        checkaboard.velocity.set(40, 40);
        add(checkaboard);
        
        var behindHalftones:FlxSprite = new FlxSprite(0, 0).loadGraphic(Paths.image('menus/TSMainMenu/' + curTheme + '/behindHalftones' + curTheme));
        behindHalftones.scrollFactor.set();
        add(behindHalftones);
        
        var menuHalftones:FlxSprite = new FlxSprite(0, 0).loadGraphic(Paths.image('menus/TSMainMenu/' + curTheme + '/menuHalftones' + curTheme));
        menuHalftones.scrollFactor.set();
        add(menuHalftones);
        
        virusBop = new FlxSprite(0, 0).loadGraphic(Paths.image('menus/TSMainMenu/' + curTheme + '/virusBop' + curTheme));
        switch (curTheme)
        {
            case 'Ai':
                virusBop.setPosition(100, 20);
            case 'Nitro':
                virusBop.setPosition(400, 0);
            case 'Torrent':
                virusBop.setPosition(400, 0);
            default:
                virusBop.setPosition(100, 120);
        }
        virusBop.scrollFactor.set();
        add(virusBop);
        
        menuItems = new FlxTypedGroup<FlxSprite>();
        add(menuItems);
        
        menuTexts = new FlxTypedGroup<FlxText>();
        add(menuTexts);
        
        var curY:Float = 100;
        for (i in 0...optionShit.length)
        {
            final menuItem:FlxSprite = new FlxSprite(0, 0);
            menuItem.loadGraphic(Paths.image('menus/TSMainMenu/' + curTheme + '/menu bars/' + optionShit[i] + 'Unselect' + curTheme));
            menuItem.ID = i;
            menuItem.scrollFactor.set();
            menuItem.updateHitbox();
            menuItem.x = 0;
            menuItem.y = curY;
            menuItems.add(menuItem);
            
            final menuText:FlxText = new FlxText(10, 0, 0, optionTexts[i], 48);
            menuText.setFormat(Paths.font("akira.ttf"), 48, themeColor, LEFT);
            menuText.updateHitbox();
            menuText.y = menuItem.y + (menuItem.height / 2) - (menuText.height / 2) + 12;
            
            if (optionShit[i] == 'credits')
            {
                menuText.y -= 15;
            }
            
            menuText.ID = i;
            menuText.scrollFactor.set();
            menuTexts.add(menuText);
            
            curY += menuItem.height - 37;
        }
        
        var gitHash = GitMacro.getGitCommitHash();
        if (gitHash.length != 0) gitHash = ' - dev($gitHash)';
        
        final ver = "Nightmare Vision Engine v" + Main.NMV_VERSION + gitHash + '\nFriday Night Troubleshootin\' Port\nFriday Night Funkin\' v' + Main.FUNKIN_VERSION;
        
        final verionDesc:FlxText = new FlxText(12, 0, 0, ver, 16);
        verionDesc.setFormat(Paths.DEFAULT_FONT, 16, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
        verionDesc.borderSize = 1.5;
        verionDesc.y = FlxG.height - verionDesc.height - 12;
        verionDesc.scrollFactor.set();
        add(verionDesc);
        
        changeSelection();
        
        bgBaseX = bg.x;
        bgBaseY = bg.y;
        charBaseX = virusBop.x;
        charBaseY = virusBop.y;
        
        if (!introJouee)
        {
            introJouee = true;
            
            behindHalftones.x -= 150;
            FlxTween.tween(behindHalftones, {x: 0}, 0.8, {ease: FlxEase.expoOut});
            
            menuHalftones.x -= 150;
            FlxTween.tween(menuHalftones, {x: 0}, 0.8, {ease: FlxEase.expoOut});
            
            virusBop.y += 200;
            FlxTween.tween(virusBop, {y: charBaseY}, 0.8, {ease: FlxEase.expoOut});
            
            introTimer = 0.8;
            
            for (i in 0...menuItems.members.length)
            {
                var item = menuItems.members[i];
                var targetX = item.x;
                item.x -= 150;
                FlxTween.tween(item, {x: targetX}, 0.8, {ease: FlxEase.expoOut, startDelay: i * 0.1});
            }
            for (i in 0...menuTexts.members.length)
            {
                var text = menuTexts.members[i];
                var targetX = text.x;
                text.x -= 150;
                FlxTween.tween(text, {x: targetX}, 0.8, {ease: FlxEase.expoOut, startDelay: i * 0.1});
            }
        }
        
        super.create();
        
        scriptGroup.call('onCreate', []);
    }
    
    override function update(elapsed:Float)
    {
        if (FlxG.sound.music != null && FlxG.sound.music.volume < 0.8)
        {
            FlxG.sound.music.volume += 0.5 * elapsed;
            if (FreeplayState.vocals != null) FreeplayState.vocals.volume += 0.5 * elapsed;
        }
        
        if (!canInteract)
        {
            if (FlxG.keys.justPressed.TAB)
            {
                FlxG.switchState(ModsState.new);
            }
            
            if (controls.UI_UP_P || controls.UI_DOWN_P)
            {
                FunkinSound.play(Paths.sound('scrollMenu'));
                changeSelection(controls.UI_UP_P ? -1 : 1);
            }
            
            if (controls.BACK)
            {
                canInteract = true;
                FunkinSound.play(Paths.sound('cancelMenu'));
                FlxG.switchState(TitleState.new);
            }
            
            scriptGroup.set('curSelected', curSelected);
            
            if (controls.ACCEPT)
            {
                if (scriptGroup.call('onSelect', [optionShit[curSelected]]) != ScriptConstants.STOP_FUNC)
                {
                    canInteract = true;
                    FunkinSound.play(Paths.sound('confirmMenu'));
                    
                    final selectedText = menuTexts.members[curSelected];
                    
                    selectedText.blend = openfl.display.BlendMode.ADD;
                    
                    FlxFlicker.flicker(selectedText, 1, 0.06, false, false, (s) -> {
                        switch (optionShit[curSelected])
                        {
                            case 'story':
                                FlxG.switchState(StoryMenuState.new);
                            case 'free':
                                FlxG.switchState(FreeplayState.new);
                            case 'opt':
                                FlxG.switchState(OptionsState.new);
                                OptionsState.onPlayState = false;
                            case 'extras':
                                 FlxG.switchState(funkin.states.ExtraState.new);
                            case 'credits':
                                FlxG.switchState(CreditsState.new);
                        }
                    });
                }
            }
            else if (FlxG.keys.anyJustPressed(debugKeys))
            {
                canInteract = true;
                FlxG.switchState(MasterEditorMenu.new);
            }
        }
        
        super.update(elapsed);
        
        waveTime += elapsed;
        
        if (introTimer > 0)
        {
            introTimer -= elapsed;
        }
        else
        {
            var mouseXDist = (FlxG.mouse.x - (FlxG.width / 2)) * 0.03;
            var mouseYDist = (FlxG.mouse.y - (FlxG.height / 2)) * 0.03;
            
            if (bg != null)
            {
                bg.x = FlxMath.lerp(bg.x, bgBaseX - mouseXDist, elapsed * 6);
                bg.y = FlxMath.lerp(bg.y, bgBaseY - mouseYDist, elapsed * 6);
            }
            
            if (virusBop != null)
            {
                var wave = Math.sin(waveTime * 2) * 15;
                virusBop.x = FlxMath.lerp(virusBop.x, charBaseX - (mouseXDist * 1.5), elapsed * 6);
                virusBop.y = FlxMath.lerp(virusBop.y, charBaseY - (mouseYDist * 1.5) + wave, elapsed * 6);
            }
        }
        
        scriptGroup.call('onUpdatePost', [elapsed]);
    }
    
    function changeSelection(diff:Int = 0)
    {
        final lastCurSel = curSelected;
        curSelected = FlxMath.wrap(curSelected + diff, 0, menuItems.length - 1);
        
        if (scriptGroup.call('onChangeSelection', [curSelected]) == ScriptConstants.STOP_FUNC) return;
        
        final prevObj = menuItems.members[lastCurSel];
        prevObj.loadGraphic(Paths.image('menus/TSMainMenu/' + curTheme + '/menu bars/' + optionShit[lastCurSel] + 'Unselect' + curTheme));
        prevObj.updateHitbox();
        FlxTween.cancelTweensOf(prevObj);
        FlxTween.tween(prevObj, {x: 0}, 0.2, {ease: FlxEase.quadOut});
        
        if (menuTexts != null)
        {
            menuTexts.members[lastCurSel].blend = openfl.display.BlendMode.NORMAL;
            menuTexts.members[lastCurSel].color = themeColor;
            FlxTween.cancelTweensOf(menuTexts.members[lastCurSel]);
            FlxTween.tween(menuTexts.members[lastCurSel], {x: 10}, 0.2, {ease: FlxEase.quadOut});
        }
        
        var newObj = menuItems.members[curSelected];
        var newOldWidth = newObj.width;
        newObj.loadGraphic(Paths.image('menus/TSMainMenu/' + curTheme + '/menu bars/' + optionShit[curSelected] + 'Select' + curTheme));
        newObj.updateHitbox();
        newObj.x -= (newObj.width - newOldWidth);
        FlxTween.cancelTweensOf(newObj);
        FlxTween.tween(newObj, {x: -20}, 0.2, {ease: FlxEase.quadOut});
        
        if (menuTexts != null)
        {
            menuTexts.members[curSelected].blend = openfl.display.BlendMode.NORMAL;
            menuTexts.members[curSelected].color = FlxColor.WHITE;
            FlxTween.cancelTweensOf(menuTexts.members[curSelected]);
            FlxTween.tween(menuTexts.members[curSelected], {x: 120}, 0.2, {ease: FlxEase.quadOut});
        }
    }
}
=======
	public static var curSelected:Int = 0;
	
	final debugKeys:Array<FlxKey> = ClientPrefs.copyKey(ClientPrefs.keyBinds.get('debug_1'));
	
	var optionShit:Array<String> = ['story_mode', 'freeplay', 'credits', 'options'];
	
	var canInteract:Bool = false;
	
	var menuItems:Null<FlxTypedGroup<FlxSprite>> = null;
	
	var magenta:Null<FlxSprite> = null;
	var camFollow:Null<FlxObject> = null;
	
	override function create()
	{
		#if MODS_ALLOWED
		Mods.pushGlobalMods();
		#end
		
		DiscordClient.changePresence("In the Menus");
		
		FlxG.cameras.reset();
		
		persistentUpdate = persistentDraw = true;
		
		initStateScript();
		
		camFollow = new FlxObject(FlxG.width / 2, 0, 1, 1);
		add(camFollow);
		
		FlxG.camera.follow(camFollow, null, 0.075);
		
		final yScroll:Float = Math.max(0.25 - (0.05 * (optionShit.length - 4)), 0.1);
		
		var bg:FlxSprite = new FlxSprite(-80, 0, Paths.image('menus/menuBG'));
		bg.scrollFactor.set(0, yScroll);
		bg.scale.scale(1.175);
		bg.updateHitbox();
		bg.screenCenter();
		add(bg);
		
		magenta = new FlxSprite(-80, 0, Paths.image('menus/menuDesat'));
		magenta.scrollFactor.copyFrom(bg.scrollFactor);
		magenta.scale.copyFrom(bg.scale);
		magenta.updateHitbox();
		magenta.screenCenter();
		magenta.visible = false;
		magenta.color = 0xFFfd719b;
		add(magenta);
		
		menuItems = new FlxTypedGroup<FlxSprite>();
		add(menuItems);
		
		for (i in 0...optionShit.length)
		{
			var offset:Float = 108 - (Math.max(optionShit.length, 4) - 4) * 80;
			
			final menuItem:FlxSprite = new FlxSprite(0, (i * 140) + offset);
			menuItem.frames = Paths.getSparrowAtlas('menus/mainmenu/menu_' + optionShit[i]);
			menuItem.animation.addByPrefix('idle', optionShit[i] + " basic", 24);
			menuItem.animation.addByPrefix('selected', optionShit[i] + " white", 24);
			menuItem.animation.play('idle');
			menuItem.ID = i;
			menuItem.screenCenter(X);
			menuItems.add(menuItem);
			
			final scr:Float = optionShit.length < 6 ? 0 : (optionShit.length - 4) * 0.135;
			
			menuItem.scrollFactor.set(0, scr);
			menuItem.updateHitbox();
		}
		
		var gitHash = GitMacro.getGitCommitHash();
		if (gitHash.length != 0) gitHash = ' - dev($gitHash)';
		
		final ver = "Nightmare Vision Engine v" + Main.NMV_VERSION + gitHash + '\nPsych Engine v' + Main.PSYCH_VERSION + "\nFriday Night Funkin' v" + Main.FUNKIN_VERSION;
		
		final verionDesc:FlxText = new FlxText(12, 0, 0, ver, 16);
		verionDesc.setFormat(Paths.DEFAULT_FONT, 16, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		verionDesc.borderSize = 1.5;
		verionDesc.y = FlxG.height - verionDesc.height - 12;
		verionDesc.scrollFactor.set();
		add(verionDesc);
		
		changeSelection();
		
		super.create();
		
		scriptGroup.call('onCreate', []);
	}
	
	override function update(elapsed:Float)
	{
		if (FlxG.sound.music != null && FlxG.sound.music.volume < 0.8)
		{
			FlxG.sound.music.volume += 0.5 * elapsed;
			if (FreeplayState.vocals != null) FreeplayState.vocals.volume += 0.5 * elapsed;
		}
		
		if (!canInteract)
		{
			if (FlxG.keys.justPressed.TAB)
			{
				FlxG.switchState(ModsState.new);
			}
			
			if (controls.UI_UP_P || controls.UI_DOWN_P)
			{
				FunkinSound.play(Paths.sound('scrollMenu'));
				changeSelection(controls.UI_UP_P ? -1 : 1);
			}
			
			if (controls.BACK)
			{
				canInteract = true;
				FunkinSound.play(Paths.sound('cancelMenu'));
				FlxG.switchState(TitleState.new);
			}
			
			scriptGroup.set('curSelected', curSelected);
			
			if (controls.ACCEPT)
			{
				if (scriptGroup.call('onSelect', [optionShit[curSelected]]) != ScriptConstants.STOP_FUNC)
				{
					canInteract = true;
					FunkinSound.play(Paths.sound('confirmMenu'));
					
					if (ClientPrefs.flashing && magenta != null) FlxFlicker.flicker(magenta, 1.1, 0.15, false);
					
					final selectedObj = menuItems.members[curSelected];
					
					FlxFlicker.flicker(selectedObj, 1, 0.06, false, false, (s) -> {
						switch (optionShit[curSelected])
						{
							case 'story_mode':
								CoolUtil.switchState(StoryMenuState.new, NONE);
							case 'freeplay':
								CoolUtil.switchState(FreeplayState.new, SWIPE);
							case 'credits':
								FlxG.switchState(CreditsState.new);
							case 'options':
								FlxG.switchState(funkin.states.options.OptionsState.new);
								OptionsState.onPlayState = false;
						}
					});
					
					menuItems.forEachAlive(item -> if (item != selectedObj) FlxTween.tween(item, {alpha: 0}, 0.4, {ease: FlxEase.quadOut}));
				}
			}
			else if (FlxG.keys.anyJustPressed(debugKeys))
			{
				canInteract = true;
				FlxG.switchState(MasterEditorMenu.new);
			}
		}
		
		super.update(elapsed);
		
		scriptGroup.call('onUpdatePost', [elapsed]);
	}
	
	function changeSelection(diff:Int = 0)
	{
		final lastCurSel = curSelected;
		curSelected = FlxMath.wrap(curSelected + diff, 0, menuItems.length - 1);
		
		if (scriptGroup.call('onChangeSelection', [curSelected]) == ScriptConstants.STOP_FUNC) return;
		
		final prevObj = menuItems.members[lastCurSel];
		prevObj.animation.play('idle');
		prevObj.updateHitbox();
		
		var newObj = menuItems.members[curSelected];
		newObj.animation.play('selected');
		newObj.centerOffsets();
		
		final add:Float = menuItems.length > 4 ? menuItems.length * 8 : 0;
		camFollow.y = newObj.getGraphicMidpoint().y - add;
	}
}
>>>>>>> upstream/dev
