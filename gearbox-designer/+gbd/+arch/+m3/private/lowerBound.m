function x = lowerBound(s1, s2, u1, g, p0, in)
% The lower bound LB of the mass of a design of M3 with the stages s1 (gear ratio u1) and s2 at
% the offset g: its mass (gbd.arch.layout.drawnMass) with the thinnest shafts it can have. The
% input and idler shafts have the diameter their torque alone asks for, the propeller shaft p0
% (gbd.arch.layout.propShaft) that without the loads of its gear, and the joint the least bolts.
size = @(T) size_shaft(T, 0, 0, in.K_over * T, 0, 0, in.shaft_d0_stage1, in);
[a, m] = deal(size(in.T_PT), size(in.T_PT * u1 / 2));
if isempty(a) || isempty(m) || isempty(p0)
    x = Inf;                                % no diameter: no design
    return
end
[Lm, at] = idlerLength(s1, s2, in);
x = gbd.arch.layout.drawnMass('M3', struct('s1', s1, 's2', s2, 'g', g, 'inp', struct('sh', a, 'L', ...
    s1.b + in.span1_extra), ...
    'idler', struct('sh', m, 'L', Lm, 'x', at), 'prop', p0, 'env', envelope(s1, s2, g, in)), in, true).total;
end
