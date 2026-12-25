package funkin.states;

import funkin.input.TurboControl;
import funkin.input.TurboControl.TurboControlGroup;
import funkin.backend.FallbackState;
import funkin.states.editors.ChartConverterState;
import funkin.data.Chart.ChartFormat;

import flixel.addons.display.FlxBackdrop;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.system.FlxAssets;
import flixel.system.FlxAssets.FlxGraphicAsset;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.util.FlxColor;

import funkin.backend.Difficulty;
import funkin.Mods;
import funkin.data.SongMetaData;
import funkin.states.editors.ChartEditorState;
import funkin.data.WeekData;
import funkin.states.*;
import funkin.states.substates.*;
import funkin.data.*;
import funkin.objects.*;

class FreeplayState extends MusicBeatState
{
<<<<<<< HEAD
    public static var vocals:Null<FlxSound> = null;

    static final TAB_BASE_Y:Float = 20;
    static final TAB_INSET_X:Float = 50;
    static final TAB_HOVER_SCALE:Float = 1.1;
    static final CYCLE_TEXT_Y:Float = 34;
    static final SCORE_BG_ALPHA:Float = 0.6;
    static final FC_COLOR:Int = 0xFFFFD94A;

    static final WAVE_STAGGER:Float = 0.065;
    static final WAVE_DURATION:Float = 0.55;
    static final WAVE_ENTER_DELAY:Float = 0.12;

    static final NON_ALNUM:EReg = ~/[^a-z0-9]/g;

    static final STORY_ORDER:Array<String> = [
        'torrent', 'sensoryoverload', 'jailbreak', 'kickstart',
        'nightrider', 'turbocharged', 'maelstrom', 'blossom',
        'adoreu', 'heartbreaker', 'ghostinthemachine'
    ];

    static final KEY_FALLBACKS:Map<String, String> = [
        'ghostinthemachine' => 'loveinthemachine'
    ];

    static final BONUS_ORDER:Array<String> = [
        'bitcrush', 'firewall', 'subzero', 'giveaway', 'nexus',
        'shockwave', 'blueberry', 'capriccio', 'lightshow', 'arcade',
        'spacefunk', 'microschemes', 'mixdrop', 'bios', 'bigshot',
        'firewallalt', 'subzeroalt', 'blossomremix', 'adoreuremix', 'heartbreakerremix'
    ];

    static final SONG_LABELS:Map<String, String> = [
        'torrent' => 'TORRENT',
        'sensoryoverload' => 'SENSORY OVERLOAD',
        'jailbreak' => 'JAILBREAK',
        'kickstart' => 'KICKSTART',
        'nightrider' => 'NIGHT RIDER',
        'turbocharged' => 'TURBOCHARGED',
        'maelstrom' => 'MAELSTROM',
        'blossom' => 'BLOSSOM',
        'adoreu' => 'ADORE U',
        'heartbreaker' => 'HEARTBREAKER',
        'ghostinthemachine' => 'GHOST IN THE MACHINE',
        'loveinthemachine' => 'GHOST IN THE MACHINE',
        'bitcrush' => 'BITCRUSH',
        'firewall' => 'FIREWALL',
        'subzero' => 'SUBZERO',
        'giveaway' => 'GIVEAWAY',
        'nexus' => 'NEXUS',
        'shockwave' => 'SHOCKWAVE',
        'blueberry' => 'BLUEBERRY',
        'capriccio' => 'CAPRICCIO',
        'lightshow' => 'LIGHTSHOW',
        'arcade' => 'ARCADE',
        'spacefunk' => 'SPACE FUNK',
        'microschemes' => 'MICROSCHEMES',
        'mixdrop' => 'MIXDROP',
        'bios' => 'BIOS',
        'bigshot' => 'BIG SHOT',
        'firewallalt' => 'FIREWALL (ALT)',
        'subzeroalt' => 'SUBZERO (ALT)',
        'blossomremix' => 'BLOSSOM REMIX',
        'adoreuremix' => 'ADORE U REMIX',
        'heartbreakerremix' => 'HEARTBREAKER REMIX'
    ];

    static final UNSELECTED_LABELS:Map<String, String> = [
        'ghostinthemachine' => 'LOVE IN THE MACHINE',
        'loveinthemachine' => 'LOVE IN THE MACHINE'
    ];

    static var _hsProbed:Bool = false;
    static var _hsMissesFn:Dynamic = null;
    static var _hsSongMissesFn:Dynamic = null;
    static var _hsFcFn:Dynamic = null;

    public static var currentTab:Int = 0;
    public static var curSelected:Int = 0;
    public static var lastDifficultyName:String = '';
    static var savedSelected:Array<Int> = [0, 0];

    public var debugBG:FlxSprite;
    public var debugTxt:FlxText;
    public var songs:Array<FreeplaySong> = [];
    public var songPool:Array<FreeplaySong> = [];
    public var freeplayTabs:Array<FreeplayTab> = [];
    public var curDifficulty:Int = -1;

    public var topBar:FlxSprite;
    public var tabStory:FlxSprite;
    public var tabBonus:FlxSprite;
    public var cycleText:FlxText;
    public var resetText:FlxText;

    public var scoreBG:FlxSprite;
    public var pbText:FlxText;
    public var scoreText:FlxText;
    public var diffText:FlxText;

    public var lerpScore:Int = 0;
    public var lerpRating:Float = 0;
    public var intendedScore:Int = 0;
    public var intendedRating:Float = 0;

    public var grpSongs:FlxTypedGroup<Alphabet>;
    public var grpIcons:FlxTypedGroup<HealthIcon>;
    public var curPlaying:Bool = false;
    public var bg:FlxSprite;

    var tabViews:Array<TabView> = [];
    var _gStorySel:FlxGraphicAsset;
    var _gStoryUnsel:FlxGraphicAsset;
    var _gBonusSel:FlxGraphicAsset;
    var _gBonusUnsel:FlxGraphicAsset;

    var waveActive:Bool = false;
    var waveElapsed:Float = 0;
    var slideDistance:Float = 1460;
    var listBaseY:Float = 0;

    var tabStoryBaseX:Float = TAB_INSET_X;
    var tabBonusBaseX:Float = 0;
    var tabBottom:Float = 0;
    var tabStoryPressTimer:Float = 0;
    var tabBonusPressTimer:Float = 0;
    var clickCooldown:Float = 0.15;
    var _mousePos:FlxPoint = FlxPoint.get();

    var _shownScore:Int = -1;
    var _shownRating:Float = -1;
    var _shownDiff:Null<String> = null;
    var _colorsDirty:Bool = false;

    var mayGoToChartConverter:Bool = false;
    var instPlayingSong:String = '';
    var holdTime:Float = 0;

    static function normalizeSongKey(name:String):String
    {
        return name == null ? '' : NON_ALNUM.replace(name.toLowerCase(), '');
    }

    static function isNoMiss(songName:String, diff:Int):Bool
    {
        if (Highscore.getScore(songName, diff) <= 0) return false;
        if (Highscore.getRating(songName, diff) >= 1) return true;

        if (!_hsProbed)
        {
            _hsProbed = true;
            _hsMissesFn = Reflect.field(Highscore, 'getMisses');
            if (_hsMissesFn != null && !Reflect.isFunction(_hsMissesFn)) _hsMissesFn = null;
            _hsSongMissesFn = Reflect.field(Highscore, 'getSongMisses');
            if (_hsSongMissesFn != null && !Reflect.isFunction(_hsSongMissesFn)) _hsSongMissesFn = null;
            _hsFcFn = Reflect.field(Highscore, 'getFC');
            if (_hsFcFn != null && !Reflect.isFunction(_hsFcFn)) _hsFcFn = null;
        }

        if (_hsMissesFn != null)
        {
            final m:Dynamic = Reflect.callMethod(Highscore, _hsMissesFn, [songName, diff]);
            if (Std.isOfType(m, Int)) return cast(m, Int) == 0;
        }
        if (_hsSongMissesFn != null)
        {
            final m:Dynamic = Reflect.callMethod(Highscore, _hsSongMissesFn, [songName, diff]);
            if (Std.isOfType(m, Int)) return cast(m, Int) == 0;
        }
        if (_hsFcFn != null)
        {
            final fc:Dynamic = Reflect.callMethod(Highscore, _hsFcFn, [songName, diff]);
            if (Std.isOfType(fc, Bool)) return cast(fc, Bool);
        }
        return false;
    }

