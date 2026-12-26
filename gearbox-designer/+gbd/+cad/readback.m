function RB = readback(file)
%READBACK The report a CATIA script has written (GeriOkuma/<file of the part>.csv).
%   RB = gbd.cad.readback(file)
%
%   The report is a text of lines 'part;item;name;type;value' with '.' as decimal sign.
%   Items: start (ISO time), part_number (its name what the document bears, '?' for each
%   letter outside ASCII), feature (name, TypeName, number of instances of a pattern,
%   else 1), change (name of a feature, what it added to the volume of the main body or, below
%   zero, took away [mm³]), body (name, number of its features), ref (name, 'line' or 'plane',
%   1), volume [mm³], bbox ('xmin ymin zmin xmax ymax zmax' of the main body [mm] in the frame of the
%   part), spa_mass [kg, with the density CATIA takes for a part without material], saved
%   (path, 1 or 0), closed (1 or 0), error (step, Err.Number, message) and end [s]; in the
%   report of an assembly instance (name, part number, 12 numbers: the axes and the
%   position) and constraint (name, type, 'ok', 'failed' or 'fallback_fix'), joint (name,
%   'rigid' or 'revolute', 'ok'), motion (name, time of the simulation [s], the 12 numbers
%   of the instance at that time), clash (two instances that run into each other, their
%   depth [mm]) and clashes (the number of those; 'none' when CATIA could not look for
%   them). The report of an export has area (of the main body [mm²]), that of an exported file
%   read again solid (part number, '', volume [mm³]) and surfaces (part number, their number,
%   their area [mm²]). That of a drawing has view (name, type, scale), dim (id, kind, value
%   [mm]), dimtext (id, 'before' or 'after', the text), text (number, '', the text), gdt (key,
%   characteristic, the text of the frame), gdt_fallback (key), geom ('line', 'circle' or
%   'arc', '', number) and export (file, 'pdf' or 'dxf', bytes or 'skipped_exists'). That of the
%   assembly with bolts has catalogue (1, or 0 when CATIA has no parts catalogue) and piece (its
%   file, its standard and size, 'ok', 'no_model', 'no_size' or 'in_use'). The features stand body
%   by body in the order of the body rows. Other items are left out.
%   Fields of RB:
%     part           what the rows name as their part
%     partNumber     '' without a row
%     features       name, type, count, body ('' where the body rows do not add up to the
%                    features)
%     changes        name, volume_mm3
%     refs           name, type
%     bodies         name, count
%     volume_mm3, spa_mass_kg, seconds      NaN where there is no such number
%     material       name and values of the material on the main body: density [kg/m³], Young's
%                    modulus [N/m²], Poisson's ratio, thermal expansion [1/K] and yield
%                    strength [N/m²], 0 for one CATIA has not got (rows 'material')
%     catia_mass_kg  the mass CATIA has with it (row 'catia_mass'), NaN without one
%     bbox           1x6, NaN where the row is missing or not six numbers
%     instances      name, partNo, M (1x12)
%     constraints    name, type, result
%     joints         name, type, result
%     motions        name, time, M (1x12)
%     pieces         name (of the file), size, result
%     catalogue      1, 0 or NaN without such a row
%     clashes        a, b, depth
%     clashCount     their number, NaN when CATIA did not look for them
%     area_mm2       NaN without one
%     solids         name, volume_mm3
%     surfaces       name, count, area_mm2
%     saved          path ('' without a row) and flag (1, 0 or NaN)
%     closed         1, 0 or NaN
%     of a drawing (gbd.cad.compareSheet):
%     views          name, type, scale
%     dims           name, value [mm], before and after (the texts beside the value, '' without
%                    a row dimtext)
%     texts          a column cellstr, every text beside the views, letter by letter
%     frames         name, type, text of the tolerance frames CATIA made itself (rows gdt)
%     fallbacks      names of the frames it could not make, which were drawn (gdt_fallback)
%     drawn          name ('line', 'circle' or 'arc'), count
%     exports        name, type ('pdf' or 'dxf'), result (its bytes, or 'skipped_exists')
%     errors         step, code (text), text
%     complete       true with a start and an end; the rows before the last start, of an
%                    earlier run, are left out
%     numberFormatOk false when a number is not a plain one with a decimal point, as
%                    12345,6 of a script under a Turkish locale; it is never guessed at
%     bad            item, name and text of these numbers
%   Error gbd:cad:readback for a file that cannot be read.

try
    lines = readlines(file, 'Encoding', 'UTF-8', 'EmptyLineRule', 'skip');
catch err
    error('gbd:cad:readback', 'The report %s cannot be read: %s', char(file), err.message);
end
rows = cell(numel(lines), 5);
for k = 1:numel(lines)
    f = [strsplit(strtrim(char(lines(k))), ';', 'CollapseDelimiters', false), repmat({''}, 1, 5)];
    n = max(5, numel(f) - 5);
    rows(k, :) = [f(1:4), {strjoin(f(5:n), ';')}];      % a message may hold a ';'
end
first = find(strcmp(rows(:, 2), 'start'), 1, 'last');
RB.complete = ~isempty(first) && any(strcmp(rows(first:end, 2), 'end'));
if ~isempty(first)
    rows = rows(first:end, :);
