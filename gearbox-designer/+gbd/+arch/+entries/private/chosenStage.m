function [purpose, method, module] = chosenStage(in, lang, m, psi, planetary, v_max)
%CHOSENSTAGE What the guide of a stage says when its module and width come from a chosen design.
%   [purpose, method, module] = chosenStage(in, lang, m, psi, planetary, v_max): the texts
%   of a stage entry (gbd.arch.entries.parallelStage, planetaryStage) that differ from those
%   of the ordinary search, in lang ('tr' or 'en'). in has the field chosen
%   (gbd.arch.stage.shown), m = {name, value} is the module of the stage and psi the name of
%   its width ratio; planetary is true for a planetary stage and v_max the name of the pitch
%   line speed limit of a parallel one. purpose is the purpose of the step, method the item
%   on how module and width were found, module the reading of the module: the smallest that
%   passes with this width, or by how much it is larger (data/strings/goal.csv, goal_stage_*).
%   When the design is the lightest over every width (in.variants, gbd.arch.select.staged),
%   method says so (width.csv).

say = @(row) gbd.ui.str(['goal_stage_' row], lang);
n = @(x) gbd.ui.fmt(x, lang);
kind = 'purpose';
if planetary
    kind = 'purpose_planet';
end
purpose = say(kind);
w = gbd.arch.stage.widths();
text = say('method');
if isfield(in, 'variants')
    text = gbd.ui.str('width_stage_method', lang);
end
method = sprintf(text, m{1}, n(m{2}), psi, n(in.psi1), n(w(1)), n(w(end)));
if ~planetary
    method = [method ' ' sprintf(say('speed'), v_max)];
end
if in.chosen.least < m{2}
    module = sprintf(say('larger'), m{1}, n(m{2}), n(in.chosen.least));
else
    module = sprintf(say('least'), m{1}, n(m{2}));
end
end
