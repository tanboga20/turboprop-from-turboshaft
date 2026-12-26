function C = rows(Q, name, lang)
%ROWS The rows of a table of a production plan.
%   C = gbd.prod.rows(Q, name, lang) is a cell array with a row per line of the table name
%   and a column per column of gbd.prod.columns(name): texts in the language lang ('tr' or
%   'en'), '' for none; numbers, NaN for one that is not known; states as their id: pass,
%   finding, not_evaluated, planned, skipped, missing or given.
%   Q is a plan (gbd.prod.plan; its fields in gbd.prod.shape). The first column is the part
%   number, or the id of a part that has none; it is empty in the total row of the summary
%   and in the rows of the rule files at the end of the sources.
%   The operations left out follow those of the route, with the state skipped and no number.

W = gbd.prod.columns(name);
C = cell(0, numel(W));
for it = reshape(Q.items, 1, [])
    C = [C; lead(it.part, lang, ofItem(it, name, lang, Q.settings.currency))]; %#ok<AGROW>
end
switch name
    case 'summary'
        C(end + 1, :) = {'', word('total', '', lang), sum([C{:, 3}]), '', '', '', sum([C{:, 7}]), ...
            sum([C{:, 8}]), sum([C{:, 9}]), sum([C{:, 10}] .* [C{:, 3}]), Q.total.time_min, Q.total.time_lo, ...
            Q.total.time_hi, Q.total.cost, Q.total.cost_lo, Q.total.cost_hi, Q.settings.currency, worst(C(:, end))};
    case 'missing'
        for m = reshape(Q.total.missing, 1, [])
            part = Q.items(arrayfun(@(i) strcmp(i.part.id, m.part), Q.items)).part;
            C = [C; lead(part, lang, {m.(['item_' lang]), word('unit', m.unit, lang)})]; %#ok<AGROW>
        end
    case 'sources'
        for v = reshape(Q.versions, 1, [])
            C(end + 1, :) = {'', '', word('group', 'rules', lang), ...
                sprintf(gbd.ui.str('production_version', lang), v.file, v.version), ''}; %#ok<AGROW>
        end
end
end

function C = lead(part, lang, C)
% The rows of one part with its number and name in front.
no = part.partNo;
if isempty(no)
    no = part.id;
end
C = [repmat({no, part.(['name_' lang])}, size(C, 1), 1), C];
end

function C = ofItem(it, name, lang, currency)
% The rows of one part without its number and name.
g = it.grade;
h = it.heat;
C = {};
switch name
    case 'summary'
        states = [stateList(it), {it.inspection.state}];
        C = {it.part.qty, gradeName(it, lang), gbd.ui.str(gbd.prod.blankKey(it), lang), heatName(h, lang), numel(it.route.ops), ...
            nnz(strcmp(states, 'finding')), nnz(strcmp(states, 'not_evaluated')), it.part.mass_kg, ...
            it.cost.time_min, it.cost.time_lo, it.cost.time_hi, it.cost.cost, it.cost.cost_lo, ...
            it.cost.cost_hi, currency, worst(states)};
    case 'materials'
        if ~isempty(g)
            C = {g.name, g.wnr, g.uns, g.ams, g.en, g.(['condition_' lang]), g.Rm_MPa, g.Rp02_MPa, g.E_MPa, ...
                g.rho_kg_mm3, g.case_HRC_lo, g.case_HRC_hi, g.core_HRC_lo, g.core_HRC_hi, g.Tmax_C, ...
                g.(['note_' lang])};
            C = [C, based(g, lang)];
        end
    case 'heat'
        if ~isempty(h)
            C = [{heatName(h, lang), h.depth_lo, h.depth_hi, h.limit_HV(1), h.limit_HV(end), h.stock, h.before_lo, ...
                h.before_hi, h.case_HRC(1), h.case_HRC(end), h.core_HRC(1), h.core_HRC(end), h.time_h, h.iso_grade, ...
                worst({h.checks.state})}, ...
                based(h, lang)];
        end
    case 'route'
        for s = reshape(it.route.ops, 1, [])
            C = [C; {s.no, s.(['name_' lang]), named('machines', 'id', s.machine, lang), s.(['why_' lang]), ...
                s.(['gate_' lang]), s.spec, origin(s.origin, lang), 'planned'}, based(s, lang)]; %#ok<AGROW>
        end
        for s = reshape(it.route.skipped, 1, [])
            C = [C; {NaN, named('operations', 'op', s.op, lang), '', s.(['why_' lang]), '', '', ...
                origin('kural', lang), 'skipped'}, based(s, lang)]; %#ok<AGROW>
        end
    case 'dfm'
        if ~isempty(h)
            C = [C; plain(h.checks, 'heat', h, lang)];
        end
        C = [C; plain(it.route.checks, 'route', [], lang)];
        for c = reshape(it.dfm, 1, [])
            C = [C; {word('group', 'dfm', lang), c.(['label_' lang]), number(c.value), number(c.limit), c.unit, ...
                gbd.ui.prose(gbd.ui.texText(c.formula, lang), 'plain'), c.state, c.(['evidence_' lang]), c.(['action_' lang])}, based(c, lang)]; %#ok<AGROW>
        end
    case 'inspection'
        for c = reshape(it.inspection, 1, [])
            C = [C; {c.no, word('group', c.group, lang), c.(['name_' lang]), gbd.ui.symbolText(c.symbol), ...
                c.lo, c.hi, c.unit, c.(['method_' lang]), c.(['sample_' lang]), ...
                named('operations', 'op', c.after_op, lang), c.spec, c.state, c.(['reason_' lang])}, based(c, lang)]; %#ok<AGROW>
        end
    case 'cost'
        for s = reshape(it.cost.lines, 1, [])
            state = 'given';
            if s.missing
                state = 'missing';
            end
            C = [C; {named('operations', 'op', s.op, lang), named('machines', 'id', s.machine, lang), ...
                s.(['item_' lang]), s.amount, word('unit', s.unit, lang), s.price, s.cost, currency, ...
                s.main_min, s.aux_min, s.setup_min, s.lo_min, s.hi_min, state}, based(s, lang)]; %#ok<AGROW>
        end
    case 'sources'
        lists = {'material', g; 'blank', it.blank; 'heat', h; 'route', it.route.ops; 'route', it.route.skipped
            'dfm', it.dfm; 'inspection', it.inspection; 'cost', it.cost.lines};
        for k = 1:size(lists, 1)
            for s = reshape(lists{k, 2}, 1, [])
                if ~isempty(s.source_tr)
                    C = [C; {word('group', lists{k, 1}, lang)}, based(s, lang)]; %#ok<AGROW>
                end
            end
        end
        for op = [unique({it.cost.lines([it.cost.lines.main_min] > 0).op}), {'fixed'}]
            if ~isempty(op{1}) && it.cost.time_min > 0
                r = gbd.prod.timeRange(op{1});
                C = [C; {word('group', 'time_range', lang)}, based(struct('source_tr', r.text_tr, ...
                    'source_en', r.text_en), lang)]; %#ok<AGROW>
            end
        end
        if ~isempty(C)
            [~, k] = unique(strcat(C(:, 1), '|', C(:, 2)), 'stable');
            C = C(k, :);
        end
