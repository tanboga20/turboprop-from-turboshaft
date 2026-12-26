function txt = partScript(part)
%PARTSCRIPT The CATIA script that builds one part of the part plan.
%   txt = gbd.cad.vbs.partScript(part): part a numbered part (gbd.cad.numbering), txt the
%   text of <part.file>.vbs, ASCII with CR LF line ends. The script loads catlib.vbs from its
%   own folder, builds the references and then every planned feature in its order and under
%   its name, reads the part back into GeriOkuma\<file>.csv, puts its material on it
%   (gbd.cad.partMaterial; after the volume, which is measured without one) and saves it as
%   CAD\<file>.CATPart, both below the parent of its folder: it holds no path of its own.
%   Before each step its name goes to the step file, after it Check ends the script when it
%   has failed (see catlib.vbs). After a feature whose planned change of the volume is known
%   (args.dV_mm3, the parts of the part editor) the change is measured.
%
%   A cutter of tooth spaces runs up to 1 mm past the tooth faces, so that no face of it lies
%   on a face of the part, less where the plan (args.run) has less room; the section of a
%   helical one is turned to where its helix starts.
%   Error gbd:cad:vbsFeature for a type of feature without a routine.

lit = @gbd.cad.vbs.lit;
num = @gbd.cad.vbs.num;
file = lit(part.file);
step = {'Materials', 'NeedMaterials'};
step(end + 1, :) = {'NewPart', sprintf('NewPart %s, %s', lit(part.partNo), lit(part.name_tr))};
step(end + 1, :) = {'Refs', refsCode(part)};
for f = reshape(part.features, 1, [])
    step(end + 1, :) = {f.name, featureCode(f)}; %#ok<AGROW>
    if strcmp(f.body, 'PartBody') && isfield(f.args, 'dV_mm3')
        step(end + 1, :) = {['Volume after ' f.name], ['MeasureChange ' lit(f.name)]}; %#ok<AGROW>
    end
end
step = [step; {'Volume', 'MeasureBody'; 'Box', 'MeasureBox'; 'ListFeatures', 'ListFeatures'; ...
    'ListRefs', 'ListRefs'}];
M = gbd.cad.partMaterial(part);
if ~isempty(M)                             % a bought part of the oil system has none
    step(end + 1, :) = {'Material', ['UseMaterial ' lit(M.name)]};
end
step(end + 1, :) = {'Save', 'SavePart'};

