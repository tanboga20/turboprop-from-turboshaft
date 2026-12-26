function [txt, data] = partScript(part)
%PARTSCRIPT The CATIA script that builds one part of the part plan, and its table.
%   [txt, data] = gbd.cad.vbs.partScript(part): part a numbered part (gbd.cad.numbering), txt
%   the text of <part.file>.wsf (gbd.cad.vbs.scriptFile), data that of <part.file>.csv, the
%   table with the coordinates it draws (gbd.cad.vbs.table). The script builds the references
%   and then every planned feature in its order and under its name, each step with a line that
%   says what it draws. It reads the part back into GeriOkuma\<file>.csv, puts its material on it
%   (gbd.cad.partMaterial; after the volume, which is measured without one) and saves it as
%   CAD\<file>.CATPart, both below the parent of its folder: it holds no path of its own.
%   Before each step its name goes to the step file, after it Check ends the script when it
%   has failed (see catlib.vbs). After a feature whose planned change of the volume is known
%   (args.dV_mm3, the parts of the part editor) the change is measured.
%
%   The table has a row for each edge of an outline or a profile (gbd.cad.vbs.pathRows), for
%   each circle, for each point of a bent tube, with the radius of the bend there, and for each
%   axis and plane of the references. Its first column names the feature; section k of a blade
%   is named <feature> k.
%
%   A cutter of tooth spaces runs up to 1 mm past the tooth faces, so that no face of it lies
%   on a face of the part, less where the plan (args.run) has less room; the section of a
%   helical one is turned to where its helix starts.
%   Error gbd:cad:vbsFeature for a type of feature without a routine.