end
bad = struct('item', {}, 'name', {}, 'text', {});

RB.part = '';
known = rows(~cellfun(@isempty, rows(:, 1)) & ~strcmp(rows(:, 2), 'item'), 1);
if ~isempty(known)
    RB.part = known{1};
end
r = [{'', '', '', '', ''}; of('part_number')];
RB.partNumber = r{end, 3};
r = of('feature');
RB.features = struct('name', r(:, 3), 'type', r(:, 4), 'count', numbers(r), 'body', '');
r = of('body');
RB.bodies = struct('name', r(:, 3), 'count', numbers(r));
r = of('change');
RB.changes = struct('name', r(:, 3), 'volume_mm3', numbers(r));
r = of('ref');
RB.refs = struct('name', r(:, 3), 'type', r(:, 4));
r = of('error');
RB.errors = struct('step', r(:, 3), 'code', r(:, 4), 'text', r(:, 5));
RB.volume_mm3 = lastNumber('volume');
RB.spa_mass_kg = lastNumber('spa_mass');
RB.catia_mass_kg = lastNumber('catia_mass');
r = of('material');
RB.material = struct('name', r(:, 3), 'values', vectors(r, 5));
M = [{NaN(1, 6)}; vectors(of('bbox'), 6)];
RB.bbox = M{end};
r = of('instance');
RB.instances = struct('name', r(:, 3), 'partNo', r(:, 4), 'M', vectors(r, 12));
r = of('constraint');
RB.constraints = struct('name', r(:, 3), 'type', r(:, 4), 'result', r(:, 5));
r = of('joint');
RB.joints = struct('name', r(:, 3), 'type', r(:, 4), 'result', r(:, 5));
r = of('piece');
RB.pieces = struct('name', r(:, 3), 'size', r(:, 4), 'result', r(:, 5));
RB.catalogue = lastNumber('catalogue');
r = of('motion');
RB.motions = struct('name', r(:, 3), 'time', num2cell(str2double(r(:, 4))), 'M', vectors(r, 12));
r = of('clash');
RB.clashes = struct('a', r(:, 3), 'b', r(:, 4), 'depth', numbers(r));
r = [{'', '', '', '', 'none'}; of('clashes')];
RB.clashCount = str2double(r{end, 5});
RB.area_mm2 = lastNumber('area');
r = of('solid');
RB.solids = struct('name', r(:, 3), 'volume_mm3', numbers(r));
r = of('surfaces');
RB.surfaces = struct('name', r(:, 3), 'count', num2cell(str2double(r(:, 4))), 'area_mm2', numbers(r));
r = [{'', '', '', '', ''}; of('saved')];
RB.saved = struct('path', r{end, 3}, 'flag', lastNumber('saved'));
RB.closed = lastNumber('closed');
r = of('view');
RB.views = struct('name', r(:, 3), 'type', r(:, 4), 'scale', numbers(r));
r = of('dim');
RB.dims = struct('name', r(:, 3), 'value', numbers(r), 'before', '', 'after', '');
for q = of('dimtext').'
    at = strcmp({RB.dims.name}, q{3});
    if any(at) && any(strcmp(q{4}, {'before', 'after'}))
        [RB.dims(at).(q{4})] = deal(q{5});
    end
end
r = of('text');
RB.texts = r(:, 5);
r = of('gdt');
RB.frames = struct('name', r(:, 3), 'type', r(:, 4), 'text', r(:, 5));
r = of('gdt_fallback');
RB.fallbacks = r(:, 3);
r = of('geom');
RB.drawn = struct('name', r(:, 3), 'count', numbers(r));
r = of('export');
RB.exports = struct('name', r(:, 3), 'type', r(:, 4), 'result', r(:, 5));
RB.seconds = lastNumber('end');
RB.numberFormatOk = isempty(bad);
RB.bad = bad;

counts = [RB.bodies.count];
if ~isempty(RB.features) && sum(counts) == numel(RB.features) && all(counts >= 0 & counts == round(counts))
    names = repelem({RB.bodies.name}, counts);
    [RB.features.body] = names{:};
end

    function r = of(item)
        r = rows(strcmp(rows(:, 2), item), :);
    end

    function x = numbers(r)
        % The numbers of the last column of r, one cell each.
        x = vectors(r, 1);
    end

    function x = vectors(r, n)
        % The n numbers of the last column of r, one cell with a row vector each.
        x = cell(size(r, 1), 1);
        for j = 1:size(r, 1)
            words = strsplit(strtrim(r{j, 5}));
            plain = regexp(words, '^[+-]?(\d+(\.\d*)?|\.\d+)([eE][+-]?\d+)?$', 'once');
            if numel(words) ~= n || any(cellfun(@isempty, plain))
                x{j} = NaN(1, n);
                bad(end + 1) = struct('item', r{j, 2}, 'name', r{j, 3}, 'text', r{j, 5}); %#ok<AGROW>
            else
                x{j} = str2double(words);
            end
        end
    end

    function x = lastNumber(item)
        % The number of the last row of an item, NaN without one.
        x = [{NaN}; numbers(of(item))];
        x = x{end};
    end
end
