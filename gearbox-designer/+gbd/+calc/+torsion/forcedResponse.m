function r = forcedResponse(m, links, drive, brief)
%FORCEDRESPONSE The alternating torques in a drive train that its excitations shake.
%   r = gbd.calc.torsion.forcedResponse(m, links, drive) is the steady vibration of the model
%   m (gbd.calc.torsion.assemble) with its table links under the torques that the propeller
%   and the gears add to the steady one. drive has the fields
%     n1_rpm, T1_Nm   speed and torque of the turbine
%     blades          number of blades
%     range           lowest and highest speed, as shares of n1_rpm. A caller widens it by
%                     what the natural frequencies are uncertain by
%     prop, gear      alternating torque of the propeller and of a gear over the steady one
%     zeta            damping ratio of every mode
%   Excitations, a row each, in the order of private/excitations: what turns, its order, the
%   rotor it acts on and its share of the steady torque there. The propeller acts at the passing of the blades and at twice it. A
%   gear acts once a turn, and half as strongly twice a turn: the first gear at the speed of
%   the turbine, the gear on the propeller shaft once a turn of the propeller. The load that one
%   blade feels once a turn cancels in the torque of all blades alike.
%   In resonance a mode adds 1/(2 ζ) times what the torque would do at rest. At each speed the
%   excitations add up as if their crests met. r has the fields
%     T        largest alternating torque of each link [N·m]
%     speed    the speed it comes at, as a share of n1_rpm
%     which    the excitation with the largest part in it, a row of r.x
%     x        table of the excitations: name, f [Hz] at n1_rpm, rotor, T [N·m]
%     steady   steady torque of each link [N·m]
%   With true as a fourth input r has T and steady only, which takes a tenth of the time.
%   The orders of a gear and their ratio, 1 % and 0.5 %: M. A. Corbo, S. B. Malanoski, Practical
%   Design Against Torsional Vibration, 25th Turbomachinery Symposium, 1996.

n = size(m.M, 1);
M = gbd.calc.torsion.modes(m);
w = 2 * pi * M.f(:)';
toTorque = m.arm .* m.k .* (m.A * M.Phi) ./ w.^2;
load = zeros(n, 1);
[load(1), load(n)] = deal(drive.T1_Nm, -drive.T1_Nm / m.ratio(n));
r.steady = toTorque * (M.Phi' * load);

first = links.i(find(~strcmp(links.kind, 'shaft'), 1));
if isempty(first)                           % a train without gears
    first = 1;
    drive.gear = 0;
end
prop = find(m.A(:, n) ~= 0, 1);
last = links.i(prop);
f1 = drive.n1_rpm / 60;
fp = f1 * abs(m.ratio(n));
Tp = abs(load(n));
x = [fp,                     last,  drive.gear * Tp                 % the last gear, f [Hz], rotor, T [N·m]
    drive.blades * fp,      n,     drive.prop * Tp                 % the blades
    2 * drive.blades * fp,  n,     drive.prop * Tp
    f1,                     first, drive.gear * drive.T1_Nm / abs(m.ratio(first))       % the first gear
    2 * f1,                 first, drive.gear / 2 * drive.T1_Nm / abs(m.ratio(first))];

at = M.f(:) ./ x(:, 1)';                      % the speeds where an excitation meets a mode
at = [linspace(drive.range(1), drive.range(2), 101), reshape(at(at > drive.range(1) & at < drive.range(2)), 1, [])];
part = zeros(numel(m.k), size(x, 1), numel(at));
for e = 1:size(x, 1)
    q = x(e, 1) * at ./ M.f(:);            % mode by speed
    H = 1 ./ (1 - q.^2 + 2i * drive.zeta * q);
    part(:, e, :) = abs(toTorque * (M.Phi(x(e, 2), :)' * x(e, 3) .* H));
end
[r.T, k] = max(sum(part, 2), [], 3);
if nargin > 3 && brief
    return
end
r.x = [table({'gear_last'; 'blades'; 'blades2'; 'gear_first'; 'gear_first2'}, 'VariableNames', {'name'}), ...
    array2table(x, 'VariableNames', {'f', 'rotor', 'T'})];
r.speed = at(k)';
r.which = arrayfun(@(q) find(part(q, :, k(q)) == max(part(q, :, k(q))), 1), (1:numel(m.k))');
end
