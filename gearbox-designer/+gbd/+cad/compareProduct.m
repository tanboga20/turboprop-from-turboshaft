function C = compareProduct(A, folder, which)
%COMPAREPRODUCT An assembly CATIA has built against its plan.
%   C = gbd.cad.compareProduct(A, folder, which): A of gbd.cad.assemblyPlan, which the field
%   'normal', 'exploded' or 'motion', folder the job folder with the report GeriOkuma/<file>.csv
%   (gbd.cad.readback), or the folder of the reports itself.
%
%   Fields of C, an element that gbd.cad.batchReport takes beside those of gbd.cad.compare:
%     id           the product ('assembly', 'assembly_exploded', 'assembly_motion')
%     state        'finding' when a row is one, else 'not_evaluated' when a row is, else
%                  'pass'
%     rows         gbd.calc.check rows; value is what CATIA has, limit what is planned:
%       report, error_<k>, number, saved, closed   as in gbd.cad.compare
%       instances    instances with the planned name and part number
%       place        the largest distance of an instance from its planned position [mm], as all
%                    of these to a thousandth of its limit when it is within it,
%                    after the constraints were met; limit rule('place_tol')
%       turn         the largest difference of a component of its axes; limit
%                    rule('turn_tol'). Its finding names the angle [degrees]
%       constraints  constraints that hold as planned
%       constraint_<k>   one that does not: a 'fallback_fix' (CATIA did not take it, the
%                    instance was fixed at its place instead) or one that failed or is missing
%       clashes      pairs of parts that run into each other by CATIA's own check, limit 0;
%                    not evaluated without its licence. Only where the plan asks for it
%     and for the moving assembly in place of the constraints:
%       joints       joints of the mechanism that were made
%       motion       the largest distance of an instance from where gbd.cad.motionPlaces has it
%                    at the times the mechanism was solved for [mm]; limit rule('place_tol')
%       motion_turn  the same of its axes; limit rule('turn_tol')
%       clashes      looked for at the last of these times, with everything turned
%     missing, extra   names of instances: planned but not in CATIA, in CATIA but not planned
%     planned, created   number of constraints (of joints), and of those that hold as planned
%     text_tr, text_en   'constraints planned = created: 55/55'
%   Without a whole report the row report stands alone and nothing passes.

X = A.(which);
reports = fullfile(char(folder), 'GeriOkuma');
if ~isfolder(reports)
    reports = char(folder);
end
C = struct('id', X.id, 'state', '', 'rows', [], 'missing', {cell(1, 0)}, 'extra', {cell(1, 0)}, ...
    'planned', numel(X.constraints), 'created', 0, 'text_tr', '', 'text_en', '');
moving = isfield(X, 'joints');
summary = 'cadassembly_summary';
if moving
    C.planned = numel(X.joints) + numel(X.ties);
    summary = 'cadassembly_summary_joints';
end
[RB, C.rows] = reportRows(fullfile(reports, [X.file '.csv']), {X.file});
if RB.complete
    C.rows = [C.rows, numberRow(RB, X.file)];
    compareInstances();
    if moving
        compareJoints();
        compareMotion();
    else
        compareConstraints();
    end
    if X.clashes
        compareClashes();
    end
    C.rows = [C.rows, fileRows(RB)];