end
if isempty(C)
    C = cell(0, numel(gbd.prod.columns(name)) - 2);
end
end

function s = stateList(it)
% The states of every check of a part.
s = [{it.route.checks.state}, {it.dfm.state}];
if ~isempty(it.heat)
    s = [{it.heat.checks.state}, s];
end
end

function s = worst(states)
% The state of a whole from those of its checks.
s = 'pass';
if any(strcmp(states, 'finding'))
    s = 'finding';
elseif any(strcmp(states, 'not_evaluated'))
    s = 'not_evaluated';
end
end

function C = plain(checks, group, from, lang)
% The rows of a gbd.calc.check list; from holds their source, [] for none.
C = cell(0, 11);
for c = reshape(checks, 1, [])
    b = {'', ''};
    if ~isempty(from)
        b = based(from, lang);
    end
    C = [C; {word('group', group, lang), c.(['label_' lang]), number(c.value), number(c.limit), c.unit, '', ...
        c.state, c.(['reason_' lang]), ''}, b]; %#ok<AGROW>
end
end

function b = based(s, lang)
% The source of a row and the word of its basis.
b = {s.(['source_' lang]), ''};
if ~isempty(s.source_tr)
    b{2} = word('basis', gbd.prod.basis(s.source_tr), lang);
end
end

function x = number(x)
% The value of a check in a cell of numbers: NaN for a text or several values.
if ~(isnumeric(x) && isscalar(x))
    x = NaN;
end
end

function s = gradeName(it, lang)
s = '';
if ~isempty(it.grade)
    s = it.grade.name;
elseif ~isempty(it.part.bearing)
    s = it.part.bearing.designation;
elseif ~isempty(it.part.material) && ~isempty(it.route.ops)    % a part of the oil system: the material of the plan
    s = gbd.cad.material(it.part.material).(['name_' lang]);
end
end

function s = heatName(h, lang)
s = word('heat', 'none', lang);
if ~isempty(h)
    s = word('heat', h.process, lang);
end
end

function s = origin(x, lang)
% The origin of an operation, 'kural' or 'kullanıcı', in the language.
s = word('origin', 'rule', lang);
if strcmp(x, 'kullanıcı')
    s = word('origin', 'user', lang);
end
end

function s = named(file, key, id, lang)
% The name of an operation or a machine; '' for none.
s = '';
if ~isempty(id)
    T = gbd.prod.data(file);
    s = char(T.(['name_' lang])(T.(key) == string(id)));
end
end

function s = word(kind, id, lang)
% A word of the dictionary: production_<kind>_<id>, production_<kind> without an id.
s = gbd.ui.str(regexprep(['production_' kind '_' id], '_$', ''), lang);
end
