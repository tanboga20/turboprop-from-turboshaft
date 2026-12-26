function [Q, failed] = plan(P, S, res, old)
%PLAN The production plan of a design: how every part is made, checked and what it takes.
%   Q = gbd.prod.plan(P)
%   Q = gbd.prod.plan(P, S)
%   [Q, failed] = gbd.prod.plan(P, S, res, old)
%     P     gbd.cad.partPlan, [] for none
%     S     what the user set (gbd.prod.settings); its field manual holds the parts entered by
%           hand, which follow those of P
%     res   the gbd.run result P comes from: the loads of the teeth and pins and the strength
%           the design counts on. Without it the case depths follow the module alone
%     old   an earlier Q of the same res: a part that is the same with the same settings is
%           taken from it, which saves its time
%
%   Q has the fields of gbd.prod.shape('plan'). An item per part:
%     grade        that of S.grades, else gbd.prod.defaultGrade
%     mfg, blank   gbd.prod.blankType and gbd.prod.blank
%     heat         gbd.prod.heat with the loads of res
%     route        gbd.prod.route: of a gear whether a hob runs out clear, of a planet the helix
%                  correction, and the changes of the user
%     dfm          gbd.prod.dfm with the bearings that sit on the part
%     inspection   gbd.prod.inspection with S.proposals of the part, the speeds of res and the
%                  bearings that sit on the part
%     cost         gbd.prod.cost; time_min is NaN for a part without a route
%   total: the time and the cost of one gearbox, each part times its quantity; NaN as soon as
%   one of a part is not known. missing names every item without a price, with its part.
%   uncovered: what no part of the plan stands for, with the reason: the assembly, tools and
%   fixtures (part '', they concern every part), the bolts and dowels of the housing (their
%   id), and the parts of a kind without rules ('other_kinds').
%   A part whose plan cannot be made stays in the list: its route has the one check route, not
%   evaluated, with the reason. failed holds the errors, a struct array part (id) and error.
%   Nothing of the design is changed. A part entered by hand whose sizes make no part is left
%   out and named in uncovered.

if nargin < 2
    S = [];
end
if nargin < 3
    res = [];
end
if nargin < 4
    old = [];
end
S = gbd.prod.settings(S);
failed = struct('part', {}, 'error', {});
Q = struct('project', '', 'arch', '', 'design_line', '', 'items', gbd.prod.shape('item'), 'total', [], ...
    'versions', versions(), 'settings', S, 'uncovered', gbd.prod.shape('uncovered'));
parts = {};
if ~isempty(P)
    [Q.project, Q.arch, Q.design_line] = deal(P.project, P.arch, P.design_line);
    parts = num2cell(reshape(P.parts, 1, []));
end
nPlanned = numel(parts);
for k = 1:height(S.manual)
    try
        p = gbd.prod.manualPart(char(S.manual.kind(k)), S.manual(k, :));
        p.partNo = sprintf('E-%02d', k);
        parts{end + 1} = p; %#ok<AGROW>
    catch err
        if ~startsWith(err.identifier, 'gbd:')
            rethrow(err);
        end
        name = {char(S.manual.name(k)), char(S.manual.name(k))};
        leave(char(S.manual.id(k)), name, say('prodpage_uncovered_sizes', err.message));
    end
end

KINDS = unique(gbd.prod.data('routes').kind);
none = cell(0, 2);
for k = 1:numel(parts)
    p = parts{k};
    if ~any(KINDS == p.kind) && ~strcmp(p.make_buy, 'buy')
        none(end + 1, :) = {p.name_tr, p.name_en}; %#ok<AGROW>
        continue
    end
    from = res;
    bearings = [];
    if k <= nPlanned
        bearings = gbd.prod.bearingsOn(P, p.id);
    else
        from = [];                         % the design knows nothing of a part entered by hand
    end
    try
        it = itemOf(p, S, from, bearings, earlier(old, p, S));
    catch err
        failed(end + 1) = struct('part', p.id, 'error', err); %#ok<AGROW>
        it = failedItem(p, S, err);
    end
    Q.items(end + 1) = it;
