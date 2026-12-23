function M = massText(res, lang)
%MASSTEXT The estimated installed mass of a design as the pages and the reports show it.
%   M = gbd.report.massText(res, lang) writes gbd.arch.massEstimate(res) in lang, 'tr' or
%   'en', with the numbers of that language, as a struct with
%     row       {label, value}: its line, apart from the total mass of the design and
%               named an estimate that no limit is checked against; whole kilograms
%     short     why it differs from the calculated mass, in a sentence or two
%     note      the whole account: what each mass holds and where the difference comes from
%     methods   cellstr, a line per published mass relation: value, whether it is in the
%               band or why not, source
%     anchors   cellstr, a line per gearbox of the library: mass and kind, duty, what the
%               mass includes, its use for the factor, source
%   [] for a result without a design. The Design result page shows row and short, and note
%   behind a question mark; the HTML report and the workbook show all of it.

M = [];
E = gbd.arch.massEstimate(res);
if isnan(E.core)
    return
end
t = @(id) gbd.ui.str(id, lang);
kg = @(x) gbd.ui.fmt(x, lang, 'Decimals', 0);
label = 'mass_label';
if E.rough
    label = 'mass_label_rough';
end
if isnan(E.k)                               % no factor: the published relations alone
    label = 'mass_label';
    value = t('mass_value_none');
    if isfinite(E.lo)
        value = sprintf(t('mass_value_relations'), kg(E.lo), kg(E.hi));
    end
elseif any([E.methods.in_range])
    value = sprintf(t('mass_value_band'), kg(E.installed), kg(E.lo), kg(E.hi));
else
    value = sprintf(t('mass_value_single'), kg(E.installed));
end
M.row = {t(label), value};
M.short = E.(['short_' lang]);
M.note = E.(['note_' lang]);
M.methods = arrayfun(@(m) methodLine(m, lang, t, kg), E.methods, 'UniformOutput', false);
M.anchors = arrayfun(@(k) anchorLine(E.anchors(k, :), lang, t, kg), 1:height(E.anchors), 'UniformOutput', false);
end

function s = methodLine(m, lang, t, kg)
words = {m.(['state_' lang]), m.(['source_' lang])};
if isnan(m.value)
    s = sprintf(t('mass_method_nan'), m.(['name_' lang]), words{:});
else
    s = sprintf(t('mass_method_line'), m.(['name_' lang]), kg(m.value), words{:});
end
end

function s = anchorLine(a, lang, t, kg)
mass = gbd.ui.fmt(a.mass_kg, lang, 'Significant', 4);
if isfinite(a.mass_hi_kg)
    mass = [mass '–' kg(a.mass_hi_kg)];
end
s = sprintf(t('mass_anchor_line'), a.("name_" + lang), mass, t(['mass_kind_' char(a.kind)]), ...
    kg(a.P_kW), kg(a.n_in), kg(a.n_out), kg(a.T_out_Nm), a.("includes_" + lang), a.("use_" + lang), ...
    a.("source_" + lang));
end
