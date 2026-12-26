classdef MotionTest < matlab.unittest.TestCase
%MOTIONTEST The motion data of the 3-D drawings and the animator that turns them.
%   The class setup takes the design of each architecture once (designCase: the forced
%   run of each architecture's own test class, the study for M1) and draws it into a
%   hidden figure with the draw of its catalog entry. The propeller shaft turns s/i
%   times the input shaft, i the design's ratio (L.key.ratio) and s the sign of the
%   catalog's rotation ('same' +1, 'opposite' -1); at every mesh the pitch line speeds
%   relative to the mesh's carrier are equal, of opposite sign on an external mesh and
%   of the same sign on an internal one. Every drawn object moves with exactly one body.
%   gbd.viz.Animator wraps each body in an hgtransform at its first step only, and
%   turns it by speed·θ about its own axis while its centre turns by orbit·θ about the
%   pivot.

    properties
        Designs     % the selected design of each architecture, by code
        Figure      % the hidden figure the tests draw into
    end

    properties (TestParameter)
        arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    methods (TestClassSetup)
        function takeTheDesigns(tc)
            for a = {'M0', 'M1', 'M2', 'M3', 'M4'}
                tc.Designs.(a{1}) = designCase(a{1}).R.best;
            end
            tc.Figure = figure('Visible', 'off');
            tc.addTeardown(@close, tc.Figure);
        end
    end

    methods (Test)
        function testOutputTurnsAtTheRatioAndRotation(tc, arch)
            L = tc.Designs.(arch);
            C = gbd.arch.catalog();
            c = C(strcmp({C.code}, arch));
            p = drawInto(tc, arch, L);
            s = 1 - 2 * strcmp(c.rotation, 'opposite');
            out = p.motion(strcmp({p.motion.role}, 'output'));         % propeller shaft and output carrier
            tc.assertNotEmpty(out);
            tc.verifyEqual([out.speed], repmat(s / L.key.ratio, 1, numel(out)), 'RelTol', 1e-12);
            in = p.motion(strcmp({p.motion.role}, 'input'));
            tc.assertNotEmpty(in);
            tc.verifyEqual(unique([in.speed]), 1);
            tc.verifyEqual([out.orbit, in.orbit], zeros(1, numel(out) + numel(in)));
        end

        function testPitchLineSpeedsMatchAtEveryMesh(tc, arch)
            p = drawInto(tc, arch, tc.Designs.(arch));
            tc.assertNotEmpty(p.meshes);
            for m = p.meshes
                a = p.motion(m.a);
                b = p.motion(m.b);
                c = m.carrier;
                sgn = 2 * m.internal - 1;                                % internal: the same way, external: opposite
                tc.verifyEqual((a.speed - c) * a.r, sgn * (b.speed - c) * b.r, 'RelTol', 1e-12, ...
                    sprintf('%s: mesh %s-%s', arch, a.part, b.part));
                tc.verifyTrue(isfinite(a.r) && isfinite(b.r) && a.r > 0 && b.r > 0);
            end
            % a planet's centre orbits at the speed of its meshes' carrier, about the axis
            planets = find(strcmp({p.motion.part}, 'planet'));
            for k = planets
                q = p.motion(k);
                tc.verifyEqual(q.pivot, [0 0]);
                tc.verifyGreaterThan(norm(q.centre), 0);
                tc.verifyTrue(any([p.meshes([p.meshes.a] == k | [p.meshes.b] == k).carrier] == q.orbit));
            end
            fixed = p.motion([p.motion.orbit] == 0);
            tc.verifyEqual(vertcat(fixed.centre), vertcat(fixed.pivot));
        end

        function testEveryDrawnObjectMovesWithOneBody(tc, arch)
            % the motion holds every surface and patch of the drawing once, each with
            % the Tag of a part of the drawing; the existing outputs are unchanged
            p = drawInto(tc, arch, tc.Designs.(arch));
            ax = gca(tc.Figure);
            drawn = [findobj(ax, 'Type', 'surface'); findobj(ax, 'Type', 'patch')];
            held = vertcat(p.motion.h);
            tc.verifyEqual(numel(held), numel(drawn));
            tc.verifyEqual(numel(unique(double(held))), numel(held));
            tc.verifyTrue(all(ismember(drawn, held)));
            tc.verifyTrue(all(ismember(get(held, 'Tag'), p.parts)));
            tc.verifyTrue(all(ismember({p.motion.part}, p.parts)));
            tc.verifyTrue(all(ismember({p.motion.role}, {'input', 'output', ''})));
            tc.verifyEqual(sort(fieldnames(rmfield(p, {'motion', 'meshes'})))', ...
                sort({'parts', 'h', 'counts', 'input', 'output'}));
        end

        function testAnimatorTurnsEachBodyByItsSpeed(tc)
            % M1 has every kind of body: parallel gears off the axis, a sun, orbiting
            % planets, the fixed ring and the output carrier
            p = drawInto(tc, 'M1', tc.Designs.M1);
            ax = gca(tc.Figure);
            kids = ax.Children;
            A = gbd.viz.Animator(ax, p.motion);
            tc.verifyEqual(ax.Children, kids);                     % no change before a step
            tc.verifyEmpty(findobj(ax, 'Type', 'hgtransform'));
            theta = 0.7;
            step(A, theta);
            T = A.Transforms;
            tc.assertNumElements(T, numel(p.motion));
            tc.verifyEqual(A.Theta, theta);
            for k = 1:numel(p.motion)
                m = p.motion(k);
                M = T(k).Matrix;
                tc.verifyEqual(M(1, :), [1 0 0 0], 'AbsTol', 1e-12);    % about the x axis only
                tc.verifyEqual(wrap(atan2(M(3, 2), M(2, 2)) - m.speed * theta), 0, 'AbsTol', 1e-9, m.part);
                c = M * [0; m.centre(:); 1];
                o = m.orbit * theta;
                want = m.pivot(:) + [cos(o), -sin(o); sin(o), cos(o)] * (m.centre(:) - m.pivot(:));
                tc.verifyEqual(c(2:3), want, 'AbsTol', 1e-9 * max(1, norm(m.centre)), m.part);
                tc.verifyEqual(T(k).Parent, ax);
                tc.verifyTrue(all(ismember(m.h, T(k).Children)), m.part);
            end
            step(A, 0);                                            % back to the drawing as drawn
            for k = 1:numel(T)
                tc.verifyEqual(T(k).Matrix, eye(4), 'AbsTol', 1e-12);
            end
            tc.verifyEqual(A.Transforms, T);                       % wrapped once
        end
    end
end

% ---------------------------------------------------------------- helpers

function p = drawInto(tc, arch, L)
% The drawing of design L by the draw of architecture arch in the catalog, in a fresh
% axes of the hidden figure.
clf(tc.Figure);
ax = axes(tc.Figure);
C = gbd.arch.catalog();
p = C(strcmp({C.code}, arch)).draw(ax, L);
end

function a = wrap(a)
% An angle in (-pi, pi].
a = mod(a + pi, 2 * pi) - pi;
end
