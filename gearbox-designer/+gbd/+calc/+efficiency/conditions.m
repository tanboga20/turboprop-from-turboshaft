function c = conditions(in)
%CONDITIONS The oil and the flanks the losses of a design are calculated with.
%   c = gbd.calc.efficiency.conditions(in) for the inputs in of a run (res.R.in) has the fields
%     oil     the oil, an id of gbd.calc.shared.oil
%     T_oil   its temperature [°C]: 115, or for a design on plain planet bearings, of whose
%             film the temperature at the inlet is an input, that and 15 °C more
%     nu, eta its viscosities at T_oil [mm²/s], [mPa·s]
%     Ra      mean arithmetic roughness of the flanks [µm]
%     XL      lubricant factor [-], 0.8 for an ester
%   gbd.calc.efficiency.designLosses and the search for a goal (gbd.goal.search) take them here;
%   the assumptions are explained on the efficiency page.

c = struct('oil', 'mil23699', 'T_oil', 115, 'nu', NaN, 'eta', NaN, 'Ra', 0.3, 'XL', 0.8);
if nargin > 0 && gbd.arch.stage.isPlain(in)
    c.T_oil = gbd.arch.stage.plainOptions(in).T_en + 15;
end
oil = gbd.calc.shared.oil(c.oil, c.T_oil);
[c.nu, c.eta] = deal(oil.nu, oil.eta);
end
