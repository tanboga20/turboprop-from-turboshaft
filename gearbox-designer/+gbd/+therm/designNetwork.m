function [N, info] = designNetwork(res, P, op, K)
%DESIGNNETWORK The thermal network of a design at one operating point.
%   [N, info] = gbd.therm.designNetwork(res, P, op, K)
%     res   a gbd.run result with a design
%     P     its part plan (gbd.cad.partPlan), or the parts read from it (gbd.therm.bodies),
%           which saves time when the same design is asked for many times
%     op    the operating point, a struct with any of the fields
%             f_T, f_n   shares of the maximum continuous power and of the speeds [-], 1
%                        (gbd.calc.efficiency.designLosses)
%             flows      the oil of each part (gbd.therm.oilFlows); by default that of the
%                        lubrication calculator
%             flow       share of that oil that flows [-], 1
%             T_feed, T_air   temperature of the oil at the inlet and of the air around the
%                        housing [°C]; by default those of flows
%             T_engine   temperature of the engine flange [°C]; [] (default): it passes no heat
%             T_loss     the oil temperature the losses are taken at [°C]; [] (default): the
%                        mean of inlet and sump, found by repeating the solution until it
%                        moves by less than 0.1 K
%             Ra, XL, f0, f1, P_extra_W   of designLosses
%             heat       true: the nodes with their heat alone (gbd.therm.assemble)
%             lossOf     a function D = lossOf(q) in place of designLosses(res, q), for a
%                        caller that keeps results it asks for again (gbd.therm.states)
%     K     the coefficients, a struct with values by the ids of gbd.therm.coef; those left
%           out are at their middle value
%   N is the network (gbd.therm.assemble), ready for gbd.therm.solve. info has the fields
%     losses    the output of designLosses it was made with
%     T_loss    the oil temperature of these losses [°C]
%     flows, op, K      as used
%     solution  the steady solution, [] when T_loss was given
%     steps     the number of repetitions, 50 at most
%     converged false when the losses and the oil did not agree within 0.1 K by then, which
%               thick oil in a small flow can do
%     bodies    the parts, to be given as P the next time
%     node      struct array over the nodes of N: id, part (its name in the part plan, '' for
%               none), label_tr, label_en
%   The coefficients are those of a running gearbox and do not follow the speed: at the idle
%   the range of each covers that. They do not hold for a hot gearbox that stands still.
%   Loads and speeds are those of the design. A loss that cannot be evaluated makes no heat
%   here; info.losses.missing names it.

res = slim(res);
B = P;
if ~isfield(P, 'mesh')
    B = gbd.therm.bodies(res, P);
end
x = struct('f_T', 1, 'f_n', 1, 'flows', [], 'flow', 1, 'T_feed', [], 'T_air', [], 'T_engine', [], 'T_loss', [], 'heat', false, ...
    'lossOf', @(q) gbd.calc.efficiency.designLosses(res, q));
extra = struct();
for f = reshape(fieldnames(op), 1, [])
    if any(strcmp(f{1}, {'Ra', 'XL', 'f0', 'f1', 'P_extra_W'}))
        extra.(f{1}) = op.(f{1});
    else
        x.(f{1}) = op.(f{1});
    end
end
if isempty(x.flows)
    x.flows = gbd.therm.oilFlows(res);
end
for f = {'T_feed', 'T_air'}
    if isempty(x.(f{1}))
        x.(f{1}) = x.flows.(f{1});
    end
end
mid = gbd.therm.coef();
full = cell2struct(num2cell(mid.mid), cellstr(mid.id), 1);
if nargin > 3 && ~isempty(K)
    for f = reshape(fieldnames(K), 1, [])
        full.(f{1}) = K.(f{1});
    end
end

oil = struct('heat', x.heat, 'T_feed', x.T_feed, 'T_air', x.T_air, 'T_engine', x.T_engine, 'leak', x.flow * x.flows.leak, ...
    'C_feed', x.flows.C_feed, 'C_sump', x.flows.C_sump, 'f_T', x.f_T, 'f_n', x.f_n, ...
    'mcp', structfun(@(c) x.flow * c, x.flows.mcp, 'UniformOutput', false));
