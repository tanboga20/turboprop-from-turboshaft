classdef CadDxfTest < matlab.unittest.TestCase
    %CADDXFTEST The DXF writer and the tooth profile it carries (gbd.cad.dxf.write,
    %   gbd.cad.dxf.read, gbd.cad.toothDxf).
    %
    %   The group codes of a file are checked here on its raw lines, without the reader,
    %   against the DXF reference of AutoCAD Release 12. The profile is checked against the
    %   involute itself, the exact area of gbd.cad.toothSpace and the tooth of the mate.

    properties (Constant)
        % z, mn, alpha_n, beta, x, internal, da, bore or outside diameter: helical and spur
        % gears with the base circle inside and outside the root circle, a shifted gear, a
        % ring, a ring cut shorter, a ring whose tip lies inside its base circle
        GEARS = {
            {31, 2, 20, 15, 0, false, [], 40}
            {39, 2.25, 20, 0, 0, false, [], 50}
            {60, 2, 25, 0, 0, false, [], 50}
            {25, 3, 25, 0, 0.3, false, 81.5, 30}
            {101, 2.25, 20, 0, 0, true, [], 248.625}
            {101, 2.25, 20, 0, -0.2, true, 223.4, 248.625}
            {30, 2, 20, 0, 0, true, [], 79}
            }
        % the groups of each entity: always there, and allowed besides (R12 reference)
        GROUPS = {
            'LINE', [8 10 20 30 11 21 31], [6 39 62]
            'CIRCLE', [8 10 20 30 40], [6 39 62]
            'ARC', [8 10 20 30 40 50 51], [6 39 62]
            'POLYLINE', [8 66 10 20 30 70], [6 39 40 41 62]
            'VERTEX', [8 10 20 30], [40 41 42 70]
            'SEQEND', 8, []
            'TEXT', [8 10 20 30 40 1], [6 7 41 50 51 62 71 72 73 11 21 31]
            }
    end

    methods (Test)

        % ---- the file
        function testStructureOfTheFile(tc)
            % pairs of a code and a value, HEADER, TABLES and ENTITIES in this order, EOF last
            for made = {@(f) gbd.cad.dxf.write(f, sample()), @(f) gbd.cad.toothDxf(f, partOf(tc.GEARS{1}))}
                file = tempFile(tc);
                made{1}(file);
                raw = fileread(file);
                tc.verifyTrue(all(raw < 128));
                tc.verifyEqual(count(raw, newline), count(raw, sprintf('\r\n')));      % one line ending
                [codes, values] = groupsOf(tc, file);
                tc.verifyEqual({codes(end), values{end}}, {0, 'EOF'});
                zero = values(codes == 0);
                tc.verifyEqual(nnz(strcmp(zero, 'SECTION')), 3);
                tc.verifyEqual(nnz(strcmp(zero, 'ENDSEC')), 3);
                start = find(codes == 0 & strcmp(values, 'SECTION'));
                tc.verifyEqual(codes(start + 1), [2; 2; 2]);
                tc.verifyEqual(values(start + 1), {'HEADER'; 'TABLES'; 'ENTITIES'});
                at = find(codes == 9 & strcmp(values, '$ACADVER'));
                tc.verifyEqual({codes(at + 1), values{at + 1}}, {1, 'AC1009'});
            end
        end

        function testValuesFitTheirGroups(tc)
            % the range of a group code sets the type of its value: 0-9 text, 10-59 decimal,
            % 60-79 whole; a decimal number has no exponent
            file = tempFile(tc);
            D = sample();
            D.entities(1).xy = [1.5e-7 -2e-6; 1e-17 123456.789];
            gbd.cad.dxf.write(file, D);
            [codes, values] = groupsOf(tc, file);
            tc.verifyTrue(all(codes >= 0 & codes < 80));
            decimal = values(codes >= 10 & codes < 60);
            tc.verifyTrue(all(~cellfun(@isempty, regexp(decimal, '^-?\d+(\.\d+)?$', 'once'))));
            whole = values(codes >= 60);
            tc.verifyTrue(all(~cellfun(@isempty, regexp(whole, '^-?\d+$', 'once'))));
            tc.verifyTrue(all(cellfun(@numel, values) < 256));
            E = gbd.cad.dxf.read(file);
            tc.verifyEqual(E(1).xy, [1.5e-7 -2e-6; 0 123456.789], 'AbsTol', 1e-12);
        end

        function testGroupsOfEveryEntity(tc)
            % each entity has its groups once, no foreign one, and x, y, z in a row; the
            % vertices follow their polyline and end with SEQEND
            file = tempFile(tc);
            gbd.cad.dxf.write(file, sample());
            [codes, values] = groupsOf(tc, file);
            first = find(codes == 2 & strcmp(values, 'ENTITIES')) + 1;
            codes = codes(first:end);
            values = values(first:end);
            at = find(codes == 0);
            kinds = values(at);
            tc.verifyEqual(kinds', [{'LINE', 'CIRCLE', 'ARC', 'POLYLINE'}, repmat({'VERTEX'}, 1, 3), ...
                {'SEQEND', 'POLYLINE'}, repmat({'VERTEX'}, 1, 4), {'SEQEND', 'TEXT', 'ENDSEC', 'EOF'}]);
            for k = 1:numel(at) - 2
                own = codes(at(k) + 1:at(k + 1) - 1)';
                row = strcmp(tc.GROUPS(:, 1), kinds{k});
                tc.verifyEqual(numel(unique(own)), numel(own), kinds{k});
                tc.verifyEmpty(setdiff(tc.GROUPS{row, 2}, own), kinds{k});
                tc.verifyEmpty(setdiff(own, [tc.GROUPS{row, 2:3}]), kinds{k});
                for x = find(own == 10 | own == 11)
                    tc.verifyEqual(own(x:x + 2), own(x) + [0 10 20], kinds{k});
                end
            end
            % the flags: vertices follow; closed in the second polyline only
            tc.verifyEqual(values(codes == 66), {'1'; '1'});
            tc.verifyEqual(values(codes == 70), {'0'; '1'});
        end

        function testTables(tc)
            % LTYPE before LAYER; a table states its rows; every layer's line type and every
            % entity's layer is defined; a pattern adds up to its length
            file = tempFile(tc);
            gbd.cad.dxf.write(file, sample());
            [codes, values] = groupsOf(tc, file);
            at = find(codes == 0 & strcmp(values, 'TABLE'));
            tc.verifyEqual(values(at + 1), {'LTYPE'; 'LAYER'; 'STYLE'});
            stop = find(codes == 0 & strcmp(values, 'ENDTAB'));
            for k = 1:3
                inside = at(k) + 1:stop(k);
                rows = nnz(codes(inside) == 0 & strcmp(values(inside), values{at(k) + 1}));
                tc.verifyEqual({codes(at(k) + 2), values{at(k) + 2}}, {70, sprintf('%d', rows)});
            end
            [E, T] = gbd.cad.dxf.read(file);
            tc.verifyTrue(all(ismember({T.layers.ltype}, {T.ltypes.name})));
            tc.verifyTrue(all(ismember({E.layer}, {T.layers.name})));
            tc.verifyEqual({T.ltypes.name}, {'CONTINUOUS', 'CENTER', 'DASHED'});
            for one = T.ltypes
                tc.verifyEqual(one.length, sum(abs(one.pattern)), one.name);
            end
            tc.verifyEmpty(T.ltypes(1).pattern);
            tc.verifyEqual(T.layers(1), struct('name', '0', 'color', 7, 'ltype', 'CONTINUOUS'));
        end

        function testRoundTrip(tc)
            % what is written is read back: every type, a closed and an open polyline
            file = tempFile(tc);
            D = sample();
            gbd.cad.dxf.write(file, D);
            [E, T] = gbd.cad.dxf.read(file);
            tc.verifyEqual(E, D.entities, 'RelTol', 1e-9);
            tc.verifyEqual(T.layers(2:end), D.layers);
            tc.verifyEqual({T.version, T.ltscale}, {'AC1009', 0.5});
            tc.verifyEqual(T.extents, [-8 -8; 14 14]);
            % layers alone, without an entity
            gbd.cad.dxf.write(file, struct('layers', D.layers, 'entities', D.entities([])));
            [E, T] = gbd.cad.dxf.read(file);
            tc.verifyEmpty(E);
            tc.verifyEqual({T.ltscale, T.extents}, {1, []});
        end

        function testTurkishTextEscaped(tc)
            file = tempFile(tc);
            D = sample();
            D.entities(end).text = 'Dişli αn = 20° ^';
            gbd.cad.dxf.write(file, D);
            raw = fileread(file);
            tc.verifySubstring(raw, 'Di\U+015Fli \U+03B1n = 20\U+00B0 ^ ');
            fid = fopen(file);
            closer = onCleanup(@() fclose(fid));
            tc.verifyLessThan(max(fread(fid)), 128);
            E = gbd.cad.dxf.read(file);
            tc.verifyEqual(E(end).text, 'Dişli αn = 20° ^');
        end

        function testBadDrawingRefused(tc)
            % nothing is written: an unknown type, layer or line type, a value that is no
            % number, a text over the 255 characters of R12, an open file
            file = tempFile(tc);
            bad = {
                @(D) setAt(D, 1, 'type', 'SPLINE')
                @(D) setAt(D, 1, 'layer', 'NONE')
                @(D) setAt(D, 1, 'xy', [0 0; NaN 1])
                @(D) setAt(D, 1, 'xy', [0 0])
                @(D) setAt(D, 2, 'r', 0)
                @(D) setAt(D, 3, 'a1', [])
                @(D) setAt(D, 6, 'text', '')
                @(D) setAt(D, 6, 'text', ['a' newline 'b'])
                @(D) setAt(D, 6, 'text', repmat('ş', 1, 40))
                @(D) setAt(D, 6, 'h', -1)
                @(D) setLayer(D, 'name', 'DİŞ')
                @(D) setLayer(D, 'ltype', 'PHANTOM')
                @(D) setLayer(D, 'color', 300)
                };
            for k = 1:numel(bad)
                tc.verifyError(@() gbd.cad.dxf.write(file, bad{k}(sample())), 'gbd:cad:dxf', ...
                    func2str(bad{k}));
                tc.verifyFalse(isfile(file));
            end
            gbd.io.writeAtomic(file, sprintf('  0\r\nSECTION\r\n  2\r\nENTITIES\r\n'));
            tc.verifyError(@() gbd.cad.dxf.read(file), 'gbd:cad:dxf');
        end

        % ---- the profile
        function testProfileRoundTrip(tc)
            % every corner between the root and the tip circle, both reached z times; 40 points
            % on each flank, 7 on each arc between the flanks, and the two ends of the radial
            % lines where the base circle lies between root and tip
            for c = tc.GEARS'
                [xy, ~, ~, g, z] = profileOf(tc, c{1});
                r = hypot(xy(1:end - 1, 1), xy(1:end - 1, 2));
                tc.verifyGreaterThan(min(r), min(g.rf, g.ra) * (1 - 1e-9));
                tc.verifyLessThan(max(r), max(g.rf, g.ra) * (1 + 1e-9));
                radial = 2 * (g.rb > min(g.rf, g.ra));
                tc.verifySize(xy, [z * (2 * 40 + 2 * 7 + radial) + 1, 2]);
                for circle = [g.rf g.ra]
                    tc.verifyEqual(nnz(abs(r / circle - 1) < 1e-9), 9 * z);
                end
            end
        end

        function testProfileIsClosedAndSimple(tc)
            for c = tc.GEARS'
                [xy, E] = profileOf(tc, c{1});
                tc.verifyEqual(nnz(strcmp({E.type}, 'POLYLINE')), 1);
                tc.verifyEqual(xy(1, :), xy(end, :));
                open = xy(1:end - 1, :);
                tc.verifyEqual(size(unique(open, 'rows'), 1), size(open, 1));
                shape = tc.verifyWarningFree(@() polyshape(open, 'Simplify', false));
                tc.verifyTrue(issimplified(shape));
                tc.verifyEqual([shape.NumRegions, shape.NumHoles], [1 0]);
                % anticlockwise
                tc.verifyGreaterThan(signedArea(open), 0);
            end
        end

        function testAreaMatchesThePart(tc)
            % external: the tip circle less the spaces; ring: its bore, the tip circle and the
            % spaces outside it. The chords of 40 points take 2e-5 of it at most
            for c = tc.GEARS'
                [xy, ~, ~, g, z] = profileOf(tc, c{1});
                S = gbd.cad.toothSpace(g, z);
                A = pi * g.ra^2 - (1 - 2 * g.internal) * z * S.area;
                tc.verifyEqual(polyarea(xy(:, 1), xy(:, 2)), A, 'RelTol', 2e-5);
            end
        end

        function testChordsFollowTheInvolute(tc)
            % the middle of every edge lies within a thousandth of the module of the true
            % outline, its half-angle written here from the tooth thickness
            for c = tc.GEARS'
                [xy, ~, ~, g, z] = profileOf(tc, c{1});
                mid = (xy(1:end - 1, :) + xy(2:end, :)) / 2;
                r = hypot(mid(:, 1), mid(:, 2));
                turn = atan2(mid(:, 1), mid(:, 2)) * z / (2 * pi);       % from +Y, in pitches
                off = abs(turn - round(turn)) * 2 * pi / z;
                d = edgeDistance(r, off, c{1}, g);
                tc.verifyLessThan(max(d), 1e-3 * g.mn);
            end
        end

        function testInternalGearProfile(tc)
            % the ring: the teeth point inwards, the outside diameter is the circle of DELIK
            [xy, E, ~, g] = profileOf(tc, tc.GEARS{5});
            tc.verifyLessThan(g.ra, g.rf);
            tc.verifyLessThan(max(hypot(xy(:, 1), xy(:, 2))), 248.625 / 2);
            hole = E(strcmp({E.layer}, 'DELIK'));
            tc.verifyEqual({hole.type, hole.xy, hole.r}, {'CIRCLE', [0 0], 248.625 / 2});
            % the bore of a gear; a gear cut on its shaft has none
            [~, E] = profileOf(tc, tc.GEARS{2});
            tc.verifyEqual(E(strcmp({E.layer}, 'DELIK')).r, 25);
            p = partOf(tc.GEARS{2});
            p.surfaces = p.surfaces([]);
            file = tempFile(tc);
            gbd.cad.toothDxf(file, p);
            E = gbd.cad.dxf.read(file);
            tc.verifyFalse(any(strcmp({E.layer}, 'DELIK')));
        end

        function testSpaceStandsOnTheYAxis(tc)
            % as in the part's sketch: the first space is centred on +Y, and the profile
            % turned by one pitch falls on itself
            [xy, ~, ~, g, z] = profileOf(tc, tc.GEARS{1});
            p = complex(xy(1:end - 1, 1), xy(1:end - 1, 2));
            root = p(abs(abs(p) / g.rf - 1) < 1e-9);
            tc.verifyLessThan(min(abs(angle(root) - pi / 2)), 1e-8);
            for q = {p * exp(2i * pi / z), -conj(p)}                 % a turn, a reflection
                near = arrayfun(@(v) min(abs(p - v)), q{1}(1:200));
                tc.verifyLessThan(max(near), 1e-7);
            end
        end

        function testLayersAndLineTypes(tc)
            [~, E, T, g] = profileOf(tc, tc.GEARS{1});
            types = cell2struct({T.layers(2:end).ltype}, {T.layers(2:end).name}, 2);
            tc.verifyEqual(types, struct('PROFIL', 'CONTINUOUS', 'BOLUM', 'CENTER', 'TEMEL', 'DASHED', ...
                'DELIK', 'CONTINUOUS', 'METIN', 'CONTINUOUS'));
            circle = @(layer) E(strcmp({E.layer}, layer) & strcmp({E.type}, 'CIRCLE')).r;
            tc.verifyEqual([circle('BOLUM'), circle('TEMEL')], [g.r, g.rb], 'RelTol', 1e-9);
        end

        function testTextsSayWhatIsDrawn(tc)
            % the data of the teeth and the limit of the root, in either language
            for lang = {'tr', 'en'}
                [~, E] = profileOf(tc, {31, 2.25, 20, 15, 0.1, false, [], 40}, lang{1});
                texts = {E(strcmp({E.layer}, 'METIN')).text};
                tc.verifyNumElements(texts, 2);
                num = @(x) gbd.ui.fmt(x, lang{1});
                for part = {'z = 31', ['mn = ' num(2.25) ' mm'], 'αn = 20°', 'β = 15°', ['x = ' num(0.1)]}
                    tc.verifySubstring(texts{1}, part{1});
                end
                tc.verifyEqual(texts{2}, gbd.ui.str('cadnumbering_dxf_limits', lang{1}));
            end
            tc.verifySubstring(gbd.ui.str('cadnumbering_dxf_limits', 'tr'), 'radyal çizgi');
            tc.verifySubstring(gbd.ui.str('cadnumbering_dxf_limits', 'en'), 'radial line');
            % below the drawing, inside its extents
            [~, E, T] = profileOf(tc, tc.GEARS{1});
            t = E(strcmp({E.type}, 'TEXT'));
            low = arrayfun(@(e) e.xy(2) + e.h, t);
            tc.verifyLessThan(max(low), -E(strcmp({E.layer}, 'BOLUM')).r);
            tc.verifyLessThanOrEqual(T.extents(1, 2), min(arrayfun(@(e) e.xy(2), t)));
        end

        function testPartWithoutTeethRefused(tc)
            file = tempFile(tc);
            tc.verifyError(@() gbd.cad.toothDxf(file, gbd.cad.newPart('carrier', 'carrier')), ...
                'gbd:cad:toothDxf');
            tc.verifyFalse(isfile(file));
        end
    end
