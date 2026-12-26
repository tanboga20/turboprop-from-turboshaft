function parts = bearingWants(parts, res)
%BEARINGWANTS What the life of the design counts on, at every bearing of a plan.
%   parts = gbd.cad.plan.bearingWants(parts, res) gives the bearings among the parts the field
%   bearing.wants (gbd.cad.plan.orders). It is all of a plan that depends on how warm the design
%   runs (gbd.size.withRunning): a plan made before needs only this again.

A = gbd.arch.parts(res);
run = gbd.arch.brgRun(res.params);
for k = find(strcmp({parts.kind}, 'bearing'))
    w = struct('accuracy', run.accuracy, 'clearance', run.class, 'steel', 'normal', 'play_um', [], 'D_w', [], 'cut_um', []);
    own = gbd.size.runningOf(res, parts(k).id);
    if ~isempty(own)
        [w.clearance, w.steel] = deal(own.class, own.steel);
    end
    if startsWith(parts(k).id, 'planet_rollers')
        w.clearance = '';
        for s = A.planetary                 % the stage with rollers of this size
            g = s.ref.brg;
            if isfield(g, 'slice') && abs(g.d_pin - parts(k).bearing.d) < 1e-6 && abs(g.D_or - parts(k).bearing.D) < 1e-6
                w.play_um = g.slice.play_um;
                if ~isempty(own)            % what its heat takes away (gbd.size.running)
                    w.play_um = w.play_um + own.S(2) - w.play_um(1);
                end
                w.D_w = g.D_w - w.play_um(1) / 2000;
                w.cut_um = 1000 * gbd.calc.bearing.endRelief(g.D_w, g.L_w, g.L_w / 2 - 1);
            end
        end
    end
    parts(k).bearing.wants = w;
end
end
