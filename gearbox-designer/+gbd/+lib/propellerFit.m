function F = propellerFit(P, need)
%PROPELLERFIT Whether propellers of the library can take an engine, and why not.
%   F = gbd.lib.propellerFit(P, need) compares every row of P (gbd.lib.propellers) with what
%   the design asks of its propeller. need has the fields P_TO_kW and P_MC_kW, the take-off and
%   the continuous power at the propeller, n_prop_rpm, the propeller speed, and
%   prop_rotation, 'cw', 'ccw' or 'any'. What is not known yet is NaN or '' and is not compared.
%   F is a table with one row per propeller:
%     state   'fits'      its document allows the power and the speed
%             'ask'       it allows both, but not proven for this design: the torque at the
%                         design's lower speed is above that of its rating, or its document
%                         gives no limits. Only the maker can answer
%             'no'        its document does not allow the power, the speed or the rotation
%             'open'      no power of an engine is known yet
%     code    'power', 'continuous', 'speed', 'rotation', 'torque', 'unknown' or ''
%     asked, allowed   the two numbers behind it (kW, rpm or N·m), else NaN
%   The first reason in the order power, continuous, speed, rotation, torque is the one given.
%   The efficiency and the noise of the propeller are not judged here.

n = height(P);
F = table(repmat("fits", n, 1), repmat("", n, 1), NaN(n, 1), NaN(n, 1), ...
    'VariableNames', {'state', 'code', 'asked', 'allowed'});
torque = @(kW, rpm) 1000 * kW ./ (rpm * 2 * pi / 60);
for k = 1:n
    p = P(k, :);
    checks = { ...
        'power', need.P_TO_kW, p.P_TO_kW; ...
        'continuous', need.P_MC_kW, p.P_MC_kW; ...
        'speed', need.n_prop_rpm, p.n_max_rpm};
    over = find(cell2mat(checks(:, 2)) > cell2mat(checks(:, 3)) * (1 + 1e-6), 1);
    if isnan(need.P_TO_kW)
        F.state(k) = "open";
    elseif ~isempty(over)
        F(k, :) = {"no", string(checks{over, 1}), checks{over, 2}, checks{over, 3}};
    elseif ismember(need.prop_rotation, {'cw', 'ccw'}) && ismember(p.rotation, ["cw" "ccw"]) ...
            && p.rotation ~= need.prop_rotation
        F(k, :) = {"no", "rotation", NaN, NaN};
    elseif isnan(p.P_TO_kW)
        F(k, :) = {"ask", "unknown", NaN, NaN};
    elseif torque(need.P_TO_kW, need.n_prop_rpm) > torque(p.P_TO_kW, p.n_max_rpm) * (1 + 1e-3)
        F(k, :) = {"ask", "torque", torque(need.P_TO_kW, need.n_prop_rpm), torque(p.P_TO_kW, p.n_max_rpm)};
    end
end
end
