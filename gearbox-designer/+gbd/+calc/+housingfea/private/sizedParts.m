function A = sizedParts(res, y, how, tick, crown)
%SIZEDPARTS The lightest housing with the parts of the planets in it, and the checks of these parts in that housing.
%   A = sizedParts(res, y, how, tick, crown): res the design whose mass counts, y the design with the parts and the
%   housing to start from, how the opts of gbd.calc.housingfea.sizeHousing, tick the progress of
%   gbd.calc.housingfea.ladder, crown [um] what the planets keep when the page cannot solve the housing.
%   What y leaves open, as the plates of its carriers in a design that was sized without the PDE Toolbox, is that of the
%   rules (gbd.cad.plan.choices).
%   Fields of A: ok, whether everything holds; Z, the housing; last, the step of the ladder with it, [] when the page
%   cannot solve it; detail, what goes into res.detail; kg, the mass of all the parts drawn with it.

own = gbd.cad.plan.choices([], y);
[coupling, mount] = deal(own.coupling, own.mount);
how.teeth = true;
H = gbd.calc.housingfea.sizeHousing(y, how);
y = detailed(y, H.detail);
S = gbd.calc.housingfea.ladder(y, struct('coupling', coupling, 'mount', mount, 'progress', tick));
d = H.detail;
[d.coupling, d.mount, d.crown_um, d.carriers, last] = deal(coupling, mount, crown, own.carriers, []);
if isfield(y.detail, 'wider')
    d.wider = y.detail.wider;
end
if ~isempty(S)                                       % else the housing does not count
    [d.crown_um, last] = deal(S.detail.crown_um, S.steps(end));
end
C = d.carriers;
A = struct('ok', H.ok && ~isempty(last) && last.ok && (isempty(C) || all([C.ok])), 'Z', H, 'last', last, 'detail', d, ...
    'kg', gbd.cad.designMass(res, gbd.cad.partPlan(detailed(res, d))).drawn);
end
