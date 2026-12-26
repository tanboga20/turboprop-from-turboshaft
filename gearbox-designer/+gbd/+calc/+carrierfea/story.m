function Y = story(~, out)
%STORY What the finite element analysis of the carrier does, step by step, for its report.
%   Y = gbd.calc.carrierfea.story(in, out) for the inputs in and their result out
%   (gbd.calc.carrierfea.compute), with the fields of gbd.calc.tell. The texts:
%   data/strings/storycarrierfea.csv.

none = {'', ''};
ids = {out.rows.id};
has = @(id) any(strcmp(ids, id)) && isfinite(out.rows(strcmp(ids, id)).value);
value = @(id) out.rows(strcmp(ids, id)).value;
short = @(id) gbd.calc.shared.short(value(id));
s = gbd.calc.step();
if has('a')
    s(end + 1) = gbd.calc.step(say('1_title'), say('1_text'), '«m» («z_{s}» + «z_{p}»)/2', 'a');
end
if has('F')
    s(end + 1) = gbd.calc.step(none, say('1_force'), '1000 «T» «K_{\gamma}»/(«N» «a»)', 'F');
end
if has('tilt_beams')
    s(end + 1) = gbd.calc.step(say('2_title'), say('2_text', short('tilt_beams')));
end
if has('tilt')
    s(end + 1) = gbd.calc.step(say('3_title'), say('3_text', value('nodes'), short('tilt')));
    if has('tilt_no_posts')
        s(end + 1) = gbd.calc.step(none, say('3_posts', short('tilt_no_posts')));
    end
    s(end + 1) = gbd.calc.step(none, say('3_ratio'), '«\delta»/«\delta_{b}»', 'ratio');
    s(end + 1) = gbd.calc.step(none, say('3_mesh', short('change')));
end
if has('f')
    s(end + 1) = gbd.calc.step(say('4_title'), say('4_text'), '«\delta» cos(«\alpha_{n}»°)', 'f');
end
if has('fm')
    s(end + 1) = gbd.calc.step(none, say('4_load'), '«f» «K_{A}» «K_{v}»', 'fm');
end
if has('share')
    s(end + 1) = gbd.calc.step(none, say('4_factor'));
    top = '«K_{H\beta,t,sp}»';
    if has('KHbt_pr')
        top = 'max(«K_{H\beta,t,sp}», «K_{H\beta,t,pr}»)';
    end
    s(end + 1) = gbd.calc.step(none, say('4_share'), ['100 (' top ' - 1)/(«K_{H\beta}» - 1)'], 'share');
end

if has('share')
    c = out.checks(strcmp({out.checks.id}, 'tilt_share'));
    if strcmp(c.state, 'finding')                   % more than all of it: as a multiple
        t = say('lead_bad', short('tilt'), gbd.calc.shared.short(value('share') / 100, 1));
    else
        t = say('lead_good', short('tilt'), gbd.calc.shared.short(value('share'), 100));
    end
elseif has('tilt')
    t = say('lead_tilt', short('tilt'));
elseif has('tilt_beams')
    t = say('lead_beams', short('tilt_beams'));
else
    t = say('lead_none');
end
if strcmp(out.checks(strcmp({out.checks.id}, 'post_fit')).state, 'finding')
    t = strcat(t, {' '}, say('lead_post'));
end
Y = gbd.calc.tell('storycarrierfea', t, s, {'post_fit', 'post'; 'mesh_convergence', 'mesh'; 'tilt_share', 'share'; ...
    'part_load', 'part'}, {});
end

function t = say(key, varargin)
t = gbd.calc.shared.say(['storycarrierfea_' key], varargin{:});
end
