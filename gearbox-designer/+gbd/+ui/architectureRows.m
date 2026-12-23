function [t, selected, detail] = architectureRows(res, lang)
%ARCHITECTUREROWS The comparison of the architectures of a run, row by row.
%   [t, selected, detail] = gbd.ui.architectureRows(res, lang)
%
%   res is a result of gbd.run, or [] for no result; lang is 'tr' or 'en'. t holds one
%   row per candidate of the run in catalog order (res.candidates), except those a
%   forced run did not request, so a forced run has the row of its architecture only.
%   Its variables, all strings in the language lang:
%     code      the code of the architecture
%     name      the short name the description of its selected design gives (describe of
%               the catalog entry, gbd.arch.byCode); without a design the short name of
%               the code (gbd.arch.genericName; a dash for a code without one)
%     axis, rotation   the propeller axis and direction of rotation of the architecture
%               (dictionary rows arch_axis_<axis>, arch_rotation_<rotation>)
%     status    the state of the candidate (arch_status_<status>)
%     rank      its place in the ranking; '' when not ranked
%     mass      the mass of its selected design [kg], two decimals; '' without a design
%     dm        that mass minus the mass of the lightest candidate with a design [kg],
%               two decimals, as the report gives it (gbd.report.writeHtml), so that the
%               band of the selection (select_band, 0.5 kg) reads directly; '' without a
%               design
%     eta       the efficiency of its selected design at the maximum continuous power [%],
%               two decimals (gbd.calc.efficiency.candidate); a dash without a design, or
%               when its losses cannot be evaluated. It takes no part in the ranking
%     label     the word of its validation label (gbd.arch.labelWord)
%     reason    why it was screened out, failed or did not run, as the run wrote it,
%               without the code it may start with (gbd.arch.reasonText); for a design whose
%               efficiency is a dash, why it is not evaluated
%   Numbers are in the format of lang (gbd.ui.fmt); every text of t and detail is plain,
%   its symbols in the plain form (gbd.ui.prose: zs, mn). selected is the row of the selected
%   design (the architecture the run shows); [] when the run shows none. detail (n x 1
%   string) holds for each row its code and the state of the candidate as the summary
%   writes it, '<code>: <state>. <reason>' (gbd.report.candidateText). Without a result, or for a
%   run that stopped before its screening, t has no row (0 x 11) and detail is empty.
%   The Architecture comparison tool of the window shows t (gbd.ui.architectureView).
%   Error gbd:ui:lang for a language other than 'tr' and 'en'.

T = gbd.ui.str(lang);                        % gbd:ui:lang unless 'tr' or 'en'
lang = char(lang);
names = {'code', 'name', 'axis', 'rotation', 'status', 'rank', 'mass', 'dm', 'eta', 'label', 'reason'};
selected = [];
if isempty(res) || isempty(res.candidates)
    t = table('Size', [0 numel(names)], 'VariableTypes', repmat({'string'}, 1, numel(names)), ...
        'VariableNames', names);
    detail = strings(0, 1);
    return
end
C = reshape(res.candidates(~strcmp({res.candidates.status}, 'not_requested')), [], 1);
n = numel(C);
m_min = min([C.mass]);                       % NaN when none gave a design
if ~isempty(res.R) && ~isempty(res.arch)
    selected = find(strcmp({C.code}, res.arch), 1);
end
cols = repmat({strings(n, 1)}, 1, numel(names));
detail = strings(n, 1);
for k = 1:n
    c = C(k);
    a = gbd.arch.byCode(res.catalog, c.code);
    if isempty(c.R)
        [~, name] = gbd.arch.genericName(c.code, lang);
    else
        name = a.describe(c.R.best, lang).short;
    end
    [rank, mass, dm] = deal("");
    eta = "–";
    [eta_pct, why] = gbd.calc.efficiency.candidate(res, c);
    if ~isnan(eta_pct)
        eta = string(gbd.ui.fmt(eta_pct, lang, 'Decimals', 2));
    end
    reason = strtrim([gbd.arch.reasonText(c, lang) ' ' gbd.ui.byLang(lang, why{:})]);
    if ~isnan(c.rank)
        rank = string(sprintf('%d', c.rank));
    end
    if ~isnan(c.mass)
        mass = string(gbd.ui.fmt(c.mass, lang, 'Decimals', 2));
        dm = string(gbd.ui.fmt(c.mass - m_min, lang, 'Decimals', 2));
    end
    row = {c.code, name, T.(['arch_axis_' a.axis]), T.(['arch_rotation_' a.rotation]), ...
        T.(['arch_status_' c.status]), rank, mass, dm, eta, gbd.arch.labelWord(c.code, lang), ...
        reason};
    for j = 1:numel(names)
        cols{j}(k) = string(gbd.ui.prose(row{j}, 'plain'));
    end
    detail(k) = string(c.code) + ": " + string(gbd.ui.prose(gbd.report.candidateText(c, lang), 'plain'));
end
t = table(cols{:}, 'VariableNames', names);
end
