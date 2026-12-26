function [short, full] = dataNotice(res, lang, cs23Sentence)
%DATANOTICE Where the values of the engine, propeller and layout of a design come from.
%   short = gbd.lib.dataNotice(res, lang)
%   short = gbd.lib.dataNotice(res, lang, false)
%   [short, full] = gbd.lib.dataNotice(...)
%
%   res is a gbd.run result (its params, sources and arch, and R of a design), lang 'tr' or
%   'en'. The origins are those of gbd.lib.origins; the texts stand in data/strings/owndata.csv.
%     short   the notice of the result card and of the HTML report: how many values come from
%             each kind of source and which ones are not known. For the T700 example, whose
%             values are all its own, '' or, when the power, the propeller, the speeds or the
%             architecture leave the example (gbd.lib.differsFromStudy), that they stay the
%             study's. When the aeroplane is too heavy for the gyroscopic manoeuvre of
%             CS 23 (gbd.lib.beyondCs23) the sentence note_study_mtow follows. With false as the third
%             argument it is left out, for a view that shows it already as a warning (the
%             cs23_mtow row of gbd.report.designWarnings).
%     full    the list for the warnings of the design: every kind of source with its values,
%             then what follows from each value that is not known, with what the design still
%             stands (gbd.arch.layout.shaftAllowance), and the range of each estimate
%   Both are '' for a result whose values are not known.
%   Error gbd:ui:lang for another language.

if nargin < 3
    cs23Sentence = true;
end
T = gbd.ui.str(lang);                       % gbd:ui:lang unless 'tr' or 'en'
[short, full] = deal('');
if ~isfield(res, 'params') || ~isfield(res.params, 'engine_id')
    return
end
S = res.params;
parts = {};
if isfield(S, 'mission_mode') && isfield(res, 'sources') && isstruct(res.sources)
    I = items(gbd.lib.origins(S, res.sources), res, lang, T);
    study = strcmp({I.group}, 'study');
    unknown = strcmp({I.group}, 'none');
    if all(study | unknown)                 % the example's own values, all of them
        full = T.owndata_full_study;
        if gbd.lib.differsFromStudy(S, res.arch)
            full = [full ' ' T.owndata_study_moved];
            parts{end + 1} = T.owndata_study_moved;
        end
        full = [full ' ' grouped(I(study), T)];
    else
        [names, ~, k] = unique({I(~unknown).group}, 'stable');
        counts = arrayfun(@(j) sprintf('%s (%d)', T.(['owndata_group_' names{j}]), nnz(k == j)), ...
            1:numel(names), 'UniformOutput', false);
        parts{end + 1} = sprintf(T.owndata_short, strjoin(counts, ', '));
        lack = I(unknown);
        if ~isempty(lack)
            parts{end + 1} = sprintf(T.owndata_short_lack, strjoin({lack.name}, ', '));
        end
        full = strjoin([{T.owndata_full}, {grouped(I(~unknown), T)}, lacks(I, res, lang, T)], ' ');
    end
end
if cs23Sentence && gbd.lib.beyondCs23(S)
    parts{end + 1} = sprintf(T.note_study_mtow, gbd.ui.fmt(S.MTOW_kg, lang));
end
short = strjoin(parts, ' ');
end

