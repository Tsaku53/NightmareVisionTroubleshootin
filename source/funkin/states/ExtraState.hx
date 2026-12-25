package funkin.states;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.system.FlxAssets.FlxShader;
import flixel.tweens.FlxTween;
import flixel.tweens.FlxEase;
import funkin.states.MainMenuState;

class YellowOutlineShader extends FlxShader
{
    @:glFragmentSource('
        #pragma header
        uniform float outlineThickness;
        uniform vec3 outlineColor;
        uniform vec2 texSize;
        uniform vec3 tintColor;

        void main()
        {
            vec2 uv = openfl_TextureCoordv;
            vec4 color = flixel_texture2D(bitmap, uv);

            color.rgb *= tintColor;

            if (color.a < 0.1 && outlineThickness > 0.0)
            {
                float w = outlineThickness / texSize.x;
                float h = outlineThickness / texSize.y;

                float a = 0.0;
                a = max(a, flixel_texture2D(bitmap, vec2(uv.x + w, uv.y)).a);
                a = max(a, flixel_texture2D(bitmap, vec2(uv.x - w, uv.y)).a);
                a = max(a, flixel_texture2D(bitmap, vec2(uv.x, uv.y + h)).a);
                a = max(a, flixel_texture2D(bitmap, vec2(uv.x, uv.y - h)).a);
                a = max(a, flixel_texture2D(bitmap, vec2(uv.x + w, uv.y + h)).a);
                a = max(a, flixel_texture2D(bitmap, vec2(uv.x - w, uv.y - h)).a);
                a = max(a, flixel_texture2D(bitmap, vec2(uv.x + w, uv.y - h)).a);
                a = max(a, flixel_texture2D(bitmap, vec2(uv.x - w, uv.y + h)).a);

                if (a > 0.1)
                {
                    gl_FragColor = vec4(outlineColor, 1.0);
                    return;
                }
            }
            gl_FragColor = color;
        }
    ')
    public function new()
    {
        super();
        outlineThickness.value = [0.0];
        outlineColor.value = [1.0, 1.0, 0.0];
        texSize.value = [1.0, 1.0];
        tintColor.value = [1.0, 1.0, 1.0];
    }
}

typedef BoxMenuItem = {
    var name:String;
    var sprite:String;
    var posX:Float;
    var posY:Float;
    var baseScale:Float;
    var isMenu:Bool; 
}

class ExtraState extends MusicBeatState
{
    var options:Array<BoxMenuItem> = [
        {name: 'BACKGROUND', sprite: 'bg', posX: -350, posY: -350, baseScale: 0.7, isMenu: false},
        {name: 'BOX_BACK', sprite: 'box', posX: -251, posY: -151, baseScale: 0.7, isMenu: false},
        {name: 'GALLERY', sprite: 'painting', posX: -3, posY: 36, baseScale: 0.7, isMenu: true},
        {name: 'JUKEBOX', sprite: 'discs', posX: 269, posY: 53, baseScale: 0.7, isMenu: true},
        {name: 'CHAR_PROFILES', sprite: 'files', posX: 514, posY: -21, baseScale: 0.7, isMenu: true},
        {name: 'MERCH!', sprite: 'merch', posX: 588, posY: -193, baseScale: 0.7, isMenu: true},
        {name: 'BOX_FRONT', sprite: 'boxfront', posX: -51, posY: 517, baseScale: 0.7, isMenu: false},
        {name: 'BGM_BG', sprite: 'bgmbg', posX: 1030, posY: 10, baseScale: 1, isMenu: false},
        {name: 'BGM_ICON', sprite: 'bgm', posX: 1040, posY: 15, baseScale: 1, isMenu: false}
    ];

    var curSelected:Int = 2; 
    
    var allItems:Array<FlxSprite> = [];
    var itemShaders:Array<YellowOutlineShader> = [];
    
    var bgGroup:FlxTypedGroup<FlxSprite>;
    var menuGroup:FlxTypedGroup<FlxSprite>;
    var fgGroup:FlxTypedGroup<FlxSprite>;

    var titleText:FlxText;
    var targetTextY:Float = 0; // On mémorise la position Y idéale du texte
    var canInteract:Bool = true;
    
    public var outlineThicknessPulse:Float = 2.0; 

    var minigameIcons:Array<FlxSprite> = [];
    var minigameNames:Array<String> = ['ai', 'nitro', 'torrent'];
    var minigameDisplayNames:Array<String> = ['CHERRY CHOWDOWN', 'PIANO PAYBACK', 'PLUSHIE MAYHEM'];
    var iconHoverStates:Array<Bool> = [false, false, false];