loss = extra;
[loss.f_T, loss.f_n, loss.oil] = deal(x.f_T, x.f_n, x.flows.oil);
r = [];
converged = true;
T = x.T_loss;
steps = 0;
if ~isempty(T)
    loss.T_oil = T;
    D = x.lossOf(loss);
    N = gbd.therm.assemble(B, D.items, oil, full);
else
    T = x.T_feed + 10;
    while true
        loss.T_oil = T;
        D = x.lossOf(loss);
        N = gbd.therm.assemble(B, D.items, oil, full);
        r = gbd.therm.solve(N);
        steps = steps + 1;
        off = (x.T_feed + r.T(strcmp(r.id, 'sump'))) / 2 - T;
        if abs(off) < 0.1 || steps == 50
            break
        end
        T = T + off / (1 + floor(steps / 5));       % shorter steps where it swings
    end
    converged = abs(off) < 0.1;
end
if nargout > 1
    info = struct('losses', D, 'T_loss', T, 'flows', x.flows, 'op', x, 'K', full, 'solution', r, 'steps', steps, 'converged', converged, ...
        'bodies', B, 'node', labels(N, B));
end
end

function L = labels(N, B)
% The name of each node in both languages, from the names of the parts. A design asks for the same nodes at
% hundreds of operating points, so the names of the last ones are kept.
persistent known first
if isempty(known) || ~isequal({known.id}, reshape(N.id, 1, []))
    [known, first] = named(N.id);
end
L = known;
[has, at] = ismember(first, {B.bearing.id});
if any(has)
    [L(has).part] = B.bearing(at(has)).part;
end
end

function [L, first] = named(ids)
% The names, with the part of the plan each node belongs to, and the first word of each id.
own = {'air', 'feed', 'mist', 'sump', 'engine'};
L = struct('id', ids, 'part', '', 'label_tr', '', 'label_en', '').';
first = cell(size(L));
for k = 1:numel(L)
    id = L(k).id;
    word = regexp(id, '^(\w+)([.@]?)(\w*)$', 'tokens', 'once');
    region = regexp(id, '^(case\.[a-z]+|thrown)_?(\d*)$', 'tokens', 'once');
    if any(strcmp(own, id))
        t = gbd.calc.shared.say(['therm_node_' id]);
    elseif ~isempty(region)
        t = gbd.calc.shared.say(['therm_node_' strrep(region{1}, '.', '_')]);
        if ~isempty(region{2})
            t = strcat(t, {' '}, region{2});
        end
    elseif startsWith(id, 'boss_')
        word{1} = regexprep(id, '^boss_', 'brg_');
        t = gbd.calc.shared.say('therm_node_boss', nameOf(word{1}));
    else
        [t, L(k).part] = nameOf(word{1});
        if strcmp(word{2}, '@')
            t = gbd.calc.shared.say('therm_node_at', t, nameOf(word{3}));
        elseif strcmp(word{2}, '.') && ~(startsWith(id, 'planet_rollers') && strcmp(word{3}, 'roller'))
            t = gbd.calc.shared.say(['therm_node_' word{3}], t);
        end
    end
    first{k} = word{1};
    [L(k).label_tr, L(k).label_en] = t{:};
end
end

function [t, part] = nameOf(id)
% The name of a part of the plan, with its place along the shaft; part its name in the plan.
word = regexp(id, '^(.*?)(\d?)(_rear|_front|_in|_out)?$', 'tokens', 'once');
part = [word{1:2}];
if any(strcmp(word{1}, {'planet_film', 'flange', 'spline_'}))
    t = gbd.calc.shared.say(['therm_node_' regexprep(word{1}, '_$', '')]);
    part = '';
    if ~strcmp(word{1}, 'planet_film')
        return
    end
else
    t = gbd.calc.shared.say(['cad_part_' word{1}]);
end
if ~isempty(word{2})
    stage = str2double(word{2});
    t = strcat(t, {' '}, {sprintf(gbd.ui.str('cad_stage_suffix', 'tr'), stage), ...
        sprintf(gbd.ui.str('cad_stage_suffix', 'en'), stage)});
end
if ~isempty(word{3})
    t = strcat(t, {', '}, gbd.calc.shared.say(['therm_place' word{3}]));
end
end
