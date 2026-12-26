function b = boss(id)
%BOSS What the cast housing of the reducer stands where the accessory gearbox is bolted to it.
%   b = gbd.agb.boss(id): id the grade of the housing (gbd.mat.of), A357 when it is left out. The box
%   itself is cast from the same alloy. Fields:
%     id       the grade
%     E        Young's modulus [MPa] (gbd.mat.physics)
%     yield    yield strength of a boss [MPa]: the rule boss_yield for A357, whose bosses are no
%              designated area of the casting; of any other alloy the least value of the library
%              (gbd.mat.value, 'Rp02'), which holds for the whole casting
%     bearing  bearing yield strength under a pin [MPa]: the rule boss_bearing for A357, 31 ksi
%              for ZE41 (MIL-HDBK-5J, p. 4-49). Of any other alloy 1.57 times its yield strength,
%              the smaller ratio of these two, 44/28 and 31/17.5 (assumption of the app)
%     bearing_u  the same at which the hole breaks out [MPa]: the rule boss_bearing_u for A357, 38
%              ksi for ZE41 (the same pages). Of any other alloy 1.46 times its tensile strength,
%              the smaller ratio of these two, 65/38 and 38/26 (assumption of the app)
%     from     where yield and bearing come from, a text for the steps of the calculation

if nargin < 1 || isempty(id)
    id = 'A357';
end
r = gbd.agb.rules();
b = struct('id', id, 'E', gbd.mat.physics(id).E, 'yield', r.boss_yield, 'bearing', r.boss_bearing, ...
    'bearing_u', r.boss_bearing_u, 'from', 'MIL-HDBK-5J, s. 3-511');
if ~strcmp(id, 'A357')
    b.yield = gbd.mat.value(id, 'Rp02', 20);
    if strcmp(id, 'ZE41')
        [b.bearing, b.bearing_u] = deal(213.7, 262);
    else
        b.bearing = b.yield * r.boss_bearing / r.boss_yield;
        b.bearing_u = gbd.mat.value(id, 'Rm', 20) * 38 / 26;
    end
    b.from = sprintf('parametre: mat_housing (%s)', id);
end
end
