function c = fits()
%FITS The cases of the ISO fits calculator for CalcSuiteTest (its fields are described
%   there).

inner = struct('fits_mode', 'inner', 'D_mm', 40, 'shaft_class', 'g6');
outer = struct('fits_mode', 'outer', 'D_mm', 90, 'hole_class', 'K7', 'ring_load', 'stationary', ...
    'T_hole_C', 100, 'T_shaft_C', 100, 'alpha_hole', 21.5e-6);
c.findings = {
    struct('shaft_class', 's6'), {'fit_kind'}, 'finding', {'fits_kind_missed'}
    inner,                       {'ring_tight'}, 'finding', {'fits_ring_slack'}
    outer,                       {'ring_play'}, 'finding', {'fits_ring_play'}
    };
c.modes = {'fits_mode', 'fit_wanted', 'ring_load'};
end