function I = items(O, res, lang, T)
% The quantities of the origins O as the reader meets them: their id, name, value as text
% and group (the kind of source; 'none' for a value that is not known). The time and torque
% shares of the mission are one, and so is a continuous duty.
defs = gbd.params.definitions();
I = struct('id', {}, 'name', {}, 'value', {}, 'group', {}, 'origin', {}, 'range', {});
design = isfield(res, 'R') && isstruct(res.R) && isfield(res.R, 'in');
own = struct('overhang_mm', 'prop_overhang', 'span_prop_mm', 'prop_span', 'span_stage_mm', 'span1_extra');
for o = O
    id = o.id;
    if strcmp(id, 'mission_T') || strcmp(id, 'mission_F_N') && strcmp(o.origin, 'continuous')
        continue                            % said with the time shares
    end
    if strcmp(id, 'prop_cg_mm') && strcmp(o.origin, 'none') && isfinite(res.params.overhang_mm) ...
            && ~strcmp(O(strcmp({O.id}, 'overhang_mm')).origin, 'agb')
        continue                            % the overhang that is given holds it
    end
    i = struct('id', id, 'name', T.(['owndata_name_' id]), 'value', '', 'group', o.origin, 'origin', o.origin, 'range', o.range);
    x = o.value;
    if design && isfield(own, id) && strcmp(o.origin, 'design') && isfield(res.R.in, own.(id))
        x = res.R.in.(own.(id));
    end
    if strcmp(o.origin, 'continuous')
        [i.id, i.name, i.group] = deal('continuous', T.owndata_name_continuous, 'choice');
    elseif strcmp(o.origin, 'left_out')
        i.group = 'none';
    elseif isscalar(x)
        i.value = amount(x, defs(strcmp({defs.id}, id)).unit, lang);
    end
    I(end + 1) = i; %#ok<AGROW>
end
end

function s = amount(x, unit, lang)
% A number with its unit; a percentage as each language writes it.
s = gbd.ui.withUnit(gbd.ui.fmt(x, lang), unit, lang);
end

function s = grouped(I, T)
% "Yayımlanmış veri: kısa süreli devir sınırı (%110), ... Üst sınır: ...", a sentence for
% each kind of source, in the order they come.
lang = {'tr', 'en'};
lang = lang{1 + isequal(T.owndata_group_study, gbd.ui.str('owndata_group_study', 'en'))};
list = {};
for g = unique({I.group}, 'stable')
    of = I(strcmp({I.group}, g{1}));
    text = {of.name};
    given = ~cellfun(@isempty, {of.value});
    text(given) = strcat({of(given).name}, {' ('}, {of(given).value}, {')'});
    list{end + 1} = sprintf('%s: %s.', gbd.ui.upperFirst(T.(['owndata_group_' g{1}]), lang), ...
        strjoin(text, ', ')); %#ok<AGROW>
end
s = strjoin(list, ' ');
end

function c = lacks(I, res, lang, T)
% What follows from each value that is not known or stands for one that is not; for an
% estimate of the app its smallest and largest value too.
c = {};
P = [];
defs = gbd.params.definitions();
for i = I
    key = ['owndata_lack_' i.id];
    if ~isempty(i.range)
        unit = defs(strcmp({defs.id}, i.id)).unit;
        c{end + 1} = sprintf(T.(['owndata_estimate_' i.id]), gbd.ui.fmt(i.range(1), lang, 'Significant', 3), ...
            gbd.ui.withUnit(gbd.ui.fmt(i.range(2), lang, 'Significant', 3), unit, lang)); %#ok<AGROW>
        continue
    end
    if ~isfield(T, key) || ~any(strcmp(i.origin, {'none', 'left_out', 'bound', 'continuous'}))
        continue
    end
    c{end + 1} = T.(key); %#ok<AGROW>
    if ~any(strcmp(i.id, {'M_1P_Nm', 'prop_cg_mm'})) || ~isfield(res, 'R') || ~isstruct(res.R) ...
            || ~all(isfield(res.R, {'in', 'best'})) || ~isfield(res.R.best, 'prop')
        continue
    end
    if isempty(P)
        P = gbd.arch.layout.shaftAllowance(res.R.best.prop, res.R.in);
    end
    x = {P.M_1P_max, 4};
    if strcmp(i.id, 'prop_cg_mm')
        x = {P.cg_max_mm, 3};
    end
    c{end + 1} = sprintf(T.([key '_max']), gbd.ui.fmt(x{1}, lang, 'Significant', x{2}, 'Round', 'down')); %#ok<AGROW>
end
end
