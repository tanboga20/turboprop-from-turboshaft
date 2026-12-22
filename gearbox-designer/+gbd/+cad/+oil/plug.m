function p = plug(id, d, t)
%PLUG The disc that closes one end of a hollow planet pin, so that the pin carries oil.
%   p = gbd.cad.oil.plug(id, d, t), a part of gbd.cad.newPart: d [mm] the bore of the pin, t
%   the thickness, about Z from z = 0. Volume pi/4 d² t. Surface outer (press_fit).

p = oilPart(id, 'plug', 'stainless', 'cad_part_oil_pin_plug');
p.profile = turned([0 0; d / 2 0; d / 2 t; 0 t]);
p = made(p, {'d', d, 'mm', 'layout'; 't', t, 'mm', 'rule:plug_t'}, {'outer', 'press_fit', d, 0, t, [0 0]}, ...
    {'Body', 'Shaft', struct('profile', p.profile)}, pi / 4 * d^2 * t);
end