    override function create()
    {
        FunkinAssets.cache.clearStoredMemory();

        persistentUpdate = true;
        PlayState.isStoryMode = false;
        WeekData.reloadWeekFiles(false);
        FlxG.mouse.visible = true;

        slideDistance = FlxG.width + 180;
        listBaseY = FlxG.height * 0.48;
        clickCooldown = 0.15;
        tabViews = [new TabView(), new TabView()];

        DiscordClient.changePresence("In the Menus");
        loadFreeplayData();

        if (tabViews[0].songs.length == 0 && tabViews[1].songs.length == 0)
        {
            CoolUtil.setTransSkip(true, false);
            persistentUpdate = false;
            FlxG.switchState(() -> new FallbackState('Cannot load Freeplay as there are no songs loaded.', () -> FlxG.switchState(MainMenuState.new)));
            return;
        }

        initStateScript();
        scriptGroup.set('SongMetadata', FreeplaySong);
        scriptGroup.set('FreeplaySong', FreeplaySong);
        scriptGroup.set('WeekData', WeekData);

        bg = new FlxSprite().loadGraphic(Paths.image('menus/TSFreeplay/menuBGBlueV3'));
        bg.scrollFactor.set();
        bg.scale.set(1.05, 1.05);
        bg.screenCenter();
        add(bg);

        final checkaboard = new FlxBackdrop(Paths.image('menus/TSMainMenu/Nitro/checkaboard'));
        checkaboard.scrollFactor.set();
        checkaboard.velocity.set(40, 40);
        checkaboard.alpha = 0.26;
        add(checkaboard);

        for (tv in tabViews)
        {
            add(tv.grpSongs);
            add(tv.grpAltSongs);
            add(tv.grpIcons);
            buildTab(tv);
        }

        scoreBG = new FlxSprite().loadGraphic(Paths.image('menus/TSFreeplay/barScore'));
        scoreBG.scrollFactor.set();
        scoreBG.alpha = SCORE_BG_ALPHA;
        scoreBG.setPosition(FlxG.width - scoreBG.width + 50, 75);
        add(scoreBG);

        topBar = new FlxSprite().loadGraphic(Paths.image('menus/TSFreeplay/barMenu-old'));
        topBar.scrollFactor.set();
        add(topBar);

        _gStorySel = Paths.image('menus/TSFreeplay/storySelected');
        _gStoryUnsel = Paths.image('menus/TSFreeplay/storyUnselected');
        _gBonusSel = Paths.image('menus/TSFreeplay/bonusSelected');
        _gBonusUnsel = Paths.image('menus/TSFreeplay/bonusUnselected');

        tabStory = new FlxSprite(TAB_INSET_X, TAB_BASE_Y);
        tabStory.scrollFactor.set();
        tabStory.antialiasing = true;
        add(tabStory);

        tabBonus = new FlxSprite(0, TAB_BASE_Y);
        tabBonus.scrollFactor.set();
        tabBonus.antialiasing = true;
        add(tabBonus);

        cycleText = new FlxText(0, CYCLE_TEXT_Y, FlxG.width, "(Press X to cycle)", 16);
        cycleText.setFormat(FlxAssets.FONT_DEFAULT, 16, 0xFF7B8EC8, CENTER, OUTLINE, FlxColor.BLACK);
        cycleText.borderSize = 1.5;
        cycleText.alpha = 0.6;
        cycleText.scrollFactor.set();
        add(cycleText);
        if (freeplayTabs.length <= 1) cycleText.kill();

        final vcrFont = Paths.font("vcr.ttf");
        final pbX = FlxG.width - 376;

        pbText = new FlxText(pbX, 112, 0, "", 28);
        pbText.setFormat(vcrFont, 28, FlxColor.WHITE, LEFT, SHADOW, FlxColor.BLACK);
        pbText.borderSize = 1.5;
        pbText.scrollFactor.set();
        add(pbText);

        scoreText = new FlxText(pbX, 146, 0, "", 19);
        scoreText.setFormat(vcrFont, 19, FlxColor.WHITE, LEFT, SHADOW, FlxColor.BLACK);
        scoreText.borderSize = 1.5;
        scoreText.scrollFactor.set();
        add(scoreText);

        diffText = new FlxText(pbX, 174, 0, "", 19);
        diffText.setFormat(vcrFont, 19, FlxColor.WHITE, LEFT, SHADOW, FlxColor.BLACK);
        diffText.borderSize = 1.5;
        diffText.scrollFactor.set();
        add(diffText);

        resetText = new FlxText(16, FlxG.height - 34, 0, "Press C to reset song data", 22);
        resetText.setFormat(vcrFont, 22, 0xFF9AA4C8, LEFT);
        resetText.alpha = 0.45;
        resetText.scrollFactor.set();
        add(resetText);

        debugBG = new FlxSprite().makeScaledGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
        debugBG.alpha = 0;
        add(debugBG);

        debugTxt = new FlxText(25, 0, FlxG.width - 50, '', 32);
        debugTxt.setFormat(Paths.DEFAULT_FONT, 32, FlxColor.WHITE, CENTER, OUTLINE_FAST, FlxColor.BLACK);
        debugTxt.borderSize = 2;
        debugTxt.screenCenter(Y);
        add(debugTxt);

        WeekData.setDirectoryFromWeek();
        if (lastDifficultyName == '') lastDifficultyName = Difficulty.defaultDifficulty;
        curDifficulty = Math.round(Math.max(0, Difficulty.defaultDifficulties.indexOf(lastDifficultyName)));

        currentTab = FlxMath.wrap(currentTab, 0, freeplayTabs.length - 1);
        for (i in 0...tabViews.length)
        {
            final tv = tabViews[i];
            tv.selected = savedSelected[i];
            final off:Float = i == currentTab ? 0.0 : (i == 0 ? -slideDistance : slideDistance);
            for (j in 0...tv.offsetsX.length) tv.offsetsX[j] = off;
        }
        waveActive = false;

        applyActiveTab(false);
        updateTabGraphics();
        changeSelection(0);
        changeDiff(0);
        tabViews[0].snap(slideDistance, listBaseY);
        tabViews[1].snap(slideDistance, listBaseY);
        flushColors();

        super.create();
        scriptGroup.call('onCreate', []);
    }

    override function closeSubState()
    {
        clickCooldown = 0.15;
        changeSelection(0);
        changeDiff(0);
        flushColors();
        persistentUpdate = true;
        super.closeSubState();
    }

    override function destroy()
    {
        if (_mousePos != null)
        {
            _mousePos.put();
            _mousePos = null;
        }
        _gStorySel = _gStoryUnsel = _gBonusSel = _gBonusUnsel = null;
        super.destroy();
    }

    function makeSongText(label:String, index:Int):Alphabet
    {
        final txt = new Alphabet(0, (70 * index) + 30, label, true, false);
        txt.isMenuItem = false;
        txt.targetY = index;
        if (txt.width > 980)
        {
            final textScale:Float = 980 / txt.width;
            txt.scale.x = textScale;
            for (letter in txt.lettersArray)
            {
                letter.x *= textScale;
                letter.offset.x *= textScale;
            }
        }
        return txt;
    }

    function buildTab(tv:TabView)
    {
        final count = tv.songs.length;
        tv.initBuffers(count);
        for (i in 0...count)
        {
            final s = tv.songs[i];
            final sKey = normalizeSongKey(s.songName);
            final dKey = normalizeSongKey(s.displayName);
            final matchedKey:Null<String> = UNSELECTED_LABELS.exists(sKey) ? sKey : (UNSELECTED_LABELS.exists(dKey) ? dKey : null);
            final mainLabel = matchedKey != null ? SONG_LABELS.get(matchedKey) : s.displayName;
            final altLabel = matchedKey != null ? UNSELECTED_LABELS.get(matchedKey) : null;

            final songText = makeSongText(mainLabel, i);
            tv.grpSongs.add(songText);

            if (altLabel != null)
            {
                final altText = makeSongText(altLabel, i);
                tv.grpAltSongs.add(altText);
                tv.altSongs[i] = altText;
            }

            Mods.currentModDirectory = s.folder;
            final icon = new HealthIcon(s.songCharacter);
            icon.sprTracker = songText;
            tv.grpIcons.add(icon);
        }
    }

    function startTabWave(targetTab:Int)
    {
        waveActive = true;
        waveElapsed = 0;

        for (i in 0...tabViews.length)
        {
            final tv = tabViews[i];
            final count = tv.offsetsX.length;
            final entering = i == targetTab;
            tv.waveEnd = entering ? 0.0 : (i == 0 ? -slideDistance : slideDistance);
            tv.dirty = true;

            final anchor = count > 0 ? Std.int(FlxMath.bound(tv.selected, 0, count - 1)) : 0;
            final topVis = anchor - 2;
            final baseDelay = entering ? WAVE_ENTER_DELAY : 0.0;

            for (j in 0...count)
            {
                tv.waveStart[j] = tv.offsetsX[j];
                var rank = j - topVis;
                if (rank < 0) rank = 0;
                else if (rank > 6) rank = 6;
                tv.waveDelay[j] = baseDelay + rank * WAVE_STAGGER;
            }
        }
    }

