function C = checkExports(J, formats, include)
%CHECKEXPORTS Every exported file of a CATIA job against the plan of the job.
%   C = gbd.cad.checkExports(J)
%   C = gbd.cad.checkExports(J, formats, include)
%     J         the job; its files are those of J.user\Aktarım, its reports those of
%               J.user\GeriOkuma
%     formats   those to look at, {'stp', 'igs', 'stl', 'dxf'} when left out or empty
%     include   ids of the parts, 'assembly' for the assembly; all when left out or empty
%   C is a struct array of gbd.cad.checkExport with the field partId, one element per file the
%   job should have, in the order of the parts; one that is not there has a row that says so.
%   A file whose check ends with an error has one row, 'checked', that names it; the check of the
%   others goes on.
%   Where CATIA has opened a file again (gbd.cad.runExport) more rows follow:
%     reopened          the read-back of CATIA is whole
%     volume_<part>     [mm³] of a solid in the STEP file, against the plan with the tolerance
%                       gbd.cad.compare takes for the part
%     area              [mm²] of all surfaces of an IGES file, against that CATIA measured on
%                       the part; tolerance rule('iges_area_tol')
%     instances_placed  the largest distance of a part of the assembly from its place [mm], and
%                       turn_placed the same of its axes; limits rule('place_tol'), rule('turn_tol')

if nargin < 2 || isempty(formats)
    formats = {'stp', 'igs', 'stl', 'dxf'};
end
if nargin < 3
    include = {};
end
P = wholePlan(J.plan);
parts = num2cell(P.parts);
list = exportScripts(P);
if ~isempty(include)
    list = list(ismember({list.partId}, include));
end
A = gbd.cad.assemblyPlan(P);
C = [];
for s = list
    p = [];
    if strcmp(s.partId, 'assembly')
        X = gbd.cad.placesOf(A);
        [~, at] = ismember({X.partId}, cellfun(@(q) q.id, parts, 'UniformOutput', false));
        product = parts(unique(at));       % without what stands beside the gearbox, in no product
        files = {[s.name '.stp'], 'stp'; [s.name '.igs'], 'igs'; [s.name '.stl'], 'stl'; [s.name '-kesit.dxf'], 'dxf'};
    else
        p = parts{strcmp(cellfun(@(q) q.id, parts, 'UniformOutput', false), s.partId)};
        files = {[s.name '.stp'], 'stp'; [s.name '.igs'], 'igs'; [s.name '.stl'], 'stl'; [s.name '.dxf'], 'dxf'};
        if ~isempty(p.gear)
            files(end + 1, :) = {[s.name '-profil.dxf'], 'dxf'}; %#ok<AGROW>
        end
        if ~gbd.cad.hasSection(p)
            files(strcmp(files(:, 2), 'dxf'), :) = [];     % gbd.cad.runExport writes none
        end
    end
    for f = files(ismember(files(:, 2), formats), :).'
        file = fullfile(J.user, 'Aktarım', f{1});
        try
            E = gbd.cad.checkExport(file, wanted(f, file, p));
            E.rows = [E.rows, reopened(J, s, f{1}, p)];
        catch err                          % the others are checked all the same
            E = struct('file', file, 'name', f{1}, 'format', '', 'schema', '', 'state', '', 'rows', ...
                gbd.calc.check('checked', gbd.calc.shared.say('cadexport_checked'), 'not_evaluated', NaN, NaN, '', ...
                gbd.calc.shared.say('cadexport_check_failed', regexprep(err.message, {'\s+', '[.\s]+$'}, {' ', ''}))));
        end
        E.partId = s.partId;
        E.state = gbd.calc.shared.overallState(E.rows);
        C = [C, E]; %#ok<AGROW>
    end
end

    function want = wanted(f, file, p)
        % What a file has to hold, for gbd.cad.checkExport.
        if strcmp(f{2}, 'dxf')
            want = struct();
            if isfile(file)
                want = section(f{1}, parts, p);
            end
        elseif isempty(p)
            want = struct('solids', numel(product), 'instances', numel(X) + isfield(A, 'oil'), ...
                'volume_mm3', sum(cellfun(@(q) q.volume_mm3, parts(at))));
        else
            want = struct('solids', 1, 'volume_mm3', p.volume_mm3, 'bbox', gbd.cad.partBox(p), ...
                'elbows', any(cellfun(@(f) strcmp(f.type, 'Rib') && size(f.args.path, 1) > 2, listOf(p.features))));
            if strcmp(p.kind, 'blade')
                [want.volume_off, want.side_off] = gbd.cad.partTolerance(p);
            end
        end
    end

    function rows = reopened(J, s, name, p)
        rows = gbd.calc.check();
        report = fullfile(J.user, 'GeriOkuma', ['kontrol-' strrep(name, '.', '-') '.csv']);
        if ~isfile(report)
            return
        end
        RB = gbd.cad.readback(report);
        if ~RB.complete
            why = gbd.calc.shared.say('cadexport_reopen_half');
            if ~isempty(RB.errors)
                why = gbd.calc.shared.say('cadexport_reopen_failed', regexprep(RB.errors(end).text, '[.\s]+$', ''));
            end
            rows(1) = gbd.calc.check('reopened', gbd.calc.shared.say('cadexport_reopened'), 'finding', ...
                NaN, NaN, '', why);
            return
        end
        rows(1) = gbd.calc.check('reopened', gbd.calc.shared.say('cadexport_reopened'), 'pass', NaN, NaN, '', {'', ''});
        if endsWith(name, '.igs')
            rows(end + 1) = areaRow(J, s, RB);
            return
        end                                % a STEP file without solids fails below, part by part
        if ~isempty(p)
            rows = [rows, volumeRow(RB, p)];
            return
        end
        for q = product
            rows = [rows, volumeRow(RB, q{1})]; %#ok<AGROW>
        end
        rows = [rows, placeRows(RB, A.normal)];
    end