end

function file = tempFile(tc)
% A file name in a folder of its own, deleted after the test.
import matlab.unittest.fixtures.TemporaryFolderFixture
file = fullfile(tc.applyFixture(TemporaryFolderFixture).Folder, 'a.dxf');
end

function D = sample()
% A drawing with every type of entity.
e = @(type, layer, xy, r, a0, a1, text, h) struct('type', type, 'layer', layer, 'xy', xy, ...
    'r', r, 'a0', a0, 'a1', a1, 'text', text, 'h', h);
D.layers = struct('name', {'A', 'B_2', 'C-3'}, 'color', {1, 7, 255}, ...
    'ltype', {'CENTER', 'DASHED', 'CONTINUOUS'});
D.entities = [
    e('LINE', 'A', [0 0; 10 5.25], [], [], [], '', [])
    e('CIRCLE', 'B_2', [3 3], 11, [], [], '', [])
    e('ARC', 'B_2', [1 2], 4, 30, 250.5, '', [])
    e('POLYLINE', 'C-3', [0 0; 1 1; 2 0], [], [], [], '', [])
    e('POLYLINE', 'C-3', [0 0; 4 0; 4 3; 0 3; 0 0], [], [], [], '', [])
    e('TEXT', 'A', [-7.5 -3], [], [], [], 'Text 1', 2)
    ]';