    function stepWave(tv:TabView):Bool
    {
        var moving = false;
        for (i in 0...tv.offsetsX.length)
        {
            final rawT = (waveElapsed - tv.waveDelay[i]) / WAVE_DURATION;
            if (rawT <= 0)
            {
                tv.offsetsX[i] = tv.waveStart[i];
                moving = true;
            }
            else if (rawT >= 1)
            {
                tv.offsetsX[i] = tv.waveEnd;
            }
            else
            {
                tv.offsetsX[i] = FlxMath.lerp(tv.waveStart[i], tv.waveEnd, FlxEase.cubeOut(rawT));
                moving = true;
            }
        }
        return moving;
    }

    function buildSong(songName:String, ?info:Array<Dynamic>, weekName:String = ""):FreeplaySong
    {
        var displayName = songName;
        var icon = "face";
        var colorInt:Int = 0xFF8DA399;
        var diffs:Array<String> = [];

        final meta = getSongMeta(songName);
        final songWeek = WeekData.weeksLoaded[weekName];

        if (info != null)
        {
            if (info[0] != null) displayName = info[0];
            if (info[1] != null) icon = info[1];
            if (info[2] != null) colorInt = FlxColor.fromRGB(info[2][0], info[2][1], info[2][2]);
        }

        if (meta != null)
        {
            if (meta.displayName != null && meta.displayName != '') displayName = meta.displayName;
            if (meta.freeplayIcon != null) icon = meta.freeplayIcon;
            if (meta.freeplayColor != null) colorInt = FlxColor.fromString(meta.freeplayColor);
            if (meta.difficulties != null && meta.difficulties.length > 0) diffs = meta.difficulties.copy();
        }

        if (diffs.length == 0 && songWeek != null && songWeek.difficulties != null && songWeek.difficulties.length > 0)
        {
            diffs = songWeek.difficulties.copy();
        }

        return new FreeplaySong(songName, displayName, weekName, icon, colorInt, diffs);
    }

    public function addSong(songName:String, ?info:Array<Dynamic>, weekName:String = "")
    {
        songs.push(buildSong(songName, info, weekName));
    }

    function weekIsLocked(name:String):Bool
    {
        final leWeek = WeekData.weeksLoaded.get(name);
        if (leWeek == null) return false;
        return !leWeek.startUnlocked
            && leWeek.weekBefore.length > 0
            && (!StoryMenuState.weekCompleted.exists(leWeek.weekBefore) || !StoryMenuState.weekCompleted.get(leWeek.weekBefore));
    }

    function getSongDiffIndex(song:FreeplaySong):Int
    {
        final diffs = song.difficulties.length > 0 ? song.difficulties : Difficulty.defaultDifficulties;
        final idx = diffs.indexOf(lastDifficultyName);
        if (idx > -1) return idx;
        final defIdx = diffs.indexOf(Difficulty.defaultDifficulty);
        return defIdx > -1 ? defIdx : 0;
    }

    function flushColors()
    {
        if (!_colorsDirty) return;
        _colorsDirty = false;
        for (i in 0...tabViews.length)
        {
            final tv = tabViews[i];
            final active = i == currentTab;
            for (idx in 0...tv.grpSongs.members.length)
            {
                final item = tv.grpSongs.members[idx];
                if (item == null || idx >= tv.songs.length) continue;
                final diffIdx = (active && idx == curSelected) ? curDifficulty : getSongDiffIndex(tv.songs[idx]);
                final tint = isNoMiss(tv.songs[idx].songName, diffIdx) ? FC_COLOR : FlxColor.WHITE;
                item.color = tint;
                if (idx < tv.altSongs.length && tv.altSongs[idx] != null) tv.altSongs[idx].color = tint;
            }
        }
    }

    function updateScoreDisplay()
    {
        if (_shownScore == lerpScore && _shownRating == lerpRating && _shownDiff == lastDifficultyName) return;

        if (_shownScore != lerpScore || _shownRating != lerpRating)
        {
            _shownScore = lerpScore;
            _shownRating = lerpRating;

            final letter = if (lerpScore <= 0) 'F'
                else if (lerpRating >= 1) 'S+'
                else if (lerpRating >= 0.9) 'S'
                else if (lerpRating >= 0.8) 'A'
                else if (lerpRating >= 0.7) 'B'
                else if (lerpRating >= 0.6) 'C'
                else if (lerpRating >= 0.5) 'D'
                else if (lerpRating >= 0.4) 'E'
                else 'F';

            pbText.text = 'PERSONAL BEST: ' + letter;
            scoreText.text = 'SCORE: ' + lerpScore + '  ACC: ' + Std.string(funkin.utils.MathUtil.floorDecimal(lerpRating * 100, 2)) + '%';
        }

        if (_shownDiff != lastDifficultyName)
        {
            _shownDiff = lastDifficultyName;
            diffText.text = lastDifficultyName.toUpperCase();
        }
    }

    inline function stepScale(spr:FlxSprite, target:Float, k:Float):Void
    {
        final cur = spr.scale.x;
        if (cur == target) return;
        final next = Math.abs(cur - target) < 0.001 ? target : FlxMath.lerp(cur, target, k);
        spr.scale.set(next, next);
    }

    inline function resetTabTransform(spr:FlxSprite, x:Float, s:Float):Void
    {
        spr.scale.set(1, 1);
        spr.updateHitbox();
        spr.origin.set(spr.frameWidth * 0.5, spr.frameHeight * 0.5);
        spr.offset.set(0, 0);
        spr.setPosition(x, TAB_BASE_Y);
        spr.scale.set(s, s);
    }

