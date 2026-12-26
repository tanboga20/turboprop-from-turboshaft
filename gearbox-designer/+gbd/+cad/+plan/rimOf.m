function [cut, f] = rimOf(name, d, m, d_o)
%RIMOF Whether a gear has to be cut on its shaft.
%   [cut, f] = gbd.cad.plan.rimOf(name, d, m, d_o): d the pitch diameter, m the normal module
%   and d_o the diameter of the shaft [mm]. cut is true where the rim between the root circle
%   and the shaft is thinner than 1.2 tooth depths (gbd.arch.layout.gearFit). f is the
%   finding thin_rim for such a gear that cannot be cut on its shaft, with name its
%   name {tr, en}.

[~, r] = gbd.arch.layout.gearFit(struct('name', '1', 'shaft', 'in', 'd', d, 'm', m), struct('in', d_o));
cut = r.integral;
f = gbd.cad.plan.finding('thin_rim', name, r.s_R, r.s_min);
end