D.ltscale = 0.5;
end

function D = setAt(D, k, field, value)
D.entities(k).(field) = value;
end

function D = setLayer(D, field, value)
D.layers(1).(field) = value;
end

function [codes, values] = groupsOf(tc, file)
% The code and value lines of a file, read without gbd.cad.dxf.read.
lines = strsplit(fileread(file), sprintf('\r\n'), 'CollapseDelimiters', false)';
tc.assertEmpty(lines{end});
lines(end) = [];
tc.assertEqual(mod(numel(lines), 2), 0);
codes = str2double(lines(1:2:end));
values = lines(2:2:end);
tc.assertFalse(any(isnan(codes)));
tc.verifyTrue(all(cellfun(@numel, lines(1:2:end)) == 3));       % the reference's I3 field
end

function p = partOf(c)
% A gear or a ring as its builder leaves it, with the fields the profile needs.
[z, mn, alpha_n, beta, x, internal, da, d] = c{:};
g = gbd.cad.gearData(z, mn, beta, alpha_n, x, internal, da);
kinds = {'gear', 'ring'};
types = {'gear_bore', 'outer_seat'};
p = gbd.cad.newPart(kinds{1 + internal}, kinds{1 + internal});
hands = {'none', 'right'};
p.gear = struct('z', z, 'mn', mn, 'alpha_n', alpha_n, 'beta', beta, 'hand', hands{1 + (beta > 0)}, ...
    'x', x, 'b', 40, 'd', 2 * g.r, 'da', 2 * g.ra, 'df', 2 * g.rf, 'db', 2 * g.rb, ...
    'internal', internal, 'mate', 'planet');