    override function create()
    {
        super.create();

        FlxG.mouse.visible = true;
        
        bgGroup = new FlxTypedGroup<FlxSprite>();
        menuGroup = new FlxTypedGroup<FlxSprite>();
        fgGroup = new FlxTypedGroup<FlxSprite>();
        
        add(bgGroup);
        add(menuGroup);
        add(fgGroup);

        for (i in 0...options.length)
        {
            var opt = options[i];
            var item = new FlxSprite(opt.posX, opt.posY);
            item.loadGraphic(Paths.image('menus/extras/' + opt.sprite));
            item.scrollFactor.set();
            item.ID = i;
            item.scale.set(opt.baseScale, opt.baseScale);
            item.origin.set(item.width / 2, item.height / 2);
            
            var shader = new YellowOutlineShader();
            shader.texSize.value = [item.frameWidth, item.frameHeight];
            item.shader = shader;
            itemShaders.push(shader);
            allItems.push(item);
            
            if (opt.isMenu) {
                menuGroup.add(item);
            } else if (opt.name == 'BOX_FRONT' || opt.name == 'BGM_BG' || opt.name == 'BGM_ICON') {
                fgGroup.add(item);
            } else {
                bgGroup.add(item); 
            }
        }

        // --- BARRE EN BAS ENCORE PLUS GRANDE ---
        var barHeight = 120;
        var bottomBar = new FlxSprite(0, FlxG.height - barHeight).makeGraphic(FlxG.width, barHeight, 0x44000000);
        bottomBar.scrollFactor.set();
        fgGroup.add(bottomBar);

        titleText = new FlxText(0, 0, FlxG.width, "", 32);
        titleText.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
        titleText.borderSize = 2;
        titleText.scrollFactor.set();
        
        // On calcule et mémorise la position parfaitement centrée dans la barre
        targetTextY = bottomBar.y + (bottomBar.height / 2) - (titleText.height / 2);
        titleText.y = targetTextY;
        
        fgGroup.add(titleText);

        // --- AJOUT DES ICÔNES DE MINI-JEUX ---
        var startX:Float = FlxG.width - 380; 
        var startY:Float = FlxG.height - 110; // Remonté un tout petit peu
        var espaceEntreIcones:Float = 130; 

        for (i in 0...minigameNames.length)
        {
            var charName = minigameNames[i];
            var icon = new FlxSprite(startX + (i * espaceEntreIcones), startY);
            icon.loadGraphic(Paths.image('menus/extras/CharProfil/' + charName + '/' + charName + 'Unselected'));
            
            icon.scale.set(0.8, 0.8);
            icon.updateHitbox(); 
            icon.scrollFactor.set();
            
            fgGroup.add(icon);
            minigameIcons.push(icon);
        }

        FlxTween.tween(this, {outlineThicknessPulse: 6.0}, 0.7, {type: flixel.tweens.FlxTweenType.PINGPONG, ease: FlxEase.quadInOut});

        changeSelection(0, true);
    }

