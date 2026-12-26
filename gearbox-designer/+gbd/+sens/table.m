function T = table(R, lang, mode)
%TABLE The result of a sensitivity sweep as a table for the page and the reports.
%   T = gbd.sens.table(R, lang) for a result R of gbd.sens.run and lang 'tr' or 'en' has
%   the fields
%     heading   the heading with the change tried
%     keys      1xC cellstr, the columns: input, value (tried), mass [kg], dmass (mass change [%]),
%               eta (efficiency [%]), way (whether the tooth counts were kept or searched again, but
%               for a held design), ratios (of the stages), n (planet counts), deviation (of the
%               ratios from the published ones [%], when R has an example), outcome
%     heads     1xC cellstr, their headings
%     cells     cell array, the base design first, then the variants, the input with the
%               largest mass change first; a value that does not exist is a dash
%     notes     cellstr: that the sweep was stopped; how to read it; what it means that tooth
%               counts were kept; the sentence on the example
%   T = gbd.sens.table(R, lang, mode): the numbers in the format of lang ('text', default),
%   or as numbers ('cell', the workbook; [] for none). The symbols of the texts are in their source form (gbd.ui.prose).

if nargin < 3
    mode = 'text';
end
t = @(id) gbd.ui.str(['sensitivity_' id], lang);
V = gbd.sens.variables();
keys = {'input', 'value', 'mass', 'dmass', 'eta', 'way', 'ratios', 'n', 'deviation', 'outcome'};
if isempty(R.example)
    keys(strcmp(keys, 'deviation')) = [];
end
if ~isfield(R, 'way') || strcmp(R.way, 'gears')
    keys(strcmp(keys, 'way')) = [];
end
T.keys = keys;
T.heading = sprintf(t('heading'), gbd.ui.fmt(100 * R.delta, lang));
T.heads = cellfun(@(k) t(['col_' k]), keys, 'UniformOutput', false);

base = R.base;
base.dMass_pct = 0;
C = cellsOf(base, lang, mode);
[C.input, C.value, C.way, C.outcome] = deal(t('base'), '–', '–', base.teeth);
rows = {C};
for id = R.order
    v = V(strcmp({V.id}, id{1}));
    for r = R.rows(strcmp({R.rows.id}, id{1}))
        C = cellsOf(r, lang, mode);
        [C.input, C.value] = deal(v.(['label_' lang]), gbd.sens.valueText(v, r.value, lang));
        C.way = '–';
        if isfield(r, 'way') && ~isempty(r.way) && ~strcmp(r.way, 'gears')
            C.way = t(['way_did_' r.way]);
        end
        C.outcome = outcome(r, lang, t);
        rows{end + 1} = C; %#ok<AGROW>
    end
end
T.cells = cell(numel(rows), numel(keys));
for k = 1:numel(rows)
    T.cells(k, :) = cellfun(@(key) rows{k}.(key), keys, 'UniformOutput', false);
end
read = 'read';
if isfield(R, 'held') && R.held             % the gears of a chosen design stay
    read = 'read_held';
end
T.notes = {t(read), t('symbols')};
if isfield(R, 'way') && strcmp(R.way, 'teeth')
    T.notes{end + 1} = t('read_teeth');
end
if R.cancelled
    T.notes = [{t('state_cancelled')}, T.notes];
end
if ~isempty(R.example)
    T.notes{end + 1} = sprintf(t('example'), exampleName(R.example, lang));
end
end

function C = cellsOf(r, lang, mode)
% The number cells of a design r.
C.mass = one(r.mass, 2, lang, mode, false);
C.dmass = one(r.dMass_pct, 1, lang, mode, true);
C.eta = one(100 * r.eta, 2, lang, mode, false);
C.ratios = joined(r.ratios, 3, lang, false);
C.n = joined(r.N, 0, lang, false);
C.deviation = joined(r.deviation, 1, lang, true);
end

function c = one(x, decimals, lang, mode, signed)
if ~strcmp(mode, 'cell')
    c = number(x, decimals, lang, signed);
elseif isnan(x)
    c = [];
else
    c = x;
end
end

function s = joined(x, decimals, lang, signed)
% The values of the stages in one cell, a dash for a stage without one.
if all(isnan(x))
    s = '–';
else
    s = strjoin(arrayfun(@(v) number(v, decimals, lang, signed), x, 'UniformOutput', false), ' / ');
end
end

function s = number(x, decimals, lang, signed)
if isnan(x)
    s = '–';
    return
end
s = gbd.ui.fmt(x, lang, 'Decimals', decimals);
if signed && x > 0 && any(s >= '1' & s <= '9')
    s = ['+' s];
end
end

function s = outcome(r, lang, t)
% What came of a variant, in words.
switch r.status
    case 'ok'
        s = t(['out_' r.changed]);
        if strcmp(r.changed, 'teeth')
            s = sprintf(s, r.teeth);
        end
    case 'cancelled'
        s = r.(['reason_' lang]);
    otherwise
        s = sprintf(t(['out_' r.status]), r.(['reason_' lang]));
end
end

function s = exampleName(id, lang)
E = gbd.lib.examples();
s = char(E.value(E.example == id & E.param == "name_" + lang));
end
