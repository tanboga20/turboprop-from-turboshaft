function D = designLosses(res, op)
%DESIGNLOSSES The power losses of a design, its efficiency and the heat into its oil.
%   D = gbd.calc.efficiency.designLosses(res)
%   D = gbd.calc.efficiency.designLosses(res, op) for a result res of gbd.run and an
%   operating point op, a struct with any of the fields
%     f_T         share of the maximum continuous power [-], 1; it scales the torques, the
%                 speeds stay those of the design
%     f_n         share of the speeds [-], 1; it scales every speed, the torques stay. The
%                 power is then f_T f_n of the maximum continuous one
%     T_oil       mean oil temperature [°C], that of the design (private/designData):
%                 115 (100 °C in, 30 K rise: assumptions of the app), with plain planet bearings their own
%                 inlet temperature and half that rise
%     oil         oil id or own values (gbd.calc.shared.oil), 'mil23699'
%     Ra, XL      mean flank roughness [µm], 0.3, and lubricant factor [-], 0.8
%                 (ground flanks, an assumption of the app; an ester oil: ISO/TR
%                 14179-2:2001, page 11)
%     f0, f1      Palmgren's bearing factors: a number for every bearing or a struct with
%                 the fields roller, QJ and planet; by default those of bearingFactors,
%                 for a planet bearing those of gbd.calc.efficiency.planetFactors
%     P_extra_W   accessory and pump power that ends up in the oil [W], 0
%   D has the fields
%     items       struct array, one per mesh, bearing and turning gear of the parts, alike
%                 ones together (the N planets, a pair of rollers): kind 'mesh',
%                 'bearing', 'windage' or 'extra', part (the key of gbd.arch.parts; ''
%                 for 'extra'), label_tr, label_en, P [W] of all of them (NaN when it
%                 cannot be evaluated), count, how many they are, and Q_min [L/min], the
%                 oil each of them needs whatever its heat: the flow of a plain planet
%                 bearing (NaN without a film), 0 for every other item. P0 [W] is the part
%                 of P that does not come from the load: 0 for a mesh, the M0 of Palmgren
%                 for a rolling bearing, all of P for windage and 'extra', NaN for a plain
%                 bearing, whose film does not tell the two apart
%     P_in        input power [W]
%     P_loss      sum of the evaluated items [W]
%     Q_oil       heat into the oil [W], P_loss: the housing sheds none (on the safe side)
%     eta         1 - P_loss/P_in; NaN when an item is missing, without power, or when the
%                 losses exceed the power
%     complete    false when an item could not be evaluated
%     missing     struct array: part, label_tr, label_en, reason_tr, reason_en
%   The losses are those of the nominal torques: the torque is not raised from stage to
%   stage by the losses after it, a difference of second order. The choices of speeds,
%   loads and counts are listed in private/designData. The seals are not modelled.
%   A plain planet bearing (planet_bearing 'plain') loses the friction power of its film at
%   the load of the operating point; its oil and its inlet temperature are those it was
%   sized with, not oil and T_oil.
%   Nothing is thrown for a user's input. A result without a design gives complete false.

[f0, f1] = gbd.calc.efficiency.bearingFactors();
c = gbd.calc.efficiency.conditions();
full = struct('f_T', 1, 'f_n', 1, 'T_oil', [], 'oil', c.oil, 'Ra', c.Ra, 'XL', c.XL, ...
    'f0', f0, 'f1', f1, 'P_extra_W', 0);
if nargin > 1
    for f = reshape(fieldnames(op), 1, [])
        full.(f{1}) = op.(f{1});
    end
end
if isstruct(res) && isscalar(res) && all(isfield(res, {'arch', 'R', 'params'})) && isstruct(res.R) ...
        && all(isfield(res.R, {'best', 'in'}))
    now = {res.arch, res.R.best, res.R.in, res.params, gbd.calc.shared.detailOf(res), ...
        gbd.size.linerHeat(res), full.f0, full.f1};
    X = gbd.calc.shared.remember('loss_data', now, @() designData(res, full.f0, full.f1));
else
    X = designData(res, full.f0, full.f1);
end
if isempty(full.T_oil)
    full.T_oil = X.T_oil;
end
oil = gbd.calc.shared.oil(full.oil, full.T_oil);
[full.nu, full.eta] = deal(oil.nu, oil.eta);
D = evaluate(X, full);
end