end
C.state = gbd.calc.shared.overallState(C.rows);
text = say(summary, sprintf('%d/%d', C.created, C.planned));
[C.text_tr, C.text_en] = text{:};

    function compareInstances()
        want = {X.instances.name};
        got = reshape({RB.instances.name}, 1, []);
        [there, at] = ismember(want, got);
        C.missing = want(~there);
        C.extra = got(setdiff(1:numel(got), at));
        msg = {};
        if ~isempty(C.missing)
            msg{end + 1} = say('cadcompare_missing', strjoin(C.missing, ', '));
        end
        if ~isempty(C.extra)
            msg{end + 1} = say('cadcompare_extra', strjoin(C.extra, ', '));
        end
        right = there;
        d = nan(numel(want), 3);
        for k = find(there)
            r = RB.instances(at(k));
            number = regexprep(X.instances(k).partNo, '[^ -~]', '?');
            if ~strcmp(r.partNo, number)
                right(k) = false;
                msg{end + 1} = say('cadassembly_other_part', want{k}, r.partNo, number); %#ok<AGROW>
            end
            off = r.M - X.instances(k).M;
            d(k, :) = [norm(off(10:12)), max(abs(off(1:9))), degrees(off)];
        end
        add('instances', say('cadassembly_instances'), nnz(right), numel(want), '', msg);
        within('place', 'place_tol', d(:, 1), 'mm');
        within('turn', 'turn_tol', d(:, 2), '', d(:, 3));
    end

    function within(id, rule, d, unit, told)
        % The row of a distance, one for each instance, that has to be within a tolerance. told
        % are the values its finding names, when they are not the distances themselves.
        if nargin < 5
            told = d;
        end
        tol = gbd.cad.rule(rule);
        [worst, k] = max(d);
        label = say(['cadassembly_' id]);
        if isempty(d) || isnan(worst)
            C.rows(end + 1) = gbd.calc.check(id, label, 'not_evaluated', NaN, tol, unit, ...
                say('cadassembly_no_place'));
        elseif worst > tol
            C.rows(end + 1) = gbd.calc.check(id, label, 'finding', worst, tol, unit, ...
                say(['cadassembly_' id '_off'], X.instances(k).name, told(k), nnz(d > tol)));
        else
            C.rows(end + 1) = gbd.calc.check(id, label, 'pass', round(worst / tol, 3) * tol, tol, unit, {'', ''});
        end
    end

    function compareJoints()
        made = {RB.joints(strcmp({RB.joints.result}, 'ok')).name};
        want = [{X.ties.name}, {X.joints.name}];
        there = ismember(want, made);
        C.created = nnz(there);
        msg = {};
        if ~all(there)
            msg{end + 1} = say('cadcompare_missing', strjoin(want(~there), ', '));
        end
        add('joints', say('cadassembly_joints'), C.created, C.planned, '', msg);
    end

    function compareMotion()
        d = zeros(numel(X.instances), 3);
        for t = X.check_s
            M = gbd.cad.motionPlaces(X, t);
            r = RB.motions(abs([RB.motions.time] - t) < 1e-6);
            [there, at] = ismember({X.instances.name}, {r.name});
            if ~all(there)
                d(:) = NaN;
                break
            end
            off = vertcat(r(at).M) - M;
            d = max(d, [vecnorm(off(:, 10:12), 2, 2), max(abs(off(:, 1:9)), [], 2), degrees(off)], 'includenan');
        end
        within('motion', 'place_tol', d(:, 1), 'mm');
        within('motion_turn', 'turn_tol', d(:, 2), '', d(:, 3));
    end

    function compareConstraints()
        got = RB.constraints;
        more = gbd.calc.check();
        for c = X.constraints
            r = got(strcmp({got.name}, c.name));
            if isscalar(r) && strcmp(r.type, c.type) && strcmp(r.result, 'ok')
                C.created = C.created + 1;
                continue
            end
            why = 'cadassembly_absent';
            if ~isempty(r)
                why = 'cadassembly_failed';
                if strcmp(r(end).result, 'fallback_fix')
                    why = 'cadassembly_fallback';
                end
            end
            holds = c.a;
            if ~isempty(c.b)
                holds = [c.a ' - ' c.b];
            end
            more(end + 1) = gbd.calc.check(sprintf('constraint_%d', numel(more) + 1), ...
                say('cadassembly_constraint', c.name), 'finding', NaN, NaN, '', ...
                say(why, c.instance, holds)); %#ok<AGROW>
        end
        extra = setdiff({got.name}, {X.constraints.name});
        msg = {};
        if ~isempty(more)
            msg{end + 1} = say('cadassembly_not_held', numel(more));
        end
        if ~isempty(extra)
            msg{end + 1} = say('cadcompare_extra', strjoin(extra, ', '));
        end
        add('constraints', say('cadassembly_constraints'), C.created, C.planned, '', msg);
        C.rows = [C.rows, more];
    end

    function compareClashes()
        n = RB.clashCount;
        if isnan(n) || n ~= numel(RB.clashes)
            C.rows(end + 1) = gbd.calc.check('clashes', say('cadassembly_clashes'), 'not_evaluated', ...
                NaN, 0, '', say('cadassembly_clashes_unknown'));
            return
        end
        msg = {};
        if n > 0
            [d, k] = max([RB.clashes.depth]);
            msg = {say('cadassembly_clashes_found', n, RB.clashes(k).a, RB.clashes(k).b, d)};
        end
        add('clashes', say('cadassembly_clashes'), n, 0, '', msg);
    end

    function add(id, label, value, limit, unit, msg)
        % A row that passes when nothing was found.
        state = 'pass';
        why = {'', ''};
        if ~isempty(msg)
            state = 'finding';
            for j = 1:2
                why{j} = strjoin(cellfun(@(m) m{j}, msg, 'UniformOutput', false), ' ');
            end
        end
        C.rows(end + 1) = gbd.calc.check(id, label, state, value, limit, unit, why);
    end
end

function a = degrees(off)
% The angle between two directions of a part, from the difference of their axes: one row of off
% for each part, its first nine numbers. Exact for small angles too, where the cosine is not.
a = 2 * asind(min(1, vecnorm(off(:, 1:9), 2, 2) / sqrt(8)));
end

function t = say(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
end
