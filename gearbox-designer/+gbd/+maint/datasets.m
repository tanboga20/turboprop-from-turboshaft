function D = datasets(M)
%DATASETS The numbers and texts of the maintenance plan as sheets.
%   D = gbd.maint.datasets(M), M of gbd.maint.plan, is a row of gbd.report.dataset for
%   gbd.report.writeData: the open points, the jobs, the lives of the bearings, the period over
%   the percentages, the limits, the torques, the vibration, the events, the signs of trouble,
%   the oil, the servicing points, the order of dismantling, the tools, the storage and the
%   duty. A text column holds both languages. Without a design it is 1x0.

D = [];
if ~M.ok
    return
end
pair = @(S, f) arrayfun(@(s) {{s.([f '_tr']), s.([f '_en'])}}, S(:));
number = @(S, f) reshape([S.(f)], [], 1);
D = add(D, 'unknowns', {'text', '', pair(M.unknowns, 'text'); 'where', '', pair(M.unknowns, 'where')});

J = M.jobs;
I = [J.interval];
hours = number(I, 'value');
D = add(D, 'jobs', {
    'no', '', number(J, 'no'); 'job', '', pair(J, 'title')
    'level', '', arrayfun(@(j) {gbd.calc.shared.say(['maintdoc_level_' j.level])}, J(:))
    'when', '', arrayfun(@(j) {gbd.maint.whenText(j.interval)}, J(:)); 'hours', 'h', hours
    'hours_hi', 'h', number(I, 'value_hi'); 'basis', '', arrayfun(@(i) {gbd.calc.shared.say(['maintdoc_basis_' i.basis])}, I(:))
    'what', '', pair(J, 'what'); 'why', '', pair(J, 'why'); 'reason', '', pair(I, 'reason'); 'found', '', pair(J, 'found')
    'parts', '', arrayfun(@(j) {names(j.parts, 'label', 'count')}, J(:)); 'tools', '', arrayfun(@(j) {names(j.tools, 'name', '')}, J(:))
    'minutes', 'min', number(J, 'minutes'); 'people', '', number(J, 'people'); 'source', '', pair(J, 'source')
    'url', '', reshape({J.source_url}, [], 1)});

E = arrayfun(@(j) arrayfun(@(e) {j.no, {j.title_tr, j.title_en}, e.value, e.value_hi, e.unit, {e.text_tr, e.text_en}, ...
    {e.source_tr, e.source_en}, e.source_url}, reshape(j.interval.examples, [], 1), 'UniformOutput', false), J(:), 'UniformOutput', false);
E = vertcat(E{:});
E = vertcat(E{:});
D = add(D, 'examples', {'no', '', cell2mat(E(:, 1)); 'job', '', E(:, 2); 'value', '', cell2mat(E(:, 3)); 'value_hi', '', cell2mat(E(:, 4)); ...
    'unit', '', E(:, 5); 'text', '', E(:, 6); 'source', '', E(:, 7); 'url', '', E(:, 8)});

L = M.life.items;
D = add(D, 'lives', {'part', '', pair(L, 'label'); 'count', '', number(L, 'count'); 'L10', 'h', number(L, 'L10_h'); ...
    'slope', '', number(L, 'e'); 'share', '%', 100 * number(L, 'share'); 'bearing', '', reshape({L.designation}, [], 1); ...
    'note', '', pair(L, 'note')}, 'zero_load');
C = M.rel.curve;
D = add(D, 'period', {'pct', '%', C.pct; 'factor', '', C.factor; 'hours', 'h', C.period_h});

W = M.wear;
D = add(D, 'limits', {'kind', '', arrayfun(@(w) {gbd.calc.shared.say(['maintdoc_kind_' w.kind])}, W(:)); 'part', '', pair(W, 'label'); ...
    'count', '', number(W, 'count'); 'new_lo', '', number(W, 'new_lo'); 'new_hi', '', number(W, 'new_hi'); 'limit', '', number(W, 'limit'); ...
    'unit', '', reshape({W.unit}, [], 1); 'sense', '', arrayfun(@(w) {gbd.calc.shared.say(['maintdoc_sense_' w.sense])}, W(:)); ...
    'reason', '', pair(W, 'reason'); 'how', '', pair(W, 'what'); 'act', '', pair(W, 'act'); 'source', '', pair(W, 'source')});
T = M.torques;
D = add(D, 'torques', {'part', '', pair(T, 'label'); 'size', '', reshape({T.size}, [], 1); 'class', '', reshape({T.class}, [], 1); ...
    'count', '', number(T, 'count'); 'torque', 'N·m', number(T, 'torque_Nm'); 'how', '', pair(T, 'how'); 'reason', '', pair(T, 'reason')});
F = M.monitoring;
side = NaN(numel(F), 2);
for k = 1:numel(F)
    side(k, 1:numel(F(k).side_hz)) = F(k).side_hz;
