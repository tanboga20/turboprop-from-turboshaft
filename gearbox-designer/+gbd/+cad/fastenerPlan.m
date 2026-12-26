function X = fastenerPlan(P)
%FASTENERPLAN The assembly with its bolts, nuts, washers and pins.
%   X = gbd.cad.fastenerPlan(P): P the part plan of a whole design (gbd.cad.partPlan), as made
%   or as jsondecode gives it back. X is a product like those of gbd.cad.assemblyPlan, or [] for
%   a plan of some parts only, one without layout.hardware or without such a piece:
%     id           'assembly_fasteners'
%     file         '<project>-montaj-civatali', the file and the number of the product
%     name_tr, name_en
%     instances    the assembly as it stands in its own file (partId 'assembly', '<project>-montaj.1',
%                  with its own colours: color and opacity NaN, standard and size ''), then each
%                  piece: partId (the id of the row in P.layout.hardware), partNo and file
%                  ('ISO_4017_M8x45'), name '<file>.<k>', M, color and opacity as in
%                  gbd.cad.assemblyPlan, standard ('ISO 4017') and size ('M8x45', '8x16' for a
%                  washer: its thread and its outside) as the parts catalogue of CATIA names them
%     constraints  a 'fix' for each of them
%     clashes      false
%     left         ids of the rows of P.layout.hardware that are not placed: what has no
%                  place in the plan or is of a standard the script has no use for (wire inserts, snap
%                  rings, the bolts of a coupling with diaphragms, the studs of the accessories)
%
%   The app has no model of these pieces. They come from the parts catalogue of the user's own
%   CATIA (cad_templates/catlib.vbs, MakePieces), with the sizes of the parts list. Placed are
%   those of the joint of the housing, of the ring gears, of the outer rings of the bearings, of the
%   rings before the liners and of the clamps of the oil tubes. The assembly itself stays without them: its drawing, its motion and what
%   is exported of it need no model of another maker.
%
%   Every model of the catalogue lies with its axis on X (read in CATIA V5 R19): the seat of a
%   head at x = 0, the head on the side of +X and the shank on that of -X; a nut and a washer from
%   x = 0 on; a pin from x = 0 back. The flats of a head face along Y, here away from the axis
%   the pieces stand round, as nothing else gives the turn of a bolt.

X = [];
if ~isfield(P, 'layout') || ~isfield(P.layout, 'hardware') || isempty(P.layout.hardware)
    return
end
given = cellfun(@(p) char(p.id), listOf(P.parts), 'UniformOutput', false);
if ~all(ismember(cellfun(@(s) char(s.part), listOf(P.layout.seats), 'UniformOutput', false), given))
    return                                 % some parts only: nothing there is bolted together
end
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
T = gbd.lib.readLibrary(fullfile(root, 'data', 'cad', 'fasteners.csv'), {'d', 's', 'k', 'm', 'washer_d2', 'washer_h'});
H = listOf(P.layout.hardware);
ids = cellfun(@(h) h.id, H, 'UniformOutput', false);
at = struct('partId', {}, 'partNo', {}, 'file', {}, 'name', {}, 'M', {}, 'color', {}, 'opacity', {}, ...
    'standard', {}, 'size', {});
joint();
rings();
slots();
liners();
clamps();
if isempty(at)
    return
end
base = gbd.cad.asciiName(sprintf('%s-montaj', P.project));
whole = struct('partId', 'assembly', 'partNo', base, 'file', base, 'name', [base '.1'], ...
    'M', [reshape(eye(3), 1, 9), 0 0 0], 'color', [NaN NaN NaN], 'opacity', NaN, 'standard', '', 'size', '');