s = @(id, type, d) struct('id', id, 'type', type, 'd', d, 'z0', 0, 'z1', 40, 'center', [0 0]);
p.surfaces = [s('teeth', 'gear_teeth', 2 * g.ra), s('seat', types{1 + internal}, d)];
end

function [xy, E, T, g, z] = profileOf(tc, c, varargin)
% The profile written for a gear of GEARS and read back, with the gear's radii.
file = tempFile(tc);
gbd.cad.toothDxf(file, partOf(c), varargin{:});
[E, T] = gbd.cad.dxf.read(file);
xy = E(strcmp({E.layer}, 'PROFIL')).xy;
z = c{1};
g = gbd.cad.gearData(z, c{2}, c{4}, c{3}, c{5}, c{6}, c{7});
end

function A = signedArea(xy)
next = circshift(xy, -1);
A = sum(xy(:, 1) .* next(:, 2) - next(:, 1) .* xy(:, 2)) / 2;
end

function d = edgeDistance(r, off, c, g)
% The distance of points (radius r, angle off from the middle of a space) to the outline of
% that space and its teeth: the smallest of those to the root circle, the tip circle and
% the flank. The flank from the tooth thickness (in a ring the space's) at the pitch circle,
% mt pi/2 + 2 x mn tan(alpha_n)/cos(beta).
[z, mn, alpha_n, beta, x, internal] = c{1:6};
inv = @(a) tan(a) - a;
mt = mn / cosd(beta);
alpha_t = atan(tand(alpha_n) / cosd(beta));
rb = z * mt / 2 * cos(alpha_t);
psi = @(q) (mt * pi / 2 + 2 * x * mn * tand(alpha_n) / cosd(beta)) / (z * mt) + inv(alpha_t) ...
    - inv(acos(min(rb ./ q, 1)));
half = psi(r);
if ~internal
    half = pi / z - half;
end
at = acos(min(rb ./ r, 1));                       % the flank's slope to the radius
d = min([abs(r - g.rf), abs(r - g.ra), abs(off - half) .* r .* cos(at)], [], 2);
end