lit = @gbd.cad.vbs.lit;
num = @gbd.cad.vbs.num;
mm = @(x) sprintf('%.6g', x);              % a length in a comment
rows = refRows(part);
line = {''; ''' The report of this run. A part that is already there is left as it is.'
    sprintf('StartReport %s, %s', lit(part.file), lit(['CAD\' part.file '.CATPart']))
    'Connect'
    'On Error Resume Next'};
add('The materials of the job, made once from malzemeler.csv', 'Materials', 'NeedMaterials');
add('A new, empty part with its number and its name', 'NewPart', ...
    sprintf('NewPart %s, %s', lit(part.partNo), lit(part.name_tr)));
add('The axes and planes by which the assembly holds the part (Refs in the table)', 'Refs', ...
    'AddRefs RowsOf("Refs")');
for f = reshape(part.features, 1, [])
    [call, about] = featureCode(f);
    add([strrep(f.name, '_', ' ') ': ' about], f.name, call);
    if strcmp(f.body, 'PartBody') && isfield(f.args, 'dV_mm3')
        add('How much this has changed the volume of the part', ['Volume after ' f.name], ['MeasureChange ' lit(f.name)]);
    end
end
add('The volume of the finished part, for the comparison with the plan', 'Volume', 'MeasureBody');
add('The box around the part', 'Box', 'MeasureBox');
add('The features CATIA has in the part', 'ListFeatures', 'ListFeatures');
add('The axes and planes CATIA has in the part', 'ListRefs', 'ListRefs');
M = gbd.cad.partMaterial(part);
if ~isempty(M)                             % a bought part of the oil system has none
    add('The material of the part', 'Material', ['UseMaterial ' lit(M.name)]);
end
add('The part saved in the folder CAD', 'Save', 'SavePart');
txt = gbd.cad.vbs.scriptFile([part.file '.wsf'], sprintf('builds the part %s, %s. The coordinates stand in %s.csv', ...
    part.file, part.name_en, part.file), [line; {''; 'EndReport'}]);
data = gbd.cad.vbs.table({'feature', 'edge or name', 'kind', 'x1 [mm]', 'y1 [mm]', 'z1 [mm]', 'x2 [mm]', 'y2 [mm]', ...
    'z2 [mm]', 'centre x [mm]', 'centre y [mm]', 'centre z [mm]', 'radius [mm]'}, rows);

    function add(about, name, call)
        line = [line; gbd.cad.vbs.step(about, name, call)];
    end

    function [s, about] = featureCode(f)
        % The call that builds a feature, and in words what it draws. Rows for the table go to rows.
        a = f.args;
        name = lit(f.name);
        path = ['PathOf(' name ')'];
        switch f.type
            case 'Shaft'
                draw(a.profile, 'xz');
                s = sprintf('RevolveProfile %s, %s', name, path);
                about = 'the profile of the table, turned once about the axis of the part';
            case 'Groove'
                draw(a.profile, 'xz');
                s = sprintf('GrooveProfile %s, %s', name, path);
                about = 'the profile of the table, turned once about the axis and cut out';
            case {'Pad', 'Pocket'}
                if isfield(a, 'angle')                 % a gusset, drawn in its own plane
                    at = [a.r(1), a.z(1); a.r(2), a.z(1); a.r(3), a.z(2); a.r(1), a.z(2)];
                    row = arrayfun(@(k) sprintf('Array(%s, %s)', num(at(k, 1)), num(at(k, 2))), 1:4, 'UniformOutput', false);
                    s = sprintf('PadGusset %s, %s, %s, Array(%s)', name, num(a.angle), num(a.t), strjoin(row, ', '));
                    about = sprintf('a flat rib %s mm thick at %s degrees about the axis, through four corners (radius, z)', ...
                        mm(a.t), mm(a.angle));
                    return
                end
                if isfield(a, 'sketch')                % across a radius: a keyway, a cross hole
                    draw(a.sketch, 'yz');
                    s = sprintf('PocketRadial %s, %s, %s, %s, %s', name, path, num(a.angle_deg), num(a.r0), num(a.r1));
                    about = sprintf('the outline of the table, cut along the radius at %s degrees, from %s to %s mm off the axis', ...
                        mm(a.angle_deg), mm(a.r0), mm(a.r1));
                    return
                end
                what = 'the outline of the table';
                shape = {'PathZ', path};
                if isfield(a, 'points')                % a tooth space
                    [~, a.z0, a.z1] = cutter(a);
                    draw(a, 'xy');
                    what = 'the space between two teeth';
                elseif isfield(a, 'circles') && ~isempty(a.circles)
                    circles(a.circles);
                    shape = {'CirclesZ', ['CirclesOf(' name ')']};
                    what = sprintf('%d circles of the table', size(a.circles, 1));
                    if size(a.circles, 1) == 1
                        what = 'the circle of the table';
                    end
                else
                    draw(a.outline, 'xy');
                end
                s = sprintf('%s%s %s, %s, %s, %s', f.type, shape{1}, name, shape{2}, num(a.z0), num(a.z1));
                word = {'filled', 'cut out'};
                about = sprintf('%s, %s from z = %s mm to z = %s mm', what, word{1 + strcmp(f.type, 'Pocket')}, mm(a.z0), mm(a.z1));
            case 'Fillet'                              % a post with its fillets, along its radius
                draw(a.sketch, 'yz');
                s = sprintf('PadRadial %s, %s, %s, %s, %s', name, path, num(a.angle_deg), num(a.r0), num(a.r1));
                about = sprintf('the outline of a post with its fillets, filled along the radius at %s degrees, from %s to %s mm off the axis', ...
                    mm(a.angle_deg), mm(a.r0), mm(a.r1));
            case 'CircPattern'
                s = sprintf('CircPatternZ %s, %s, %s, %s', name, lit(a.of), num(f.count), num(360 / f.count));
                about = sprintf('%s repeated about the axis, %d in all', strrep(a.of, '_', ' '), f.count);
            case 'CloseSurface'
                if isfield(a, 'sections')              % a propeller blade, through its sections
                    for k = 1:numel(a.sections)
                        rows = [rows; gbd.cad.vbs.pathRows(sprintf('%s %d', f.name, k), a.sections(k), 'xy')]; %#ok<AGROW>
                    end
                    at = arrayfun(@(q) num(q.z), reshape(a.sections, 1, []), 'UniformOutput', false);
                    s = sprintf('LoftSections %s, Array(%s)', name, strjoin(at, ', '));
                    about = sprintf('one surface through the %d closed sections of the table, from z = %s mm to z = %s mm, filled', ...
                        numel(at), mm(a.sections(1).z), mm(a.sections(end).z));
                    return
                end
                [below, z0, z1] = cutter(a);
                turn = -360 * below / a.lead;
                right = 'True';
                if strcmp(a.hand, 'left')
                    [turn, right] = deal(-turn, 'False');
                end
                Q = [cosd(turn), sind(turn); -sind(turn), cosd(turn)];   % for rows [x y]
                a.points = a.points * Q;
                start = [0, a.radius] * Q;
                draw(a, 'xy');
                s = sprintf('HelicalSpace %s, %s, %s, %s, %s, %s, %s, %s', name, path, ...
                    num(start(1)), num(start(2)), num(a.lead), right, num(z0), num(z1));
                about = sprintf('the space between two teeth, its outline led along the %s-hand helix from z = %s mm to z = %s mm', ...
                    a.hand, mm(z0), mm(z1));
            case 'Remove'
                s = sprintf('RemoveTool %s', name);
                about = 'the spaces between the teeth, taken away from the part';
            case {'Rod', 'Drill'}
                word = {'Rod', 'a round bar'; 'Drill', 'a hole'};
                word = word(strcmp(word(:, 1), f.type), :);
                s = sprintf('%sBetween %s, %s, %s, %s', word{1}, name, pointCode(a.from), pointCode(a.to), num(a.d));
                about = sprintf('%s of %s mm diameter from one point (x, y, z) to another', word{2}, mm(a.d));
            case {'Rib', 'Slot'}
                n = size(a.path, 1);
                for j = 1:n
                    corner = [];
                    if j > 1 && j < n
                        corner = a.r(j - 1);
                    end
                    rows(end + 1, :) = [{f.name, j, 'point'}, num2cell(a.path(j, :)), cell(1, 6), {corner}]; %#ok<AGROW>
                end
                cut = {'False', 'True'};
                word = {'a round bar', 'a round bore'};
                s = sprintf('TubeAlong %s, PointsOf(%s), BendsOf(%s), %s, %s', name, name, name, num(a.d), ...
                    cut{1 + strcmp(f.type, 'Slot')});
                about = sprintf('%s of %s mm diameter along the points of the table, bent at each corner', ...
                    word{1 + strcmp(f.type, 'Slot')}, mm(a.d));
            otherwise
                error('gbd:cad:vbsFeature', 'No routine builds the feature %s of the type %s.', f.name, f.type);
        end

        function draw(path, axes)
            rows = [rows; gbd.cad.vbs.pathRows(f.name, path, axes)];
        end

        function circles(c)
            for i = 1:size(c, 1)
                rows(end + 1, :) = {f.name, i, 'circle', [], [], [], [], [], [], c(i, 1), c(i, 2), [], c(i, 3) / 2}; %#ok<AGROW>
            end
        end
    end

    function s = pointCode(x)
        s = sprintf('Array(%s, %s, %s)', num(x(1)), num(x(2)), num(x(3)));
    end
end

function rows = refRows(p)
% The axes and planes of a part: an axis from its lower to its upper end, a plane at its height.
[lo, hi] = zRange(p);
rows = cell(numel(p.refs), 13);
for k = 1:numel(p.refs)
    r = p.refs(k);
    rows(k, 1:3) = {'Refs', r.name, 'plane'};
    if strcmp(r.type, 'line')
        at = [0 0];
        if isfield(r, 'center') && ~isempty(r.center)
            at = r.center;
        end
        rows(k, 3:9) = {'axis', at(1), at(2), lo - 5, at(1), at(2), hi + 5};
    else
        rows{k, 6} = r.z;
    end
end
end

function [below, z0, z1] = cutter(a)
% Where the cutter of a tooth space starts and ends, below: its length past the face z0.
past = min(1, a.run / 2);
below = past(1);
z0 = a.z0 - past(1);
z1 = a.z1 + past(2);
end

function [lo, hi] = zRange(part)
% The least and the largest z of the bodies the features of a part make.
z = [];
for f = reshape(part.features, 1, [])
    if strcmp(f.type, 'Shaft')
        p = cat(1, f.args.profile.p);
        z = [z; p(:, 2)]; %#ok<AGROW>
    elseif strcmp(f.type, 'Pad')
        z = [z; f.args.z0; f.args.z1]; %#ok<AGROW>
    elseif strcmp(f.type, 'Rod')
        z = [z; f.args.from(3); f.args.to(3)]; %#ok<AGROW>
    elseif strcmp(f.type, 'Rib')
        z = [z; f.args.path(:, 3)]; %#ok<AGROW>
    elseif isfield(f.args, 'sections')
        z = [z; reshape([f.args.sections.z], [], 1)]; %#ok<AGROW>
    end
end
lo = min(z);
hi = max(z);
end