end

function want = section(name, parts, p)
% What a drawing has to show: the layer of a cut face and from where to where it runs along the
% axis [mm]. A boss of a housing beside the plane is not in it, so this is less than the length
% of the part there. In the section of the assembly it is the longest part that stands alone and is
% drawn there (gbd.cad.hasSection), so no tube of the oil; the profile of the teeth has no such
% length.
want = struct();
if endsWith(name, '-profil.dxf')
    return
end
if ~isempty(p)
    want = struct('layer', 'KESIT', 'along', cutAlong(p));
    return
end
parts = parts(cellfun(@(q) gbd.cad.hasSection(q) && isscalar(q.instances), parts));
if isempty(parts)
    return
end
len = cellfun(@(q) diff(subsref(gbd.cad.partBox(q), substruct('()', {[3 6]}))), parts);
[~, k] = max(len);
want = struct('layer', dxfLayer(parts{k}.file), 'along', parts{k}.instances.t(3) + cutAlong(parts{k}));
end

function x = cutAlong(p)
v = gbd.cad.drw.viewsOf(p);
h = vertcat(v([v.main]).hatch{:});
x = [min(h(:, 1)), max(h(:, 1))];
end

function r = volumeRow(RB, p)
label = gbd.calc.shared.say('cadexport_solid_volume', {p.name_tr, p.name_en});
k = find(strcmp({RB.solids.name}, regexprep(p.partNo, '[^ -~]', '?')), 1);
V = NaN;
if ~isempty(k)
    V = RB.solids(k).volume_mm3;
end
if isnan(V)
    r = gbd.calc.check(['volume_' p.id], label, 'finding', NaN, p.volume_mm3, 'mm³', ...
        gbd.calc.shared.say('cadexport_no_solid'));
    return
end
tol = gbd.cad.partTolerance(p);
d = abs(V / p.volume_mm3 - 1);
state = 'finding';
if d <= tol
    state = 'pass';
end
r = gbd.calc.check(['volume_' p.id], label, state, V, p.volume_mm3, 'mm³', ...
    gbd.calc.shared.say('cadcompare_tolerance', round(100 * d, 5), 100 * tol));
end

function r = areaRow(J, s, RB)
label = gbd.calc.shared.say('cadexport_area');
got = sum([RB.surfaces.area_mm2]);         % 0 when CATIA found no surface in it
file = fullfile(J.user, 'GeriOkuma', ['aktar-' s.name '.csv']);
want = NaN;
if isfile(file)
    want = gbd.cad.readback(file).area_mm2;
end
if isnan(want) || isnan(got)
    r = gbd.calc.check('area', label, 'not_evaluated', got, want, 'mm²', gbd.calc.shared.say('cadcompare_no_row'));
    return
end
tol = gbd.cad.rule('iges_area_tol');
d = abs(got / want - 1);
state = 'finding';
if d <= tol
    state = 'pass';
end
r = gbd.calc.check('area', label, state, got, want, 'mm²', ...
    gbd.calc.shared.say('cadcompare_tolerance', round(100 * d, 5), 100 * tol));
end

function rows = placeRows(RB, X)
[there, at] = ismember({X.instances.name}, {RB.instances.name});
d = [NaN NaN];
if all(there)
    off = vertcat(RB.instances(at).M) - vertcat(X.instances.M);
    d = [max(vecnorm(off(:, 10:12), 2, 2)), max(abs(off(:, 1:9)), [], 'all')];
end
rows = gbd.calc.check();
id = {'instances_placed', 'place_tol', 'cadassembly_place', 'mm'; 'turn_placed', 'turn_tol', 'cadassembly_turn', ''};
for k = 1:2
    [state, why] = deal('pass', {'', ''});
    if isnan(d(k))
        [state, why] = deal('finding', gbd.calc.shared.say('cadcompare_missing', ...
            strjoin({X.instances(~there).name}, ', ')));
    elseif d(k) > gbd.cad.rule(id{k, 2})
        [state, why] = deal('finding', gbd.calc.shared.say('cadexport_place_off'));
    end
    tol = gbd.cad.rule(id{k, 2});
    rows(end + 1) = gbd.calc.check(id{k, 1}, gbd.calc.shared.say(id{k, 3}), state, round(d(k) / tol, 3) * tol, tol, ...
        id{k, 4}, why); %#ok<AGROW>
end
end
