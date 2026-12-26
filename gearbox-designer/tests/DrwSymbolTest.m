classdef DrwSymbolTest < matlab.unittest.TestCase
    %DRWSYMBOLTEST The elements a sheet is drawn with and the symbols, the tolerance frame
    %   and the title block made of them (gbd.cad.drw).

    methods (Test)

        % ---- the element
        function testElementsOfASheet(tc)
            prim = @gbd.cad.drw.prim;
            fields = {'type'; 'p'; 'r'; 'a0'; 'a1'; 'text'; 'h'; 'anchor'; 'layer'; 'lw'};
            none = prim();
            tc.verifySize(none, [1 0]);
            tc.verifyEqual(fieldnames(none), fields);

            path = prim('line', [0 0; 10 0; 10 5], 'layer', 'border', 'lw', 0.7);
            tc.verifySize(path, [1 2]);
            tc.verifyEqual({path.p}, {[0 0; 10 0], [10 0; 10 5]});
            tc.verifyEqual({path.layer}, {'border', 'border'});
            tc.verifyEqual([path.lw], [0.7 0.7]);

            c = prim('circle', [3 4], 2);
            tc.verifyEqual({c.type, c.p, c.r, c.layer, c.lw}, {'circle', [3 4], 2, 'note', 0.25});
            t = prim('text', [1 2], "Ø0,02", 3.5, 'cm', 'layer', 'gdt');
            tc.verifyEqual({t.type, t.p, t.text, t.h, t.anchor}, {'text', [1 2], 'Ø0,02', 3.5, 'cm'});
            tc.verifyEqual(prim('text', [1 2], 'A', 3.5).anchor, 'lb');
            tc.verifyEqual(prim('text', [1 2], 'A', 3.5, 'layer', 'title').layer, 'title');
            tc.verifySize([none, path, c, t], [1 4]);          % they join
            tc.verifyEqual(fieldnames(t), fields);
        end

        function testArcRunsAnticlockwise(tc)
            % the angles lie in one turn whatever turn they were given in
            for a = {[30 120 30 120], [300 60 300 420], [-90 90 270 450], [400 500 40 140], [180 0 180 360]}
                p = gbd.cad.drw.prim('arc', [0 0], 1, a{1}(1), a{1}(2));
                tc.verifyEqual([p.a0 p.a1], a{1}(3:4), 'AbsTol', 1e-12);
            end
        end

        function testFaultyElementRefused(tc)
            prim = @gbd.cad.drw.prim;
            bad = {{'spline', [0 0; 1 1]}, {'line', [0 0]}, {'line', [0 0; NaN 1]}, {'line', [0 0 1 1]}, ...
                {'circle', [0 0]}, {'circle', [0 0], 0}, {'circle', [0 0; 1 1], 2}, ...
                {'arc', [0 0], 1, 0, 360}, {'arc', [0 0], 1, 0, Inf}, {'arc', [0 0], 1, 0}, ...
                {'text', [0 0], '', 3}, {'text', [0 0], 'a', -1}, {'text', [0 0], 'a', 3, 'xx'}, ...
                {'text', [0 0], sprintf('a\nb'), 3}, {'text', [0 0], ['a'; 'b'], 3}, ...
                {'line', [0 0; 1 1], 'layer', 'nowhere'}, {'line', [0 0; 1 1], 'colour', 1}, ...
                {'line', [0 0; 1 1], 'lw', 0}, {'line', [0 0; 1 1], 'lw'}};
            for k = 1:numel(bad)
                tc.verifyError(@() prim(bad{k}{:}), 'gbd:drw:prim', sprintf('case %d', k));
            end
        end

        function testBoundsOfElements(tc)
            prim = @gbd.cad.drw.prim;
            bounds = @gbd.cad.drw.bounds;
            tc.verifyEmpty(bounds(prim()));
            tc.verifyEqual(bounds([prim('line', [5 1; 2 7]), prim('circle', [0 0], 3)]), [-3 -3 5 7]);
            % an arc reaches its extremes only where it passes them
            tc.verifyEqual(bounds(prim('arc', [0 0], 2, 30, 60)), 2 * [cosd(60) sind(30) cosd(30) sind(60)], 'AbsTol', 1e-12);
            tc.verifyEqual(bounds(prim('arc', [0 0], 2, 300, 100)), [2 * cosd(100), -2 * sind(60), 2, 2], 'AbsTol', 1e-12);
            w = gbd.cad.drw.textWidth('Ağ', 10);
            tc.verifyEqual(bounds(prim('text', [0 0], 'Ağ', 10)), [0 -3 w 12.7], 'AbsTol', 1e-12);
            tc.verifyEqual(bounds(prim('text', [0 0], 'Ağ', 10, 'cm')), [-w / 2 -8 w / 2 7.7], 'AbsTol', 1e-12);
            tc.verifyEqual(bounds(prim('text', [0 0], 'Ağ', 10, 'rt')), [-w -13 0 2.7], 'AbsTol', 1e-12);
        end

        % ---- values and the width of texts
        function testValuesWithLeadingZeroNoTrailingZeros(tc)
            fmt = @gbd.cad.drw.fmtValue;
            tc.verifyEqual(fmt(0.020, 'tr'), '0,02');
            tc.verifyEqual(fmt(0.020, 'en'), '0.02');
            tc.verifyEqual(fmt(1, 'tr'), '1');
            tc.verifyEqual(fmt(0.0055, 'tr'), '0,0055');
            tc.verifyEqual(fmt(1750, 'en'), '1750');           % no sign between thousands
            tc.verifyEqual(fmt(100, 'tr'), '100');
            tc.verifyEqual(fmt(-0.5, 'tr'), '-0,5');
            tc.verifyEqual(fmt(-1e-9, 'tr'), '0');
            tc.verifyError(@() fmt(NaN, 'tr'), 'gbd:drw:value');
            tc.verifyError(@() fmt(1, 'de'), 'gbd:ui:lang');
        end

        function testTextWidthNotBelowTheRenderedWidth(tc)
            % MATLAB's own Arial, capitals 3.5 mm high at 40 pixels to the mm; the extent
            % comes in whole pixels
            tc.assertTrue(ismember('Arial', listfonts));
            scale = 40;
            f = figure('Visible', 'off', 'Units', 'pixels', 'Position', [0 0 800 400]);
            tc.addTeardown(@() close(f));
            ax = axes(f, 'Units', 'pixels', 'Position', [1 1 800 400], 'XLim', [0 800], 'YLim', [0 400]);
            for s = {'ABCDEFGHIJKLMNOPQRSTUVWXYZ', '0123456789', 'ÇĞİÖŞÜçğıöşü', 'abcdefghijklmnopqrstuvwxyz', ...
                    'M', 'W', '0,0055', 'Ra 0,8', 'Ø16 k5', 'ön tasarım çıktısıdır, üretim onayı değildir'}
                [w, size] = gbd.cad.drw.textWidth(s{1}, 3.5);
                t = text(ax, 0, 200, s{1}, 'FontName', 'Arial', 'FontUnits', 'pixels', ...
                    'FontSize', size * scale, 'Interpreter', 'none');
                e = t.Extent;
                tc.log(1, sprintf('%s: %.2f mm, rendered %.2f mm', s{1}, w, e(3) / scale));
                tc.verifyLessThanOrEqual(e(3), w * scale + 2, s{1});
                tc.verifyGreaterThan(e(3), 0.97 * w * scale - 2, s{1});
                delete(t);
            end
        end

        function testWidthsAndCapitalsOfTheFont(tc)
            % every character of the table and the height of the capitals against the font
            % itself, set 1000 units high
            font = java.awt.Font('Arial', 0, 1000);
            tc.assertEqual(char(font.getFamily()), 'Arial');
            on = java.awt.geom.AffineTransform();
            context = java.awt.font.FontRenderContext(on, true, true);
            h = 1000 * 1467 / 2048;
            chars = [char(32:126), 'ÇĞİÖŞÜçğıöşüÂâÎîÛû°±·×Øø–—’‘“”…²³µαβγδεηλμνπρσφωΔΣΦΩ≤≥≈∞√−'];
            for c = chars
                drawn = font.getStringBounds(java.lang.String(c), context).getWidth();
                tc.verifyEqual(gbd.cad.drw.textWidth(c, h), drawn, 'AbsTol', 0.6, c);
            end
            box = font.createGlyphVector(context, 'H').getVisualBounds();
            tc.verifyEqual(box.getHeight(), h, 'AbsTol', 1);
            [~, size] = gbd.cad.drw.textWidth('H', h);
            tc.verifyEqual(size, 1000, 'AbsTol', 1e-9);
            % a string adds its letters up; an unknown letter is as wide as a W
            tc.verifyEqual(gbd.cad.drw.textWidth("Ra 0,8", 5), gbd.cad.drw.textWidth('Ra', 5) ...
                + gbd.cad.drw.textWidth(' 0,8', 5), 'AbsTol', 1e-12);
            tc.verifyEqual(gbd.cad.drw.textWidth('Ж', 5), gbd.cad.drw.textWidth('W', 5));
        end

        % ---- the symbols of the characteristics
        function testEveryCharacteristicHasASymbol(tc)
            R = gbd.calc.gdt.rules();
            tc.assertEqual(height(R), 14);
            seen = cell(1, 0);
            for k = 1:height(R)
                name = char(R.characteristic(k));
                p = gbd.cad.drw.symbol(name, 0, 0, 14);
                tc.verifyNotEmpty(p, name);
                tc.verifyTrue(all(ismember({p.type}, {'line', 'arc', 'circle'})), name);
                tc.verifyEqual(unique({p.layer}), {'gdt'}, name);
                tc.verifyEqual(p, gbd.cad.drw.symbol(R.symbol(k), 0, 0, 14), name);     % by its character
                seen{end + 1} = jsonencode(p); %#ok<AGROW>
            end
            tc.verifyNumElements(unique(seen), 14);
            tc.verifyError(@() gbd.cad.drw.symbol('roundness', 0, 0, 5), 'gbd:drw:symbol');
        end

        function testSymbolsStayInTheirBox(tc)
            R = gbd.calc.gdt.rules();
            for k = 1:height(R)
                name = char(R.characteristic(k));
                p = gbd.cad.drw.symbol(name, 20, -7, 4.9);
                b = gbd.cad.drw.bounds(p) + p(1).lw / 2 * [-1 -1 1 1];          % with the lines
                tc.verifyGreaterThanOrEqual(b(1:2), [20 -7] - 1e-9, name);
                tc.verifyLessThanOrEqual(b(3:4), [20 -7] + 4.9 + 1e-9, name);
                tc.verifyGreaterThan(max(b(3:4) - b(1:2)), 0.9 * 4.9, name);    % and fill it
                tc.verifyEqual(mean(b([1 3])), 20 + 4.9 / 2, 'AbsTol', 0.05 * 4.9, name);
            end
        end

        function testCylindricityLinesTouchTheCircle(tc)
            p = gbd.cad.drw.symbol('cylindricity', 0, 0, 14);
            c = p(strcmp({p.type}, 'circle'));
            for e = p(strcmp({p.type}, 'line'))
                v = diff(e.p);
                n = [-v(2), v(1)] / hypot(v(1), v(2));
                tc.verifyEqual(abs((c.p - e.p(1, :)) * n.'), c.r, 'AbsTol', 1e-12);
            end
        end

        % ---- the tolerance frame
        function testFrameWithDatumsHasOneCellPerDatum(tc)
            [p, w] = gbd.cad.drw.frame({'position', 'Ø0,02 Ⓜ', 'A', 'B', 'C'}, 10, 20, 3.5);
            x = uprights(p, 7);
            tc.verifyNumElements(x, 6);
            tc.verifyEqual([x(1), x(end)], [10, 10 + w], 'AbsTol', 1e-9);
            tc.verifyEqual(x(2) - x(1), 7, 'AbsTol', 1e-9);                     % the first one is square
            tc.verifyEqual(gbd.cad.drw.bounds(p), [10 20 10 + w 27], 'AbsTol', 1e-9);
            tc.verifyEqual({p(strcmp({p.type}, 'text')).text}, {'0,02', 'M', 'A', 'B', 'C'});
            tc.verifyEqual(unique({p.layer}), {'gdt'});
            % a form tolerance has two compartments, a common datum one of its own
            tc.verifyNumElements(uprights(gbd.cad.drw.frame({'flatness', '0,01'}, 0, 0, 3.5), 7), 3);
            tc.verifyNumElements(uprights(gbd.cad.drw.frame({'total_runout', '0,01', 'A-B'}, 0, 0, 3.5), 7), 4);
        end

        function testPatternOfZonesStandsApartFromTheValue(tc)
            [p, w] = gbd.cad.drw.frame({'position', 'Ø0,008 CZ', 'A', 'B'}, 0, 0, 3.5);
            [q, plain] = gbd.cad.drw.frame({'position', 'Ø0,008', 'A', 'B'}, 0, 0, 3.5);
            t = p(strcmp({p.type}, 'text'));
            tc.verifyEqual({t.text}, {'0,008', 'CZ', 'A', 'B'});
            tc.verifyEqual({q(strcmp({q.type}, 'text')).text}, {'0,008', 'A', 'B'});
            value = gbd.cad.drw.bounds(t(1));
            zones = gbd.cad.drw.bounds(t(2));
            tc.verifyGreaterThan(zones(1) - value(3), 0.3 * 3.5);
            tc.verifyEqual(w - plain, zones(3) - value(3), 'AbsTol', 1e-9);
        end

        function testFrameCellsFitTheirTexts(tc)
            for h = [2.5 3.5 5]
                p = gbd.cad.drw.frame({'position', 'Ø0,0055 Ⓛ', 'A-B', 'C'}, 3, 4, h);
                x = uprights(p, 2 * h);
                for e = p(~strcmp({p.type}, 'line'))
                    b = gbd.cad.drw.bounds(e);
                    k = find(x <= b(1), 1, 'last');
                    tc.verifyLessThanOrEqual(b(3), x(k + 1));                   % in one compartment
                    if strcmp(e.type, 'text') && ~strcmp(e.text, 'L')
                        space = max(2 * h / 10, 0.7);                           % clear of the lines
                        tc.verifyGreaterThanOrEqual(x(k + 1) - x(k), ...
                            gbd.cad.drw.textWidth(e.text, h) + 2 * space, e.text);
                        tc.verifyGreaterThanOrEqual(b(1) - x(k), space + h / 20 - 1e-9, e.text);
                    end
                    tc.verifyGreaterThanOrEqual(b(2), 4);
                    tc.verifyLessThanOrEqual(b(4), 4 + 2 * h);
                end
            end
        end

        function testModifierIsACircledLetter(tc)
            for m = {{'Ⓜ', 'M'}, {'Ⓛ', 'L'}}
                p = gbd.cad.drw.frame({'position', ['Ø0,02 ' m{1}{1}], 'A'}, 0, 0, 3.5);
                texts = p(strcmp({p.type}, 'text'));
                tc.verifyFalse(any(contains({texts.text}, {'Ⓜ', 'Ⓛ', 'Ø'})));
                letter = texts(strcmp({texts.text}, m{1}{2}));
                tc.assertNumElements(letter, 1);
                tc.verifyEqual(letter.anchor, 'cm');
                rings = p(strcmp({p.type}, 'circle'));
                ring = rings(arrayfun(@(c) isequal(c.p, letter.p), rings));
                tc.assertNumElements(ring, 1);
                % the letter lies inside its circle
                half = [gbd.cad.drw.textWidth(letter.text, letter.h), letter.h] / 2;
                tc.verifyLessThan(hypot(half(1), half(2)), ring.r - ring.lw / 2);
            end
        end

        function testFrameOfTheCalculator(tc)
            % the compartments of the geometric tolerance calculator go in as they are
            C = gbd.calc.gdt.frame('position', 0.02, 'dia', 'mmc', {'A', 'B', 'C'}, true);
            for k = 1:2
                p = gbd.cad.drw.frame(C.cells{k}, 0, 0, 3.5);
                values = {'0,02', '0.02'};
                tc.verifyEqual({p(strcmp({p.type}, 'text')).text}, {values{k}, 'M', 'A', 'B', 'C'});
                tc.verifyEqual(p, gbd.cad.drw.frame({'position', ['Ø' values{k} 'Ⓜ'], 'A', 'B', 'C'}, 0, 0, 3.5));
            end
        end

        % ---- datum, surface texture, item number
        function testDatumSymbolStandsOnTheFeature(tc)
            for dir = [0 90 180 270 45]
                p = gbd.cad.drw.datumSymbol('B', 30, 40, 3.5, dir);
                what = sprintf('direction %g', dir);
                way = [cosd(dir); sind(dir)];
                points = vertcat(p(strcmp({p.type}, 'line')).p) - [30 40];
                tc.verifyGreaterThanOrEqual(min(points * way), -1e-9, what);    % nothing behind it
                tc.verifyEqual(p(1).p, [30 40] + 0.4 * 3.5 * [-1; 1] * [-way(2), way(1)], 'AbsTol', 1e-9, what);
                letter = p(strcmp({p.type}, 'text'));
                tc.assertNumElements(letter, 1);
                tc.verifyEqual({letter.text, letter.anchor}, {'B', 'cm'});
                tc.verifyEqual((letter.p - [30 40]) * [way(2); -way(1)], 0, 'AbsTol', 1e-9, what);
                % the square is upright about the letter and the line ends on it
                b = gbd.cad.drw.bounds(p(end - 4:end - 1));
                tc.verifyEqual(b, letter.p([1 2 1 2]) + 3.5 * [-1 -1 1 1], 'AbsTol', 1e-9, what);
                stem = p(end - 5).p(2, :) - letter.p;
                tc.verifyEqual(max(abs(stem)), 3.5, 'AbsTol', 1e-9, what);
                tc.verifyFalse(any(strcmp({p.layer}, 'gdt')), what);
            end
        end

        function testSurfaceSymbol(tc)
            texts = struct('tr', 'Ra 0,8', 'en', 'Ra 0.8');
            for lang = {'tr', 'en'}
                [p, w] = gbd.cad.drw.surfaceSymbol(0.8, 50, 60, 3.5, lang{1});
                t = p(strcmp({p.type}, 'text'));
                tc.verifyEqual({t.text}, {texts.(lang{1})});
                lines = p(strcmp({p.type}, 'line'));
                ends = vertcat(lines.p);
                tc.verifyEqual(min(ends(:, 2)), 60);                            % it stands on its tip
                tc.verifyTrue(ismember([50 60], ends, 'rows'));
                slant = [diff(lines(1).p); diff(lines(2).p)];
                tc.verifyEqual(atan2d(abs(slant(:, 2)), abs(slant(:, 1))), [60; 60], 'AbsTol', 1e-9);
                b = gbd.cad.drw.bounds(p);
                tc.verifyEqual(b(3) - b(1), w, 'AbsTol', 1e-9);
                tb = gbd.cad.drw.bounds(t);                                     % under the upper line
                tc.verifyLessThan(tb(4), lines(3).p(1, 2));
                tc.verifyGreaterThan(tb(1), lines(3).p(1, 1));
                tc.verifyLessThan(tb(3), lines(3).p(2, 1));
                tc.verifyFalse(any(strcmp({p.layer}, 'gdt')));
            end
        end

        function testBalloonNumberCentred(tc)
            p = gbd.cad.drw.balloon(12, [100 80], [60 50], 3.5);
            ring = p(1);
            t = p(strcmp({p.type}, 'text'));
            tc.verifyEqual({t.text, t.anchor, t.p}, {'12', 'cm', ring.p});
            tc.verifyEqual({ring.type, ring.p, ring.r}, {'circle', [100 80], 5.25});
            % the line runs from the circle towards its centre and ends in the dot
            stem = p(strcmp({p.type}, 'line')).p;
            tc.verifyEqual(hypot(stem(1, 1) - 100, stem(1, 2) - 80), ring.r, 'AbsTol', 1e-9);
            tc.verifyEqual(stem(1, :), [100 80] - ring.r * [0.8 0.6], 'AbsTol', 1e-9);
            tc.verifyEqual(stem(2, :), [60 50]);
            dot = p(end);
            tc.verifyEqual({dot.type, dot.p, dot.lw}, {'circle', [60 50], 2 * dot.r});  % filled by its line
            % three digits fit, another diameter, a target inside the circle
            half = [gbd.cad.drw.textWidth('888', 3.5), 3.5] / 2;
            tc.verifyLessThan(hypot(half(1), half(2)), ring.r);
            other = gbd.cad.drw.balloon('7', [0 0], [30 0], 3.5, 12);
            tc.verifyEqual(other(1).r, 6);
            tc.verifyNumElements(gbd.cad.drw.balloon(7, [0 0], [2 1], 3.5), 2);
        end

        % ---- the title block
        function testProjectionSymbolIsFirstAngle(tc)
            % the narrow end on the left, the circles on the right beside the wide end
            [p, w] = gbd.cad.drw.projectionSymbol(5, 6, 10);
            b = gbd.cad.drw.bounds(p);
            tc.verifyEqual(b, [5 6 5 + w 16], 'AbsTol', 1e-9);
            rings = p(strcmp({p.type}, 'circle'));
            tc.assertNumElements(rings, 2);
            tc.verifyEqual(rings(1).p, rings(2).p);
            cone = vertcat(p(1:4).p);
            tc.verifyGreaterThan(rings(1).p(1) - max([rings.r]), max(cone(:, 1)));
            left = cone(cone(:, 1) == min(cone(:, 1)), 2);
            right = cone(cone(:, 1) == max(cone(:, 1)), 2);
            tc.verifyEqual(max(left) - min(left), 2 * min([rings.r]), 'AbsTol', 1e-9);
            tc.verifyEqual(max(right) - min(right), 2 * max([rings.r]), 'AbsTol', 1e-9);
        end

        function testTitleBlockHasEveryField(tc)
            notes = struct('ISO', struct('tr', 'GD&T: ISO 1101 sembolleri', 'en', 'GD&T: ISO 1101 symbols'), ...
                'ASME', struct('tr', 'GD&T: ASME Y14.5 sembolleri', 'en', 'GD&T: ASME Y14.5 symbols'));
            last = struct('tr', 'ön tasarım çıktısıdır, üretim onayı değildir', ...
                'en', 'preliminary design output, not a production release');
            mass = struct('tr', '12,35 kg', 'en', '12.35 kg');
            for lang = {'tr', 'en'}
                for standard = {'ISO', 'ASME'}
                    T = sampleTitle(lang{1});
                    T.standard = standard{1};
                    p = gbd.cad.drw.titleBlock([200 10 380 66], T, lang{1});
                    texts = {p(strcmp({p.type}, 'text')).text};
                    values = {T.partNo, T.name, T.material, mass.(lang{1}), T.scale, T.sheet, T.revision, ...
                        T.date, T.rules, notes.(standard{1}).(lang{1}), last.(lang{1})};
                    tc.verifyTrue(all(ismember(values, texts)), strjoin(setdiff(values, texts), ', '));
                    for key = {'part_no', 'name', 'material', 'mass', 'scale', 'sheet', 'revision', 'date', ...
                            'rules', 'projection', 'drawn', 'checked', 'approved'}
                        tc.verifyTrue(ismember(gbd.ui.str(['drwtitle_' key{1}], lang{1}), texts), key{1});
                    end
                    tc.verifyNumElements(texts, numel(values) + 13);
                    tc.verifyEqual(nnz(strcmp({p.type}, 'circle')), 2);         % the first angle sign
                    tc.verifyEqual(unique({p.layer}), {'title'});
                end
            end
            T = sampleTitle('tr');
            [T.mass, T.material] = deal(NaN, '');
            texts = gbd.cad.drw.titleBlock([200 10 380 66], T, 'tr');
            tc.verifyEqual(nnz(strcmp({texts.text}, '–')), 2);
            T.standard = 'DIN';
            tc.verifyError(@() gbd.cad.drw.titleBlock([200 10 380 66], T, 'tr'), 'gbd:drw:title');
            T.standard = 'ISO';
            tc.verifyError(@() gbd.cad.drw.titleBlock([200 10 200 52], T, 'tr'), 'gbd:drw:title');
        end

        function testTitleBlockSizeFromSheetRules(tc)
            % the box of sheet.csv takes the texts at the heights of the same file
            R = gbd.cad.drw.rules();
            mm = R.mm;
            box = [0 0 mm.title_width mm.title_height];
            p = gbd.cad.drw.titleBlock(box, sampleTitle('tr'), 'tr');
            tc.verifyEqual(gbd.cad.drw.bounds(p), box, 'AbsTol', 1e-9);
            texts = p(strcmp({p.type}, 'text'));
            tall = @(s) texts(strcmp({texts.text}, s)).h;
            tc.verifyEqual([tall('Çark'), tall('T700-RGB-01-002')], mm.text_title * [1 1]);
            tc.verifyEqual([tall('Sementasyon çeliği'), tall('12,35 kg'), tall('2026-12-22')], mm.text_dim * [1 1 1]);
            tc.verifyEqual([tall('Malzeme'), tall('Çizim kuralları'), ...
                tall(gbd.ui.str('drwtitle_disclaimer', 'tr'))], mm.text_table * [1 1 1]);
            for lang = {'tr', 'en'}                 % no label is written lower to fit its field
                q = gbd.cad.drw.titleBlock(box, sampleTitle(lang{1}), lang{1});
                q = q(strcmp({q.type}, 'text'));
                tc.verifyGreaterThanOrEqual([q.h], mm.text_table - 1e-9, strjoin({q([q.h] < mm.text_table).text}, ' | '));
            end
            lines = p(strcmp({p.type}, 'line'));                                % the outline first
            tc.verifyEqual([lines(1).lw, lines(5).lw], [mm.line_thick, mm.line_thin]);
        end

        function testTitleBlockTextsStayInTheirFields(tc)
            % usual and long texts, a usual and a small box: no text leaves its field or
            % meets another one
            for rect = {[200 10 380 66], [0 0 150 37]}
                for lang = {'tr', 'en'}
                    usual = sampleTitle(lang{1});
                    long = usual;
                    long.name = 'Pervane mili dört noktalı bilyalı rulmanı (QJ) (2. kademe) (temsili)';
                    long.partNo = 'TURBOPROP REDÜKTÖRÜ DENEME PROJESİ 2026-02-017';
                    long.material = 'Nitrürlenmiş çelik, vakumda ergitilmiş';
                    long.scale = '1:20';
                    for T = [usual, long]
                        p = gbd.cad.drw.titleBlock(rect{1}, T, lang{1});
                        tc.verifyEqual(gbd.cad.drw.bounds(p), rect{1}, 'AbsTol', 1e-9);
                        texts = p(strcmp({p.type}, 'text'));
                        B = cell2mat(arrayfun(@(e) gbd.cad.drw.bounds(e), texts.', 'UniformOutput', false));
                        for k = 1:size(B, 1)
                            others = B([1:k - 1, k + 1:end], :);
                            meets = others(:, 1) < B(k, 3) & others(:, 3) > B(k, 1) ...
                                & others(:, 2) < B(k, 4) & others(:, 4) > B(k, 2);
                            tc.verifyFalse(any(meets), texts(k).text);
                            for e = p(strcmp({p.type}, 'line'))
                                box = [min(e.p, [], 1), max(e.p, [], 1)];
                                hit = box(1) < B(k, 3) && box(3) > B(k, 1) && box(2) < B(k, 4) && box(4) > B(k, 2);
                                tc.verifyFalse(hit, texts(k).text);
                            end
                        end
                    end
                end
            end
        end
    end
end

function x = uprights(p, tall)
% The x of the upright lines of the height tall, from left to right.
x = [];
for e = p(strcmp({p.type}, 'line'))
    if e.p(1, 1) == e.p(2, 1) && abs(abs(diff(e.p(:, 2))) - tall) < 1e-9
        x(end + 1) = e.p(1, 1); %#ok<AGROW>
    end
end
x = sort(x);
end

function T = sampleTitle(lang)
% A title block filled in, its texts in lang.
T = struct('partNo', 'T700-RGB-01-002', 'name', 'Çark', 'material', 'Sementasyon çeliği', 'mass', 12.3456, ...
    'scale', '1:2', 'sheet', '1/1', 'revision', 'A', 'date', '2026-12-22', 'rules', '1.0', 'standard', 'ISO');
if strcmp(lang, 'en')
    [T.name, T.material] = deal('Gear', 'Case-carburized steel');
end
end
