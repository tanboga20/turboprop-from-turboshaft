function x = excitations(in, bad)
%EXCITATIONS The frequencies that may excite a housing.
%   x = gbd.calc.housingfea.excitations(in, bad):
%   What may excite the housing: the turns of propeller and shafts, blade passing and twice it.

x = struct('name', {}, 'f', {});
ok = @(id) ~any(strcmp(bad, id)) && ~isempty(in.(id));
if ok('nprop_rpm')
    x(end + 1) = struct('name', {gbd.calc.shared.say('housingfea_exc_prop')}, 'f', in.nprop_rpm / 60);
    if ok('blades')
        x(end + 1) = struct('name', {gbd.calc.shared.say('housingfea_exc_blade')}, 'f', in.blades * in.nprop_rpm / 60);
        x(end + 1) = struct('name', {gbd.calc.shared.say('housingfea_exc_blade2')}, 'f', 2 * in.blades * in.nprop_rpm / 60);
    end
end
if ok('nin_rpm')
    x(end + 1) = struct('name', {gbd.calc.shared.say('housingfea_exc_input')}, 'f', in.nin_rpm / 60);
end
if ok('nmid_rpm')
    x(end + 1) = struct('name', {gbd.calc.shared.say('housingfea_exc_mid')}, 'f', in.nmid_rpm / 60);
end
end
