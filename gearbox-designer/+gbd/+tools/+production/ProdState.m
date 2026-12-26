classdef ProdState < handle
%PRODSTATE What the production pages of one window share: the production plan of the design.
%   S = gbd.tools.production.ProdState.of(ctx) is the one object of the window ctx. It is kept
%   as the result of the tool production.route (toolResult), so a new project starts with a new
%   one: a page asks for it each time and keeps no copy.
%
%   designChanged(S, ctx) brings the plan up to date with what the window holds and is quick
%   when nothing has changed: the parts of the CAD pages with their numbers, the bearings
%   selected and the edits of the part editor (gbd.tools.cad.JobState, all parts, whatever is
%   ticked for CATIA), the tolerances of the drawing rules (gbd.prod.drawings) and what the user
%   set on the production pages. A part that is the same keeps its item (gbd.prod.plan).
%
%   The settings are the inputs of the tools, as the project file holds them; one that is as at
%   the start is not kept:
%     production.route        edits, manual, helix
%     production.materials    grades
%     production.inspection   accuracy
%     production.cost         rate_mode, rates, currency, batch, times, furnace
%
%   The other methods:
%     set(S, ctx, name, value)          a setting (gbd.prod.settings), then the plan again
%     reset(S, ctx, names)              these settings as at the start
%     tf = isSet(S, name)               whether the user changed a setting
%     select(S, id)                     the part the pages show
%     it = item(S, id)                  its item of the plan, the selected one without id; []
%     id = addManual(S, ctx, kind, v)   a part entered by hand: v a struct with name, qty and
%                                       the sizes of gbd.prod.manualPart. Its errors come through
%     removeManual(S, ctx, id)          and its material and route changes with it
%     tf = isManual(S, id)
%     setGrade(S, ctx, id, grade)       '' for the material of the rules
%     addStep(S, ctx, id, op, after)    operation op after the step number after of the route
%     removeStep(S, ctx, id, k)         the k-th step taken out
%     moveStep(S, ctx, id, k, by)       the k-th step one place up (-1) or down (1)
%     resetRoute(S, ctx, id)            the route of the rules for this part
%     setHelix(S, ctx, id, um)          the helix correction of a planet [µm], NaN for none
%     W = warningsOf(S, id)             what is not right with a part, of all parts for '';
%                                       gbd.calc.warn, field '<tool>|<part>|<rule>'. The findings
%                                       of the part model are among them (tool cad.parts)

    properties (SetAccess = private)
        Q = []                  % gbd.prod.plan, [] without a design and without a part by hand
        Parts = []              % the part plan it stands on, [] without a design
        Settings                % gbd.prod.settings
        Why = {'', ''}          % why the design gives no parts, {tr, en}
        Failure = []            % the unexpected error of a part, for the shell
        Selected = ''           % the id of the part shown
    end

    properties (Access = private)
        Seen = {}               % the design the drawings and the plan belong to
        Drawings = []           % gbd.prod.drawings of it
    end

    properties (Constant)
        OWNER = struct('edits', 'production.route', 'manual', 'production.route', ...
            'helix', 'production.route', 'grades', 'production.materials', ...
            'accuracy', 'production.inspection', 'rate_mode', 'production.cost', ...
            'rates', 'production.cost', 'currency', 'production.cost', 'batch', 'production.cost', ...
            'times', 'production.cost', 'furnace', 'production.cost')
    end

    methods (Static)
        function S = of(ctx)
            S = toolResult(ctx, 'production.route');
            if ~isa(S, 'gbd.tools.production.ProdState') || ~isvalid(S)
                S = gbd.tools.production.ProdState();
                setToolResult(ctx, 'production.route', S);
            end
        end
    end

    methods
        function S = ProdState()
            S.Settings = gbd.prod.settings();
        end

        function designChanged(S, ctx)
            J = gbd.tools.cad.JobState.of(ctx);
            designChanged(J, ctx);
            [S.Failure, S.Why, P] = deal(J.Failure, J.Why, J.All);
            res = [];
            if ~isempty(P)
                res = designResult(ctx);
            end
            new = kept(ctx, S.OWNER);
            design = {};
            if ~isempty(P)
                design = {res.arch, res.R.best, res.R.in};
            end
            old = S.Q;
            if ~isequaln(design, S.Seen)
                old = [];                       % the loads are those of another design
            end
            if isempty(old) || ~isequaln(P, S.Parts)
                S.Drawings = gbd.prod.drawings(P, res);
            elseif isequaln(rmfield(S.Settings, 'proposals'), rmfield(new, 'proposals'))
                return
            end
            new.proposals = S.Drawings;
            [S.Seen, S.Parts, S.Settings] = deal(design, P, new);
            S.Q = [];
            if isempty(P) && isempty(new.manual)
                return
            end
            [S.Q, failed] = gbd.prod.plan(P, new, res, old);
            for f = failed
                if ~startsWith(f.error.identifier, 'gbd:')
                    S.Failure = f.error;
                end
            end
            if isempty(item(S, S.Selected))
                S.Selected = '';
                if ~isempty(S.Q.items)
                    S.Selected = S.Q.items(1).part.id;
                end
            end
        end

        % ------------------------------------------------------------ what the user sets

        function set(S, ctx, name, value)
            tool = S.OWNER.(name);
            in = toolInputs(ctx, tool);
            if ~isstruct(in)
                in = struct();
            end
            D = gbd.prod.settings();
            given = gbd.prod.settings(struct(name, {value})).(name);
            if isequaln(given, D.(name))
                in = rmfield(in, intersect(fieldnames(in), {name}));
            else
                if istable(given)               % a project file holds numbers and texts
                    for c = given.Properties.VariableNames
                        if isstring(given.(c{1}))
                            given.(c{1}) = cellstr(given.(c{1}));
                        end
                    end
                end
                in.(name) = given;
            end
            if isempty(fieldnames(in))
                in = [];
            end
            setToolInputs(ctx, tool, in);
            designChanged(S, ctx);
        end

        function reset(S, ctx, names)
            D = gbd.prod.settings();
            for name = names
                set(S, ctx, name{1}, D.(name{1}));
            end
        end

        function tf = isSet(S, name)
            tf = ~isequaln(S.Settings.(name), gbd.prod.settings().(name));
        end

        function select(S, id)
            S.Selected = id;
        end

        function it = item(S, id)
            if nargin < 2
                id = S.Selected;
            end
            it = [];
            if ~isempty(S.Q)
                it = S.Q.items(arrayfun(@(i) strcmp(i.part.id, id), S.Q.items));
            end
            if isempty(it)
                it = [];
            end
        end

        % ------------------------------------------------------------ parts by hand

        function id = addManual(S, ctx, kind, v)
            T = S.Settings.manual;
            n = 1;
            while any(T.id == sprintf('manual_%d', n))
                n = n + 1;
            end
            id = sprintf('manual_%d', n);
            v.id = id;
            gbd.prod.manualPart(kind, v);       % says what is wrong with a size
            row = table('Size', [1, width(T)], 'VariableTypes', varfun(@class, T, 'OutputFormat', 'cell'), ...
                'VariableNames', T.Properties.VariableNames);
            for c = T.Properties.VariableNames
                x = NaN;
                if isstring(T.(c{1}))
                    x = "";
                end
                if isfield(v, c{1}) && ~isempty(v.(c{1}))
                    x = v.(c{1});
                end
                row.(c{1}) = x;
            end
            row.kind = string(kind);
            S.Selected = id;
            set(S, ctx, 'manual', [T; row]);
        end

        function removeManual(S, ctx, id)
            T = S.Settings;
            set(S, ctx, 'grades', T.grades(T.grades.part ~= id, :));
            set(S, ctx, 'edits', T.edits(T.edits.part ~= id, :));
            set(S, ctx, 'helix', T.helix(T.helix.part ~= id, :));
            set(S, ctx, 'manual', T.manual(T.manual.id ~= id, :));
        end

        function tf = isManual(S, id)
            tf = any(S.Settings.manual.id == id);
        end

        % ------------------------------------------------------------ material and route

        function setGrade(S, ctx, id, grade)
            T = S.Settings.grades;
            T = T(T.part ~= id, :);
            it = item(S, id);
            if ~isempty(grade) && ~strcmp(grade, gbd.prod.defaultGrade(it.part))
                T(end + 1, :) = {string(id), string(grade)};
            end
            set(S, ctx, 'grades', T);
        end

        function addStep(S, ctx, id, op, after)
            edit(S, ctx, id, {op, after + 5, 'add'});
        end

        function removeStep(S, ctx, id, k)
            o = item(S, id).route.ops(k);
            edit(S, ctx, id, {o.op, o.no, 'remove'});
        end

        function moveStep(S, ctx, id, k, by)
            % A change counts the steps as they stand before it (gbd.prod.route), so the
            % place to add is that in the route without the step.
            ops = item(S, id).route.ops;
            to = k + by;
            if to >= 1 && to <= numel(ops)
                edit(S, ctx, id, {ops(k).op, ops(k).no, 'remove'; ops(k).op, 10 * (to - 1) + 5, 'add'});
            end
        end

        function setHelix(S, ctx, id, um)
            T = S.Settings.helix;
            T = T(T.part ~= id, :);
            if ~isnan(um)
                T(end + 1, :) = {string(id), um};
            end
            set(S, ctx, 'helix', T);
        end

        function resetRoute(S, ctx, id)
            T = S.Settings.edits;
            set(S, ctx, 'edits', T(T.part ~= id, :));
        end

        % ------------------------------------------------------------ what is not right

        function W = warningsOf(S, id)
            W = gbd.calc.warn();
            if isempty(S.Q)
                return
            end
            for it = S.Q.items
                if ~isempty(id) && ~strcmp(id, it.part.id)
                    continue
                end
                for f = reshape(it.part.findings, 1, [])
                    if strcmp(f.code, 'manual_volume')
                        add(it, 'production.route', f.code, {'', ''}, {f.msg_tr, f.msg_en}, ...
                            say('prodpage_do_volume'));
                    elseif ~strcmp(f.code, 'edited_part')       % the user's own change is no fault
                        add(it, 'cad.parts', f.code, {'', ''}, {f.msg_tr, f.msg_en}, say('prodpage_do_part'));
                    end
                end
                lists = {'production.materials', []; 'production.route', it.route.checks
                    'production.dfm', it.dfm; 'production.inspection', it.inspection};
                if ~isempty(it.heat)
                    lists{1, 2} = it.heat.checks;
                end
                for k = 1:size(lists, 1)
                    for c = reshape(lists{k, 2}, 1, [])
                        if strcmp(c.state, 'finding')
                            [name, why, what] = wordsOf(c, lists{k, 1});
                            add(it, lists{k, 1}, idOf(c), name, why, what);
                        end
                    end
                end
            end

            function add(it, tool, rule, name, why, what)
                p = it.part;
                lead = {p.name_tr, p.name_en};
                for l = 1:2
                    said = [lead{l} ': '];          % a check of the whole part names it itself
                    if startsWith(why{l}, said)
                        why{l} = extractAfter(why{l}, strlength(said));
                    end
                end
                if ~isempty(name{1})
                    lead = strcat(lead, {', '}, name);
                end
                W(end + 1) = gbd.calc.warn('production', [tool '|' p.id '|' rule], 'warning', ...
                    strcat(lead, {': '}, sentence(why)), what);
            end
        end
    end

    methods (Access = private)
        function edit(S, ctx, id, rows)
            T = S.Settings.edits;
            for r = rows.'
                T(end + 1, :) = {string(id), string(r{1}), r{2}, string(r{3})}; %#ok<AGROW>
            end
            set(S, ctx, 'edits', T);
        end
    end
