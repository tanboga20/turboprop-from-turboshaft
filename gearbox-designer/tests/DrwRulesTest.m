classdef DrwRulesTest < matlab.unittest.TestCase
    %DRWRULESTEST The rule files of the drawings (data/drawing) and their reader
    %   (gbd.cad.drw.rules): sources, ids and versions, the tolerance classes, the frames
    %   against the frame rules, the sheet constants, and the errors of a broken file.
    %
    %   Independent values: the deviations of the seat classes from NSK, CAT. No. E9010c,
    %   Appendix Tables 1 and 2; the run-out of the teeth from the worked example of
    %   https://www.appliedmechcalc.com/iso-1328-calculator.html and from
    %   a table calculated separately for the gears of the T700 example.

    properties (Constant)
        RULED = {'fits', 'gdt', 'surface'}
        LANGS = {'tr', 'en'}
        LABELS = struct('tr', {{'uygulamanın varsayımı: '}}, 'en', {{'app assumption: '}})
        % surfaces that are holes; a seat is one in a carrier and a shaft on a shaft, a raceway
        % one in a planet and a shaft on a pin
        HOLES = ["bearing_seat_housing", "ring_gap", "gear_bore", "pin_bore", "ring_seat", "liner_bore", "bolt_hole", "dowel_hole"]
        SHAFTS = ["bearing_seat_shaft", "pin_seat", "outer_seat", "liner_outer"]
    end

    methods (Test)

        % ---- the files of the app
        function testEveryRuleHasASource(tc)
            % a document with its place, read on a date, or a label with its reason
            R = gbd.cad.drw.rules();
            for f = [tc.RULED, {'sheet', 'frame'}]
                T = R.(f{1});
                tc.verifyTrue(all(hasOpenSource(T.source_en, T.source_url, T.read_date)), f{1});
                open = fillmissing(string(T.source_url), 'constant', "") == "";
                tc.verifyTrue(all(startsWith(T.source_en(open), tc.LABELS.en)), f{1});
                for k = 1:height(T)
                    what = sprintf('%s row %d', f{1}, k);
                    for lang = tc.LANGS
                        s = char(T.(['source_' lang{1}])(k));
                        tc.verifyGreaterThan(numel(s), 25, what);
                        tc.verifyFalse(contains(s, {'önceki', 'earlier'}, 'IgnoreCase', true), ...
                            [what ': what holds, not its history']);
                        labels = tc.LABELS.(lang{1});
                        label = labels(cellfun(@(l) startsWith(s, l), labels));
                        if isempty(label)
                            % the publisher and the place: a table, page, chapter, title or the
                            % formula of an annex, (E.1)
                            tc.verifyNotEmpty(regexp(s, ...
                                '^(SKF|JTEKT|NSK|NTN|KHK|Schaeffler|Technische|Zeiss|GD&T Basics|ISO \d|DIN \d|ASME Y14)', 'once'), what);
                            tc.verifyNotEmpty(regexp(s, '(Tabl[oe]|s\. \d|p\. \d|“|Hints|\d\.\d\.\d|\([A-Z]\.\d+\)|\(\d+\.\d+\))', 'once'), what);
                        else
                            tc.verifyGreaterThan(numel(s), numel(label{1}) + 20, [what ': the reason']);
                        end
                    end
                    % a row is labelled in both languages or in none
                    tc.verifyEqual(startsWith(T.source_tr(k), tc.LABELS.tr), ...
                        startsWith(T.source_en(k), tc.LABELS.en), what);
                end
            end
        end

        function testRuleIdsUniqueAndVersioned(tc)
            % one id names one rule in all three files
            R = gbd.cad.drw.rules();
            ids = [R.fits.id; R.gdt.id; R.surface.id];
            tc.verifyNumElements(unique(ids), numel(ids));
            for f = tc.RULED
                known = R.versions.version(R.versions.file == f{1});
                tc.verifyTrue(all(ismember(R.(f{1}).version, known)), f{1});
            end
            tc.verifyEqual(sort(unique(R.versions.file))', ["fits", "frame_rules", "gdt", "general", "sheet", "surface"]);
            tc.verifyEqual(R.version, char(R.versions.version(end)));
            tc.verifyTrue(issorted(datetime(R.versions.date)));
        end

        function testFitClassesParse(tc)
            % a hole has a class of a hole, a shaft that of a shaft, and ISO 286 computes it
            % at both ends of its diameter range
            R = gbd.cad.drw.rules();
            F = R.fits;
            % the class of a journal in a plain bearing follows from its size (filmClass)
            film = startsWith(F.class, "film_");
            tc.verifyEqual([F.bearing(film), F.surface_type(film), F.class(film)], ["plain", "raceway", "film_H6"]);
            F = F(~film, :);
            for k = 1:height(F)
                what = char(F.id(k));
                c = gbd.std.iso286.parseClass(F.class(k));
                hole = ismember(F.surface_type(k), tc.HOLES) || ...
                    F.surface_type(k) == "seat" && F.part_kind(k) == "carrier" || ...
                    F.surface_type(k) == "raceway" && F.part_kind(k) == "gear";
                tc.verifyTrue(hole || ismember(F.surface_type(k), ["seat", "raceway", tc.SHAFTS]), what);
                tc.verifyEqual(c.isHole, hole, what);
                for D = [max(F.d_over(k) + 0.01, 3), min(F.d_upto(k), 500)]
                    [upper, lower] = gbd.std.iso286.limits(D, char(F.class(k)));
                    tc.verifyGreaterThan(upper, lower, what);
                end
            end
        end

        function testSeatClassesOfTheBearingTable(tc)
            % the class proposed for a seat is the one the ISO fits page suggests, but for the
            % outer ring of a roller bearing under a heavy load: NSK, Table 2, wants more than K
            % there, the general row of the page (H7) a ring that moves
            F = gbd.cad.drw.rules().fits;
            F = F(F.role == "proposal", :);
            PC = struct('light', 0.03, 'normal', 0.08, 'heavy', 0.2);
            seat = {'bearing_seat_shaft', 'rotating_inner', 'bore', 'rotating'
                'bearing_seat_housing', 'stationary_outer', 'outside', 'stationary'};
            for s = 1:2
                for type = {'ball', 'roller'}
                    for level = fieldnames(PC)'
                        for D = [12 18 18.5 45 50 80 120 180 259]
                            row = F(F.surface_type == seat{s, 1} & F.condition == seat{s, 2} & ...
                                F.bearing == type{1} & ismember(F.load, ["", level{1}]) & F.d_over < D & D <= F.d_upto, :);
                            row = row(1:min(1, end), :);
                            S = gbd.calc.fits.seat(seat{s, 3}, D, seat{s, 4}, type{1}, PC.(level{1}));
                            what = sprintf('%s %s %s %g', seat{s, 1}, type{1}, level{1}, D);
                            if s == 2 && strcmp([type{1} level{1}], 'rollerheavy')
                                tc.verifyEqual([row.class, S.class], ["M6", "H7"], what);
                            elseif height(row) == 1
                                tc.verifyEqual(char(row.class), S.class, what);
                            else
                                tc.verifyFalse(S.exact && ~isempty(S.class), what);
                            end
                        end
                    end
                end
            end
        end

        function testNamedSeatClasses(tc)
            % the classes of a bearing seat, where each is used, and their deviations [µm] at
            % 45 mm (shafts) and 100 mm (housings): NSK, Appendix Tables 1 and 2
            F = gbd.cad.drw.rules().fits;
            values = {'j5', 6, -5; 'js5', 5.5, -5.5; 'k5', 13, 2; 'm5', 20, 9; ...
                'J6', 16, -6; 'J7', 22, -13; 'JS6', 11, -11; 'K6', 4, -18; 'M6', -6, -28; ...
                'M7', 0, -35; 'N6', -16, -38};
            for k = 1:size(values, 1)
                [cls, upper, lower] = values{k, :};
                D = 45 + 55 * gbd.std.iso286.parseClass(cls).isHole;
                [u, l] = gbd.std.iso286.limits(D, cls);
                tc.verifyEqual([u l], [upper lower], cls);
                row = F(F.class == cls & startsWith(F.surface_type, "bearing_seat"), :);
                tc.verifyNotEmpty(row, cls);
                tc.verifyTrue(all(strlength(row.explain_tr) > 60 & strlength(row.explain_en) > 60), cls);
            end
        end

        function testFrameRulesCoverEveryCharacteristic(tc)
            R = gbd.cad.drw.rules();
            used = unique(R.gdt.characteristic(R.gdt.characteristic ~= ""));
            tc.verifyTrue(all(ismember(used, R.frame.characteristic)));
            tc.verifyTrue(all(ismember(["cylindricity", "flatness", "position", "coaxiality", ...
                "circular_runout", "total_runout"], used)));
            tc.verifyEqual(R.frame.characteristic, gbd.calc.gdt.rules().characteristic);
        end

        function testFormToleranceRulesHaveNoDatums(tc)
            R = gbd.cad.drw.rules();
            form = R.frame.characteristic(R.frame.datum == "forbidden");
            rows = R.gdt(ismember(R.gdt.characteristic, form), :);
            tc.verifyGreaterThan(height(rows), 3);
            tc.verifyTrue(all(rows.datums == ""));
        end

        function testDatumsOfEveryFrameAreDefined(tc)
            % each letter a frame names is a datum of the same kind of part
            G = gbd.cad.drw.rules().gdt;
            for k = find(G.datums ~= "")'
                own = G.value_arg(G.value_rule == "datum" & G.part_kind == G.part_kind(k));
                tc.verifyTrue(all(ismember(split(G.datums(k), '|'), own)), G.id(k));
            end
            for kind = unique(G.part_kind(G.value_rule == "datum"))'
                rows = G(G.value_rule == "datum" & G.part_kind == kind, :);
                [~, first] = unique(rows.surface_type + rows.pick);
                tc.verifyNumElements(first, height(rows), kind);
            end
        end

        function testPositionMayStandWithoutADatum(tc)
            % as the place of several features to each other; the frames of the app are of one
            % feature, so each of its position rows has datums
            R = gbd.cad.drw.rules();
            tc.verifyEqual(R.frame.datum(R.frame.characteristic == "position"), "optional");
            tc.verifyTrue(all(R.gdt.datums(R.gdt.characteristic == "position") ~= ""));
            C = gbd.calc.gdt.frame('position', 0.01, 'dia', 'none', {}, true, R.frame);
            tc.verifyEqual({C.errors.code}, {'gdt_datum_needed'});
            % a tolerance of zero needs M or L on a feature of size
            for c = {'none', true, 1; 'mmc', true, 0; 'mmc', false, 1}.'
                C = gbd.calc.gdt.frame('perpendicularity', 0, 'width', c{1}, {'A'}, c{2}, R.frame);
                tc.verifyEqual(double(~isempty(C.errors)), c{3}, c{1});
            end
        end

        function testCoaxialityAllowedForBoresAndSeats(tc)
            % ISO 1101: a bore or a seat takes a coaxiality with a datum, with or without M
            R = gbd.cad.drw.rules();
            row = R.frame(R.frame.characteristic == "coaxiality", :);
            tc.verifyEqual([row.datum, row.size_modifier, row.zone, row.standard], ["required", "allowed", "dia", "ISO"]);
            for modifier = {'none', 'mmc'}
                C = gbd.calc.gdt.frame('coaxiality', 0.015, 'dia', modifier{1}, {'A'}, true);
                tc.verifyEmpty(C.errors);
            end
            seat = R.gdt(R.gdt.characteristic == "coaxiality", :);
            tc.verifyEqual([seat.surface_type, seat.pick, seat.datums], ...
                ["bearing_seat_housing", "on_axis", "A|B"; "ring_seat", "all", "A|B"; ...
                "bearing_seat_housing", "all", "A"; "ring_gap", "all", "A"]);
        end

        function testHowEachCharacteristicIsMeasured(tc)
            F = gbd.cad.drw.rules().frame;
            tc.verifyTrue(all(strlength(F.measure_tr) > 80 & strlength(F.measure_en) > 80));
            tc.verifyNumElements(unique([F.measure_tr; F.measure_en]), 2 * height(F));
        end

        function testEveryProposedSeatHasOneRoughness(tc)
            R = gbd.cad.drw.rules();
            F = R.fits(R.fits.role == "proposal" & startsWith(R.fits.surface_type, "bearing_seat"), :);
            for k = 1:height(F)
                D = min(F.d_upto(k), 500);
                grade = "IT" + gbd.std.iso286.parseClass(F.class(k)).grade;
                S = R.surface(R.surface.surface_type == F.surface_type(k) & R.surface.grade == grade & ...
                    R.surface.d_over < D & D <= R.surface.d_upto, :);
                tc.verifyEqual(height(S), 1, F.id(k));
            end
        end

        function testSheetConstantsLabelled(tc)
            % every constant is an assumption of the app with its reason; the standards the
            % sheet leans on are named
            R = gbd.cad.drw.rules();
            T = R.sheet;
            tc.verifyTrue(all(startsWith(T.source_tr, 'uygulamanın varsayımı: ')));
            tc.verifyTrue(all(startsWith(T.source_en, 'app assumption: ')));
            for name = ["ISO 7200", "ISO 5457", "ISO 5455", "ISO 128"]
                tc.verifyTrue(any(contains(T.source_tr, name)) && any(contains(T.source_en, name)), name);
            end
            tc.verifyEqual(R.scales, [5 2 1 0.5 0.2 0.1 0.05]);
            % the title block fits the frame of an upright A4 sheet, its rows make its height
            tc.verifyEqual(R.mm.title_width, 210 - R.mm.margin_left - R.mm.margin_other);
            tc.verifyEqual(rem(R.mm.title_height, R.mm.title_row), 0);
            tc.verifyGreaterThan(R.mm.view_gap, R.mm.dim_first + R.mm.dim_next);
            tc.verifyGreaterThan(R.mm.balloon_d, hypot(3 * 0.7 * R.mm.text_dim, R.mm.text_dim));
        end

        function testOneFrameStandardWithItsNote(tc)
            R = gbd.cad.drw.rules();
            tc.verifyEqual(R.standard, 'ISO');
            tc.verifyTrue(all(R.frame.standard == "ISO"));
            tc.verifyTrue(all(startsWith(R.frame.source_tr, 'ISO 1101') & startsWith(R.frame.source_en, 'ISO 1101')));
        end

        function testNoItTableInTheRuleFiles(tc)
            % the tolerance widths come from gbd.std.iso286 alone
            list = dir(fullfile(root(), 'data', 'drawing', '*.csv'));
            tc.verifyEqual(sort({list.name}), {'fits.csv', 'frame_rules.csv', 'gdt.csv', 'general.csv', ...
                'rules_version.csv', 'sheet.csv', 'surface.csv'});
            for k = 1:numel(list)
                T = gbd.lib.readLibrary(fullfile(list(k).folder, list(k).name), {});
                hit = regexp(T.Properties.VariableNames, '^IT\d', 'once');
                tc.verifyTrue(all(cellfun(@isempty, hit)), list(k).name);
            end
        end

        function testTextsReadable(tc)
            % no id and no symbol in its source form in what the user reads
            R = gbd.cad.drw.rules();
            for f = {'fits', 'gdt', 'surface'; 'explain', 'explain', 'process'}
                for lang = tc.LANGS
                    t = R.(f{1}).([f{2} '_' lang{1}]);
                    for k = 1:numel(t)
                        tc.verifyEmpty(notationLeaks(t(k)), sprintf('%s row %d', f{1}, k));
                    end
                end
                t = R.(f{1});
                tc.verifyFalse(any(t.([f{2} '_tr']) == t.([f{2} '_en'])), f{1});
            end
        end

        % ---- the functions beside the files
        function testRuleKind(tc)
            p = gbd.cad.newPart('gear', 'gear');
            tc.verifyEqual(gbd.cad.drw.ruleKind(p), 'gear');
            p.surfaces = struct('id', {'teeth', 'journal_1'}, 'type', {'gear_teeth', 'bearing_seat_shaft'}, ...
                'd', {60, 45}, 'z0', {0, 40}, 'z1', {40, 60}, 'center', {[0 0], [0 0]});
            tc.verifyEqual(gbd.cad.drw.ruleKind(p), 'gear_shaft');
            p.kind = 'shaft';
            tc.verifyEqual(gbd.cad.drw.ruleKind(p), 'shaft');
        end

        function testGearRunout(tc)
            % the worked example, then gear 2, sun, planet and ring of the T700 example; its
            % pinion has 12 µm, as the study takes 0.9 of the rounded 13 µm, not of 12.68
            tc.verifyEqual(gbd.cad.drw.gearRunout(90, 3, 5), 0.018, 'AbsTol', 1e-12);
            for g = {227.760759690218, 4, 14; 90, 5, 17; 74, 5, 16; 238, 5, 20; 64.1871231854252, 4, 11}'
                tc.verifyEqual(gbd.cad.drw.gearRunout(g{1}, 2, g{2}), g{3} / 1000, 'AbsTol', 1e-12);
            end
            % the steps of the rounding: 0.1 µm below 5, 0.5 µm up to 10
            tc.verifyEqual(gbd.cad.drw.gearRunout(90, 3, 1), 0.0044, 'AbsTol', 1e-12);
            tc.verifyEqual(gbd.cad.drw.gearRunout(90, 3, 3), 0.009, 'AbsTol', 1e-12);
            for bad = {{0, 2, 5}, {90, -1, 5}, {90, 2, 0}, {90, 2, 4.5}, {NaN, 2, 5}}
                tc.verifyError(@() gbd.cad.drw.gearRunout(bad{1}{:}), 'gbd:drw:gearRunout');
            end
        end

        % ---- the reader, on small files
        function testSmallFiles(tc)
            R = gbd.cad.drw.rules(fixture());
            tc.verifyEqual({R.standard, R.version}, {'ASME', '1.1'});
            tc.verifyEqual(R.scales, [2 1 0.5]);
            tc.verifyEqual(R.mm.margin_left, 20);
            tc.verifyEqual([R.fits.d_over(1), R.fits.d_upto(1)], [18 50]);
            % the row of the bearing table: rollers under a turning inner ring up to 60 mm
            seats = R.fits(startsWith(R.fits.id, "shaft_roller_"), :);
            tc.verifyTrue(all(seats.role == "option" & seats.bearing == "roller" & seats.d_over < 60));
            tc.verifyLessThanOrEqual(seats.d_upto, 60);
            n = seats(seats.load == "normal", :);
            tc.verifyEqual([n.id, n.class], ["shaft_roller_normal_40", "k5"; "shaft_roller_normal_100", "m5"]);
            tc.verifyTrue(all(startsWith(seats.source_url, 'https://')));
            hub = R.fits(R.fits.id == "hub", :);
            tc.verifyEqual({hub.d_over, hub.d_upto, hub.bearing}, {0, Inf, ""});
            tc.verifyEqual(R.surface.Ra_um, [0.4; 0.2]);
            tc.verifyEqual(R.gdt.datums(R.gdt.id == "pos"), "A|B-C");
        end

        function testBrokenRuleFileNamesTheRow(tc)
            % file, text, its replacement, and the line and field of the message
            cases = {
                'fits', 'large seat;uygulamanın varsayımı: sınama satırı', 'large seat;', 'line 3, source_tr'
                'fits', 'shaft_large', 'shaft_small', 'line 3, id'
                'fits', 'centering;H7', 'centering;H77', 'line 5, class'
                'fits', '18;50;', '50;50;', 'line 2, d_upto'
                'fits', '18;50;', '18;elli;', 'line 2, d_upto'
                'fits', 'roller;;;60', 'roller;light;;60', 'line 4, class'
                'fits', ';gear;gear_bore', ';gear;gear_hole', 'line 5, surface_type'
                'fits', 'id;version;role', 'id;version;rolle', 'line 1: the column role'
                'gdt', 'cylindricity', 'cylindrisity', 'line 4, characteristic'
                'gdt', 'IT5/2;surface;;', 'IT5/2;surface;A;', 'line 4, datums'
                'gdt', 'A|B-C;mmc', ';mmc', 'line 5, datums'
                'gdt', 'A|B-C;mmc', 'A|I;mmc', 'line 5, datums'
                'gdt', 'grade;;A;;', 'grade;;A;mmc;', 'line 7, modifier'
                'gdt', 'A|B-C;mmc;', 'A|B-C;mmc;SZ', 'line 5, pattern'
                'gdt', 'circular_runout;width', 'circular_runout;dia', 'line 7, zone'
                'gdt', 'gear_runout;grade', 'gear_runout;cyl', 'line 7, value_arg'
                'gdt', 'IT5/2;surface', 'IT5/2;', 'line 4, value_at'
                'gdt', 'fixed;0.01', 'fixed;0', 'line 5, value_arg'
                'gdt', 'it_fraction;IT5/2', 'it_fraction;IT50', 'line 4, value_arg'
                'gdt', 'bearing_seat_shaft;ends', 'bearing_seat_shaft;both', 'line 3, pick'
                'surface', 'rolling;0.2', 'rolling;', 'line 3, Ra_um'
                'surface', ';IT5;', ';5;', 'line 2, grade'
                'frame_rules', 'allowed;ASME', 'allowed;ISO', 'line 3, standard'
                'frame_rules', '⌖;required', '⌖;maybe', 'line 3, datum'
                'sheet', 'scale_b;2', 'scale_b;x', 'line 4, value'
                'sheet', 'app assumption: test row;;', ';;', 'line 2, source_en'
                };
            for k = 1:size(cases, 1)
                [name, old, new, place] = cases{k, :};
                folder = broken(tc, name, old, new);
                try
                    gbd.cad.drw.rules(folder);
                    tc.verifyFail([place ': no error']);
                catch err
                    tc.verifyEqual(err.identifier, 'gbd:drw:rules', place);
                    tc.verifySubstring(err.message, [name '.csv, ' place]);
                end
            end
            folder = broken(tc, 'fits', 'hub', 'hub');
            delete(fullfile(folder, 'surface.csv'));
            tc.verifyError(@() gbd.cad.drw.rules(folder), 'gbd:drw:rules');
        end

        function testChangedFileIsReadAgain(tc)
            folder = broken(tc, 'sheet', 'margin_left;20', 'margin_left;20');
            tc.verifyEqual(gbd.cad.drw.rules(folder).mm.margin_left, 20);
            put(fullfile(folder, 'sheet.csv'), 'margin_left;20', 'margin_left;15.5');
            tc.verifyEqual(gbd.cad.drw.rules(folder).mm.margin_left, 15.5);
        end
    end
end

function r = root()
r = fileparts(fileparts(mfilename('fullpath')));
end

function f = fixture()
f = fullfile(root(), 'tests', 'fixtures', 'drawing', 'rules');
end

function folder = broken(tc, name, old, new)
% A copy of the small files with old replaced by new in one of them.
F = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
folder = F.Folder;
copyfile(fullfile(fixture(), '*.csv'), folder);
put(fullfile(folder, [name '.csv']), old, new);
end

function put(file, old, new)
% The first old in the file replaced by new.
s = fileread(file, 'Encoding', 'UTF-8');
k = strfind(s, old);
assert(~isempty(k), 'The text %s is not in %s.', old, file);
fid = fopen(file, 'w', 'n', 'UTF-8');
fwrite(fid, [s(1:k(1) - 1), new, s(k(1) + numel(old):end)], 'char');
fclose(fid);
end
