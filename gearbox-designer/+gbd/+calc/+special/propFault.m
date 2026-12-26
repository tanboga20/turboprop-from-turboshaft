function [yields, breaks] = propFault(G, k, ult)
%PROPFAULT The parts under a fault of the propeller control.
%   [yields, breaks] = gbd.calc.special.propFault(G, k, ult) for the parts G of
%   gbd.calc.special.readParts, k times the take-off torque with the loads of level flight at 1 g,
%   and the factor ult between limit and ultimate load. Each is an item list
%   (gbd.calc.special.item) of the safety factors that must be at least 1:
%     yields   flank and root of the teeth against their static strength, shafts, carriers, bolts
%              and dowels against yielding, bearings against the static load rating
%     breaks   the same loads ult times as large, against breaking: tooth roots, shafts,
%              carriers, bolts and dowels. A dented flank or raceway does not break and is left out
%   The teeth keep all their load factors (K_A too), as on the page of the gear pair: a safety
%   factor of 1 there has the shocks of the engine in it already.
%   14 CFR 25.361 gives the load. (a)(1)(iii): the limit engine torque of take-off power times a
%   factor for a fault of the propeller control, quick feathering with it, in level flight at
%   1 g; 1.6 without a rational analysis. (a)(2)(i): the limit torque of a turbopropeller is 1.25
%   times the mean torque. So k is 1.25 * 1.6 = 2 times the mean take-off torque. The paragraph is for
%   the engine mount, the pylon and the structure beside them; that the parts of the gearbox take
%   it too is a choice of the app. 14 CFR 25.303 gives the 1.5 between limit and ultimate load.

[yields, breaks] = deal(gbd.calc.special.item());
for q = G.teeth
    yields(end + 1) = gbd.calc.special.item('prop_fault', q.name, 'flank', q.SH / sqrt(k)); %#ok<AGROW>
    yields(end + 1) = gbd.calc.special.item('prop_fault', q.name, 'root', q.SF / k); %#ok<AGROW>
    breaks(end + 1) = gbd.calc.special.item('prop_fault_ultimate', q.name, 'root', q.SF / (k * ult)); %#ok<AGROW>
end
for q = G.shafting
    s = gbd.calc.special.shaftStress(q, k, 1);
    yields(end + 1) = gbd.calc.special.item('prop_fault', q.name, 'yield', q.Re / s); %#ok<AGROW>
    breaks(end + 1) = gbd.calc.special.item('prop_fault_ultimate', q.name, 'break', q.Rm / (ult * s)); %#ok<AGROW>
end
for q = G.carriers
    r = gbd.calc.special.carrierStress(q, k, 1);
    s = max([r.pin, r.post, r.plate]);
    yields(end + 1) = gbd.calc.special.item('prop_fault', q.name, 'yield', q.Re / s); %#ok<AGROW>
    breaks(end + 1) = gbd.calc.special.item('prop_fault_ultimate', q.name, 'break', q.Rm / (ult * s)); %#ok<AGROW>
end
for q = G.rollers
    yields(end + 1) = gbd.calc.special.item('prop_fault', q.name, 'raceway', q.C0 / hypot(k * q.P_T + q.P_0, q.F_c)); %#ok<AGROW>
end
for q = G.joints
    s = gbd.calc.special.jointStress(q, k);
    yields(end + 1) = gbd.calc.special.item('prop_fault', q.name, 'yield', q.Re / s); %#ok<AGROW>
    breaks(end + 1) = gbd.calc.special.item('prop_fault_ultimate', q.name, 'break', q.Rm / (ult * s)); %#ok<AGROW>
end
end