    override function update(elapsed:Float)
    {
        final music = FlxG.sound.music;
        if (music != null && music.volume < 0.7) music.volume += 0.5 * elapsed;

        if (clickCooldown > 0) clickCooldown -= elapsed;
        if (tabStoryPressTimer > 0) tabStoryPressTimer -= elapsed;
        if (tabBonusPressTimer > 0) tabBonusPressTimer -= elapsed;
        if (freeplayTabs.length == 0) return;

        if (lerpScore != intendedScore)
        {
            lerpScore = Math.floor(FlxMath.lerp(lerpScore, intendedScore, 1 - Math.exp(-24 * elapsed)));
            if (Math.abs(lerpScore - intendedScore) <= 10) lerpScore = intendedScore;
        }
        if (lerpRating != intendedRating)
        {
            lerpRating = FlxMath.lerp(lerpRating, intendedRating, 1 - Math.exp(-12 * elapsed));
            if (Math.abs(lerpRating - intendedRating) <= 0.01) lerpRating = intendedRating;
        }
        updateScoreDisplay();

        FlxG.mouse.getScreenPosition(tabStory.camera, _mousePos);
        final mx = _mousePos.x;
        final my = _mousePos.y;
        final hoverStory = tabStory.exists && tabStory.visible && mx >= tabStoryBaseX && mx <= tabStoryBaseX + tabStory.frameWidth && my >= TAB_BASE_Y && my <= TAB_BASE_Y + tabStory.frameHeight;
        final hoverBonus = !hoverStory && tabBonus.exists && tabBonus.visible && mx >= tabBonusBaseX && mx <= tabBonusBaseX + tabBonus.frameWidth && my >= TAB_BASE_Y && my <= TAB_BASE_Y + tabBonus.frameHeight;

        final sTarget = tabStoryPressTimer > 0 ? 0.95 : (hoverStory ? TAB_HOVER_SCALE : 1.0);
        final bTarget = tabBonusPressTimer > 0 ? 0.95 : (hoverBonus ? TAB_HOVER_SCALE : 1.0);
        if (tabStory.scale.x != sTarget || tabBonus.scale.x != bTarget)
        {
            final k = 1 - Math.exp(-14 * elapsed);
            stepScale(tabStory, sTarget, k);
            stepScale(tabBonus, bTarget, k);
        }

        final mousePressed = clickCooldown <= 0 && FlxG.mouse.justPressed;
        var clickedTab = false;
        if (mousePressed && freeplayTabs.length > 1)
        {
            if (hoverStory)
            {
                clickedTab = true;
                tabStoryPressTimer = 0.08;
                if (currentTab != 0) switchToTab(0);
            }
            else if (hoverBonus)
            {
                clickedTab = true;
                tabBonusPressTimer = 0.08;
                if (currentTab != 1) switchToTab(1);
            }
        }

        final shiftMult = FlxG.keys.pressed.SHIFT ? 3 : 1;

        if (freeplayTabs.length > 1 && (FlxG.keys.justPressed.X || FlxG.keys.justPressed.TAB))
        {
            changeTab(FlxG.keys.pressed.SHIFT ? -1 : 1);
        }

        if (songs.length > 1)
        {
            if (FlxG.mouse.wheel != 0)
            {
                changeSelection(-FlxG.mouse.wheel * shiftMult);
                changeDiff();
            }
            if (controls.UI_UP_P)
            {
                changeSelection(-shiftMult);
                holdTime = 0;
            }
            if (controls.UI_DOWN_P)
            {
                changeSelection(shiftMult);
                holdTime = 0;
            }
            if (FlxG.keys.justPressed.HOME)
            {
                changeSelection(-curSelected);
                changeDiff();
            }
            else if (FlxG.keys.justPressed.END)
            {
                changeSelection((songs.length - 1) - curSelected);
                changeDiff();
            }
            if (controls.UI_DOWN || controls.UI_UP)
            {
                final checkLastHold = Math.floor((holdTime - 0.5) * 10);
                holdTime += elapsed;
                final checkNewHold = Math.floor((holdTime - 0.5) * 10);
                if (holdTime > 0.5 && checkNewHold > checkLastHold)
                {
                    changeSelection((checkNewHold - checkLastHold) * (controls.UI_UP ? -shiftMult : shiftMult));
                    changeDiff();
                }
            }
        }

        final wasWave = waveActive;
        if (waveActive)
        {
            waveElapsed += elapsed;
            final sMoving = stepWave(tabViews[0]);
            final bMoving = stepWave(tabViews[1]);
            if (!sMoving && !bMoving) waveActive = false;
        }
        if (wasWave || tabViews[0].dirty || tabViews[1].dirty)
        {
            final layoutLerp = 1 - Math.exp(-9.6 * elapsed);
            tabViews[0].updateLayout(slideDistance, listBaseY, layoutLerp, wasWave);
            tabViews[1].updateLayout(slideDistance, listBaseY, layoutLerp, wasWave);
        }

        if (mayGoToChartConverter)
        {
            if (controls.ACCEPT)
            {
                FlxG.switchState(() -> new funkin.states.editors.ChartConverterState());
                ChartConverterState.goToFreeplay = true;
            }
            if (controls.BACK)
            {
                mayGoToChartConverter = false;
                changeSelection(0);
            }
            flushColors();
            super.update(elapsed);
            return;
        }

        if (controls.BACK)
        {
            persistentUpdate = false;
            FlxG.sound.play(Paths.sound('cancelMenu'));
            FlxG.switchState(MainMenuState.new);
            super.update(elapsed);
            return;
        }

        if (FlxG.keys.justPressed.CONTROL)
        {
            persistentUpdate = false;
            openSubState(new GameplayChangersSubstate());
            super.update(elapsed);
            return;
        }

        if (songs.length == 0)
        {
            flushColors();
            super.update(elapsed);
            return;
        }

        if (mousePressed && !clickedTab && my > tabBottom && !(mx > FlxG.width - 390 && my < 220))
        {
            final altSongs = tabViews[currentTab].altSongs;
            for (idx in 0...grpSongs.members.length)
            {
                final item = grpSongs.members[idx];
                if (item == null) continue;
                final alt = idx < altSongs.length ? altSongs[idx] : null;
                final shown = (alt != null && alt.visible) ? alt : item;
                if (!shown.exists || !shown.visible) continue;
                final icon = idx < grpIcons.members.length ? grpIcons.members[idx] : null;
                final rowRight = (icon != null ? icon.x + icon.width : shown.x + shown.width) + 10;
                if (mx >= shown.x - 10 && mx <= rowRight && my >= shown.y - 10 && my <= shown.y + Math.max(shown.height, 68) + 10)
                {
                    if (idx == curSelected)
                    {
                        if (enterSelectedSong())
                        {
                            super.update(elapsed);
                            return;
                        }
                    }
                    else
                    {
                        changeSelection(idx - curSelected);
                        changeDiff();
                    }
                    break;
                }
            }
        }

        if (FlxG.keys.justPressed.SEVEN)
        {
            persistentUpdate = false;
            openSubState(new funkin.states.editors.SongMetaEditor(songs[curSelected].songName));
            return;
        }

        if (controls.UI_LEFT_P) changeDiff(-1);
        else if (controls.UI_RIGHT_P) changeDiff(1);
        else if (controls.UI_UP_P || controls.UI_DOWN_P) changeDiff();

        if (FlxG.keys.justPressed.SPACE)
        {
            final selectedName = songs[curSelected].songName;
            if (instPlayingSong != selectedName)
            {
                destroyFreeplayVocals();
                if (FlxG.sound.music != null) FlxG.sound.music.volume = 0;
                Mods.currentModDirectory = songs[curSelected].folder;
                PlayState.SONG = Chart.fromSong(selectedName, curDifficulty);

                vocals = PlayState.SONG.needsVoices ? new FlxSound().loadEmbedded(Paths.voices(PlayState.SONG.song)) : new FlxSound();
                FlxG.sound.list.add(vocals);
                FunkinSound.playMusic(Paths.inst(PlayState.SONG.song), 0.7);
                vocals.play();
                vocals.persist = true;
                vocals.looped = true;
                vocals.volume = 0.7;
                instPlayingSong = selectedName;
            }
        }
        else if (controls.ACCEPT)
        {
            if (enterSelectedSong())
            {
                super.update(elapsed);
                return;
            }
        }
        else if (controls.RESET || FlxG.keys.justPressed.C)
        {
            persistentUpdate = false;
            openSubState(new ResetScoreSubState(songs[curSelected].songName, curDifficulty, songs[curSelected].songCharacter));
            FlxG.sound.play(Paths.sound('scrollMenu'));
        }

        flushColors();
        super.update(elapsed);
    }

    function enterSelectedSong():Bool
    {
        persistentUpdate = false;
        final songRet = PlayState.prepareForSong(Paths.sanitize(songs[curSelected].songName.toLowerCase()), curDifficulty, false);

        if (songRet != null)
        {
            var error = songRet.toString();
            if (error.contains('incompatible format') && !error.contains(ChartFormat.UNKNOWN))
            {
                error += "\n\nIf you'd like to enter the chart converter press Accept.\nOtherwise, press Cancel to go back";
                mayGoToChartConverter = true;
            }
            debugBG.alpha = 0.7;
            debugTxt.text = 'Failed to load song.\nException: $error';
            debugTxt.screenCenter(Y);
            FlxG.sound.play(Paths.sound('cancelMenu'));
            return false;
        }

        FlxG.switchState(FlxG.keys.pressed.SHIFT ? ChartEditorState.new : PlayState.new);
        if (FlxG.sound.music != null) FlxG.sound.music.volume = 0;
        destroyFreeplayVocals();
        return true;
    }

    public static function destroyFreeplayVocals()
    {
        if (vocals != null)
        {
            vocals.stop();
            vocals.destroy();
        }
        vocals = null;
    }

    function registerSong(song:FreeplaySong, key:String, bySong:Map<String, FreeplaySong>, byDisplay:Map<String, FreeplaySong>)
    {
        songPool.push(song);
        if (!bySong.exists(key)) bySong.set(key, song);
        final dKey = normalizeSongKey(song.displayName);
        if (dKey != '' && !byDisplay.exists(dKey)) byDisplay.set(dKey, song);
    }

    function filterOrdered(order:Array<String>, bySong:Map<String, FreeplaySong>, byDisplay:Map<String, FreeplaySong>):Array<FreeplaySong>
    {
        final res:Array<FreeplaySong> = [];
        final added:Map<String, Bool> = [];
        for (key in order)
        {
            var s = bySong.get(key);
            if (s == null) s = byDisplay.get(key);
            if (s == null && KEY_FALLBACKS.exists(key))
            {
                final fb = KEY_FALLBACKS.get(key);
                s = bySong.get(fb);
                if (s == null) s = byDisplay.get(fb);
            }
            if (s == null) continue;
            final sKey = normalizeSongKey(s.songName);
            if (!added.exists(sKey))
            {
                added.set(sKey, true);
                res.push(s);
            }
        }
        return res;
    }