end

% ================================================================ local functions

function S = kept(ctx, owner)
% The settings the inputs of the tools hold.
S = struct();
for name = reshape(fieldnames(owner), 1, [])
    in = toolInputs(ctx, owner.(name{1}));
    if isstruct(in) && isfield(in, name{1})
        S.(name{1}) = in.(name{1});
    end
end
S = gbd.prod.settings(S);
end

function [name, why, what] = wordsOf(c, tool)
% A finding in words: its name, what is wrong and what to do.
[label, reason] = deal('label_', 'reason_');
if ~isfield(c, 'label_tr')
    label = 'name_';                    % a line of the inspection
end
name = {c.([label 'tr']), c.([label 'en'])};
what = say(['prodpage_do_' extractAfter(tool, 'production.')]);
if isfield(c, 'evidence_tr') && ~isempty(c.evidence_tr)
    reason = 'evidence_';
    if ~isempty(c.action_tr)
        what = {c.action_tr, c.action_en};
    end
end
why = {c.([reason 'tr']), c.([reason 'en'])};
end

function t = sentence(t)
% A capital first in both languages.
t = {gbd.ui.upperFirst(t{1}, 'tr'), gbd.ui.upperFirst(t{2}, 'en')};
end

function id = idOf(c)
id = '';
if isfield(c, 'id')
    id = c.id;
elseif isfield(c, 'ruleId')
    id = c.ruleId;
end
end

function t = say(varargin)
t = gbd.calc.shared.say(varargin{:});
end
