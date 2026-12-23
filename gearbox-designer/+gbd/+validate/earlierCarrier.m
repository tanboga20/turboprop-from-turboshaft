function V = earlierCarrier()
%EARLIERCARRIER The planet carrier of the app against an earlier, more detailed calculation.
%   V = gbd.validate.earlierCarrier() is one row of the validation record (the columns of
%   gbd.validate.run, run 'part'): the tilt of the pin of a planet carrier [µm] at the same
%   size, load and material, as the app calculates it (gbd.calc.carrierfea.carrierFea) and as
%   the earlier project's finite element analysis of its drawing gave it. The row has no
%   verdict: neither number was measured. The carrier of the drawing also has eight hollows in
%   its plates and its shaft, which the app does not model.
%   It needs the PDE Toolbox.

BEFORE = 25.7751;       % µm, the pin of the earlier project's carrier (its result FE-08)
c = struct('N', 4, 'a', 82, 'd_pin', 38, 'd_bore', 20, 't_A', 10, 't_B', 10, 'gap', 6, 'b', 70, ...
    'R_c', 119, 'r_A', 50, 'r_B', 60, 'post_w', 32, 'post_t', 60, 'F', 5023.82e3 / 4 / 82, ...
    'E', 205000, 'nu', 0.29);       % 5023.82 N·m on four planets; mm, N, MPa
r = gbd.calc.carrierfea.carrierFea(c, 7);
t = gbd.calc.shared.say('design_valsrc_earlier_carrier', c.N, c.a, c.d_pin, 5024);
V = struct2table(struct('example', "earlier_carrier", 'arch', "", 'run', "part", 'stage', NaN, ...
    'quantity', "pin_tilt", 'published', BEFORE, 'app', r.tilt_um, 'unit', "µm", ...
    'deviation_pct', 100 * (r.tilt_um / BEFORE - 1), 'pass', NaN, 'source', string(t{1}), 'source_en', string(t{2})));
end