end
D = add(D, 'vibration', {'line', '', pair(F, 'label'); 'hz', 'Hz', number(F, 'hz'); 'side1', 'Hz', side(:, 1); 'side2', 'Hz', side(:, 2); ...
    'mean', '', pair(F, 'mean'); 'reason', '', pair(F, 'reason'); 'source', '', pair(F, 'source')});

E = arrayfun(@(e) arrayfun(@(z) {{e.title_tr, e.title_en}, z.lo, z.hi, z.lo_abs, z.hi_abs, z.abs_unit, {z.do_tr, z.do_en}, {z.why_tr, z.why_en}}, ...
    e.zones(:), 'UniformOutput', false), M.events(:), 'UniformOutput', false);
E = vertcat(E{:});
E = vertcat(E{:});
D = add(D, 'events', {'event', '', E(:, 1); 'from_pct', '%', cell2mat(E(:, 2)); 'to_pct', '%', cell2mat(E(:, 3)); ...
    'from', '', cell2mat(E(:, 4)); 'to', '', cell2mat(E(:, 5)); 'unit', '', E(:, 6); 'what', '', E(:, 7); 'why', '', E(:, 8)});
E = arrayfun(@(e) arrayfun(@(p) {{e.title_tr, e.title_en}, {p.label_tr, p.label_en}, 100 * p.ratio, {p.cause_tr, p.cause_en}}, ...
    e.parts(:), 'UniformOutput', false), M.events(:), 'UniformOutput', false);
E = vertcat(E{:});
E = vertcat(E{:});
D = add(D, 'first', {'event', '', E(:, 1); 'part', '', E(:, 2); 'ratio', '%', cell2mat(E(:, 3)); 'cause', '', E(:, 4)});
S = M.symptoms;
D = add(D, 'symptoms', {'sign', '', pair(S, 'sign'); 'causes', '', pair(S, 'causes'); 'steps', '', pair(S, 'steps'); ...
    'source', '', pair(S, 'source'); 'url', '', reshape({S.source_url}, [], 1)});

O = M.oil;
isText = arrayfun(@(o) iscell(o.value), O(:));
value = NaN(numel(O), 1);
value(~isText) = [O(~isText).value];
words = repmat({{'', ''}}, numel(O), 1);
words(isText) = {O(isText).value};
D = add(D, 'oil', {'quantity', '', pair(O, 'label'); 'value', '', value; 'unit', '', reshape({O.unit}, [], 1); 'words', '', words; ...
    'note', '', pair(O, 'note')});
Q = M.points;
D = add(D, 'points', {'part', '', pair(Q, 'label'); 'count', '', number(Q, 'count'); 'place', '', pair(Q, 'where')});
S = M.order;
D = add(D, 'order', {'step', '', (1:numel(S)).'; 'part', '', pair(S, 'title'); 'apart', '', pair(S, 'apart'); 'together', '', pair(S, 'together')});
T = M.tools;
D = add(D, 'tools', {'tool', '', pair(T, 'name'); 'use', '', pair(T, 'use'); 'size', '', pair(T, 'size'); ...
    'jobs', '', arrayfun(@(t) {strjoin(arrayfun(@(j) sprintf('%d', j.no), J(ismember({J.id}, t.jobs)), 'UniformOutput', false), ', ')}, T(:))});
S = M.storage;
D = add(D, 'storage', {'step', '', (1:numel(S)).'; 'when', '', arrayfun(@(s) {gbd.calc.shared.say(['maintdoc_storage_' s.when])}, S(:)); ...
    'title', '', pair(S, 'title'); 'what', '', pair(S, 'text'); 'source', '', pair(S, 'source'); 'url', '', reshape({S.source_url}, [], 1)});
U = M.duty.duty;
D = add(D, 'duty', {'share_time', '%', U.share_pct; 'torque_pct', '%', U.torque_pct});
end

function D = add(D, id, C, cause)
% One sheet: C rows of id, unit and values; the headings are the rows maintdoc_data_<id>.
if nargin < 4
    cause = 'unbounded';
end
say = @(key) gbd.calc.shared.say(['maintdoc_' key]);
T = table(C{:, 3}, 'VariableNames', C(:, 1).');
labels = cellfun(@(c) say(['data_' c]), C(:, 1).', 'UniformOutput', false);
d = gbd.report.dataset(['maint_' id], say(['sheet_' id]), say(['sheet_' id '_note']), T, 'Labels', labels, ...
    'Units', C(:, 2).', 'Tool', gbd.calc.shared.say('maintdoc_title'), 'Cause', cause);
D = [D, d];
end

function t = names(S, field, count)
% The names of parts or tools in a row, in both languages.
t = {'', ''};
if isempty(S)
    return
end
langs = {'tr', 'en'};
for q = 1:2
    n = {S.([field '_' langs{q}])};
    if ~isempty(count)
        n = arrayfun(@(s) sprintf('%s (%d)', s.([field '_' langs{q}]), s.(count)), S, 'UniformOutput', false);
    end
    t{q} = strjoin(n, ', ');
end
end
