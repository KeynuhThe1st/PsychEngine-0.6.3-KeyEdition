package editors.content;

import StageData.StageFile;

class LegacyStageTemplates {
    static function sprite(name:String, image:String, x:Float, y:Float, scale:Float=1, sx:Float=1, sy:Null<Float>=null, filters:Int=3):Dynamic
        return {type:'sprite', name:name, image:image, x:x, y:y, scale:[scale,scale],
            scroll:[sx,sy == null ? sx : sy], color:'FFFFFF', filters:filters, antialiasing:true};
    static function animated(name:String, image:String, prefix:String, x:Float, y:Float, scale:Float=1, sx:Float=1, sy:Null<Float>=null, filters:Int=3, fps:Int=24):Dynamic {
        var obj = sprite(name,image,x,y,scale,sx,sy,filters);
        obj.type = 'animatedSprite'; obj.firstAnimation = 'idle';
        obj.animations = [{anim:'idle',name:prefix,fps:fps,loop:true,indices:[],offsets:[0,0]}];
        return obj;
    }
    public static function apply(name:String, data:StageFile):Bool {
        if(data.objects != null) return false;
        var objects:Array<Dynamic> = [];
        var chars:Dynamic = {gf:'gf',dad:'dad',boyfriend:'bf'};
        var foreground:Array<Dynamic> = [];
        switch(name) {
            case 'stage':
                objects = [sprite('stageBack','stageback',-600,-200,1,0.9),
                    sprite('stageFront','stagefront',-650,600,1.1,0.9),
                    sprite('stageLightLeft','stage_light',-125,-100,1.1,0.9,null,2),
                    sprite('stageLightRight','stage_light',1225,-100,1.1,0.9,null,2),
                    sprite('stageCurtains','stagecurtains',-500,-300,0.9,1.3,null,2)];
                objects[3].flipX = true;
            case 'spooky':
                chars.dad = 'spooky';
                objects = [animated('halloweenBG','halloween_bg','halloweem bg0',-200,-100,1,1,null,2),
                    sprite('halloweenLow','halloween_bg_low',-200,-100,1,1,null,1)];
            case 'philly':
                chars.dad = 'pico';
                objects = [sprite('sky','philly/sky',-100,0,1,0.1,null,2),
                    sprite('city','philly/city',-10,0,0.85,0.3),
                    sprite('windows','philly/window',-10,0,0.85,0.3),
                    sprite('behindTrain','philly/behindTrain',-40,50,1,1,null,2),
                    sprite('train','philly/train',2000,360),sprite('street','philly/street',-40,50)];
                objects[2].alpha = 0;
            case 'limo':
                chars = {gf:'gf-car',dad:'mom-car',boyfriend:'bf-car'};
                objects = [sprite('sunset','limo/limoSunset',-120,-50,1,0.1),
                    animated('backgroundLimo','limo/bgLimo','background limo pink',-150,480,1,0.4,null,2)];
                for(i in 0...5) objects.push(animated('dancer'+i,'limo/limoDancer','bg dancer sketch PINK',370*i+170,80,1,0.4,null,2));
                objects.push(sprite('fastCar','limo/fastCarLol',-12600,160));
                objects.push({type:'gf'});
                objects.push(animated('limo','limo/limoDrive','Limo stage',-120,550));
                objects.push({type:'dad'}); objects.push({type:'boyfriend'});
            case 'mall':
                chars = {gf:'gf-christmas',dad:'parents-christmas',boyfriend:'bf-christmas'};
                objects = [sprite('walls','christmas/bgWalls',-1000,-500,0.8,0.2),
                    animated('upperCrowd','christmas/upperBop','Upper Crowd Bob',-240,-90,0.85,0.33,null,2),
                    sprite('escalator','christmas/bgEscalator',-1100,-600,0.9,0.3,null,2),
                    sprite('tree','christmas/christmasTree',370,-250,1,0.4),
                    animated('bottomCrowd','christmas/bottomBop','Bottom Level Boppers Idle',-300,140,1,0.9),
                    sprite('snow','christmas/fgSnow',-600,700),
                    animated('santa','christmas/santa','santa idle in fear',-840,150)];
            case 'mallEvil':
                chars = {gf:'gf-christmas',dad:'monster-christmas',boyfriend:'bf-christmas'};
                objects = [sprite('evilWalls','christmas/evilBG',-400,-500,0.8,0.2),
                    sprite('evilTree','christmas/evilTree',300,-300,1,0.2),sprite('evilSnow','christmas/evilSnow',-200,700)];
            case 'school':
                chars = {gf:'gf-pixel',dad:'senpai',boyfriend:'bf-pixel'};
                objects = [sprite('sky','weeb/weebSky',0,0,6,0.1),
                    sprite('school','weeb/weebSchool',-200,0,6,0.6,0.9),
                    sprite('street','weeb/weebStreet',-200,0,6,0.95),
                    sprite('treesBack','weeb/weebTreesBack',-30,130,4.8,0.9,null,2),
                    animated('trees','weeb/weebTrees','trees_',-580,-800,2612/512,0.85,null,3,12),
                    animated('petals','weeb/petals','PETALS ALL',-200,-40,6,0.85,null,2),
                    animated('girls','weeb/bgFreaks','BG girls group',-100,190,6,0.9,null,2)];
            case 'schoolEvil':
                chars = {gf:'gf-pixel',dad:'spirit',boyfriend:'bf-pixel'};
                objects = [animated('evilSchool','weeb/animatedEvilSchool','background 2',400,200,6,0.8,0.9,2),
                    sprite('evilSchoolLow','weeb/animatedEvilSchool_low',400,200,6,0.8,0.9,1)];
            case 'tank':
                chars = {gf:'gf-tankmen',dad:'tankman',boyfriend:'bf'};
                objects = [sprite('sky','tankSky',-400,-400,1,0),sprite('clouds','tankClouds',-400,0,1,0.1,null,2),
                    sprite('mountains','tankMountains',-300,-20,1.2,0.2,null,2),sprite('buildings','tankBuildings',-200,0,1.1,0.3,null,2),
                    sprite('ruins','tankRuins',-200,0,1.1,0.35),animated('smokeLeft','smokeLeft','SmokeBlurLeft',-200,-100,1,0.4,null,2),
                    animated('smokeRight','smokeRight','SmokeRight',1100,-100,1,0.4,null,2),
                    animated('watchtower','tankWatchtower','watchtower gradient color',100,50,1,0.5,null,2),
                    animated('rollingTank','tankRolling','BG tank w lighting',300,300,1,0.5),sprite('ground','tankGround',-420,-150,1.15)];
                foreground = [animated('tank0','tank0','fg',-500,650,1,1.7,1.5),
                    animated('tank1','tank1','fg',-300,750,1,2,0.2,2),animated('tank2','tank2','foreground',450,940,1,1.5),
                    animated('tank4','tank4','fg',1300,900,1,1.5,null,2),animated('tank5','tank5','fg',1620,700,1,1.5),
                    animated('tank3','tank3','fg',1300,1200,1,3.5,2.5,2)];
            default: return false;
        }
        if(name != 'limo') for(role in ['gf','dad','boyfriend']) objects.push({type:role});
        for(obj in foreground) objects.push(obj);
        if(name == 'school' || name == 'schoolEvil') for(obj in objects) obj.antialiasing = false;
        data.objects = objects;
        if(data._editorMeta == null) data._editorMeta = chars;
        return true;
    }
}
