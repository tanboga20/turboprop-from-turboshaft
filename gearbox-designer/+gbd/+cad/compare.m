function C = compare(P, folder)
%COMPARE The parts CATIA has built against the part plan: planned equals created.
%   C = gbd.cad.compare(P, folder): P the part plan, as made or as jsondecode gives it back
%   from job.json; folder the job folder with the reports GeriOkuma/<part.file>.csv
%   (gbd.cad.readback), or the folder of the reports itself.
%
%   C.parts, one element per part of P:
%     id           the part
%     state        'finding' when a row is one, else 'not_evaluated' when a row is, else
%                  'pass'
%     rows         gbd.calc.check rows; value is what CATIA has, limit what is planned:
%       report       the report is there, whole, of this part and with plain numbers
%       error_<k>    a step of the script that failed (finding)
%       number       the part number in the document, letters outside ASCII read as '?'
%       features     solid features with the planned name, type and body
%       count_<name> instances of a pattern
%       change_<name> what the feature added to the volume or took away [mm³], where the plan
%                    gives it (args.dV_mm3, the parts of the part editor), within
%                    rule('change_tol') of it
%       refs         named references, which the constraints of the assembly take
%       volume       [mm³], within rule('volume_tol_teeth') of the plan for a part with
%                    teeth and rule('volume_tol_plain') for any other
%       mass         [kg], volume · density of the material · part.fill, same tolerance
%       material     the part has its material (gbd.cad.partMaterial) with these values
%       catia_mass   [kg], the mass CATIA has with it, same tolerance. These three are left out
%                    for a part without a material: a bought part of the oil system
%       bbox         size [x y z] of the bounding box [mm]; each of its six sides within
%                    rule('bbox_tol') of that of the plan (gbd.cad.partBox)
%       saved        the file is saved
%       closed       its document is closed; one left open after saving passes with a note
%     missing, extra   names of features and references: planned but not created, created
%                      but not planned
%     planned, created   number of its features and references; created counts those with
%                        the planned name, type, body and number of instances
%     volume_rel   (volume of CATIA - planned)/planned, NaN when not known
%     mass_cad_kg  mass from the volume of CATIA, NaN when not known
%   Without a report, or with one that is cut off or of another part, a part has the row
%   report alone (and those of the errors): nothing else is judged, and nothing passes.
%   A row that cannot be evaluated always says why.
%
%   C.summary:
%     planned, created   the sums over all parts
%     text_tr, text_en   'planned = created: 41/41', and how many parts were not evaluated
%     state              of all parts, by the rule above

reports = fullfile(char(folder), 'GeriOkuma');
if ~isfolder(reports)
    reports = char(folder);
end
parts = listOf(P.parts);
C.parts = struct('id', {}, 'state', {}, 'rows', {}, 'missing', {}, 'extra', {}, ...
    'planned', {}, 'created', {}, 'volume_rel', {}, 'mass_cad_kg', {});
for k = 1:numel(parts)
    C.parts(k) = comparePart(parts{k}, fullfile(reports, [parts{k}.file '.csv']));
end
planned = sum([C.parts.planned]);
created = sum([C.parts.created]);

text = say('cadcompare_summary', sprintf('%d/%d', created, planned));
left = nnz(strcmp({C.parts.state}, 'not_evaluated'));
if left > 0
    text = strcat(text, say('cadcompare_summary_left', left));
end
C.summary = struct('planned', planned, 'created', created, 'text_tr', text{1}, 'text_en', text{2}, ...
    'state', gbd.calc.shared.overallState(C.parts));
end

function type = typeInCatia(type)
% What CATIA calls a planned feature: the fillets at the posts of a carrier and the round bars and
% holes at any slant of the oil system are pads and pockets there.
own = {'Rod', 'Pad'; 'Fillet', 'Pad'; 'Drill', 'Pocket'};
k = strcmp(own(:, 1), type);
if any(k)
    type = own{k, 2};
end
end

