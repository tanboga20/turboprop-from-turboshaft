classdef CadGeometryTest < matlab.unittest.TestCase
    %CADGEOMETRYTEST The base of the part plans: the rules and materials with their sources,
    %   the radii and the tooth space of a gear, the area of a revolved profile, the empty
    %   part and the texts of the parts (gbd.cad, data/cad, data/strings/cad.csv).
    %
    %   Independent checks: the space against a numerical integral of its width, the radii
    %   against legacy gear_geometry and gbd.calc.gearpair.geometry, the shape of a space
    %   against the tooth of the mating gear, the volumes against closed forms.

    properties (Constant)
        % z, mn, beta, alpha_n, x, internal, da: spur, helical, shifted and small gears, a
        % ring, a ring with its own tip diameter and one whose tip is inside its base circle
        GEARS = {
            {31, 2, 15, 20, 0, false, []}
            {39, 2.25, 0, 20, 0, false, []}
            {17, 2, 0, 20, 0, false, []}
            {25, 3, 0, 25, 0.3, false, 81.5}
            {101, 2.25, 0, 20, 0, true, []}
            {101, 2.25, 0, 20, -0.2, true, 223.4}
            {30, 2, 0, 20, 0, true, []}
            }
    end

    methods (Test)

        % ---- the gear
        function testRadiiOfTheDesign(tc)
            % the pairs of the T700 study without shift, and shifted pairs
            L = gear_geometry(31, 112, 2, 15, 40, false, 20);
            g = gbd.cad.gearData(31, 2, 15, 20, 0, false);
            tc.verifyEqual([g.mt, g.alpha_t, 2 * g.r, 2 * g.rb, 2 * g.ra], ...
                [L.mt, L.alpha_t, L.d1, L.db1, L.da1], 'RelTol', 1e-12);
            L = gear_geometry(31, 101, 2.25, 0, 40, true, 20);
            g = gbd.cad.gearData(101, 2.25, 0, 20, 0, true);
            tc.verifyEqual([2 * g.r, 2 * g.rb, 2 * g.ra], [L.d2, L.db2, L.da2], 'RelTol', 1e-12);
            for internal = [false true]
                pair = struct('z1', 31, 'z2', 101, 'mn', 2.25, 'alpha_n', 20, 'beta', 0, 'b', 40, ...
                    'x1', 0.2, 'x2', 0.3, 'internal', internal, 'haP', 1, 'hfP', 1.25, ...
                    'rhofP', 0.38, 'aw', [], 'da1', [], 'da2', []);
                G = gbd.calc.gearpair.geometry(pair);
                g = gbd.cad.gearData(31, 2.25, 0, 20, 0.2, false);
                tc.verifyEqual(2 * [g.ra, g.rf], [G.da1, G.df1], 'RelTol', 1e-12);
                g = gbd.cad.gearData(101, 2.25, 0, 20, 0.3, internal);
                tc.verifyEqual(2 * [g.ra, g.rf], [G.da2, G.df2], 'RelTol', 1e-12);
            end
        end

        function testTipDiameterOfTheDesign(tc)
            % the last argument sets the tip circle alone; empty is the formula
            g = gbd.cad.gearData(101, 2.25, 0, 20, 0, true);
            tc.verifyEqual(gbd.cad.gearData(101, 2.25, 0, 20, 0, true, []), g);
            cut = gbd.cad.gearData(101, 2.25, 0, 20, 0, true, 223.4);
            tc.verifyEqual(cut.ra, 111.7);
            tc.verifyEqual(rmfield(cut, 'ra'), rmfield(g, 'ra'));
            tc.verifyLessThan(gbd.cad.toothSpace(cut, 101).area, gbd.cad.toothSpace(g, 101).area);
        end

        function testSpaceWidthAtPitchCircleIsHalfTransversePitch(tc)
            % x = 0: the arc of the space on the pitch circle is pi mt/2, read from the flank
            % through the involute at the pitch circle
            for a = {{31, 2, 15, false}, {101, 2.25, 0, true}}
                [z, mn, beta, internal] = a{1}{:};
                g = gbd.cad.gearData(z, mn, beta, 20, 0, internal);
                S = gbd.cad.toothSpace(g, z);
                s = 1 - 2 * internal;
                [phi, r] = cart2pol(S.flank(:, 2), S.flank(:, 1));
                half = phi - s * involute(acos(g.rb ./ r)) + s * involute(g.alpha_t);
                tc.verifyEqual(2 * g.r * half, repmat(pi * g.mt / 2, size(half)), 'RelTol', 1e-9);
            end
        end

        function testInvolutePointsLieOnTheInvolute(tc)
            for a = tc.GEARS'
                [g, z] = gearOf(a{1});
                S = gbd.cad.toothSpace(g, z, 12);
                tc.verifySize(S.flank, [13 2]);
                s = 1 - 2 * g.internal;
                [phi, r] = cart2pol(S.flank(:, 2), S.flank(:, 1));
                const = phi - s * involute(acos(min(g.rb ./ r, 1)));
                tc.verifyEqual(const, repmat(const(1), size(const)), 'AbsTol', 1e-12);
                tc.verifyEqual(r([1 end]).', [max(g.rf, g.rb), max(g.ra, g.rb)], 'RelTol', 1e-12);
            end
            n = gbd.cad.rule('involute_points');
            tc.verifySize(gbd.cad.toothSpace(g, z).flank, [n + 1, 2]);
        end

        function testRadialFlankBelowBaseCircle(tc)
            % z = 17: the base circle is outside the root circle; ring of 30 teeth: outside
            % its tip circle. The flank between them keeps its angle
            for a = {{17, false}, {30, true}}
                [z, internal] = a{1}{:};
                g = gbd.cad.gearData(z, 2, 0, 20, 0, internal);
                low = min(g.ra, g.rf);
                tc.assertGreaterThan(g.rb, low);
                S = gbd.cad.toothSpace(g, z);
                for xy = {S.space, S.tool}
                    [phi, r] = cart2pol(xy{1}(:, 2), xy{1}(:, 1));
                    tc.verifyEqual(phi(1), phi(2), 'AbsTol', 1e-12);
                    tc.verifyEqual(r(2), g.rb, 'RelTol', 1e-12);
                end
                [~, r] = cart2pol(S.space(1, 2), S.space(1, 1));
                tc.verifyEqual(r, low, 'RelTol', 1e-12);
                tc.verifyEqual({S.toolEdges.type}, {'line', 'spline', 'arc', 'spline', 'line', 'arc'});
            end
        end

        function testSpaceAreaAgainstAnIndependentIntegral(tc)
            for a = tc.GEARS'
                [g, z] = gearOf(a{1});
                S = gbd.cad.toothSpace(g, z);
                A = abs(integral(@(r) 2 * spaceHalf(r, a{1}) .* r, g.rf, g.ra, ...
                    'Waypoints', g.rb, 'RelTol', 1e-12, 'AbsTol', 1e-12));
                tc.verifyEqual(S.area, A, 'RelTol', 1e-8);
                tc.verifyEqual(polyarea(S.space(:, 1), S.space(:, 2)), S.area, 'RelTol', 1e-5);
            end
        end

        function testToothPlusSpaceFillsTheAnnulus(tc)
            for a = tc.GEARS'
                [g, z] = gearOf(a{1});
                tooth = abs(integral(@(r) 2 * (pi / z - spaceHalf(r, a{1})) .* r, g.rf, g.ra, ...
                    'Waypoints', g.rb, 'RelTol', 1e-12, 'AbsTol', 1e-12));
                tc.verifyEqual(z * (tooth + gbd.cad.toothSpace(g, z).area), ...
                    pi * abs(g.ra^2 - g.rf^2), 'RelTol', 1e-9);
            end
        end

        function testToolExtendsBeyondTheTip(tc)
            % the tool goes 0.6 modules past the tip circle, ends on the root circle, holds
            % the space and is a simple outline whose edges join up
            for a = tc.GEARS'
                [g, z] = gearOf(a{1});
                S = gbd.cad.toothSpace(g, z);
                r = hypot(S.tool(:, 1), S.tool(:, 2));
                if g.internal
                    tc.verifyEqual([min(r) max(r)], [g.ra - 0.6 * g.mn, g.rf], 'RelTol', 1e-12);
                else
                    tc.verifyEqual([min(r) max(r)], [g.rf, g.ra + 0.6 * g.mn], 'RelTol', 1e-12);
                end
                tool = polyshape(S.tool, 'Simplify', false);
                space = polyshape(S.space, 'Simplify', false);
                tc.verifyTrue(issimplified(tool) && issimplified(space));
                % 12 chords per flank against 200: a sliver of the space may stay outside
                tc.verifyLessThan(area(subtract(space, tool)), 2e-3 * S.area);
                tc.verifyGreaterThan(sum(S.tool(:, 1) .* circshift(S.tool(:, 2), -1) ...
                    - circshift(S.tool(:, 1), -1) .* S.tool(:, 2)), 0);          % anticlockwise
                E = S.toolEdges;
                tc.verifyEqual([E(1).i0, [E.i1]], [[E.i0], 1]);
                arcs = E(strcmp({E.type}, 'arc'));
                for e = arcs
                    tc.verifyEqual(r(e.i0), r(e.i1), 'RelTol', 1e-12);
                end
            end
        end

        function testSpaceTakesTheToothOfTheMate(tc)
            % without backlash and shift the tooth of the mating gear, centred in the space at
            % the nominal centre distance, touches both flanks and enters neither: a sun and
            % a planet, a planet and its ring
            m = 2.25;
            for a = {{39, false}, {101, true}}
                [z, internal] = a{1}{:};
                g = gbd.cad.gearData(z, m, 0, 20, 0, internal);
                S = gbd.cad.toothSpace(g, z, 2000);
                mate = gbd.cad.gearData(31, m, 0, 20, 0, false);
                M = gbd.cad.toothSpace(mate, 31, 2000);
                [phi, r] = cart2pol(M.flank(:, 2), M.flank(:, 1));
                s = 1 - 2 * internal;
                x = r .* sin(pi / 31 - phi);
                y = g.r + s * mate.r - s * r .* cos(pi / 31 - phi);
                [at, rho] = cart2pol(y, x);
                [phi, r] = cart2pol(S.flank(:, 2), S.flank(:, 1));
                in = rho >= min(r) & rho <= max(r);
                gap = rho(in) .* (interp1(r, phi, rho(in)) - at(in));
                tc.verifyGreaterThan(min(gap), -1e-6);
                tc.verifyLessThan(min(gap), 1e-5);
            end
        end

        function testFlanksThatMeetRefused(tc)
            % a large shift closes the space of the gear at its root
            g = gbd.cad.gearData(20, 2, 0, 25, 3, false);
            tc.verifyError(@() gbd.cad.toothSpace(g, 20), 'gbd:cad:toothSpace');
        end

        % ---- the profile
        function testRevolvedVolumeOfATubeWithChamfers(tc)
            % 50 x 30 x 100 tube, 1 x 45° on the outer edges; a chamfer cuts a triangle of
            % 1/2 mm² at the radius 25 - 1/3
            rz = [15 0; 24 0; 25 1; 25 99; 24 100; 15 100];
            V = pi / 4 * (50^2 - 30^2) * 100 - 2 * 2 * pi * (25 - 1 / 3) / 2;
            seg = pathOf(rz);
            [A, rc] = gbd.cad.profileArea(seg);
            tc.verifyEqual(2 * pi * rc * A, V, 'RelTol', 1e-9);
            back = pathOf(flipud(rz));                                       % the other way round
            [Ab, rb] = gbd.cad.profileArea(back);
            tc.verifyEqual([Ab, rb], [A, rc], 'RelTol', 1e-12);
        end

        function testFilletArcInProfile(tc)
            % a shaft of 25 mm radius with a shoulder of 30 mm radius: a fillet of 1 mm adds
            % the square between r = 25 and 26 less a quarter disc about its far corner
            plain = pathOf([0 0; 30 0; 30 10; 25 10; 25 40; 0 40]);
            seg = pathOf([0 0; 30 0; 30 10; 26 10; 25 11; 25 40; 0 40]);
            seg(4) = struct('type', 'arc', 'p', [26 10; 25 11], 'c', [26 11], 'ccw', false);
            [A0, r0] = gbd.cad.profileArea(plain);
            [A1, r1] = gbd.cad.profileArea(seg);
            % radii of the centroids: 25.5 and 26 - 4/(3 pi)
            dV = 2 * pi * (25.5 - pi / 4 * (26 - 4 / (3 * pi)));
            tc.verifyEqual(A1 - A0, 1 - pi / 4, 'AbsTol', 1e-9);
            tc.verifyEqual(2 * pi * (r1 * A1 - r0 * A0), dV, 'RelTol', 1e-9);
        end

        function testFullCircleAndOpenProfile(tc)
            % a torus: one arc whose ends coincide, either way round
            for ccw = [true false]
                seg = struct('type', 'arc', 'p', [23 0; 23 0], 'c', [20 0], 'ccw', ccw);
                [A, rc] = gbd.cad.profileArea(seg);
                tc.verifyEqual([A, rc], [9 * pi, 20], 'RelTol', 1e-12);
            end
            seg = pathOf([15 0; 25 0; 25 10; 15 10]);
            tc.verifyError(@() gbd.cad.profileArea(seg(1:3)), 'gbd:cad:profile');
            seg(1).type = 'arc';
            seg(1).c = [18 0];
            tc.verifyError(@() gbd.cad.profileArea(seg), 'gbd:cad:profile');
        end

        % ---- rules, materials, texts
        function testEveryRuleHasASource(tc)
            % the materials have theirs in the library (MaterialLibraryTest)
            for one = {gbd.cad.rule()}
                T = one{1};
                tc.verifyEqual(numel(unique(T.id)), height(T));
                for k = 1:height(T)
                    id = char(T.id(k));
                    assumed = startsWith(T.source_tr(k), 'uygulamanın varsayımı: ');
                    tc.verifyEqual(startsWith(T.source_en(k), 'app assumption: '), assumed, id);
                    % otherwise a document and its subject
                    subject = '^[^:]+, [^:]+: \S.{8,}';
                    if assumed
                        subject = '^[^:]+: \S.{8,}';
                    end
                    tc.verifyNotEmpty(regexp(T.source_tr(k), subject, 'once'), id);
                    tc.verifyNotEmpty(regexp(T.source_en(k), subject, 'once'), id);
                    given = filled(T.source_url(k));
                    tc.verifyTrue(given || assumed, id);
                    tc.verifyEqual(filled(T.read_date(k)), given, id);
                    if given
                        tc.verifyTrue(startsWith(T.source_url(k), 'https://'), id);
                        tc.verifyNotEmpty(regexp(T.read_date(k), '^\d{4}-\d\d-\d\d$', 'once'), id);
                    end
                end
            end
            tc.verifyTrue(all(isfinite(gbd.cad.rule().value)));
            tc.verifyTrue(all(filled(gbd.cad.rule().unit)));
        end

        function testRulesMatchTheMassModel(tc)
            % the numbers taken from the mass model give its dimensions and masses
            in = exampleInputs();
            tc.verifyEqual(gbd.cad.rule('rim_modules'), in.rim);
            tc.verifyEqual(gbd.cad.rule('housing_wall'), in.housing_wall);
            [~, D] = rgb_mass('ring', in, 227.25, 2.25, 40);
            tc.verifyEqual(227.25 + gbd.cad.rule('ring_outer_modules') * 2.25, D, 'RelTol', 1e-12);
            [~, t] = rgb_mass('carrier', in, 87.75, 69.75, 30, 5, 40);
            tc.verifyEqual(gbd.cad.rule('carrier_plate_ratio') * 40, t, 'RelTol', 1e-12);
            [mass, D] = rgb_mass('bearing', in, 80, 1.2);
            tc.verifyEqual(gbd.cad.rule('bearing_D_slope') * 80 + gbd.cad.rule('bearing_D_offset'), D, ...
                'RelTol', 1e-12);
            B = gbd.cad.rule('bearing_B_ratio') * D * gbd.cad.rule('bearing_kB_qj');
            tc.verifyEqual(gbd.cad.rule('bearing_fill') * in.rho_steel * pi / 4 * (D^2 - 80^2) * B, mass, ...
                'RelTol', 1e-12);
            % the flange as a full disc, before the mass model's 0.7
            tc.verifyEqual(0.7 * in.rho_steel * pi / 4 * (gbd.cad.rule('flange_d_ratio') * 80)^2 ...
                * gbd.cad.rule('flange_t'), rgb_mass('flange', in, 80), 'RelTol', 1e-12);
        end

        function testMaterialDensitiesMatchTheMassModel(tc)
            in = exampleInputs();
            for id = {'carb_steel', 'nitr_steel', 'bearing_steel'}
                tc.verifyEqual(gbd.cad.material(id{1}).rho, in.rho_steel, id{1});
            end
            M = gbd.cad.material('a357');
            tc.verifyEqual(M.rho, in.rho_al);
            tc.verifyEqual({M.id, M.name_tr, M.name_en}, ...
                {'a357', 'A357 döküm alüminyum', 'A357 cast aluminium'});
            tc.verifyNotEmpty(M.source_tr);
            tc.verifyNotEmpty(M.source_en);
            tc.verifyError(@() gbd.cad.material('tin'), 'gbd:cad:material');
        end

        function testPartNamesInBothLanguages(tc)
            % every base id of the plan has its name; no text shows a raw id or a symbol in
            % its source form
            ids = [{'pinion', 'gear', 'sun', 'planet', 'planet_pin', 'planet_rollers', 'ring', ...
                'carrier', 'mid_shaft', 'quill', 'inter', 'prop_shaft', 'coupling', 'coupling_hub', 'coupling_disc', 'idler_gear', ...
                'idler_pinion', 'housing_rear', 'housing_mid', 'housing_front'}, ...
                strcat('brg_', {'pinion', 'mid', 'idler', 'prop'}, '_roller'), ...
                strcat('brg_', {'pinion', 'mid', 'idler', 'prop'}, '_qj'), ...
                strcat('oil_', {'jet', 'tube', 'manifold', 'sleeve', 'sleeve_ring', 'pin_plug', 'filter', 'regulator', ...
                'thermostat', 'sample', 'chip', 'drain', 'breather', 'pump', 'tank', 'bore_plug', 'bore_ring', ...
                'coupling_ring', 'clamp'}), ...
                strcat('liner_', {'pinion', 'mid', 'idler'}, '_rear'), strcat('liner_', {'pinion', 'mid', 'idler'}, '_front'), ...
                {'liner_prop_in', 'liner_prop_out'}, strcat('spacer_', {'pinion', 'mid', 'idler', 'prop'}), ...
                strcat('retainer_', {'pinion', 'mid', 'idler', 'prop'}), {'blade'}];    % the blade stands in a plan of its own
            root = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', 'strings');
            T = gbd.lib.readLibrary(fullfile(root, 'cad.csv'), {});
            rows = cellstr(T.id);
            tc.verifyEqual(sort(rows(startsWith(rows, 'cad_part_'))), sort(strcat('cad_part_', ids')));
            for lang = {'tr', 'en'}
                texts = cellfun(@(id) gbd.ui.str(id, lang{1}), rows, 'UniformOutput', false);
                tc.verifyFalse(any(cellfun(@isempty, texts)));
                for k = 1:numel(texts)
                    tc.verifyEmpty(notationLeaks(texts{k}), rows{k});
                end
            end
            tc.verifyEqual(gbd.ui.str('cad_state_not_evaluated', 'tr'), 'değerlendirilemedi');
        end

        function testUnknownRuleNamed(tc)
            try
                gbd.cad.rule('yok');
                tc.verifyFail('no error');
            catch err
                tc.verifyEqual(err.identifier, 'gbd:cad:rule');
                tc.verifySubstring(err.message, 'yok');
            end
            [v, tr, en] = gbd.cad.rule('hub_ratio');
            tc.verifyEqual(v, 1.6);
            tc.verifyTrue(startsWith(tr, 'uygulamanın varsayımı: ') && startsWith(en, 'app assumption: '));
        end

        % ---- the part
        function testEmptyPart(tc)
            p = gbd.cad.newPart('sun1', 'gear');
            tc.verifyEqual(fieldnames(p)', {'id', 'kind', 'group', 'name_tr', 'name_en', ...
                'make_buy', 'material', 'grade', 'qty', 'profile', 'params', 'features', 'volume_mm3', ...
                'refs', 'bearing', 'representative', 'fill', 'mass_kg', 'mass_model_kg', 'gear', ...
                'surfaces', 'instances', 'partNo', 'file', 'findings'});
            tc.verifySize(p, [1 1]);
            tc.verifyEqual({p.name_tr, p.name_en}, {'Güneş dişli (1. kademe)', 'Sun gear (stage 1)'});
            tc.verifyEqual({p.fill, p.representative}, {1, false});
            for f = {'params', 'features', 'refs', 'surfaces', 'instances', 'findings'}
                tc.verifyClass(p.(f{1}), 'struct');
                tc.verifyEmpty(p.(f{1}));
            end
            p.refs(end + 1) = struct('name', 'AXIS_Z', 'type', 'line', 'z', NaN, 'use', 'axis');
            tc.verifySize(p.refs, [1 1]);
            tc.verifySize([p, gbd.cad.newPart('planet_pin', 'pin')], [1 2]);       % one shape
        end

        function testBadPartRefused(tc)
            tc.verifyError(@() gbd.cad.newPart('sun', 'cog'), 'gbd:cad:kind');
            tc.verifyError(@() gbd.cad.newPart('güneş', 'gear'), 'gbd:cad:partId');
            tc.verifyEqual(gbd.cad.newPart('other', 'gear').name_tr, '');
        end
    end
end

function [g, z] = gearOf(a)
g = gbd.cad.gearData(a{:});
z = a{1};
end

function v = involute(a)
v = tan(a) - a;
end

function ok = filled(t)
% Whether a text cell of a table holds a text.
ok = ~ismissing(t) & strlength(t) > 0;
end

function phi = spaceHalf(r, a)
% Half-angle of the space at r from the tooth thickness at the pitch circle: the transverse
% arc of a tooth (of the space, in a ring) is mt pi/2 + 2 x mn tan(alpha_n)/cos(beta).
[z, mn, beta, alpha_n, x, internal] = a{1:6};
mt = mn / cosd(beta);
s0 = mt * pi / 2 + 2 * x * mn * tand(alpha_n) / cosd(beta);
alpha_t = atan(tand(alpha_n) / cosd(beta));
rb = z * mt / 2 * cos(alpha_t);
psi = s0 / (z * mt) + involute(alpha_t) - involute(acos(min(rb ./ r, 1)));
if internal
    phi = psi;
else
    phi = pi / z - psi;
end
end

function seg = pathOf(rz)
% The closed path of straight edges through the rows of rz.
next = circshift(rz, -1);
for k = size(rz, 1):-1:1
    seg(k) = struct('type', 'line', 'p', [rz(k, :); next(k, :)], 'c', [], 'ccw', false);
end
end