    function loadFreeplayData()
    {
        final mods = Mods.getListAsArray();
        songPool = [];
        freeplayTabs = [];
        final seen:Map<String, Bool> = [];
        final bySong:Map<String, FreeplaySong> = [];
        final byDisplay:Map<String, FreeplaySong> = [];

        for (mod in mods)
        {
            if (!mod.enabled) continue;
            final freeplayData = getFreeplayData(mod.folder);
            Mods.currentModDirectory = mod.folder;

            var tabs = freeplayData?.tabs;
            if (tabs == null)
            {
                final dir = FunkinAssets.readDirectory('content/${mod.folder}/data/weeks');
                tabs = [{
                    title: mod.folder,
                    directory: mod.folder,
                    fromWeeks: [for (w in dir) Paths.sanitize(w).replace('.json', '')],
                    songs: []
                }];
            }

            for (tab in tabs)
            {
                tab.directory = mod.folder;
                if (tab.fromWeeks != null)
                {
                    for (weekName in tab.fromWeeks)
                    {
                        if (weekIsLocked(weekName)) continue;
                        final week = WeekData.weeksLoaded[weekName];
                        WeekData.setDirectoryFromWeek(week);
                        if (week == null || week.songs == null || week.songs.length == 0) continue;

                        for (song in week.songs)
                        {
                            final name = Paths.sanitize(song[0]);
                            final key = normalizeSongKey(name);
                            if (seen.exists(key)) continue;
                            seen.set(key, true);
                            final label = SONG_LABELS.exists(key) ? SONG_LABELS.get(key) : name;
                            registerSong(buildSong(name, [label, song[1], song[2]], weekName), key, bySong, byDisplay);
                        }
                    }
                }
                if (tab.songs != null)
                {
                    Mods.currentModDirectory = tab.directory;
                    for (songName in tab.songs)
                    {
                        final key = normalizeSongKey(songName);
                        if (seen.exists(key)) continue;
                        seen.set(key, true);
                        final label = SONG_LABELS.exists(key) ? SONG_LABELS.get(key) : songName;
                        registerSong(buildSong(songName, [label, null, null], ""), key, bySong, byDisplay);
                    }
                }
            }
        }

        tabViews[0].songs = filterOrdered(STORY_ORDER, bySong, byDisplay);
        tabViews[1].songs = filterOrdered(BONUS_ORDER, bySong, byDisplay);

        if (tabViews[0].songs.length > 0 || tabViews[1].songs.length > 0)
        {
            freeplayTabs.push({title: 'STORY', directory: '', fromWeeks: [], songs: []});
            freeplayTabs.push({title: 'BONUS', directory: '', fromWeeks: [], songs: []});
        }
    }

    function getSongMeta(song:String):Null<SongMetaData>
    {
        var path = SongMeta.getFromPath(Paths.json('$song/data/meta'));
        return path != null ? path : SongMeta.getFromPath(Paths.json('$song/meta'));
    }

    function getFreeplayData(modFolder:String):Null<FreeplayData>
    {
        final path = Paths.getPath('data/freeplay.json', modFolder, true);
        return FunkinAssets.exists(path) ? FunkinAssets.parseJson5(FunkinAssets.getContent(path)) : null;
    }

    function applyActiveTab(animate:Bool)
    {
        final tv = tabViews[currentTab];
        songs = tv.songs;
        grpSongs = tv.grpSongs;
        grpIcons = tv.grpIcons;
        curSelected = songs.length > 0 ? Std.int(FlxMath.bound(savedSelected[currentTab], 0, songs.length - 1)) : 0;
        tv.selected = curSelected;
        if (animate) startTabWave(currentTab);
    }

    function updateTabGraphics()
    {
        final sScale = tabStory.scale.x;
        final bScale = tabBonus.scale.x;
        final isStory = currentTab == 0;

        tabStory.loadGraphic(isStory ? _gStorySel : _gStoryUnsel);
        tabBonus.loadGraphic(isStory ? _gBonusUnsel : _gBonusSel);

        tabStoryBaseX = TAB_INSET_X;
        tabBonusBaseX = FlxG.width - tabBonus.frameWidth - TAB_INSET_X;
        resetTabTransform(tabStory, tabStoryBaseX, sScale);
        resetTabTransform(tabBonus, tabBonusBaseX, bScale);
        tabBottom = TAB_BASE_Y + Math.max(tabStory.frameHeight, tabBonus.frameHeight) + 6;
    }

    function switchToTab(targetTab:Int)
    {
        if (freeplayTabs.length <= 1) return;
        final clamped = FlxMath.wrap(targetTab, 0, freeplayTabs.length - 1);
        if (clamped == currentTab) return;

        tabViews[currentTab].selected = savedSelected[currentTab] = curSelected;
        currentTab = clamped;
        FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);

        applyActiveTab(true);
        updateTabGraphics();
        changeSelection(0);
        changeDiff(0);
    }

    function changeTab(diff:Int = 0)
    {
        if (diff == 0)
        {
            applyActiveTab(false);
            updateTabGraphics();
            changeSelection(0);
            changeDiff(0);
            return;
        }
        switchToTab(currentTab + diff);
    }

    function changeDiff(change:Int = 0)
    {
        debugBG.alpha = 0;
        debugTxt.text = '';

        if (songs.length == 0)
        {
            intendedScore = 0;
            intendedRating = 0;
            return;
        }

        curDifficulty = FlxMath.wrap(curDifficulty + change, 0, Difficulty.difficulties.length - 1);
        lastDifficultyName = Difficulty.difficulties[curDifficulty];

        final name = songs[curSelected].songName;
        intendedScore = Highscore.getScore(name, curDifficulty);
        intendedRating = Highscore.getRating(name, curDifficulty);
        PlayState.storyMeta.difficulty = curDifficulty;
        _colorsDirty = true;
    }

    function changeSelection(diff:Int = 0)
    {
        debugBG.alpha = 0;
        debugTxt.text = '';
        if (songs.length == 0) return;

        if (diff != 0) FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);

        final tv = tabViews[currentTab];
        curSelected = FlxMath.wrap(curSelected + diff, 0, songs.length - 1);
        savedSelected[currentTab] = tv.selected = curSelected;
        tv.dirty = true;

        for (idx in 0...grpIcons.members.length)
        {
            final icon = grpIcons.members[idx];
            if (icon != null) icon.alpha = idx == curSelected ? 1 : 0.6;
        }
        for (idx in 0...grpSongs.members.length)
        {
            final item = grpSongs.members[idx];
            if (item == null) continue;
            final relY = idx - curSelected;
            final isSel = relY == 0;
            item.targetY = relY;
            item.alpha = isSel ? 1 : 0.6;

            final alt = idx < tv.altSongs.length ? tv.altSongs[idx] : null;
            if (alt != null)
            {
                alt.targetY = relY;
                alt.alpha = item.alpha;
                alt.setPosition(item.x, item.y);
                final wasVis = item.visible || alt.visible;
                item.visible = item.active = wasVis && isSel;
                alt.visible = alt.active = wasVis && !isSel;
                if (idx < grpIcons.members.length && grpIcons.members[idx] != null)
                {
                    grpIcons.members[idx].sprTracker = isSel ? item : alt;
                }
            }
        }

        final activeSong = songs[curSelected];
        Mods.currentModDirectory = activeSong.folder;
        Difficulty.reset();
        if (activeSong.difficulties.length > 0) Difficulty.difficulties = activeSong.difficulties.copy();

        curDifficulty = Difficulty.difficulties.contains(Difficulty.defaultDifficulty)
            ? Math.round(Math.max(0, Difficulty.defaultDifficulties.indexOf(Difficulty.defaultDifficulty)))
            : 0;

        final newPos = Difficulty.difficulties.indexOf(lastDifficultyName);
        if (newPos > -1) curDifficulty = newPos;

        intendedScore = Highscore.getScore(activeSong.songName, curDifficulty);
        intendedRating = Highscore.getRating(activeSong.songName, curDifficulty);
        _colorsDirty = true;
    }
}

class TabView
{
    public var songs:Array<FreeplaySong> = [];
    public var grpSongs:FlxTypedGroup<Alphabet> = new FlxTypedGroup<Alphabet>();
    public var grpAltSongs:FlxTypedGroup<Alphabet> = new FlxTypedGroup<Alphabet>();
    public var grpIcons:FlxTypedGroup<HealthIcon> = new FlxTypedGroup<HealthIcon>();
    public var altSongs:Array<Null<Alphabet>> = [];
    public var baseX:Array<Float> = [];
    public var offsetsX:Array<Float> = [];
    public var waveStart:Array<Float> = [];
    public var waveEnd:Float = 0;
    public var waveDelay:Array<Float> = [];
    public var selected:Int = 0;
    public var dirty:Bool = false;

