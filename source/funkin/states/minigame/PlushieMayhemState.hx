package funkin.states.minigame;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.group.FlxSpriteGroup;
import flixel.math.FlxMath;
import flixel.math.FlxRect;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.util.FlxSort;
import flixel.util.FlxTimer;
import flixel.tweens.FlxTween;
import flixel.tweens.FlxEase;
import funkin.states.MainMenuState;

class CatchEvent {
    public var beat:Int;
    public var isSpecial:Bool;
    public var targetTime:Float = 0;
    public var clawSprite:FlxSprite = null;
    public var isResolved:Bool = false;
    public var isSuccess:Bool = false;

    public function new(b:Int, s:Bool) {
        beat = b;
        isSpecial = s;
    }
}

class PlushieMayhemState extends MusicBeatState
{
    var bgLayer:FlxTypedGroup<FlxSprite>;
    var plushieBackLayer:FlxTypedGroup<FlxSprite>;
    var clawGroup:FlxSpriteGroup;
    var plushieFrontLayer:FlxTypedGroup<FlxSprite>;
    var machineLayer:FlxTypedGroup<FlxSprite>;
    var uiLayer:FlxTypedGroup<FlxSprite>;
    var popupsLayer:FlxTypedGroup<FlxSprite>;

    var yellowBtn:FlxSprite;
    var redBtn:FlxSprite;
    var stick:FlxSprite;

    var lives:Int = 3;
    var livesText:FlxText;

    var plushiePool:Array<String> = [
        'ai1', 'ai2', 'ai3', 'bf1', 'bf2', 
        'dino1', 'dino2', 'gf1', 'nitro1', 'nitro2', 'nitro3', 
        'pringle1', 'pringle2', 'torrent1', 'torrent2', 'torrent3'
    ];

    var manualBPM:Float = 140; 
    
    var plushOffsetX:Float = -75;  
    var plushOffsetY:Float = 380;   
    
    var clawMaskingY:Float = -100; 

    var isPlaying:Bool = false;
    var songStarted:Bool = false;
    var startText:FlxText;
    
    var currentRound:Int = 1;
    var globalSongTime:Float = 0;

    var currentMap:Array<CatchEvent> = [];
    var currentEventIndex:Int = 0;
    var currentBeatCounter:Int = 0; 
    
    var hitWindow:Float = 180; 
    var clawBaseX:Float = 112;
    var clawBaseY:Float = -153;

    var leftClickTimer:Float = 999;
    var rightClickTimer:Float = 999;

    var roundStartTimer:FlxTimer;
    var roundEndTimer:FlxTimer;

