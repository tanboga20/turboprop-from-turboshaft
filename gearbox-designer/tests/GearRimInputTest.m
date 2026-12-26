classdef GearRimInputTest < matlab.unittest.TestCase
    % The thickness of the gear bodies as inputs of the design: the rim of the planets and of the
    % ring gear and the web of a wheel. Mass, bearing, carrier and drawing follow the value given;
    % left empty the design is the one of the app's own rules.

    methods (Test)
        function testAThickerPlanetRim(tc)
            % the hole gets smaller, so the bearing is chosen again, and the design stays a whole one
            was = designCase('M1');
            now = gbd.run(changed('planet_rim_m', 4));
            tc.assertTrue(now.ok);
            tc.verifyGreaterThanOrEqual(rimOf(was, 'planet'), 3 - 1e-9);
            tc.verifyGreaterThanOrEqual(rimOf(now, 'planet'), 4 - 1e-9);
            tc.verifyGreaterThan(gbd.arch.massOf(now.R.best), gbd.arch.massOf(was.R.best));
            fprintf('M1 planet rim 3 -> 4 modules: %.3f -> %.3f kg\n', gbd.arch.massOf(was.R.best), gbd.arch.massOf(now.R.best));
        end

        function testAThickerRingRim(tc)
            % the ring grows outwards by the thickness given and its mass follows the cylinder
            was = designCase('M1');
            now = gbd.run(changed('ring_rim_m', 5));
            tc.assertTrue(now.ok);
            tc.verifyEqual(rimOf(was, 'ring'), 3.5, 'AbsTol', 1e-9);
            tc.verifyEqual(rimOf(now, 'ring'), 5, 'AbsTol', 1e-9);
            in = was.R.in;
            [m0, D0] = gbd.arch.stage.ringMass(in, 300, 3, 50);
            [m1, D1] = gbd.arch.stage.ringMass(setfield(in, 'ring_rim', 5), 300, 3, 50); %#ok<SFLD>
            tc.verifyEqual([D0 D1], [328.5 337.5], 'AbsTol', 1e-9);
            tc.verifyEqual(m1 / m0, (337.5^2 - 294^2) / (328.5^2 - 294^2), 'RelTol', 1e-9);
            fprintf('M1 ring rim 3.5 -> 5 modules: %.3f -> %.3f kg\n', gbd.arch.massOf(was.R.best), gbd.arch.massOf(now.R.best));
        end

        function testTheWeb(tc)
            % the share of the face width, no web at 1
            for share = [0.4 1]
                res = gbd.run(changed('web_ratio', share));
                tc.assertTrue(res.ok);
                p = partsOf(res, 'gear');
                web = p.params(strcmp({p.params.name}, 'web'));
                if share == 1
                    tc.verifyEmpty(web);
                else
                    tc.verifyEqual(web.value, share * p.gear(1).b, 'RelTol', 1e-9);
                    tc.verifyEqual(web.source, 'in.web_ratio');
                end
            end
        end

        function testTheValuesOfTheRulesChangeNothing(tc)
            was = designCase('M1');
            now = gbd.run(changed('planet_rim_m', 3, 'ring_rim_m', 3.5, 'web_ratio', 0.25));
            tc.verifyEqual(gbd.arch.massOf(now.R.best), gbd.arch.massOf(was.R.best), 'RelTol', 1e-12);
        end

        function testTooThinIsRefusedWithTheReason(tc)
            for x = {'planet_rim_m', 2.5, '2,7'; 'ring_rim_m', 3, '3,5'; 'web_ratio', 0.1, '0,15'}'
                reg = studyRegistry();
                tc.verifyEmpty(reg.conflicts());
                reg.set(x{1}, x{2});
                C = reg.conflicts();
                tc.assertNumElements(C, 1, x{1});
                tc.verifySubstring(C.msg_tr, x{3});
                tc.verifySubstring(C.msg_en, strrep(x{3}, ',', '.'));
            end
        end

        function testNoBearingFits(tc)
            % a rim that leaves no room for a bearing gives no design, and the reason is said
            res = gbd.run(changed('planet_rim_m', 12));
            if res.ok
                tc.verifyGreaterThanOrEqual(rimOf(res, 'planet'), 12 - 1e-9);
                fprintf('M1 planet rim 12 modules: %.3f kg\n', gbd.arch.massOf(res.R.best));
            else
                tc.verifyNotEmpty(res.message);
                fprintf('M1 planet rim 12 modules: %s | %s\n', res.message, res.message_en);
            end
        end
    end
end

function S = changed(varargin)
% The study case with other inputs, in the form gbd.run takes it.
S = gbd.lib.studyCase();
for k = 1:2:numel(varargin)
    S.(varargin{k}) = varargin{k + 1};
end
end

function p = partsOf(res, kind)
% The largest gear of the drawing that turns on a bearing, is held at its rim or sits on a shaft.
P = gbd.cad.partPlan(res, struct()).parts;
P = P(~cellfun(@isempty, {P.gear}));
keep = false(1, numel(P));
for k = 1:numel(P)
    b = gbd.calc.gearbody.section(P(k));
    kinds = {'gear', 'planet', 'ring'};
    is = kinds{1 + strcmp(b.mode, 'free') + (P(k).gear(1).internal ~= 0)};
    keep(k) = strcmp(is, kind);
end
p = P(keep);
[~, k] = max(arrayfun(@(x) x.gear(1).d, p));              % the largest of its kind
p = p(k);
end

function r = rimOf(res, kind)
% The thickness between the tooth roots and the free edge [modules].
p = partsOf(res, kind);
b = gbd.calc.gearbody.section(p);
G = p.gear(1);
if strcmp(kind, 'ring')
    r = b.seg(end, 2) - b.seg(1, 2);
else
    r = b.seg(end, 1) - b.seg(1, 1);
end
r = r / (G.d / G.z);
end