    override function update(elapsed:Float)
    {
        super.update(elapsed);

        for (i in 0...allItems.length)
        {
            if (options[i].isMenu)
            {
                if (i == curSelected && itemShaders[i] != null)
                    itemShaders[i].outlineThickness.value = [outlineThicknessPulse];
                else if (itemShaders[i] != null)
                    itemShaders[i].outlineThickness.value = [0.0];
            }
        }

        var mouseXDist = (FlxG.mouse.x - (FlxG.width / 2)) * 0.03;
        var mouseYDist = (FlxG.mouse.y - (FlxG.height / 2)) * 0.03;

        for (i in 0...allItems.length)
        {
            var item = allItems[i];
            var opt = options[i];
            
            if (opt.name != 'BGM_BG' && opt.name != 'BGM_ICON')
            {
                item.x = FlxMath.lerp(item.x, opt.posX - mouseXDist, elapsed * 6);
                item.y = FlxMath.lerp(item.y, opt.posY - mouseYDist, elapsed * 6);
            }
        }

        if (!canInteract) return;

        var isClickingIcon:Bool = false;
        var hoveredIconIndex:Int = -1;

        for (i in 0...minigameIcons.length)
        {
            var icon = minigameIcons[i];
            var charName = minigameNames[i];
            var isHovered = FlxG.mouse.overlaps(icon);

            if (isHovered)
            {
                hoveredIconIndex = i;

                if (!iconHoverStates[i])
                {
                    iconHoverStates[i] = true;
                    FlxG.sound.play(Paths.sound('scrollMenu')); 
                    icon.loadGraphic(Paths.image('menus/extras/CharProfil/' + charName + '/' + charName + 'Selected'));
                    icon.scale.set(0.8, 0.8); 
                    icon.updateHitbox();
                }

                if (FlxG.mouse.justPressed)
                {
                    isClickingIcon = true;
                    canInteract = false;
                    FlxG.sound.play(Paths.sound('confirmMenu'));

                    switch (charName)
                    {
                        case 'ai':
                            // On le laisse commenté tant qu'on n'a pas créé son fichier
                            // FlxG.switchState(funkin.states.minigame.CherryChowdownState.new);
                        case 'nitro':
                            // Pareil ici
                            // FlxG.switchState(funkin.states.minigame.PianoPaybackState.new);
                        case 'torrent':
                            // Celui-ci est activé !
                            FlxG.switchState(funkin.states.minigame.PlushieMayhemState.new);
                    }
                }
            }
            else
            {
                if (iconHoverStates[i])
                {
                    iconHoverStates[i] = false;
                    icon.loadGraphic(Paths.image('menus/extras/CharProfil/' + charName + '/' + charName + 'Unselected'));
                    icon.scale.set(0.8, 0.8);
                    icon.updateHitbox();
                }
            }
        }

        // --- MISE À JOUR DU TEXTE AVEC L'ANIMATION ---
        if (hoveredIconIndex != -1) {
            changeTitleText(minigameDisplayNames[hoveredIconIndex]);
        } else {
            changeTitleText(options[curSelected].name);
        }

        if (controls.UI_LEFT_P) changeSelection(-1);
        if (controls.UI_RIGHT_P) changeSelection(1);

        if (FlxG.mouse.justMoved && !isClickingIcon && hoveredIconIndex == -1)
        {
            var i = allItems.length - 1;
            while (i >= 0)
            {
                if (options[i].isMenu && FlxG.mouse.overlaps(allItems[i]))
                {
                    if (curSelected != i) changeSelection(i - curSelected);
                    break;
                }
                i--;
            }
        }

        if (controls.BACK)
        {
            canInteract = false;
            FlxG.sound.play(Paths.sound('cancelMenu'));
            FlxG.switchState(MainMenuState.new);
        }

        if ((controls.ACCEPT || FlxG.mouse.justPressed) && !isClickingIcon && hoveredIconIndex == -1)
        {
            canInteract = false;
            FlxG.sound.play(Paths.sound('confirmMenu'));

            switch (options[curSelected].name)
            {
                case 'GALLERY':
                case 'JUKEBOX':
                case 'CHAR_PROFILES':
                case 'MERCH!':
            }
        }
    }

    // --- NOUVELLE FONCTION POUR L'ANIMATION DU TEXTE ---
    function changeTitleText(newText:String)
    {
        // Si le texte est différent du texte actuel, on l'actualise et on joue l'animation
        if (titleText.text != newText)
        {
            titleText.text = newText;
            
            FlxTween.cancelTweensOf(titleText); // On coupe l'ancienne animation s'il y en avait une
            
            // On le place 15 pixels plus haut...
            titleText.y = targetTextY - 15;
            
            // ...et on le fait descendre vers sa position finale
            FlxTween.tween(titleText, {y: targetTextY}, 0.2, {ease: FlxEase.quadOut});
        }
    }

    function changeSelection(diff:Int = 0, initial:Bool = false)
    {
        if (!initial && diff != 0) FlxG.sound.play(Paths.sound('scrollMenu'));

        curSelected += diff;
        if (curSelected < 0) curSelected = options.length - 1;
        if (curSelected >= options.length) curSelected = 0;

        while (!options[curSelected].isMenu)
        {
            curSelected += (diff < 0) ? -1 : 1;
            if (curSelected < 0) curSelected = options.length - 1;
            if (curSelected >= options.length) curSelected = 0;
        }

        // Plus besoin de changer le texte ici, la fonction changeTitleText dans l'update s'en occupe toute seule !

        for (i in 0...allItems.length)
        {
            var item = allItems[i];
            var opt = options[i];
            FlxTween.cancelTweensOf(item);

            if (i == curSelected)
            {
                menuGroup.remove(item, true);
                menuGroup.add(item);

                itemShaders[i].tintColor.value = [1.0, 1.0, 1.0];
                
                item.scale.set(opt.baseScale * 1.15, opt.baseScale * 1.15);
                item.angle = 3;
                FlxTween.tween(item, { "scale.x": opt.baseScale, "scale.y": opt.baseScale, angle: 0 }, 0.4, { ease: FlxEase.backOut });
            }
            else
            {
                if (opt.isMenu) {
                    itemShaders[i].tintColor.value = [0.4, 0.4, 0.4];
                } else {
                    itemShaders[i].tintColor.value = [1.0, 1.0, 1.0]; 
                }
                
                FlxTween.tween(item, { "scale.x": opt.baseScale, "scale.y": opt.baseScale, angle: 0 }, 0.2, { ease: FlxEase.quadOut });
            }
        }
    }
}