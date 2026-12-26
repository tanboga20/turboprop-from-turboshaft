function [B, D] = materials(res)
%MATERIALS The report and the data of the materials of a design.
%   [B, D] = gbd.report.pages.materials(res) for a gbd.run result with a design: every part with its
%   material, why it was taken and what could take its place, the conditions of the main parts, the
%   materials that were not taken and the sources (gbd.mat.rows), as a document and as data sets. The fatigue
%   check of the planet carrier (gbd.mat.carrierFatigue) is given with its stresses, for every material whose
%   strength is known.

T = @(key, varargin) gbd.calc.shared.say(['matpage_' key], varargin{:});
R = gbd.mat.rows(res);
pair = @(r, f) {r.([f '_tr']), r.([f '_en'])};
top = R(1);
B = start('design.materials', T('doc_lead', numel(R), pair(top, 'name'), pair(top, 'material'), round(top.kg, 2)), '', ...
    {T('doc_purpose')});
ids = [{'objective', 'mat_flown'}, {gbd.mat.inputs().id}, {'shaft_brg_steel', 'planet_steel', 'brg_steel_a'}];
rest = setdiff(fieldnames(res.params), ids);
sources = struct();
if isfield(res, 'sources')
    sources = res.sources;
end
[b, D] = inputRows(rmfield(res.params, rest), sources, 'design_material_inputs');
B = gbd.report.doc.add(B, 'inputs', b);
for key = {'doc_method', 'doc_method_loads', 'doc_method_bore', 'doc_method_share', 'doc_method_post', ...
        'doc_method_strength'}
    t = T(key{1});
    B = gbd.report.doc.add(B, 'method', gbd.report.doc.text(t{:}));
end

C = cell(numel(R), 6);
for k = 1:numel(R)
    r = R(k);
    C(k, :) = {pair(r, 'name'), r.qty, round(r.kg, 3), pair(r, 'material'), names(r.treatment), pair(r, 'why')};
end
[b, d] = listed('design_materials', T('doc_table'), T('doc_table_note'), {T('col_part'), T('col_qty'), T('col_kg'), ...
    T('head_material'), T('col_treatment'), T('col_why')}, C, 'Units', {'', '', 'kg', '', '', ''}, 'Widths', [18 6 8 16 16 36]);
D = [D, d];
B = gbd.report.doc.add(B, 'results', b);
C = cell(0, 4);
for r = gbd.mat.bearingSteel(res)
    C(end + 1, :) = {pair(r, 'name'), pair(r, 'steel'), pair(r, 'text'), {r.source, r.source}}; %#ok<AGROW>
end
[b, d] = listed('design_bearing_steel', T('doc_steel'), T('steel_note'), {T('col_bearings'), T('col_steel'), T('col_life'), ...
    T('col_source')}, C, 'Widths', [16 24 36 24]);
D = [D, d];
B = gbd.report.doc.add(B, 'results', b);
for key = {'note_open', 'note_small'}
    t = T(key{1});
    B = gbd.report.doc.add(B, 'results', gbd.report.doc.text(t{:}));
end

C = cell(0, 3);
for r = R(~cellfun(@isempty, {R.checks}))
    for c = r.checks
        word = 'kept';
        if ~c.pass
            word = 'broken';
        elseif ~c.sure
            word = 'unsure';
        end
        C(end + 1, :) = {pair(r, 'name'), pair(c, 'text'), T(word)}; %#ok<AGROW>
    end
end
[b, d] = listed('design_material_checks', T('doc_checks'), T('doc_checks_note'), {T('col_part'), T('col_condition'), T('col_state')}, ...
    C, 'Widths', [22 58 20]);
D = [D, d];
B = gbd.report.doc.add(B, 'checks', b);
[b, d] = tired(res, T);
if ~isempty(d)
    B = gbd.report.doc.add(B, 'checks', b);
    D = [D, d];
end

C = cell(0, 4);
for r = R(~cellfun(@isempty, {R.others}))
    for o = r.others
        C(end + 1, :) = {pair(r, 'name'), pair(o, 'name'), round(-o.saves, 2), pair(o, 'why')}; %#ok<AGROW>
    end
end
[b, d] = listed('design_material_others', T('doc_others'), T('doc_others_note'), {T('col_part'), T('col_material_only'), T('col_diff'), ...
    T('col_not')}, C, 'Units', {'', '', 'kg', ''}, 'Widths', [20 18 10 52]);
D = [D, d];
B = gbd.report.doc.add(B, 'appendix', b);

t = T('note_ranks');
B = gbd.report.doc.add(B, 'limits', gbd.report.doc.text(t{:}));
s = [R.sources];
[~, k] = unique({s.text_en}, 'stable');
for q = s(k)
    more = '';
    if startsWith(q.url, 'http')
        more = [' ' q.url];
    end
    B = gbd.report.doc.add(B, 'sources', gbd.report.doc.text([q.text_tr more], [q.text_en more]));
end
end

function [b, d] = tired(res, T)
% The fatigue check of the planet carrier in the grade taken and in the others.
[b, d] = deal([]);
if ~isfield(res.materials, 'carrier')
    return
end
m = res.materials.carrier;
P = gbd.calc.shared.designPlan(res);
hot = NaN;
if isfield(res.R, 'sized') && isfield(res.R.sized, 'materials') && isfield(res.R.sized.materials, 'carrier')
    hot = res.R.sized.materials.carrier.T_hi_C;                   % that of the check itself
end
C = cell(0, 9);
for id = [{m.grade}, {m.others.grade}]
    g = gbd.mat.grade(id{1});
    X = gbd.mat.carrierFatigue(res, id{1}, P, hot);
    known = ~isnan([X.safety]);
    if ~any(known & ~strcmp({X.place}, 'fit'))                    % no fatigue strength, only the pressure of the fit
        continue
    end
    for x = X
        if ~isnan(x.safety)
            C(end + 1, :) = {{g.name_tr, g.name_en}, x.stage, T(['place_' x.place]), T(['load_' x.load]), round(x.mean), ...
                round(x.swing), round(x.allowed), round(x.safety, 2), x.least}; %#ok<AGROW>
        end
    end
end
if ~isempty(C)
    [b, d] = listed('design_carrier_fatigue', T('doc_fatigue'), T('doc_fatigue_note'), {T('col_material_only'), T('col_stage'), ...
        T('col_place'), T('col_load'), T('col_mean'), T('col_swing'), T('col_allowed'), T('col_safety'), T('col_least')}, C, ...
        'Units', {'', '', '', '', 'MPa', 'MPa', 'MPa', '', ''}, 'Widths', [14 10 16 14 9 9 11 9 8]);
end
end

function t = names(treatment)
t = {'', ''};
if ~isempty(treatment)
    t = {strjoin({treatment.name_tr}, ', '), strjoin({treatment.name_en}, ', ')};
end
end
