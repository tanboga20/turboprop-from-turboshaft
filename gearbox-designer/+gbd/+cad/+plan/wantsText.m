function t = wantsText(b, lang)
%WANTSTEXT What the order of a bearing has to say besides its size, in words.
%   t = gbd.cad.plan.wantsText(b, lang) for the field bearing of a part, with the field wants of
%   gbd.cad.plan.orders, in lang ('tr' or 'en'): a cellstr of one text, empty for a bearing
%   without wants and for the rollers of a planet whose clearance is not known.

t = cell(1, 0);
if ~isfield(b, 'wants') || isempty(b.wants)
    return
end
w = b.wants;
if ~isempty(w.play_um)
    num = @(x, digits) gbd.ui.fmt(x, lang, 'Significant', digits);
    t = {sprintf(gbd.ui.str('cadbom_wants_planet', lang), num(w.D_w, 5), num(w.cut_um, 2), num(w.play_um(1), 2), ...
        num(w.play_um(2), 2))};
elseif ~isempty(w.clearance)
    kind = {'ball', 'shaft'};               % only a roller has profiled ends
    if ~isempty(gbd.therm.special(w.clearance))
        w.clearance = sprintf(gbd.ui.str('cadbom_wants_special', lang), w.clearance);
    end
    t = {sprintf(gbd.ui.str(['cadbom_wants_' kind{1 + contains(b.position, 'roller')}], lang), w.accuracy, w.clearance)};
end
if ~isempty(t) && ~strcmp(w.steel, 'normal')
    t{1} = [t{1} ', ' gbd.ui.str(['cadbom_wants_' w.steel], lang)];
end
end