line = {gbd.cad.vbs.loadLibrary(sprintf('%s.vbs - %s', part.file, part.name_en))
    sprintf('StartReport %s, %s', file, lit(['CAD\' part.file '.CATPart']))
    'Connect'
    'On Error Resume Next'};
for k = 1:size(step, 1)
    line = [line; {''; ['BeginStep ' lit(step{k, 1})]; step{k, 2}; 'Check'}]; %#ok<AGROW>
end
line = [line; {''; 'EndReport'; ''}];
txt = strrep(strjoin(line, newline), newline, sprintf('\r\n'));

    function s = refsCode(p)
        [lo, hi] = zRange(p);
        row = cell(1, numel(p.refs));
        for j = 1:numel(row)
            r = p.refs(j);
            if strcmp(r.type, 'line')
                at = [0 0];
                if isfield(r, 'center') && ~isempty(r.center)
                    at = r.center;
                end
                row{j} = sprintf('Array(%s, "line", %s, %s, %s, %s)', lit(r.name), num(at(1)), num(at(2)), ...
                    num(lo - 5), num(hi + 5));
            else
                row{j} = sprintf('Array(%s, "plane", %s)', lit(r.name), num(r.z));
            end
        end
        s = sprintf('AddRefs Array( _\n    %s)', strjoin(row, sprintf(', _\n    ')));
    end

    function s = featureCode(f)
        a = f.args;
        name = lit(f.name);
        switch f.type
            case 'Shaft'
                s = sprintf('RevolveProfile %s, %s', name, gbd.cad.vbs.pathCode(a.profile));
            case 'Groove'
                s = sprintf('GrooveProfile %s, %s', name, gbd.cad.vbs.pathCode(a.profile));
            case {'Pad', 'Pocket'}
                if isfield(a, 'angle')                 % a gusset, drawn in its own plane
                    at = [a.r(1), a.z(1); a.r(2), a.z(1); a.r(3), a.z(2); a.r(1), a.z(2)];
                    row = arrayfun(@(k) sprintf('Array(%s, %s)', num(at(k, 1)), num(at(k, 2))), 1:4, 'UniformOutput', false);
                    s = sprintf('PadGusset %s, %s, %s, Array(%s)', name, num(a.angle), num(a.t), strjoin(row, ', '));
                    return
                end
                if isfield(a, 'sketch')                % across a radius: a keyway, a cross hole
                    s = sprintf('PocketRadial %s, %s, %s, %s, %s', name, gbd.cad.vbs.pathCode(a.sketch), ...
                        num(a.angle_deg), num(a.r0), num(a.r1));
                    return
                end
                if isfield(a, 'points')                % a tooth space
                    [~, a.z0, a.z1] = cutter(a);
                    shape = {'PathZ', gbd.cad.vbs.pathCode(a)};
                elseif isfield(a, 'circles') && ~isempty(a.circles)
                    shape = {'CirclesZ', circlesCode(a.circles)};
                else
                    shape = {'PathZ', gbd.cad.vbs.pathCode(a.outline)};
                end
                s = sprintf('%s%s %s, %s, %s, %s', f.type, shape{1}, name, shape{2}, num(a.z0), num(a.z1));
            case 'Fillet'                              % a post with its fillets, along its radius
                s = sprintf('PadRadial %s, %s, %s, %s, %s', name, gbd.cad.vbs.pathCode(a.sketch), ...
                    num(a.angle_deg), num(a.r0), num(a.r1));
            case 'CircPattern'
                s = sprintf('CircPatternZ %s, %s, %s, %s', name, lit(a.of), num(f.count), num(360 / f.count));
            case 'CloseSurface'
                [below, z0, z1] = cutter(a);
                turn = -360 * below / a.lead;
                right = 'True';
                if strcmp(a.hand, 'left')
                    [turn, right] = deal(-turn, 'False');
                end
                Q = [cosd(turn), sind(turn); -sind(turn), cosd(turn)];   % for rows [x y]
                a.points = a.points * Q;
                start = [0, a.radius] * Q;
                s = sprintf('HelicalSpace %s, %s, _\n    %s, %s, %s, %s, %s, %s', name, ...
                    gbd.cad.vbs.pathCode(a), num(start(1)), num(start(2)), num(a.lead), right, num(z0), num(z1));
            case 'Remove'
                s = sprintf('RemoveTool %s', name);
            case 'Rod'
                s = sprintf('RodBetween %s, %s, %s, %s', name, pointCode(a.from), pointCode(a.to), num(a.d));
            case 'Drill'
                s = sprintf('DrillBetween %s, %s, %s, %s', name, pointCode(a.from), pointCode(a.to), num(a.d));
            case {'Rib', 'Slot'}
                rows = arrayfun(@(j) pointCode(a.path(j, :)), 1:size(a.path, 1), 'UniformOutput', false);
                round_ = arrayfun(num, reshape(a.r, 1, []), 'UniformOutput', false);
                cut = {'False', 'True'};
                s = sprintf('TubeAlong %s, _\n    Array(%s), _\n    Array(%s), %s, %s', name, ...
                    strjoin(rows, sprintf(', _\n    ')), strjoin(round_, ', '), num(a.d), cut{1 + strcmp(f.type, 'Slot')});
            otherwise
                error('gbd:cad:vbsFeature', 'No routine builds the feature %s of the type %s.', f.name, f.type);
        end
    end

    function s = pointCode(x)
        s = sprintf('Array(%s, %s, %s)', num(x(1)), num(x(2)), num(x(3)));
    end

    function s = circlesCode(c)
        row = cell(1, size(c, 1));
        for j = 1:numel(row)
            row{j} = sprintf('Array(%s, %s, %s)', num(c(j, 1)), num(c(j, 2)), num(c(j, 3)));
        end
        s = sprintf('Array( _\n    %s)', strjoin(row, sprintf(', _\n    ')));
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
    end
end
lo = min(z);
hi = max(z);
end