    public function new() {}

    public function initBuffers(count:Int)
    {
        altSongs = [for (_ in 0...count) null];
        baseX = [for (_ in 0...count) 0.0];
        offsetsX = [for (_ in 0...count) 0.0];
        waveStart = [for (_ in 0...count) 0.0];
        waveDelay = [for (_ in 0...count) 0.0];
    }

    public function snap(slideDist:Float, baseY:Float)
    {
        final len = grpSongs.members.length;
        final clamped = len > 0 ? Std.int(FlxMath.bound(selected, 0, len - 1)) : 0;
        var anyVis = false;
        var anyAltVis = false;

        for (idx in 0...len)
        {
            final item = grpSongs.members[idx];
            if (item == null) continue;
            final relY = idx - clamped;
            final alt = idx < altSongs.length ? altSongs[idx] : null;
            final showMain = alt == null || relY == 0;
            final rowItem = showMain ? item : alt;

            item.targetY = relY;
            final offX = idx < offsetsX.length ? offsetsX[idx] : slideDist;
            final bx = (relY * 20) + 90;
            baseX[idx] = bx;
            final rx = bx + offX;
            final ry = (relY * 156) + baseY;
            item.setPosition(rx, ry);
            item.alpha = relY == 0 ? 1 : 0.6;

            if (alt != null)
            {
                alt.targetY = relY;
                alt.setPosition(rx, ry);
                alt.alpha = item.alpha;
            }

            final vis = rx < FlxG.width + 60 && rx + rowItem.width + 200 > 0 && ry > -200 && ry < FlxG.height + 100;
            item.visible = item.active = vis && showMain;
            if (alt != null)
            {
                alt.visible = alt.active = vis && !showMain;
                if (vis && !showMain) anyAltVis = true;
            }
            if (idx < grpIcons.members.length)
            {
                final icon = grpIcons.members[idx];
                if (icon != null)
                {
                    icon.sprTracker = rowItem;
                    icon.alpha = item.alpha;
                    icon.setPosition(rx + rowItem.width + 10, ry - 30);
                    icon.visible = icon.active = vis;
                }
            }
            if (vis) anyVis = true;
        }
        grpSongs.visible = grpSongs.active = anyVis;
        grpAltSongs.visible = grpAltSongs.active = anyAltVis;
        grpIcons.visible = grpIcons.active = anyVis;
        dirty = false;
    }

    public function updateLayout(slideDist:Float, baseY:Float, lerpVal:Float, force:Bool)
    {
        if (!dirty && !force) return;
        var anyVis = false;
        var anyAltVis = false;
        var moving = false;

        for (idx in 0...grpSongs.members.length)
        {
            final item = grpSongs.members[idx];
            if (item == null) continue;
            final alt = idx < altSongs.length ? altSongs[idx] : null;
            final showMain = alt == null || item.targetY == 0;
            final rowItem = showMain ? item : alt;

            final offX = idx < offsetsX.length ? offsetsX[idx] : slideDist;
            final targetX = (item.targetY * 20) + 90;
            final targetY = (item.targetY * 156) + baseY;

            final bx = baseX[idx];
            final nextBX = Math.abs(bx - targetX) < 0.05 ? targetX : FlxMath.lerp(bx, targetX, lerpVal);
            baseX[idx] = nextBX;
            final rx = nextBX + offX;

            final iy = item.y;
            final nextY = Math.abs(iy - targetY) < 0.05 ? targetY : FlxMath.lerp(iy, targetY, lerpVal);
            item.setPosition(rx, nextY);

            if (alt != null) alt.setPosition(rx, nextY);
            if (nextBX != targetX || nextY != targetY) moving = true;

            final vis = rx < FlxG.width + 60 && rx + rowItem.width + 200 > 0 && nextY > -200 && nextY < FlxG.height + 100;
            item.visible = item.active = vis && showMain;
            if (alt != null)
            {
                alt.visible = alt.active = vis && !showMain;
                if (vis && !showMain) anyAltVis = true;
            }
            if (idx < grpIcons.members.length)
            {
                final icon = grpIcons.members[idx];
                if (icon != null) icon.visible = icon.active = vis;
            }
            if (vis) anyVis = true;
        }
        grpSongs.visible = grpSongs.active = anyVis;
        grpAltSongs.visible = grpAltSongs.active = anyAltVis;
        grpIcons.visible = grpIcons.active = anyVis;
        dirty = moving;
    }
=======
	public static var vocals:Null<FlxSound> = null;
	
	public var debugBG:FlxSprite;
	public var debugTxt:FlxText;
	
	public var songs:Array<FreeplaySong> = [];
	
	public var freeplayTabs:Array<FreeplayTab> = [];
	
	public static var currentTab:Int = 0;
	
	public var selector:FlxText;
	
	public static var curSelected:Int = 0;
	
	public var curDifficulty:Int = -1;
	
	public static var lastDifficultyName:String = '';
	
	public var scoreBG:FlxSprite;
	public var scoreText:FlxText;
	public var diffText:FlxText;
	public var tabText:FlxText;
	public var tabHint:FlxText;
	public var lerpScore:Int = 0;
	public var lerpRating:Float = 0;
	public var intendedScore:Int = 0;
	public var intendedRating:Float = 0;
	
	public var grpSongs:FlxTypedGroup<Alphabet>;
	public var grpIcons:FlxTypedGroup<HealthIcon>;
	public var curPlaying:Bool = false;
	
	public var bg:FlxSprite;
	public var intendedColor:Int;
	
	var mayGoToChartConverter:Bool = false;
	
	var turboGroup:TurboControlGroup;
	var turboDown:TurboControl;
	var turboUp:TurboControl;
	
	override function create()
	{
		FunkinAssets.cache.clearStoredMemory();
		
		persistentUpdate = true;
		PlayState.isStoryMode = false;
		WeekData.reloadWeekFiles(false);
		
		DiscordClient.changePresence("In the Menus");
		
		turboGroup = new TurboControlGroup();
		add(turboGroup);
		
		turboDown = TurboControl.fromAction('ui_down');
		turboGroup.add(turboDown);
		
		turboUp = TurboControl.fromAction('ui_up');
		turboGroup.add(turboUp);
		
		loadFreeplayData();
		
		if (freeplayTabs.length == 0)
		{
			CoolUtil.setTransSkip(true, false);
			persistentUpdate = false;
			FlxG.switchState(() -> new FallbackState('Cannot load Freeplay as there are no tabs loaded.', () -> FlxG.switchState(MainMenuState.new)));
			return;
		}
		
		initStateScript();
		
		scriptGroup.set('SongMetadata', FreeplaySong); // backwards compat bs ig
		scriptGroup.set('FreeplaySong', FreeplaySong);
		scriptGroup.set('WeekData', WeekData);
		
		bg = new FlxSprite().loadGraphic(Paths.image('menus/menuDesat'));
		add(bg);
		bg.screenCenter();
		
		grpSongs = new FlxTypedGroup<Alphabet>();
		add(grpSongs);
		
		grpIcons = new FlxTypedGroup<HealthIcon>();
		add(grpIcons);
		
		scoreText = new FlxText(0, 5, FlxG.width - 6, "", 32);
		scoreText.setFormat(Paths.DEFAULT_FONT, 32, FlxColor.WHITE, RIGHT);
		
		final scoreBGSize = 66 + 33 * (Math.min(freeplayTabs.length, 2));
		
		scoreBG = new FlxSprite(scoreText.x - 6, 0).makeScaledGraphic(1, scoreBGSize, 0xFF000000);
		scoreBG.alpha = 0.6;
		add(scoreBG);
		
		diffText = new FlxText(scoreText.x, scoreText.y + 36, 0, "", 24);
		diffText.font = scoreText.font;
		add(diffText);
		
		tabText = new FlxText(diffText.x, diffText.y + 28, 0, 24);
		tabText.font = scoreText.font;
		add(tabText);
		
		tabHint = new FlxText(tabText.x, tabText.y + 28, 0, 24);
		tabHint.font = scoreText.font;
		tabHint.text = "Press TAB to switch tabs.";
		tabHint.color = FlxColor.GRAY;
		add(tabHint);
		
		if (freeplayTabs.length <= 1) tabHint.kill();
		
		if (freeplayTabs.length == 0) tabText.kill();
		
		add(scoreText);
		
		var textBG:FlxSprite = new FlxSprite(0, FlxG.height - 26).makeGraphic(FlxG.width, 26, 0xFF000000);
		textBG.alpha = 0.6;
		add(textBG);
		
		final leText:String = "Press SPACE to listen to the Song / Press CTRL to open the Gameplay Changers Menu / Press RESET to Reset your Score and Accuracy.";
		final size:Int = 16;
		
		var text:FlxText = new FlxText(textBG.x, textBG.y + 4, FlxG.width, leText, size);
		text.setFormat(Paths.DEFAULT_FONT, size, FlxColor.WHITE, RIGHT);
		text.scrollFactor.set();
		add(text);
		
		debugBG = new FlxSprite().makeScaledGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		debugBG.alpha = 0;
		add(debugBG);
		
		debugTxt = new FlxText(25, 0, FlxG.width - 50, '', 32);
		debugTxt.setFormat(Paths.DEFAULT_FONT, 32, FlxColor.WHITE, CENTER, OUTLINE_FAST, FlxColor.BLACK);
		debugTxt.borderSize = 2;
		debugTxt.screenCenter(Y);
		add(debugTxt);
		
		WeekData.setDirectoryFromWeek();
		
		changeTab();
		
		changeDiff();
		
		bg.color = songs[curSelected].color;
		intendedColor = bg.color;
		
		if (lastDifficultyName == '')
		{
			lastDifficultyName = Difficulty.defaultDifficulty;
		}
		curDifficulty = Math.round(Math.max(0, Difficulty.defaultDifficulties.indexOf(lastDifficultyName)));
		
		super.create();
		scriptGroup.call('onCreate', []);
	}
	
