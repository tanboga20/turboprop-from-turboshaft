function E = checkExport(file, want)
%CHECKEXPORT An exported file read back: whether it is whole and holds what it should.
%   E = gbd.cad.checkExport(file)
%   E = gbd.cad.checkExport(file, want)
%     want   what the file has to hold, every field optional: volume_mm3 and bbox (1x6) of a
%            solid, elbows (true for a bent tube), solids and instances (their numbers in a STEP or IGES file), layer and along (of a DXF: the least and the
%            largest X [mm] of the lines on that layer)
%   No CATIA is needed. That the geometry of a STEP or an IGES file is right only another
%   opening of it can show (gbd.cad.runExport, opts.reopen).
%   Fields of E:
%     file, name   the file and its name with the extension
%     format       'step', 'iges', 'stl' or 'dxf', '' for another file
%     schema       'AP214', 'AP203', the name of another protocol, '' for the other formats
%     state        gbd.calc.shared.overallState of the rows
%     rows         gbd.calc.check rows:
%       whole      the file has its beginning and its end; for an IGES file 80 columns, the
%                  sections in their order and the counts of its last record; for an STL file
%                  the length its number of triangles asks for
%       schema     STEP: AP214. An AP203 file is a finding that names the setting
%       solids     STEP: the number of solids (MANIFOLD_SOLID_BREP)
%       instances  STEP: parts in their places (NEXT_ASSEMBLY_USAGE_OCCURRENCE); IGES:
%                  singular subfigure instances (entity 408)
%       surfaces   IGES: trimmed surfaces (entity 144), at least one
%       private    the header of a STEP or an IGES file names no folder, user or computer
%       closed     STL: no edge without a neighbour
%       volume     STL: may differ by rule('stl_sag') times the area of the triangles, as much
%                  as they may lie off the surface
%       bbox       STL: each side may differ by rule('bbox_tol') and rule('stl_sag'), on a bent
%                  tube by rule('stl_sag') twice. The triangles are chords of the surface, at
%                  most stl_sag off it in each direction in which it is curved. On the outside
%                  of an elbow both are off to the same side, and they add up. For a propeller
%                  blade the volume and the box of the plan are only as near as
%                  gbd.cad.partTolerance says (volume_off, side_off), which is added
%       along      DXF: the length of the part in the drawing
%   A file that is missing, empty or of another kind has one row that is not evaluated.
%   Sources: ISO 10303-21 (first and last line, FILE_SCHEMA; the text was not at hand); IGES
%   5.3 (US PRO, 1996), file structure and global section; gbd.cad.stl.read; gbd.cad.dxf.read.

if nargin < 2
    want = struct();
end
[~, name, ext] = fileparts(char(file));
E = struct('file', char(file), 'name', [name ext], 'format', '', 'schema', '', 'state', '', 'rows', gbd.calc.check());
d = dir(char(file));
if ~isscalar(d) || d.isdir
    row('whole', 'not_evaluated', NaN, NaN, '', say('cadexport_missing'));
elseif d.bytes == 0
    row('whole', 'not_evaluated', NaN, NaN, '', say('cadexport_empty'));
else
    switch lower(ext)
        case {'.stp', '.step'}
            E.format = 'step';
            step(fileread(file));
        case {'.igs', '.iges'}
            E.format = 'iges';
            iges(fileread(file));
        case '.stl'
            E.format = 'stl';
            stl();
        case '.dxf'
            E.format = 'dxf';
            dxf();
        otherwise
            row('whole', 'not_evaluated', NaN, NaN, '', say('cadexport_unknown'));
    end
