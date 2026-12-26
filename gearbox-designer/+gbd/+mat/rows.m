function R = rows(res)
%ROWS What every part of a design is made of, why, and what else it could have been made of.
%   R = gbd.mat.rows(res) for a gbd.run result with a design is a struct array, the heaviest part first and
%   the parts without a mass last:
%     id               the component of gbd.mat.data('components'), or the id of a small standard part
%                      (gbd.cad.plan.hardware) the library has no component for
%     name_tr/en, decides_tr/en     its name and what decides its material
%     kind             'main', a part whose material is an input (gbd.mat.inputs)
%                      'small', a part of the design whose material the app sets by itself
%                      'open', a part every such gearbox has and the design does not draw: the grade is
%                      what the library proposes and the mass is not known
%     input            the id of its input, '' without one
%     qty, kg          how many of them there are and their mass together [kg]
%     grade            id in gbd.mat.data('grades'), '' for a standard part that names a class of steel
%     material_tr/en   how the grade or the class is called
%     family_tr/en, condition_tr/en, note_tr/en     what kind of alloy it is, its heat treatment, its note
%     user, ok         whether the user chose it, and whether it keeps every condition
%     status           how well it is proven in this part ('flown', 'tested', ...), '' if not known
%     proof_tr/en      the same as a sentence, '' where the reason already says it in its own words
%     treatment        struct array: name_tr/en, effect_tr/en
%     why_tr/en        why it was taken
%     checks           its conditions (gbd.mat.conditions), [] for the parts without an input
%     others           struct array, the other materials of the library for this part, those that save most
%                      first: grade, name_tr/en, status, ok, kg, saves [kg] (NaN where it is not known),
%                      why_tr/en why it was not taken, or what it is good for
%     sources          struct array: text_tr/en, url, page
%   The mass of another material is that of gbd.mat.choose for a main part. A small part keeps its shape, so
%   its mass goes with the density. Without a design R is empty.

R = struct([]);
if ~isstruct(res) || ~isfield(res, 'R') || ~isfield(res, 'materials') || isempty(fieldnames(res.materials))
    return
end
P = gbd.calc.shared.designPlan(res);
if isempty(P)
    return
end
C = gbd.mat.data('components');
main = gbd.mat.inputs();
parts = P.parts(~strcmp({P.parts.kind}, 'equipment'));
H = P.layout.hardware;
group = arrayfun(@(h) string(sorted(h.id)), H);
R = repmat(empty(), 1, 0);
for k = 1:height(C)
    id = char(C.id(k));
    kinds = strtrim(split(C.kind(k), ","));
    mine = parts(ismember({parts.kind}, cellstr(kinds(kinds ~= ""))));
    small = H(group == id);
    r = empty();
    [r.id, r.name_tr, r.name_en, r.decides_tr, r.decides_en] = deal(id, char(C.name_tr(k)), char(C.name_en(k)), ...
        char(C.decides_tr(k)), char(C.decides_en(k)));
    p = main(strcmp({main.part}, id));
    if ~isempty(p)
        if isempty(mine) || ~isfield(res.materials, id)
            continue
        end
        r = mainRow(r, res.materials.(id), p, mine);
    elseif any(strcmp(id, {'roller', 'plain'}))
        continue                       % the balls count with their rings, and no bearing of a design is a plain one
    elseif ~isempty(mine)
        r = drawnRow(r, mine);
    elseif ~isempty(small)
        r = standardRow(r, small);
    else
        r = openRow(r);
    end
    R(end + 1) = r; %#ok<AGROW>
end
for h = H(group == "")
    r = empty();
    [r.id, r.name_tr, r.name_en] = deal(h.id, h.name_tr, h.name_en);
    R(end + 1) = standardRow(r, h); %#ok<AGROW>
end
kg = [R.kg];
kg(isnan(kg)) = -1;
[~, order] = sort(kg, 'descend');
R = R(order);
end

function r = empty()
r = struct('id', '', 'name_tr', '', 'name_en', '', 'decides_tr', '', 'decides_en', '', 'kind', '', 'input', '', 'qty', NaN, ...
    'kg', NaN, 'grade', '', 'material_tr', '', 'material_en', '', 'family_tr', '', 'family_en', '', 'condition_tr', '', ...
    'condition_en', '', 'note_tr', '', 'note_en', '', 'user', false, 'ok', true, 'status', '', 'proof_tr', '', 'proof_en', '', ...
    'treatment', struct([]), ...
    'why_tr', '', 'why_en', '', 'checks', [], 'others', struct([]), 'sources', struct([]));