	override function closeSubState()
	{
		changeSelection();
		persistentUpdate = true;
		super.closeSubState();
	}
	
	function createSongs()
	{
		for (i in 0...songs.length)
		{
			var songText:Alphabet = new Alphabet(0, (70 * i) + 30, songs[i].displayName, true);
			songText.isMenuItem = true;
			songText.targetY = i;
			grpSongs.add(songText);
			
			if (songText.width > 980)
			{
				var textScale:Float = 980 / songText.width;
				songText.scale.x = textScale;
				for (letter in songText.lettersArray)
				{
					letter.x *= textScale;
					letter.offset.x *= textScale;
				}
			}
			
			Mods.currentModDirectory = songs[i].folder;
			var icon:HealthIcon = new HealthIcon(songs[i].songCharacter);
			icon.sprTracker = songText;
			
			grpIcons.add(icon);
		}
		
		changeSelection();
	}
	
	public function addSong(songName:String, ?info:Array<Dynamic>, weekName:String = "")
	{
		var displayName:String = songName;
		var icon:String = "face";
		var color:String = "#8DA399";
		
		final meta = getSongMeta(songName);
		
		if (meta == null && info != null)
		{
			if (info[0] != null) displayName = info[0];
			if (info[1] != null) icon = info[1];
			if (info[2] != null) color = FlxColor.fromRGB(info[2][0], info[2][1], info[2][2]).toHexString();
		}
		else if (meta != null)
		{
			if (meta.displayName != null) displayName = meta.displayName;
			if (meta.freeplayIcon != null) icon = meta.freeplayIcon;
			if (meta.freeplayColor != null) color = meta.freeplayColor;
		}
		
		songs.push(new FreeplaySong(songName, displayName, weekName, icon, FlxColor.fromString(color)));
	}
	
	function weekIsLocked(name:String):Bool
	{
		var leWeek:WeekData = WeekData.weeksLoaded.get(name);
		if (leWeek == null) return false;
		
		return (!leWeek.startUnlocked
			&& leWeek.weekBefore.length > 0
			&& (!StoryMenuState.weekCompleted.exists(leWeek.weekBefore) || !StoryMenuState.weekCompleted.get(leWeek.weekBefore)));
	}
	
	var instPlaying:Int = -1;
	
	override function update(elapsed:Float)
	{
		if (FlxG.sound.music != null && FlxG.sound.music.volume < 0.7)
		{
			FlxG.sound.music.volume += 0.5 * FlxG.elapsed;
		}
		
		if (freeplayTabs.length == 0) return;
		
		lerpScore = Math.floor(FlxMath.lerp(lerpScore, intendedScore, FlxMath.bound(elapsed * 24, 0, 1)));
		lerpRating = FlxMath.lerp(lerpRating, intendedRating, FlxMath.bound(elapsed * 12, 0, 1));
		
		if (Math.abs(lerpScore - intendedScore) <= 10) lerpScore = intendedScore;
		if (Math.abs(lerpRating - intendedRating) <= 0.01) lerpRating = intendedRating;
		
		var ratingSplit:Array<String> = Std.string(funkin.utils.MathUtil.floorDecimal(lerpRating * 100, 2)).split('.');
		if (ratingSplit.length < 2)
		{ // No decimals, add an empty space
			ratingSplit.push('');
		}
		
		while (ratingSplit[1].length < 2)
		{ // Less than 2 decimals in it, add decimals then
			ratingSplit[1] += '0';
		}
		
		scoreText.text = 'PERSONAL BEST: ' + lerpScore + ' (' + ratingSplit.join('.') + '%)';
		positionHighscore();
		
		var shiftMult:Int = 1;
		if (FlxG.keys.pressed.SHIFT) shiftMult = 3;
		
		if (freeplayTabs.length > 1)
		{
			if (FlxG.keys.justPressed.TAB)
			{
				if (FlxG.keys.pressed.SHIFT) changeTab(-1);
				else changeTab(1);
				
				changeDiff();
				changeSelection();
			}
		}
		
		if (songs.length > 1)
		{
			if (turboDown.PRESSED || turboUp.PRESSED)
			{
				changeSelection((controls.UI_UP ? -shiftMult : shiftMult));
				changeDiff();
			}
		}
		
		if (mayGoToChartConverter)
		{
			if (controls.ACCEPT)
			{
				FlxG.switchState(() -> new funkin.states.editors.ChartConverterState());
				ChartConverterState.goToFreeplay = true;
			}
			if (controls.BACK)
			{
				mayGoToChartConverter = false;
				changeSelection();
			}
			
			super.update(elapsed);
			return;
		}
		
		if (FlxG.keys.justPressed.SEVEN)
		{
			persistentUpdate = false;
			openSubState(new funkin.states.editors.SongMetaEditor(songs[curSelected].songName));
			return;
		}
		
		if (controls.UI_LEFT_P) changeDiff(-1);
		else if (controls.UI_RIGHT_P) changeDiff(1);
		else if (controls.UI_UP_P || controls.UI_DOWN_P) changeDiff();
		
		if (controls.BACK)
		{
			persistentUpdate = false;
			FlxTween.cancelTweensOf(bg, ['color']);
			
			FlxG.sound.play(Paths.sound('cancelMenu'));
			FlxG.switchState(MainMenuState.new);
		}
		
		if (FlxG.keys.justPressed.CONTROL)
		{
			persistentUpdate = false;
			openSubState(new GameplayChangersSubstate());
		}
		else if (FlxG.keys.justPressed.SPACE)
		{
			if (instPlaying != curSelected)
			{
				destroyFreeplayVocals();
				if (FlxG.sound.music != null) FlxG.sound.music.volume = 0;
				Mods.currentModDirectory = songs[curSelected].folder;
				PlayState.SONG = Chart.fromSong(songs[curSelected].songName, curDifficulty);
				
				// ??? why would you ever to do rewrite this
				if (PlayState.SONG.needsVoices) vocals = new FlxSound().loadEmbedded(Paths.voices(PlayState.SONG.song));
				else vocals = new FlxSound();
				
				FlxG.sound.list.add(vocals);
				FunkinSound.playMusic(Paths.inst(PlayState.SONG.song), 0.7);
				vocals.play();
				vocals.persist = true;
				vocals.looped = true;
				vocals.volume = 0.7;
				instPlaying = curSelected;
			}
		}
		else if (controls.ACCEPT)
		{
			persistentUpdate = false;
			
			final songName = Paths.sanitize(songs[curSelected].songName.toLowerCase());
			
			final songRet = PlayState.prepareForSong(songName, curDifficulty, false);
			
			if (songRet != null)
			{
				var error = songRet.toString();
				
				if (error.contains('incompatible format') && !error.contains(ChartFormat.UNKNOWN)) // scuffed method...
				{
					error += "\n\nIf you'd like to enter the chart converter press Accept.\nOtherwise, press Cancel to go back";
					mayGoToChartConverter = true;
				}
				
				final message = 'Failed to load song.\nException: $error';
				debugBG.alpha = 0.7;
				debugTxt.text = message;
				debugTxt.screenCenter(Y);
				
				FlxG.sound.play(Paths.sound('cancelMenu'));
				
				super.update(FlxG.elapsed);
				return;
			}
			
			FlxTween.cancelTweensOf(bg, ['color']);
			
			if (FlxG.keys.pressed.SHIFT)
			{
				FlxG.switchState(ChartEditorState.new);
			}
			else
			{
				FlxG.switchState(PlayState.new);
			}
			
			if (FlxG.sound.music != null) FlxG.sound.music.volume = 0;
			
			destroyFreeplayVocals();
		}
		else if (controls.RESET)
		{
			persistentUpdate = false;
			openSubState(new ResetScoreSubState(songs[curSelected].songName, curDifficulty, songs[curSelected].songCharacter));
			FlxG.sound.play(Paths.sound('scrollMenu'));
		}
		
		super.update(elapsed);
	}
	