    override function create()
    {
        super.create();
        FlxG.mouse.visible = true;
        Conductor.bpm = manualBPM;

        bgLayer = new FlxTypedGroup<FlxSprite>();
        plushieBackLayer = new FlxTypedGroup<FlxSprite>();
        clawGroup = new FlxSpriteGroup();
        plushieFrontLayer = new FlxTypedGroup<FlxSprite>();
        machineLayer = new FlxTypedGroup<FlxSprite>();
        uiLayer = new FlxTypedGroup<FlxSprite>();
        popupsLayer = new FlxTypedGroup<FlxSprite>();

        add(bgLayer);
        add(plushieBackLayer);
        add(clawGroup); 
        add(plushieFrontLayer);
        add(machineLayer);
        add(uiLayer);
        add(popupsLayer);

        var torrentBg = new FlxSprite(0, 0).loadGraphic(Paths.image('menus/Minigame/PlushiesMayhem/torrentBg'));
        var mainBg = new FlxSprite(0, 0).loadGraphic(Paths.image('menus/Minigame/PlushiesMayhem/bg'));
        bgLayer.add(torrentBg);
        bgLayer.add(mainBg);

        generatePlushies();

        var clawFore = new FlxSprite(0, 0).loadGraphic(Paths.image('menus/Minigame/PlushiesMayhem/clawFore'));
        machineLayer.add(clawFore);

        var base = new FlxSprite(0, 0).loadGraphic(Paths.image('menus/Minigame/PlushiesMayhem/base'));
        var glass = new FlxSprite(-1, 6).loadGraphic(Paths.image('menus/Minigame/PlushiesMayhem/glass'));
        machineLayer.add(base);
        machineLayer.add(glass);

        yellowBtn = new FlxSprite(307, 433);
        yellowBtn.frames = Paths.getSparrowAtlas('menus/Minigame/PlushiesMayhem/yeloButton');
        yellowBtn.animation.addByPrefix('press', 'yeloButton', 24, false);
        yellowBtn.animation.play('press');
        yellowBtn.animation.pause();
        yellowBtn.animation.curAnim.curFrame = 0;
        uiLayer.add(yellowBtn);

        redBtn = new FlxSprite(423, 432);
        redBtn.frames = Paths.getSparrowAtlas('menus/Minigame/PlushiesMayhem/redButton');
        redBtn.animation.addByPrefix('press', 'redButton', 24, false);
        redBtn.animation.play('press');
        redBtn.animation.pause();
        redBtn.animation.curAnim.curFrame = 0;
        uiLayer.add(redBtn);

        stick = new FlxSprite(777, 369);
        stick.frames = Paths.getSparrowAtlas('menus/Minigame/PlushiesMayhem/stick');
        stick.animation.addByPrefix('idle', 'stick', 24, false);
        stick.animation.play('idle');
        stick.animation.pause();
        stick.animation.curAnim.curFrame = 0;
        uiLayer.add(stick);

        startText = new FlxText(0, FlxG.height / 2 - 20, FlxG.width, "CLICK BOTH BUTTONS TO START!", 48);
        startText.setFormat(Paths.font("vcr.ttf"), 48, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
        startText.borderSize = 3;
        popupsLayer.add(startText);
        FlxTween.tween(startText, {alpha: 0.2}, 0.5, {type: PINGPONG, ease: FlxEase.quadInOut});

        livesText = new FlxText(20, 20, 0, "LIVES: " + lives, 40);
        livesText.setFormat(Paths.font("vcr.ttf"), 40, FlxColor.RED, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
        livesText.borderSize = 3;
        uiLayer.add(livesText);
    }

    function getLevelMap(round:Int):Array<CatchEvent> 
    {
        var beatMap:Array<Int> = [];
        
        switch (round) {
            case 1:  beatMap = [7, 15, 19, 23, 27, 31];
            case 2:  beatMap = [19, 23, 27, 31];
            case 3:  beatMap = [15, 23, 31];
            case 4:  beatMap = [7, 11, 15, 19, 23, 27, 31];
            case 5:  beatMap = [19, 23, 27, 31];
            case 6:  beatMap = [7, 15, 23, 31];
            case 7:  beatMap = [7, 15, 19, 23, 31];
            case 8:  beatMap = [7, 15, 19, 23, 27, 31];
            case 9:  beatMap = [15, 19, 23, 27, 31, 35, 39, 43, 47, 51, 55, 59, 63];
            case 10: beatMap = [7, 15, 19, 23, 27, 31];
            default: return []; 
        }

        var levelEvents:Array<CatchEvent> = [];
        for (beat in beatMap) {
            var isSpecial:Bool = FlxG.random.bool(30); 
            levelEvents.push(new CatchEvent(beat, isSpecial));
        }
        
        return levelEvents; 
    }

    function generatePlushies()
    {
        var tempArray:Array<FlxSprite> = [];
        for (i in 0...24) {
            var randomPlushie = plushiePool[FlxG.random.int(0, plushiePool.length - 1)];
            var plushie = new FlxSprite(FlxG.random.float(180, 720), FlxG.random.float(230, 340)).loadGraphic(Paths.image('menus/Minigame/PlushiesMayhem/plushie/' + randomPlushie));
            plushie.scale.set(0.85, 0.85);
            plushie.updateHitbox(); 
            plushie.angle = FlxG.random.float(-35, 35);
            plushie.origin.set(plushie.width / 2, plushie.height / 2);
            tempArray.push(plushie);
        }
        
        tempArray.sort(function(a:FlxSprite, b:FlxSprite):Int {
            if (a.y < b.y) return -1;
            if (a.y > b.y) return 1;
            return 0;
        });

        for (i in 0...tempArray.length) {
            if (i < 12) plushieBackLayer.add(tempArray[i]);
            else plushieFrontLayer.add(tempArray[i]);
        }
    }

    function takeDamage()
    {
        lives--;
        livesText.text = "LIVES: " + lives;
        FlxG.camera.shake(0.01, 0.1); 

        if (lives <= 0) {
            if (FlxG.sound.music != null) FlxG.sound.music.stop();
            if (roundStartTimer != null) roundStartTimer.cancel();
            if (roundEndTimer != null) roundEndTimer.cancel();
            
            lives = 3;
            livesText.text = "LIVES: " + lives;
            
            for (claw in clawGroup.members) {
                if (claw != null) claw.kill();
            }
            
            startRound(1);
        }
    }

    function updateClawMasking()
    {
        for (claw in clawGroup.members) {
            if (claw != null && claw.alive) {
                if (claw.y < clawMaskingY) {
                    var clipY = clawMaskingY - claw.y;
                    var clipH = claw.height - clipY;
                    if (clipH < 0) clipH = 0;
                    
                    var rect = claw.clipRect;
                    if (rect == null) rect = new FlxRect();
                    rect.set(0, clipY, claw.width, clipH); 
                    claw.clipRect = rect;
                } else {
                    claw.clipRect = null;
                }
            }
        }
    }

    override function update(elapsed:Float)
    {
        super.update(elapsed);

        updateClawMasking();

        var justLeft = FlxG.mouse.justPressed;
        var justRight = FlxG.mouse.justPressedRight;

        if (justLeft) leftClickTimer = 0;
        if (justRight) rightClickTimer = 0;

        leftClickTimer += elapsed;
        rightClickTimer += elapsed;

        if (justLeft) yellowBtn.animation.play('press', true);
        if (justRight) redBtn.animation.play('press', true);

        if (!isPlaying) {
            if (leftClickTimer < 0.2 && rightClickTimer < 0.2) {
                startRound(1);
            }
            if (controls.BACK) FlxG.switchState(funkin.states.ExtraState.new);
            return;
        }

        if (FlxG.sound.music != null && songStarted) {
            globalSongTime = FlxG.sound.music.time;
            Conductor.songPosition = globalSongTime;
        }

        if (controls.BACK) {
            if(FlxG.sound.music != null) FlxG.sound.music.stop();
            if (roundStartTimer != null) roundStartTimer.cancel();
            if (roundEndTimer != null) roundEndTimer.cancel();
            FlxG.switchState(funkin.states.ExtraState.new);
            return;
        }

        if (currentMap.length == 0 && songStarted) 
        {
            if (justLeft || justRight) {
                var preciseBeat = Math.round(globalSongTime / Conductor.crotchet);
                var isSpecialStr = justRight ? "true" : "false";
                trace("new CatchEvent(" + preciseBeat + ", " + isSpecialStr + "),"); 

                var popup = new FlxSprite(FlxG.mouse.x, FlxG.mouse.y - 50).loadGraphic(Paths.image('menus/Minigame/PlushiesMayhem/ui/' + (justRight ? 'perfect' : 'goodJob')));
                popup.scale.set(0.4, 0.4);
                popupsLayer.add(popup);
                FlxTween.tween(popup, {alpha: 0, y: popup.y - 30}, 0.5, {onComplete: function(t) { popupsLayer.remove(popup, true); }});
            }
        } 
        else if (currentMap.length > 0 && songStarted)
        {
            if (currentEventIndex < currentMap.length) 
            {
                var currentEvent = currentMap[currentEventIndex];

                if (!currentEvent.isResolved && globalSongTime > currentEvent.targetTime + hitWindow) {
                    currentEvent.isResolved = true;
                    currentEventIndex++; 
                    showPopup('missed');
                    takeDamage();
                }

                if (!currentEvent.isResolved && (justLeft || justRight))
                {
                    var timeDiff = currentEvent.targetTime - globalSongTime; 
                    var absDiff = Math.abs(timeDiff);

                    if (absDiff <= hitWindow) 
                    {
                        if (currentEvent.isSpecial) {
                            if (leftClickTimer <= 0.2 && rightClickTimer <= 0.2) {
                                currentEvent.isResolved = true;
                                currentEventIndex++; 
                                showHitPopup(absDiff, timeDiff);
                                triggerClawAnimation(currentEvent);
                                leftClickTimer = 999;
                                rightClickTimer = 999;
                            }
                        } 
                        else {
                            if (justLeft) {
                                if (rightClickTimer <= 0.2) {
                                    currentEvent.isResolved = true;
                                    currentEventIndex++; 
                                    showPopup('wrongButton');
                                    takeDamage();
                                    leftClickTimer = 999;
                                    rightClickTimer = 999;
                                } else {
                                    currentEvent.isResolved = true;
                                    currentEventIndex++; 
                                    showHitPopup(absDiff, timeDiff);
                                    triggerClawAnimation(currentEvent);
                                    leftClickTimer = 999;
                                }
                            } else if (justRight) {
                                currentEvent.isResolved = true;
                                currentEventIndex++; 
                                showPopup('wrongButton');
                                takeDamage();
                                rightClickTimer = 999;
                            }
                        }
                    } else {
                        showPopup('wrongButton');
                        takeDamage();
                        if (justLeft) leftClickTimer = 999;
                        if (justRight) rightClickTimer = 999;
                    }
                }
            }
        }

        if (yellowBtn.animation.curAnim != null && yellowBtn.animation.finished) {
            yellowBtn.animation.curAnim.curFrame = 0; yellowBtn.animation.pause();
        }
        if (redBtn.animation.curAnim != null && redBtn.animation.finished) {
            redBtn.animation.curAnim.curFrame = 0; redBtn.animation.pause();
        }
    }

    function showHitPopup(absDiff:Float, timeDiff:Float)
    {
        if (absDiff <= 40) showPopup('perfect');
        else if (absDiff <= 90) showPopup('goodJob');
        else if (timeDiff > 0) showPopup('early');
        else showPopup('late');
    }

    function startRound(roundNum:Int)
    {
        songStarted = false;
        currentRound = roundNum;
        isPlaying = true;
        popupsLayer.remove(startText, true);
        
        Conductor.bpm = manualBPM;
        currentMap = getLevelMap(currentRound);
        currentEventIndex = 0;
        currentBeatCounter = 0;
        globalSongTime = 0;
        Conductor.songPosition = 0;

        for (event in currentMap) {
            event.targetTime = event.beat * Conductor.crotchet;
        }

        var soundPath = 'TorGame/torgame' + currentRound;
        var nextSound = Paths.sound(soundPath);
        
        if (nextSound == null) {
            FlxG.switchState(funkin.states.ExtraState.new);
            return;
        }

        if (FlxG.sound.music != null) {
            FlxG.sound.music.stop();
        }

        if (roundStartTimer != null) roundStartTimer.cancel();
        
        roundStartTimer = new FlxTimer().start(1.5, function(tmr:FlxTimer) {
            
            FlxG.sound.playMusic(nextSound, 1, false);
            songStarted = true;
            
            FlxG.sound.music.onComplete = function() {
                songStarted = false;
                if (roundEndTimer != null) roundEndTimer.cancel();
                
                roundEndTimer = new FlxTimer().start(2.0, function(tmr2:FlxTimer) {
                    startRound(currentRound + 1); 
                });
            };
        });
    }

    override function beatHit()
    {
        super.beatHit();
        if (!songStarted || FlxG.sound.music == null || !FlxG.sound.music.playing) return;

        stick.animation.play('idle', true);
        currentBeatCounter++; 

        if (currentMap.length > 0) 
        {
            for (event in currentMap) 
            {
                if (event.beat - 5 == currentBeatCounter && event.clawSprite == null) {
                    var newClaw = new FlxSprite(clawBaseX, clawBaseY).loadGraphic(Paths.image('menus/Minigame/PlushiesMayhem/claw'));
                    clawGroup.add(newClaw);
                    event.clawSprite = newClaw;
                }

                if (event.clawSprite != null && event.clawSprite.alive && !event.isSuccess) 
                {
                    var beatsLeft = event.beat - currentBeatCounter;
                    var tweenSpeed = 0.16;

                    FlxTween.cancelTweensOf(event.clawSprite);

                    var targetX = clawBaseX + ((5 - beatsLeft) * 110);
                    var targetY = clawBaseY;

                    if (beatsLeft == 2) {
                        targetY = clawBaseY - 50;
                        FlxG.sound.play(Paths.sound(event.isSpecial ? 'TorGame/whistle2' : 'TorGame/whistle1'));
                        if (event.isSpecial) FlxTween.tween(event.clawSprite.scale, {x: -1}, tweenSpeed, {ease: FlxEase.quadOut});
                    } 
                    else if (beatsLeft == 1) {
                        targetY = clawBaseY - 100;
                        FlxG.sound.play(Paths.sound(event.isSpecial ? 'TorGame/whistle2' : 'TorGame/whistle1'));
                        if (event.isSpecial) FlxTween.tween(event.clawSprite.scale, {x: 1}, tweenSpeed, {ease: FlxEase.quadOut});
                    }

                    FlxTween.tween(event.clawSprite, {x: targetX, y: targetY}, tweenSpeed, {ease: FlxEase.quadOut});

                    if (event.clawSprite.x > 850 || beatsLeft < -3) {
                        event.clawSprite.kill();
                    }
                }
            }
        }
    }

    function triggerClawAnimation(event:CatchEvent)
    {
        event.isSuccess = true;
        var claw = event.clawSprite;

        FlxTween.cancelTweensOf(claw);
        FlxTween.cancelTweensOf(claw.scale);
        claw.scale.x = 1; 
        
        FlxG.sound.play(Paths.sound('TorGame/clawed')); 

        FlxTween.tween(claw, {y: 70}, 0.15, {ease: FlxEase.quadIn, onComplete: function(tln) {
            
            for (p in plushieBackLayer.members) {
                if (p != null && p.alive && Math.abs(p.x - claw.x) < 120) {
                    var originalY = p.y;
                    FlxTween.tween(p, {y: originalY - 15, angle: p.angle + FlxG.random.float(-15, 15)}, 0.1, {ease: FlxEase.quadOut, onComplete: function(t) {
                        FlxTween.tween(p, {y: originalY}, 0.1, {ease: FlxEase.quadIn});
                    }});
                }
            }
            for (p in plushieFrontLayer.members) {
                if (p != null && p.alive && Math.abs(p.x - claw.x) < 120) {
                    var originalY = p.y;
                    FlxTween.tween(p, {y: originalY - 15, angle: p.angle + FlxG.random.float(-15, 15)}, 0.1, {ease: FlxEase.quadOut, onComplete: function(t) {
                        FlxTween.tween(p, {y: originalY}, 0.1, {ease: FlxEase.quadIn});
                    }});
                }
            }
            
            var randomPlush = plushiePool[FlxG.random.int(0, plushiePool.length - 1)];
            
            var miniPlush = new FlxSprite(claw.x + plushOffsetX, claw.y + plushOffsetY).loadGraphic(Paths.image('menus/Minigame/PlushiesMayhem/plushie/' + randomPlush));
            miniPlush.scale.set(0.65, 0.65);
            clawGroup.add(miniPlush);

            var dropY = clawBaseY - 140;

            FlxTween.tween(claw, {y: dropY, x: 900}, 0.25, {ease: FlxEase.quadOut});
            
            FlxTween.tween(miniPlush, {y: dropY + plushOffsetY, x: 900 + plushOffsetX}, 0.25, {ease: FlxEase.quadOut, onComplete: function(tln2) {
                
                new FlxTimer().start(0.1, function(tmr:FlxTimer) {
                    var spinAngle = FlxG.random.int(180, 360) * (FlxG.random.bool() ? 1 : -1);
                    FlxTween.tween(miniPlush, {y: 650, angle: spinAngle}, 0.45, {ease: FlxEase.quadIn, onComplete: function(tln4) {
                        clawGroup.remove(miniPlush, true); 
                    }});
                    
                    FlxTween.tween(miniPlush, {alpha: 0}, 0.25, {ease: FlxEase.linear});
                    
                    FlxTween.tween(claw, {x: 1000}, 0.4, {onComplete: function(t) {
                        claw.kill(); 
                    }});
                });
            }});
        }});
    }

    function showPopup(imageName:String)
    {
        var popup = new FlxSprite(0, 0).loadGraphic(Paths.image('menus/Minigame/PlushiesMayhem/ui/' + imageName));
        popup.screenCenter();
        popup.y -= 50;
        
        popup.scale.set(0.6, 0.6);
        FlxTween.tween(popup, {"scale.x": 1.0, "scale.y": 1.0}, 0.15, {ease: FlxEase.backOut});
        
        FlxTween.tween(popup, {alpha: 0, y: popup.y - 40}, 0.3, {startDelay: 0.2, onComplete: function(t) {
            popupsLayer.remove(popup, true);
        }});
        popupsLayer.add(popup);
    }
}