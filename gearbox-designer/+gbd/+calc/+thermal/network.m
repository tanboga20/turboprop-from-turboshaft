function [N, info] = network(M, op, K)
%NETWORK The thermal network of the page at one operating point.
%   [N, info] = gbd.calc.thermal.network(M, op, K) for M of gbd.calc.thermal.readTables, the
%   operating point op (f_T, f_n, flow, T_feed, T_air, T_engine, T_loss, flows.oil and T_ref,
%   the oil temperature the heats of the table belong to) and the coefficients K. N and info
%   are those of gbd.therm.designNetwork (losses with P_loss and Q, a column per cause).
%   The heats of the table are those of the maximum continuous power. At another point they
%   follow the relations of gbd.calc.efficiency, with the shares f_T of the torque and f_n of
%   the speeds and the viscosities at the oil temperature T:
%     teeth that slide     f_T^1.2 f_n^0.8 eta^-0.05     (Ohlendorf and Schlenk)
%     load on a bearing    f_n sqrt((f_T Q_t)² + Q_f²)   (Palmgren, M1), Q_t the part that follows
%                          the torque and Q_f the rest, for a planet its centrifugal force: f_n² Q_f
%     drag of its oil      f_n^(5/3) nu^(2/3)            (Palmgren, M0)
%     windage              f_n^2.8 (0.028 eta + 0.019)^0.2   (Anderson and Loewenthal)
%     film of a plain bearing   f_n^2                    (Petroff: at one film temperature)
%   The last line is an approximation of the app: gbd.calc.efficiency solves the film anew at every point.
%   The contacts of the teeth and of the rollers follow gbd.therm.meshContact and
%   gbd.therm.rollerContact: the width of a band goes with the root of the load, the area of
%   an ellipse (type 'ball' in the table of the bearings) with its power 2/3. The load on the
%   rollers is read from the heat that comes from it, at the two places the link joins.

N = M.N;
c = gbd.therm.coef();
full = cell2struct(num2cell(c.mid), cellstr(c.id), 1);
for f = reshape(fieldnames(K), 1, [])
    full.(f{1}) = K.(f{1});
end
load = @(q, part, f_T, f_n) hypot(f_T * q(:, 1), q(:, 2) .* f_n.^(2 * startsWith(part, 'planet')));
force = ones(numel(N.link.G), 1);           % on each contact, over that of the table
force(strcmp(N.link.coef, 'mesh_film')) = op.f_T;
for k = find(strcmp(N.link.coef, 'roller_film')).'
    on = [N.link.from(k), N.link.to(k)];
    was = sum(load(M.Q(on, 2:3), M.part(on), 1, 1));
    if was > 0
        force(k) = sum(load(M.Q(on, 2:3), M.part(on), op.f_T, op.f_n)) / was;
    end
end
touch = ismember(N.link.coef, {'mesh_film', 'roller_film'});
ball = [M.bearings(strcmp({M.bearings.type}, 'ball')).nw];
ball = 1 * (ismember(N.link.from(touch), ball) | ismember(N.link.to(touch), ball));
N.link.A(touch) = N.link.A(touch) .* force(touch).^(1 / 2 + ball / 6);
N.link.R(touch) = N.link.R(touch) .* force(touch).^(-1 / 4 - ball / 4) * op.f_n^-0.5;
shut = touch & (force == 0 | op.f_n == 0);
[N.link.A(shut), N.link.R(shut)] = deal(0);
N.T(strcmp(N.id, 'feed')) = op.T_feed;
N.T(strcmp(N.id, 'air')) = op.T_air;
if ~isempty(M.engine)
    N.T(M.engine) = op.T_air;
    on = N.link.from == M.engine | N.link.to == M.engine;
    if isempty(op.T_engine)
        N.link.A(on) = 0;                   % insulated
    else
        N.T(M.engine) = op.T_engine;
    end
end
N.stream.c = N.stream.c * op.flow;
N = gbd.therm.retune(N, full);
ref = gbd.calc.shared.oil(op.flows.oil, op.T_ref);

T = [];
if isfield(op, 'T_loss')
    T = op.T_loss;
end
r = [];
converged = true;
if isempty(T)
    T = op.T_feed + 10;
    sump = strcmp(N.id, 'sump');
    for step = 1:50
        N.Q = sum(heat(T), 2);
        r = gbd.therm.solve(N);
        off = (op.T_feed + r.T(sump)) / 2 - T;
        converged = abs(off) < 0.1;
        if converged
            break
        end
        T = T + off / (1 + floor(step / 5));    % shorter steps where it swings
    end
end
Q = heat(T);
N.Q = sum(Q, 2);
if nargout > 1
    info = struct('losses', struct('P_loss', sum(N.Q), 'Q', Q), 'T_loss', T, 'solution', r, 'converged', converged, ...
        'node', struct('id', N.id, 'label_tr', M.label(:, 1), 'label_en', M.label(:, 2)).');
end

    function Q = heat(T)
        o = gbd.calc.shared.oil(op.flows.oil, T);
        mist = @(eta) (0.028 * eta + 0.019)^0.2;
        Q = [M.Q(:, 1), load(M.Q(:, 2:3), M.part, op.f_T, op.f_n), M.Q(:, 4:6)] .* [op.f_T^1.2 * op.f_n^0.8 * (o.eta / ref.eta)^-0.05, op.f_n, ...
            op.f_n^(5 / 3) * (o.nu / ref.nu)^(2 / 3), op.f_n^2.8 * mist(o.eta) / mist(ref.eta), op.f_n^2];
    end
end