end
Q.items = reshape(Q.items, 1, []);
Q.total = totalOf(Q.items, S);

% ---- what the plan does not hold
leave('', say('prodpage_uncovered_assembly'), say('prodpage_uncovered_assembly_why'));
leave('', say('prodpage_uncovered_tools'), say('prodpage_uncovered_tools_why'));
if ~isempty(P) && isfield(P, 'layout') && isfield(P.layout, 'hardware')
    for h = reshape(P.layout.hardware, 1, [])
        leave(h.id, {h.name_tr, h.name_en}, say('prodpage_uncovered_bought', ...
            {gbd.cad.hardwareSize(h.size, 'tr'), gbd.cad.hardwareSize(h.size, 'en')}, h.qty));
    end
end
if ~isempty(none)
    names = {strjoin(unique(none(:, 1), 'stable').', ', '), strjoin(unique(none(:, 2), 'stable').', ', ')};
    leave('other_kinds', names, say('prodpage_uncovered_kind'));
end

    function leave(id, name, why)
        Q.uncovered(end + 1) = struct('part', id, 'group', 'route', 'name_tr', name{1}, 'name_en', name{2}, ...
            'reason_tr', why{1}, 'reason_en', why{2});
    end
end

function it = itemOf(part, S, res, bearings, old)
% The whole of one part; old is its item of an earlier plan with the same settings, or [].
opts = struct('rate_mode', S.rate_mode, 'rates', S.rates, 'currency', S.currency, 'batch', S.batch, ...
    'times', S.times, 'furnace', S.furnace);
if ~isempty(old)
    it = old;
    opts.grade = it.grade;
    it.cost = costOf(it, opts);
    return
end
it = struct('part', part, 'grade', [], 'mfg', gbd.prod.blankType(part), 'blank', [], 'heat', [], ...
    'route', [], 'dfm', gbd.prod.shape('dfm'), 'inspection', gbd.prod.shape('inspection'), 'cost', []);
it.blank = gbd.prod.blank(part, it.mfg);
id = gradeId(S, part);
if ~isempty(id)
    it.grade = gbd.prod.grade(id);
    it.heat = gbd.prod.heat(part, it.grade, struct('res', res));
end
R = struct('edits', S.edits(S.edits.part == part.id, :));
if strcmp(part.kind, 'gear')
    R.hob_clear = gbd.prod.hobClear(part);
end
helix = S.helix.um(S.helix.part == part.id);
if ~isempty(helix)
    R.helix_um = helix(end);
end
it.route = gbd.prod.route(part, it.heat, it.mfg, R);
it.dfm = gbd.prod.dfm(part, it.heat, struct('mfg', it.mfg, 'bearings', bearings));
I = struct('mfg', it.mfg, 'grade', it.grade, 'res', res, 'bearings', bearings);
if ~isnan(S.accuracy)
    I.accuracy = S.accuracy;
end
if isfield(R, 'hob_clear')
    I.hob_clear = R.hob_clear;
end
it.inspection = gbd.prod.inspection(part, it.heat, it.route, drawingOf(S, part.id), I);
opts.grade = it.grade;
it.cost = costOf(it, opts);
end

function K = costOf(it, opts)
K = gbd.prod.cost(it.part, it.route, it.blank, it.heat, opts);
if isempty(it.route.ops)
    [K.time_min, K.time_lo, K.time_hi] = deal(NaN);    % no step is known, so neither is the time
    [K.cost, K.cost_lo, K.cost_hi] = deal(NaN);
end
end

function id = gradeId(S, part)
% The material of a part: that of the user where the catalogue has it, else the default.
id = gbd.prod.defaultGrade(part);
own = S.grades.grade(S.grades.part == part.id);
if ~isempty(id) && ~isempty(own) && any(gbd.prod.grade().id == own(end))
    id = char(own(end));
end
end

function T = drawingOf(S, id)
T = [];
if isa(S.proposals, 'containers.Map') && isKey(S.proposals, id)
    T = S.proposals(id);
end
end

function it = earlier(old, part, S)
% The item of an earlier plan for the same part with the same settings, [] for none.
it = [];
if isempty(old)
    return
