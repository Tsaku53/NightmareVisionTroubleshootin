package;

import flixel.FlxState;

import funkin.FunkinAssets;
import funkin.states.TitleState;
#if VIDEOS_ALLOWED
import funkin.video.FunkinVideoSprite;
#end

using StringTools;

@:access(flixel.FlxGame)
class Splash extends FlxState
{
	var _cachedAutoPause:Bool;
	
	#if VIDEOS_ALLOWED
	var video:FunkinVideoSprite;
	#end
	
	override function create()
	{
		_cachedAutoPause = FlxG.autoPause;
		FlxG.autoPause = false;
		
		FlxTimer.wait(1, () -> {
			#if VIDEOS_ALLOWED
			video = new FunkinVideoSprite();
			add(video);
			video.onFormat(() -> {
				video.setGraphicSize(0, FlxG.height);
				video.updateHitbox();
				video.screenCenter();
			});
			video.onEnd(finish);
			if (video.load(Paths.video('v3'))) video.delayAndStart();
			else
			#end
			
			finish();
		});
	}
	
	override function update(elapsed:Float)
	{
		#if VIDEOS_ALLOWED
		if (video != null)
		{
			if (FlxG.keys.justPressed.SPACE || FlxG.keys.justPressed.ENTER)
			{
				finish();
			}
		}
		#end
		super.update(elapsed);
	}
	
	function finish()
	{
		#if VIDEOS_ALLOWED
		if (video != null)
		{
			video.stop();
			video.destroy();
		}
		#end
		complete();
	}
	
	function complete()
	{
		FlxG.sound.muted = FlxG.save.data.mute;
		FlxG.sound.volume = FlxG.save.data.volume;
		
		FlxG.autoPause = _cachedAutoPause;
		FlxG.switchState(() -> Type.createInstance(Main.startMeta.initialState, []));
	}
}