function c = comparePart(part, file)
% One element of C.parts.
c = struct('id', part.id, 'state', '', 'rows', [], 'missing', {cell(1, 0)}, 'extra', {cell(1, 0)}, ...
    'planned', numel(listOf(part.features)) + numel(listOf(part.refs)), 'created', 0, ...
    'volume_rel', NaN, 'mass_cad_kg', NaN);
[RB, c.rows] = reportRows(file, {part.id, part.partNo, part.file});
if RB.complete
    c.rows = [c.rows, numberRow(RB, part.partNo)];
    c.created = compareFeatures() + compareRefs();
    compareVolume();
    if ~isempty(part.material)             % a bought part has none, its mass is its maker's
        c.rows = [c.rows, materialRows(RB, part)];
    end
    compareBox();
    c.rows = [c.rows, fileRows(RB)];
end
c.state = gbd.calc.shared.overallState(c.rows);

    function n = compareFeatures()
        want = listOf(part.features);
        got = RB.features;
        [at, absent, more] = match(want, got);
        found = at > 0;
        right = found;
        msg = {};
        for j = find(found)
            [w, g] = deal(want{j}, got(at(j)));
            w.type = typeInCatia(w.type);
            if ~strcmp(g.type, w.type)
                msg{end + 1} = say('cadcompare_type', w.name, g.type, w.type); %#ok<AGROW>
                right(j) = false;
            elseif ~isempty(g.body) && ~strcmp(g.body, w.body)
                msg{end + 1} = say('cadcompare_body', w.name, g.body, w.body); %#ok<AGROW>
                right(j) = false;
            end
        end
        msg = [differences(absent, more), msg];
        state = 'finding';
        if isempty(msg)
            state = 'pass';
            if any(cellfun(@isempty, {got.body}))
                state = 'not_evaluated';
                msg = {say('cadcompare_body_rows')};
                right(:) = false;
            end
        end
        add('features', state, nnz(right), numel(want), '', together(msg));

        for j = 1:numel(want)
            w = want{j};
            count = NaN;
            if right(j)
                count = got(at(j)).count;
            end
            if w.count == 1 && (~right(j) || count == 1)
                continue
            end
            if ~right(j)
                [state, why] = deal('not_evaluated', say('cadcompare_count_unknown'));
            elseif isnan(count)
                [state, why] = deal('not_evaluated', badNumber(RB, 'feature', w.name));
            elseif count ~= w.count
                [state, why] = deal('finding', say('cadcompare_count_differs', count, w.count));
            else
                [state, why] = deal('pass', {'', ''});
            end
            right(j) = strcmp(state, 'pass');
            add(['count_' w.name], state, count, w.count, '', why, w.name);
        end
        n = nnz(right);
        for j = find(cellfun(@(w) strcmp(w.body, 'PartBody') && isfield(w.args, 'dV_mm3'), want))
            compareChange(want{j});
        end
    end

    function compareChange(w)
        r = RB.changes(strcmp({RB.changes.name}, w.name));
        V = NaN;
        unknown = {};
        if ~isempty(r)
            V = r(end).volume_mm3;
        end
        if isnan(V)
            unknown = badNumber(RB, 'change', w.name);
        end
        addWithin(['change_' w.name], V, w.args.dV_mm3, 'mm³', gbd.cad.rule('change_tol'), unknown, w.name);
    end

    function n = compareRefs()
        want = listOf(part.refs);
        [at, absent, more] = match(want, RB.refs);
        right = at > 0;
        msg = {};
        for j = find(right)
            [w, g] = deal(want{j}, RB.refs(at(j)));
            if ~strcmp(g.type, w.type)
                msg{end + 1} = say('cadcompare_type', w.name, g.type, w.type); %#ok<AGROW>
                right(j) = false;
            end
        end
        msg = [differences(absent, more), msg];
        n = nnz(right);
        if n < numel(want)
            msg{end + 1} = say('cadcompare_refs_note');
        end
        state = 'finding';
        if isempty(msg)
            state = 'pass';
        end
        add('refs', state, n, numel(want), '', together(msg));
    end

    function msg = differences(absent, more)
        % The messages of names that are missing or not planned, which join those of c.
        c.missing = [c.missing, absent];
        c.extra = [c.extra, more];
        msg = {};
        if ~isempty(absent)
            msg{end + 1} = say('cadcompare_missing', strjoin(absent, ', '));
        end
        if ~isempty(more)
            msg{end + 1} = say('cadcompare_extra', strjoin(more, ', '));
        end
    end

    function compareVolume()
        tolerance = gbd.cad.rule('volume_tol_plain');
        if ~isempty(part.gear)
            tolerance = gbd.cad.rule('volume_tol_teeth');
        end
        V = RB.volume_mm3;
        plan = numberOf(part.volume_mm3);
        unknown = {};
        if isnan(V)
            unknown = badNumber(RB, 'volume', '');
        end
        if isempty(unknown) && ~isnan(plan)
            c.volume_rel = V / plan - 1;
        end
        addWithin('volume', V, plan, 'mm³', tolerance, unknown);

        if isempty(part.material)
            return                         % a bought part of the oil system: only its maker knows its mass
        end
        plan = numberOf(part.mass_kg);
        if isempty(unknown)
            try
                c.mass_cad_kg = V * gbd.cad.material(part.material).rho * numberOf(part.fill);
            catch
            end
            if isnan(c.mass_cad_kg)
                unknown = say('cadcompare_no_material');
            end
        end
        addWithin('mass', c.mass_cad_kg, plan, 'kg', tolerance, unknown);
    end

    function compareBox()
        SIDES = {'−x', '−y', '−z', '+x', '+y', '+z'};
        tolerance = gbd.cad.rule('bbox_tol');
        got = RB.bbox;
        [extent, planned] = deal(got(4:6) - got(1:3), NaN);
        try
            plan = gbd.cad.partBox(part);
            planned = plan(4:6) - plan(1:3);
        catch                              % a plan without what the box is made of
        end
        if any(isnan(got))
            add('bbox', 'not_evaluated', NaN, planned, 'mm', badNumber(RB, 'bbox', ''));
        elseif any(isnan(planned))
            add('bbox', 'not_evaluated', extent, NaN, 'mm', say('cadcompare_no_plan'));
        else
            [d, k] = max(abs(got - plan));
            state = 'finding';
            if d <= tolerance
                state = 'pass';
            end
            add('bbox', state, extent, planned, 'mm', say('cadcompare_box', d, SIDES{k}, tolerance));
        end
    end

    function addWithin(id, x, plan, unit, tolerance, unknown, varargin)
        % The row of a value that may differ from the plan by the tolerance.
        if isempty(unknown) && ~(abs(plan) > 0)
            unknown = say('cadcompare_no_plan');
        end
        if ~isempty(unknown)
            add(id, 'not_evaluated', x, plan, unit, unknown, varargin{:});
            return
        end
        d = abs(x / plan - 1);
        state = 'finding';
        if d <= tolerance
            state = 'pass';
        end
        add(id, state, x, plan, unit, say('cadcompare_tolerance', round(100 * d, 5), 100 * tolerance), varargin{:});
    end

    function add(id, state, value, limit, unit, reason, varargin)
        label = say(['cadcompare_' regexprep(id, '_.*', '')], varargin{:});
        c.rows(end + 1) = gbd.calc.check(id, label, state, value, limit, unit, reason);
    end
end

function [at, absent, more] = match(want, got)
% By name: at the place in got of each planned item, 0 without one; the names of the
% planned items got lacks and of those of got that are not planned or come once more.
names = cellfun(@(w) w.name, want, 'UniformOutput', false);
found = reshape({got.name}, 1, []);
[~, at] = ismember(names, found);
at = reshape(at, 1, []);
absent = names(at == 0);
more = found(setdiff(1:numel(found), at));
end

function t = together(messages)
% The messages {tr, en} joined to one, {'', ''} for none.
t = {'', ''};
for j = 1:2
    t{j} = strjoin(cellfun(@(m) m{j}, messages, 'UniformOutput', false), ' ');
end
end

function x = numberOf(x)
% A number of the plan; NaN for the [] that jsondecode makes of it.
if isempty(x)
    x = NaN;
end
end

function t = say(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
end