end
k = find(arrayfun(@(i) strcmp(i.part.id, part.id), old.items), 1);
if isempty(k) || isempty(old.items(k).route.version) || ~isequaln(old.items(k).part, part)
    return
end
O = old.settings;
mine = @(T) T(T.part == part.id, :);
same = strcmp(gradeId(O, part), gradeId(S, part)) && isequaln(mine(O.edits), mine(S.edits)) ...
    && isequaln(mine(O.helix), mine(S.helix)) && isequaln(O.accuracy, S.accuracy) ...
    && isequaln(drawingOf(O, part.id), drawingOf(S, part.id));
if same
    it = old.items(k);
end
end

function it = failedItem(part, S, err)
% A part whose plan could not be made: its name, and why.
E = struct('shape', '', 'D', NaN, 'd', NaN, 'L', NaN, 'V_blank', NaN, 'V_part', NaN, 'V_teeth', NaN, ...
    'V_chip', NaN, 'mass_kg', NaN, 'steps', [], 'section', [], 'source_tr', '', 'source_en', '');
why = say('prodpage_failed', strrep(err.message, newline, ' '));
r = struct('ops', gbd.prod.shape('ops'), 'skipped', gbd.prod.shape('skipped'), 'checks', ...
    gbd.calc.check('route', say('route_none'), 'not_evaluated', NaN, NaN, '–', why), 'version', '');
mfg = 'forged';
if strcmp(part.make_buy, 'buy')
    mfg = 'bought';
elseif strcmp(part.kind, 'housing')
    mfg = 'casting';
end
it = struct('part', part, 'grade', [], 'mfg', mfg, 'blank', E, 'heat', [], 'route', r, ...
    'dfm', gbd.prod.shape('dfm'), 'inspection', gbd.prod.shape('inspection'), 'cost', []);
label = say('cost_label_general');
if strcmp(S.rate_mode, 'shop')
    label = say('cost_label_shop');
end
it.cost = struct('lines', gbd.prod.shape('lines'), 'time_min', NaN, 'time_lo', NaN, 'time_hi', NaN, ...
    'cost', NaN, 'cost_lo', NaN, 'cost_hi', NaN, 'missing', ...
    gbd.prod.shape('missing'), 'assumed', 0, 'label_tr', label{1}, 'label_en', label{2});
end

function T = totalOf(items, S)
% The sums over the parts of one gearbox.
SUMS = {'time_min', 'time_lo', 'time_hi', 'cost', 'cost_lo', 'cost_hi'};
T = struct('time_min', 0, 'time_lo', 0, 'time_hi', 0, 'cost', 0, 'cost_lo', 0, 'cost_hi', 0, 'missing', [], 'assumed', 0, 'label_tr', '', 'label_en', '');
gone = struct('part', {}, 'item', {}, 'item_tr', {}, 'item_en', {}, 'unit', {});
L = gbd.prod.shape('lines');
for it = items
    for f = SUMS
        T.(f{1}) = T.(f{1}) + it.part.qty * it.cost.(f{1});
    end
    T.assumed = T.assumed + it.cost.assumed;
    L = [L, reshape(it.cost.lines, 1, [])]; %#ok<AGROW>
    for m = reshape(it.cost.missing, 1, [])
        gone(end + 1) = struct('part', it.part.id, 'item', m.item, 'item_tr', m.item_tr, 'item_en', m.item_en, ...
            'unit', m.unit); %#ok<AGROW>
    end
end
if isempty(items)
    for f = SUMS
        T.(f{1}) = NaN;
    end
end
T.missing = gone;
[T.label_tr, T.label_en] = gbd.prod.costLabel(L, struct('rate_mode', S.rate_mode, 'rates', S.rates, ...
    'currency', S.currency));
end

function V = versions()
% The rule files and their versions.
V = struct('file', {'routes', 'route_order', 'dfm', 'inspection'}, 'version', '');
for k = 1:numel(V)
    V(k).version = char(gbd.prod.data(V(k).file).version(1));
end
end

function t = say(varargin)
t = gbd.calc.shared.say(varargin{:});
end