	public static function destroyFreeplayVocals()
	{
		if (vocals != null)
		{
			vocals.stop();
			vocals.destroy();
		}
		vocals = null;
	}
	
	function loadFreeplayData()
	{
		var mods:Array<{folder:String, enabled:Bool}> = Mods.getListAsArray();
		
		for (i in mods)
		{
			if (!i.enabled) continue;
			
			var freeplayData = getFreeplayData(i.folder);
			Mods.currentModDirectory = i.folder;
			
			var tabs = freeplayData?.tabs ?? null;
			
			if (tabs == null)
			{
				var dir = FunkinAssets.readDirectory('content/${i.folder}/data/weeks');
				
				var fromWeeks = [];
				for (week in dir)
				{
					final sanitizedWeek = Paths.sanitize(week).replace('.json', '');
					fromWeeks.push(sanitizedWeek);
				}
				
				tabs = [];
				tabs.push(
					{
						title: i.folder,
						directory: i.folder,
						fromWeeks: fromWeeks,
						songs: [],
					});
			}
			
			for (tab in tabs)
			{
				tab.directory = i.folder;
				freeplayTabs.push(tab);
			}
		}
	}
	
	function getSongMeta(song:String):Null<SongMetaData>
	{
		var path = SongMeta.getFromPath(Paths.json('$song/data/meta'));
		
		if (path == null) path = SongMeta.getFromPath(Paths.json('$song/meta'));
		
		return path;
	}
	
	function getFreeplayData(modFolder:String):Null<FreeplayData>
	{
		final freeplayDataPath = Paths.getPath('data/freeplay.json', modFolder, true);
		
		return FunkinAssets.exists(freeplayDataPath) ? FunkinAssets.parseJson5(FunkinAssets.getContent(freeplayDataPath)) : null;
	}
	
	function loadTab(tab:Int):Void
	{
		var tab = freeplayTabs[tab];
		if (tab.songs == null) tab.songs = [];
		
		if (tab.fromWeeks != null)
		{
			for (weekName in tab.fromWeeks)
			{
				if (weekIsLocked(weekName)) continue;
				
				var week:WeekData = WeekData.weeksLoaded[weekName];
				
				WeekData.setDirectoryFromWeek(week);
				
				// if week is null go to next item in loop
				if (week == null || (week.songs == null || week.songs.length <= 0)) continue;
				
				for (song in week.songs)
				{
					final name = Paths.sanitize(song[0]);
					final icon = song[1];
					final color = song[2];
					
					addSong(name, [name, icon, color]);
				}
			}
		}
		else Mods.currentModDirectory = tab.directory;
		for (song in tab.songs)
			addSong(song);
	}
	
	function changeDiff(change:Int = 0)
	{
		debugBG.alpha = 0;
		debugTxt.text = '';
		
		curDifficulty = FlxMath.wrap(curDifficulty + change, 0, Difficulty.difficulties.length - 1);
		
		lastDifficultyName = Difficulty.difficulties[curDifficulty];
		
		intendedScore = Highscore.getScore(songs[curSelected].songName, curDifficulty);
		intendedRating = Highscore.getRating(songs[curSelected].songName, curDifficulty);
		
		PlayState.storyMeta.difficulty = curDifficulty;
		diffText.text = '< ' + Difficulty.getCurrentDifficultyString().toUpperCase() + ' >';
		positionHighscore();
	}
	
	function changeSelection(diff:Int = 0)
	{
		debugBG.alpha = 0;
		debugTxt.text = '';
		
		if (diff != 0) FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
		
		curSelected = FlxMath.wrap(curSelected + diff, 0, songs.length - 1);
		
		var newColor:Int = songs[curSelected].color;
		if (newColor != intendedColor)
		{
			FlxTween.cancelTweensOf(bg, ['color']);
			intendedColor = newColor;
			FlxTween.color(bg, 1, bg.color, intendedColor);
		}
		
		grpIcons.forEach((icon) -> icon.alpha = 0.6);
		grpIcons.members[curSelected].alpha = 1;
		
		for (idx => item in grpSongs.members)
		{
			item.targetY = idx - curSelected;
			
			item.alpha = 0.6;
			
			if (item.targetY == 0)
			{
				item.alpha = 1;
			}
		}
		
		Mods.currentModDirectory = songs[curSelected].folder;
		
		Difficulty.reset();
		
		var songMeta = getSongMeta(songs[curSelected].songName);
		
		var weekDiffs:Array<String> = [];
		var songWeek = WeekData.weeksLoaded[songs[curSelected].week];
		if (songWeek != null) weekDiffs = songWeek.difficulties;
		
		if (songMeta != null && songMeta.difficulties != null)
		{
			Difficulty.difficulties = songMeta.difficulties;
		}
		else if (weekDiffs != null && weekDiffs.length > 0)
		{
			Difficulty.difficulties = weekDiffs;
		}
		
		if (Difficulty.difficulties.contains(Difficulty.defaultDifficulty))
		{
			curDifficulty = Math.round(Math.max(0, Difficulty.defaultDifficulties.indexOf(Difficulty.defaultDifficulty)));
		}
		else
		{
			curDifficulty = 0;
		}
		
		var newPos:Int = Difficulty.difficulties.indexOf(lastDifficultyName);
		if (newPos > -1)
		{
			curDifficulty = newPos;
		}
		
		intendedScore = Highscore.getScore(songs[curSelected].songName, curDifficulty);
		intendedRating = Highscore.getRating(songs[curSelected].songName, curDifficulty);
	}
	
	function changeTab(diff:Int = 0)
	{
		if (diff != 0) FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
		
		var len = freeplayTabs.length - 1;
		if (len < 0) len = 0;
		
		currentTab = FlxMath.wrap(currentTab + diff, 0, len);
		tabText.text = "[ " + (freeplayTabs[currentTab].title ?? 'Unknown') + " ]";
		
		clearSongs();
		
		loadTab(currentTab);
		
		createSongs();
	}
	
	function clearSongs()
	{
		songs = [];
		
		if (grpSongs != null)
		{
			grpSongs.forEach(song -> song?.destroy());
			
			grpSongs.clear();
		}
		
		if (grpIcons != null)
		{
			grpIcons.forEach(icon -> icon?.destroy());
			
			grpIcons.clear();
		}
	}
	
	private function positionHighscore()
	{
		scoreBG.scale.x = scoreText.textField.textWidth + 12 + 6;
		scoreBG.x = FlxG.width - (scoreBG.scale.x / 2);
		diffText.x = Std.int(scoreBG.x + (scoreBG.width / 2));
		diffText.x -= diffText.textField.textWidth / 2;
		tabText.x = Std.int(scoreBG.x + (scoreBG.width / 2));
		tabText.x -= tabText.textField.textWidth / 2;
		tabHint.x = Std.int(scoreBG.x + (scoreBG.width / 2));
		tabHint.x -= tabHint.textField.textWidth / 2;
	}
>>>>>>> upstream/dev
}

class FreeplaySong
{
    public var displayName:String = "";
    public var songName:String = "";
    public var week:String = "";
    public var songCharacter:String = "";
    public var color:Int = -7179779;
    public var folder:String = "";
    public var difficulties:Array<String> = [];

    public function new(song:String, displayName:String, week:String, songCharacter:String, color:Int, ?difficulties:Array<String>)
    {
        this.songName = song;
        this.displayName = displayName;
        this.week = week;
        this.songCharacter = songCharacter;
        this.color = color;
        this.folder = Mods.currentModDirectory == null ? '' : Mods.currentModDirectory;
        if (difficulties != null) this.difficulties = difficulties;
    }
}

typedef FreeplayData =
{
    var tabs:Array<FreeplayTab>;
}

typedef FreeplayTab =
{
    var title:String;
    var directory:String;
    var ?fromWeeks:Array<String>;
    var ?songs:Array<String>;
}