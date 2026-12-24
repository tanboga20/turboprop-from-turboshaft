function r = contact(res, oil)
%CONTACT How near the teeth of a design come to scuffing with a certain oil.
%   r = contact(res, oil) with oil as gbd.size.oilOf gives it, for the design at take-off and at
%   the largest short-time torque of the engine (res.R.in.K_over, gbd.therm.overtorque):
%     flow, colder_K, Ra_um, oil   those of oil
%     T, limit   between the teeth [°C] at the pair and torque that come nearest: the worst case
%                and the temperature at which one gear in ten scuffs; where the best estimate
%                fails, that and the mean scuffing temperature. NaN where a value is missing
%     over       true when that is the short-time torque
%     S          [middle worst], the least room of all pairs, 1 at the limit
%     best, steady, pass   true when the best estimate holds; when the worst case holds too at
%                take-off; when it holds at the short-time torque as well

r = struct('flow', oil.flow, 'colder_K', oil.colder_K, 'Ra_um', oil.Ra_um, 'oil', oil.oil, ...
    'T', NaN, 'limit', NaN, 'over', false, 'S', [NaN NaN], 'best', false, 'steady', false, 'pass', false);
res.R.sized.oil = oil;
[~, pairs, T_in] = heat(res, 'teeth');
S = zeros(0, 2);
at = zeros(0, 5);                           % T middle and worst, limit middle and worst, over
for p = reshape(pairs, 1, [])
    rise = p.T_teeth - T_in;
    for k = unique([1, max(1, res.R.in.K_over)])
        S(end + 1, :) = gbd.therm.overtorque(k, T_in, rise, p.f.T, p.T_S); %#ok<AGROW>
        at(end + 1, :) = [T_in + k * rise + k^0.95 * p.f.T, p.mean, p.limit, k > 1]; %#ok<AGROW>
    end
end
if isempty(S) || any(isnan(S(:)))
    return
end
r.S = min(S, [], 1);
r.best = r.S(1) >= 1;
r.steady = r.best && min(S(at(:, 5) == 0, 2)) >= 1;
r.pass = r.best && r.S(2) >= 1;
c = 1 + r.best;                             % the worst case counts once the best estimate holds
[~, i] = min(S(:, c));
[r.T, r.limit, r.over] = deal(at(i, c), at(i, 2 + c), at(i, 5) > 0);
end
