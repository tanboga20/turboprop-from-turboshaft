function c = coldStart(B, op, warm)
%COLDSTART The oil temperature from which every jet is fed, and the time to warm up to it.
%   c = gbd.calc.lube.coldStart(B, op)
%   c = gbd.calc.lube.coldStart(B, op, warm)
%
%   B and op as gbd.calc.lube.circuit takes them; op.share is the speed of the start and
%   op.T_C the temperature of the cold engine [°C]. Thick oil passes the jets badly. The
%   circuit is solved from op.T_C up to 40 °C in steps of 10 K. A jet counts as fed from the
%   share warm.fed of the flow it needs.
%   warm, every field optional:
%     fed       that share [-]; 0.5
%     C_kJK     heat that warms the oil and the metal with it by one kelvin [kJ/K]; NaN
%     P_kW      losses of the gearbox at the start [kW]; 2.5
%   (0.5 and 2.5 kW: values of the earlier T700 study, there assumptions).
%   c has the fields
%     T, ratio, p_manifold   per step: temperature [°C], the lowest flow of a jet over its
%                            need [-] and the pressure in the manifold [kPa]
%     worst     name of the branch of that jet at the first step
%     T_fed     temperature from which every jet is fed, on the straight line between two
%               steps [°C]; NaN when 40 °C is not enough
%     t_s       time to warm from the first step to T_fed [s], the heat C_kJK over P_kW and
%               the mean power of the pump on the way; NaN without C_kJK or T_fed
%     first     the solution of the first step (gbd.calc.lube.circuit)
%   An estimate with one temperature for all the oil. Method: the earlier study,
%   calc/oil_system/os_coldstart.m.

full = struct('fed', 0.5, 'C_kJK', NaN, 'P_kW', 2.5);
if nargin > 2
    for f = reshape(fieldnames(warm), 1, [])
        full.(f{1}) = warm.(f{1});
    end
end
T = unique([op.T_C:10:40, max(op.T_C, 40)]);
[ratio, pm, power] = deal(zeros(size(T)));
for k = 1:numel(T)
    op.T_C = T(k);
    S = gbd.calc.lube.circuit(B, op);
    [ratio(k), at] = min(S.jets.Q ./ S.jets.need);
    pm(k) = S.p_manifold;
    power(k) = S.p_pump * S.Q_pump / 6e4;                % kW
    if k == 1
        c = struct('T', T, 'ratio', ratio, 'p_manifold', pm, 'worst', S.jets.branch(at), ...
            'T_fed', NaN, 't_s', NaN, 'first', S);
    end
end
c.ratio = ratio;
c.p_manifold = pm;
k = find(ratio >= full.fed, 1);
if isempty(k)
    return
end
c.T_fed = T(k);
if k > 1
    c.T_fed = interp1(ratio(k - 1:k), T(k - 1:k), full.fed);
end
c.t_s = full.C_kJK * (c.T_fed - T(1)) / (full.P_kW + mean(power(1:k)));
end