end

function id = sorted(name)
% The component a standard part belongs to, '' for none.
id = '';
T = {'joint_bolt', 'bolt'; 'hold_screw', 'bolt'; 'joint_nut', 'nut'; 'joint_dowel', 'dowel'; 'ring_pin', 'dowel'; ...
    'slot_pin', 'dowel'};
at = cellfun(@(s) startsWith(name, s), T(:, 1));
if any(at)
    id = T{at, 2};
end
end

function r = mainRow(r, m, p, parts)
% A part whose material is an input: the choice of gbd.mat.choose.
[r.kind, r.input, r.user, r.ok, r.checks] = deal('main', p.id, m.user, m.ok, m.checks);
[r.qty, r.kg] = deal(sum([parts.qty]), sum([parts.mass_kg] .* [parts.qty]));
r = named(r, m.grade, m.treatment);
[r.why_tr, r.why_en] = deal(m.reason_tr, m.reason_en);
now = m.kg;
for o = m.others
    saves = NaN;
    if o.ok || ~isnan(o.kg)
        saves = now - o.kg;
    end
    r.others = [r.others, other(o.grade, statusOf(r.id, o.grade), o.ok, r.kg - saves, saves, o.why_tr, o.why_en)];
end
r = arranged(r);
end

function r = drawnRow(r, parts)
% A part of the plan without an input: the grade of the plan, and what the library says about it.
r.kind = 'small';
[r.qty, r.kg] = deal(sum([parts.qty]), sum([parts.mass_kg] .* [parts.qty]));
id = parts(1).grade;
U = usesOf(r.id);
if isempty(id)
    id = char(best(U));
end
r = libraryRow(r, id, U, gbd.mat.grade(id).rho);
end

function r = standardRow(r, h)
% Bolts, nuts, pins: the standard names a class of steel, not an alloy.
r.kind = 'small';
[r.qty, r.kg] = deal(sum([h.qty]), sum([h.mass_kg]));
for lang = {'tr', 'en'}
    r.(['material_' lang{1}]) = strjoin(unique({h.(['material_' lang{1}])}, 'stable'), ' / ');
end
t = gbd.calc.shared.say('matpage_standard', strjoin(unique({h(~strcmp({h.standard}, '')).standard}, 'stable'), ', '));
if all(strcmp({h.standard}, ''))
    t = gbd.calc.shared.say('matpage_standard_none');
end
[r.why_tr, r.why_en] = deal(t{:});
U = usesOf(r.id);
for k = 1:height(U)
    r.others = [r.others, other(char(U.grade(k)), char(U.status(k)), true, NaN, NaN, char(U.why_tr(k)), char(U.why_en(k)))];
    r.sources = [r.sources, sourcesOf(U.source(k), U.page(k))];
end
end

function r = openRow(r)
% A part the design does not draw: what the library proposes.
r.kind = 'open';
U = usesOf(r.id);
r = libraryRow(r, char(best(U)), U, NaN);
end

function r = libraryRow(r, id, U, rho)
at = find(U.grade == string(id), 1);
if isempty(at)                                        % the library does not know it in this part
    at = 0;
    r = named(r, id, {});
else
    r = named(r, id, cellstr(strtrim(split(U.treatment(at), ","))));
    [r.why_tr, r.why_en] = deal(char(U.why_tr(at)), char(U.why_en(at)));
    [t, own] = gbd.mat.proof(U(at, :));
    if own                                            % the source does not name the alloy
        [r.why_tr, r.why_en] = deal([r.why_tr ' ' t{1}], [r.why_en ' ' t{2}]);
    end
end
if at > 0 && strlength(U.against_tr(at)) > 0
    t = gbd.calc.shared.say('materials_reason_against', {char(U.against_tr(at)), char(U.against_en(at))});
    [r.why_tr, r.why_en] = deal(strtrim([r.why_tr ' ' t{1}]), strtrim([r.why_en ' ' t{2}]));