end
E.state = gbd.calc.shared.overallState(E.rows);

    function step(t)
        first = startsWith(strtrim(t(1:min(end, 200))), 'ISO-10303-21;');
        last = endsWith(strtrim(t(max(1, end - 200):end)), 'END-ISO-10303-21;');
        stop = strfind(t, 'ENDSEC;');
        if ~first || ~last || isempty(stop)
            row('whole', 'finding', NaN, NaN, '', say('cadexport_cut'));
            return
        end
        row('whole', 'pass', NaN, NaN, '', {'', ''});
        head = t(1:stop(1));
        s = regexp(head, 'FILE_SCHEMA\s*\(\s*\(\s*''\s*(\w+)', 'tokens', 'once');
        E.schema = '';
        if ~isempty(s)
            E.schema = s{1};
        end
        switch E.schema
            case 'AUTOMOTIVE_DESIGN'
                E.schema = 'AP214';
                row('schema', 'pass', NaN, NaN, '', say('cadexport_schema_is', E.schema));
            case 'CONFIG_CONTROL_DESIGN'
                E.schema = 'AP203';
                row('schema', 'finding', NaN, NaN, '', say('cadexport_schema_203'));
            otherwise
                row('schema', 'finding', NaN, NaN, '', say('cadexport_schema_other', E.schema));
        end
        private(head);
        count('solids', numel(strfind(t, '=MANIFOLD_SOLID_BREP(')), 1);
        if isfield(want, 'instances')
            count('instances', numel(strfind(t, '=NEXT_ASSEMBLY_USAGE_OCCURRENCE(')), 0);
        end
    end

    function iges(t)
        lines = regexp(t, '\r?\n', 'split');
        while ~isempty(lines) && isempty(lines{end})
            lines(end) = [];
        end
        bad = find(cellfun(@numel, lines) ~= 80, 1);
        if ~isempty(bad)
            row('whole', 'finding', numel(lines{bad}), 80, '', say('cadexport_iges_columns', bad));
            return
        end
        C = char(lines);
        kind = C(:, 73).';
        order = regexprep(kind, '(.)\1*', '$1');
        if ~any(strcmp(order, {'SGDPT', 'SGDT'})) || nnz(kind == 'T') ~= 1
            row('whole', 'finding', NaN, NaN, '', say('cadexport_cut'));
            return
        end
        counts = regexp(C(end, 1:32), '([SGDP])\s*(\d+)', 'tokens');
        said = cellfun(@(c) str2double(c{2}), counts);
        there = cellfun(@(c) nnz(kind == c{1}), counts);
        if numel(counts) < 3 || ~isequal(said, there)
            row('whole', 'finding', NaN, NaN, '', say('cadexport_iges_counts'));
            return
        end
        row('whole', 'pass', NaN, NaN, '', {'', ''});
        private(reshape(C(kind == 'G', 1:72).', 1, []));
        D = C(kind == 'D', 1:8);
        types = str2num(D(1:2:end, :)); %#ok<ST2NM> a column of whole numbers in a fixed width
        n = nnz(types == 144);
        [state, why] = deal('pass', {'', ''});
        if n == 0
            [state, why] = deal('finding', say('cadexport_iges_no_surface'));
        end
        row('surfaces', state, n, NaN, '', why);
        if isfield(want, 'instances')
            count('instances', nnz(types == 408), 0);
        end
    end

    function stl()
        try
            m = gbd.cad.stl.measure(gbd.cad.stl.read(file));
        catch err
            if ~strcmp(err.identifier, 'gbd:cad:stl')
                rethrow(err);
            end
            row('whole', 'finding', NaN, NaN, '', say('cadexport_cut'));
            return
        end
        row('whole', 'pass', m.triangles, NaN, '', say('cadexport_triangles'));
        [state, why] = deal('pass', {'', ''});
        if m.open_edges > 0
            [state, why] = deal('finding', say('cadexport_open'));
        end
        row('closed', state, m.open_edges, 0, '', why);
        if isfield(want, 'volume_mm3')
            % the triangles lie at most stl_sag off the surface, so the volume can differ by at
            % most that distance over the whole of it
            tol = gbd.cad.rule('stl_sag') * m.area / want.volume_mm3;
            if isfield(want, 'volume_off')
                tol = tol + want.volume_off;
            end
            d = abs(m.volume / want.volume_mm3 - 1);
            state = 'finding';
            if d <= tol
                state = 'pass';
            end
            row('volume', state, m.volume, want.volume_mm3, 'mm³', say('cadcompare_tolerance', round(100 * d, 5), round(100 * tol, 4)));
        end
        if isfield(want, 'bbox')
            curved = 1 + (isfield(want, 'elbows') && want.elbows);     % directions
            tol = curved * gbd.cad.rule('stl_sag');
            if isfield(want, 'side_off')
                tol = tol + want.side_off;
            else
                tol = tol + gbd.cad.rule('bbox_tol');
            end
            d = max(abs(m.box - want.bbox));
            state = 'finding';
            if d <= tol
                state = 'pass';
            end
            row('bbox', state, m.box(4:6) - m.box(1:3), want.bbox(4:6) - want.bbox(1:3), 'mm', ...
                say('cadexport_box', round(d, 4), tol));
        end
    end

    function dxf()
        try
            D = gbd.cad.dxf.read(file);
        catch err
            if ~strcmp(err.identifier, 'gbd:cad:dxf')
                rethrow(err);
            end
            row('whole', 'finding', NaN, NaN, '', say('cadexport_cut'));
            return
        end
        row('whole', 'pass', numel(D), NaN, '', say('cadexport_elements'));
        if isfield(want, 'along')
            tol = gbd.cad.rule('bbox_tol');
            x = zeros(0, 1);
            for e = D(strcmp({D.layer}, want.layer) & ismember({D.type}, {'LINE', 'POLYLINE', 'CIRCLE'}))
                x = [x; reshape(e.xy(:, 1) + [-1, 1] * max([0, e.r]), [], 1)]; %#ok<AGROW>
            end
            got = [min(x(:)), max(x(:))];
            if isempty(got)
                row('along', 'finding', NaN, diff(want.along), 'mm', say('cadexport_no_layer', want.layer));
                return
            end
            d = max(abs(got - want.along));
            state = 'finding';
            if d <= tol
                state = 'pass';
            end
            row('along', state, diff(got), diff(want.along), 'mm', say('cadexport_box', round(d, 4), tol));
        end
    end

    function private(head)
        % The header names no folder, and neither the user nor the computer.
        [state, why] = deal('pass', {'', ''});
        names = {getenv('USERNAME'), getenv('COMPUTERNAME')};
        names = names(~cellfun(@isempty, names));
        found = ~isempty(regexp(head, '[A-Za-z]:\\', 'once'));
        for n = names
            found = found || ~isempty(regexpi(head, ['(?<![A-Za-z0-9])(\d+H)?' regexptranslate('escape', n{1}) ...
                '(?![A-Za-z0-9])'], 'once'));
        end
        if found
            [state, why] = deal('finding', say('cadexport_private_found'));
        end
        row('private', state, NaN, NaN, '', why);
    end

    function count(id, n, least)
        % A number that has to be the one asked for, or at least least when none is.
        limit = least;
        ok = n >= least;
        if isfield(want, id)
            limit = want.(id);
            ok = n == limit;
        end
        [state, why] = deal('pass', {'', ''});
        if ~ok
            [state, why] = deal('finding', say(['cadexport_' id '_differ'], n, limit));
        end
        row(id, state, n, limit, '', why);
    end

    function row(id, state, value, limit, unit, why)
        E.rows(end + 1) = gbd.calc.check(id, say(['cadexport_' id]), state, value, limit, unit, why);
    end
end

function t = say(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
end
