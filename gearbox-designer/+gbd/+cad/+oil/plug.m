function p = plug(id, d, t, open_)
%PLUG The disc that closes a bore which carries oil, or the ring that holds the oil in it.
%   p = gbd.cad.oil.plug(id, d, t)
%   p = gbd.cad.oil.plug(id, d, t, open_)   a ring with an opening of this diameter
%   A part of gbd.cad.newPart: d [mm] the bore, t the thickness, about Z from z = 0. Volume
%   pi/4 (d² - open_²) t. Surface outer (press_fit).

if nargin < 4
    open_ = 0;
end
name = 'cad_part_oil_pin_plug';
if any(strcmp(id, {'oil_bore_plug', 'oil_bore_ring', 'oil_coupling_ring'}))
    name = ['cad_part_' id];
end
p = oilPart(id, 'plug', 'stainless', name);
p.profile = turned([open_ / 2 0; d / 2 0; d / 2 t; open_ / 2 t]);
rows = {'d', d, 'mm', 'layout'; 't', t, 'mm', 'rule:plug_t'};
if open_ > 0
    source = 'rule:bore_open';
    if strcmp(id, 'oil_coupling_ring')
        source = 'layout';
    end
    rows(end + 1, :) = {'d_open', open_, 'mm', source};
end
p = made(p, rows, {'outer', 'press_fit', d, 0, t, [0 0]}, ...
    {'Body', 'Shaft', struct('profile', p.profile)}, pi / 4 * (d^2 - open_^2) * t);
end