end
for k = setdiff(1:height(U), at)
    kg = r.kg * gbd.mat.grade(char(U.grade(k))).rho / rho;
    r.others = [r.others, other(char(U.grade(k)), char(U.status(k)), U.choose(k) == 1, kg, r.kg - kg, ...
        strtrim([char(U.why_tr(k)) ' ' char(U.against_tr(k))]), strtrim([char(U.why_en(k)) ' ' char(U.against_en(k))]))];
end
r = arranged(r);
end

function r = named(r, id, treatment)
% The names of the grade, what is known of it in this part, its treatments and its sources.
g = gbd.mat.grade(id);
r.grade = id;
[r.material_tr, r.material_en, r.condition_tr, r.condition_en, r.note_tr, r.note_en] = ...
    deal(g.name_tr, g.name_en, g.condition_tr, g.condition_en, g.note_tr, g.note_en);
t = gbd.calc.shared.say(['materials_family_' g.family]);
[r.family_tr, r.family_en] = deal(t{:});
r.status = statusOf(r.id, id);
D = gbd.mat.data('treatments');
for name = reshape(treatment, 1, [])
    k = find(D.id == string(name{1}), 1);
    if ~isempty(k)
        r.treatment = [r.treatment, struct('name_tr', char(D.name_tr(k)), 'name_en', char(D.name_en(k)), ...
            'effect_tr', char(D.effect_tr(k)), 'effect_en', char(D.effect_en(k)))];
        r.sources = [r.sources, sourcesOf(D.source(k), D.page(k))];
    end
end
U = usesOf(r.id);
U = U(U.grade == string(id), :);
own = struct([]);
if ~isempty(U)
    own = sourcesOf(U.source(1), U.page(1));
    [t, inReason] = gbd.mat.proof(U(1, :));
    if ~inReason
        [r.proof_tr, r.proof_en] = deal(t{:});
    end
end
r.sources = [own, r.sources, sourcesOf(string(g.source), string(g.page))];
if strcmp(r.id, 'carrier')                           % the notch factors and strengths of the fatigue check
    V = gbd.mat.data('values');
    V = V(V.grade == string(id) & ismember(V.property, ["fatigue_start", "mean_slope", "fretting", ...
        "fretting_start", "fretting_cured", "fatigue_left"]), :);
    r.sources = [r.sources, sourcesOf("src_tp1862", "")];
    for k = 1:height(V)
        r.sources = [r.sources, sourcesOf(V.source(k), V.page(k))];
    end
end
if ~isempty(r.sources)
    [~, k] = unique({r.sources.text_en}, 'stable');
    r.sources = r.sources(k);
end
end

function r = arranged(r)
% Those that save most first, then those whose mass nobody knows.
if ~isempty(r.others)
    s = [r.others.saves];
    s(isnan(s)) = -Inf;
    [~, k] = sort(s, 'descend');
    r.others = r.others(k);
end
end

function o = other(id, status, ok, kg, saves, tr, en)
g = gbd.mat.grade(id);
o = struct('grade', id, 'name_tr', g.name_tr, 'name_en', g.name_en, 'status', status, 'ok', logical(ok), 'kg', kg, ...
    'saves', saves, 'why_tr', tr, 'why_en', en);
end

function U = usesOf(part)
U = gbd.mat.data('uses');
U = U(U.component == string(part), :);
end

function id = best(U)
% The one with the strongest proof among those the app may take by itself.
order = ["flown", "tested", "near", "designed", "maker", "assumed", "coupon"];
U = U(U.choose == 1, :);
[~, k] = min(arrayfun(@(s) find(order == s), U.status));
id = U.grade(k);
end

function s = statusOf(part, id)
U = usesOf(part);
s = char(U.status(find(U.grade == string(id), 1)));
end

function s = sourcesOf(ids, page)
% The sources named in a cell of the library.
S = gbd.mat.data('sources');
s = struct([]);
for id = reshape(strtrim(split(ids, ",")), 1, [])
    k = find(S.id == id, 1);
    if ~isempty(k)
        s = [s, struct('text_tr', char(S.source_tr(k)), 'text_en', char(S.source_en(k)), 'url', char(S.source_url(k)), ...
            'page', char(page))]; %#ok<AGROW>
        page = "";                                    % the page belongs to the first one
    end
end
end