at = [whole, at];
names = {at.name};
X = struct('id', 'assembly_fasteners', 'file', [base '-civatali'], 'name_tr', gbd.ui.str('cadassembly_name_assembly_fasteners', 'tr'), ...
    'name_en', gbd.ui.str('cadassembly_name_assembly_fasteners', 'en'), 'instances', at, ...
    'constraints', struct('name', strcat(names, '-sabit'), 'type', 'fix', 'instance', names, 'a', names, 'b', '', 'value', NaN), ...
    'clashes', false, 'left', {setdiff(ids, {at.partId}, 'stable')});

    function joint()
        % The bolts through the flanges, the head on the side of the engine as in the drawing
        % (gbd.cad.drw.assemblySheet), with a washer under head and nut, and the dowels.
        parts = listOf(P.parts);
        parts = parts(cellfun(@(p) strcmp(p.kind, 'housing') && ~isequal(p.group, 6), parts));
        f = cellfun(@(p) feature(p, 'Flange'), parts, 'UniformOutput', false);
        f = [f{:}];
        c = feature(parts{1}, 'FlangeHoles');
        if isempty(f) || isempty(c)
            return
        end
        z = [min([f.z0]), max([f.z1])];
        [k, thread, L] = sizeOf('joint_bolt');
        if k > 0
            B = table2struct(T(T.size == string(thread), :));
            mid = mean(c.circles(:, 1:2), 1);
            for q = c.circles(:, 1:2).'
                out = q.' - mid;
                put(k, sprintf('%sx%g', thread, L), [q.', z(1) - B.washer_h], [0 0 -1], out);
                washer = find(strcmp(ids, 'joint_washer'), 1);
                size_ = sprintf('%gx%g', B.d, B.washer_d2);
                put(washer, size_, [q.', z(1)], [0 0 -1], out);
                put(washer, size_, [q.', z(2)], [0 0 1], out);
                put(find(strcmp(ids, 'joint_nut'), 1), thread, [q.', z(2) + B.washer_h], [0 0 1], out);
            end
        end
        [k, thread, L] = sizeOf('joint_dowel');
        d = feature(parts{1}, 'DowelHoles');
        if k > 0 && ~isempty(d)
            for q = d.circles(:, 1:2).'
                put(k, sprintf('%sx%g', thread, L), [q.', z(2)], [0 0 1], q.');
            end
        end
    end

    function rings()
        % The pins that keep a ring gear from turning, half in the ring and half in the housing.
        if ~isfield(P.layout, 'cast') || isempty(P.layout.cast)
            return
        end
        tag = {'', '2'};
        n = 0;
        for w = listOf(P.layout.cast.walls)
            h = w{1}.hold;
            if isempty(h)
                continue
            end
            n = n + 1;
            [k, thread, L] = sizeOf(['ring_pin' tag{n}]);
            if k == 0
                continue
            end
            r = h.groove_d / 2 - gbd.cad.rule('ring_snap_depth');          % the outside of the ring
            z = (min(h.lip_z(2), h.groove_z(2)) + max(h.lip_z(1), h.groove_z(1)) + L) / 2;
            for a = reshape(h.at, 1, [])
                put(k, sprintf('%sx%g', thread, L), [r * cosd(a), r * sind(a), z], [0 0 1], [cosd(a), sind(a)]);
            end
        end
    end

    function slots()
        % The pins through the walls of the liners into the slots of the bearing rings, their outer
        % ends at the bore of the housing (gbd.cad.part.liner drills their holes).
        for q = listOf(P.parts)
            p = q{1};
            if ~strcmp(p.kind, 'liner')
                continue
            end
            names = cellfun(@(x) x.name, listOf(p.params), 'UniformOutput', false);
            of = @(name) p.params(strcmp(names, name)).value;
            for n = find(ismember({'d_pin_1', 'd_pin_2'}, names))
                [d, L] = deal(of(sprintf('d_pin_%d', n)), of(sprintf('L_pin_%d', n)));
                k = find(startsWith(ids, 'slot_pin') & cellfun(@(x) strcmp(x.size, sprintf('%g x %g mm', d, L)), H), 1);
                e = [1 1 0] / sqrt(2);
                for i = listOf(p.instances)
                    R = reshape(i{1}.R, 3, 3);
                    t = reshape(i{1}.t, 1, 3) + (R * (of('D_out') / 2 * e + [0 0 of(sprintf('z_pin_%d', n))]).').';
                    put(k, sprintf('%gx%g', d, L), t, (R * e.').', (R * [0; 0; 1]).');
                end
            end
        end
    end

    function liners()
        % The screws of the steel ring before a liner, the head on the ring.
        if ~isfield(P.layout, 'liners')
            return
        end
        for q = listOf(P.layout.liners)
            h = q{1}.hold;
            if isempty(h)
                continue
            end
            s = h.screw;
            size_ = sprintf('%sx%g', s.thread, s.L);
            k = find(startsWith(ids, 'hold_screw') & cellfun(@(x) strcmp(strrep(strtok(x.size, '-'), ' ', ''), size_), H), 1);
            for a = reshape(s.angles, 1, [])
                e = [cosd(a), sind(a)];
                put(k, size_, [reshape(h.xy, 1, 2) + s.D_bc / 2 * e, h.ring.z(1 + (h.side > 0))], [0 0 h.side], e);
            end
        end
    end

    function clamps()
        % The screw of each clamp of the oil tubes, its head on the two bands of the clamp.
        [k, thread, L] = sizeOf('clamp_screw');
        if k == 0
            return
        end
        for q = listOf(P.oil.clamps)
            c = q{1};
            in = reshape(c.in, 1, 3);
            put(k, sprintf('%sx%g', thread, L), reshape(c.top, 1, 3) - 2 * c.band * in, -in, reshape(c.u, 1, 3));
        end
    end

    function [k, first, L] = sizeOf(id)
        % The row of the list with this id, 0 without one, and the two halves of its size: thread or
        % diameter, and length [mm].
        k = find(strcmp(ids, id), 1);
        [first, L] = deal('', NaN);
        if isempty(k)
            k = 0;
            return
        end
        x = strsplit(H{k}.size, ' x ');
        first = strtok(x{1});
        if numel(x) > 1
            L = str2double(strtok(x{2}));
        end
    end

    function put(k, size_, t, x, y)
        % One piece of the row k at the place t, its X axis along x and its Y axis near y.
        if isempty(k)
            return
        end
        x = x / norm(x);
        y = [y, zeros(1, 3 - numel(y))];
        y = y - (y * x.') * x;
        if norm(y) < 1e-9
            y = cross(x, [1 0 0]);
        end
        y = y / norm(y);
        name = regexprep(sprintf('%s %s', H{k}.standard, size_), '[ .]', '_');
        at(end + 1) = struct('partId', ids{k}, 'partNo', name, 'file', name, ...
            'name', sprintf('%s.%d', name, nnz(strcmp({at.file}, name)) + 1), 'M', [x, y, cross(x, y), t], ...
            'color', [176 180 186], 'opacity', 255, 'standard', H{k}.standard, 'size', size_);
    end
end

function a = feature(p, name)
% The arguments of the feature of a part with this name, [] without one.
a = [];
for f = listOf(p.features)
    if strcmp(f{1}.name, name)
        a = f{1}.args;
        return
    end
end
end
