function F = oilFlows(res, lube)
%OILFLOWS The oil each part of a design gets, from the lubrication calculator.
%   F = gbd.therm.oilFlows(res) runs gbd.calc.lube.compute with the inputs of the design
%   (gbd.calc.lube.designSets) and its defaults for the rest.
%   F = gbd.therm.oilFlows(res, lube) takes the fields of lube in place of those, the inputs
%   the user has on that page.
%   F has the fields
%     mcp       flow times specific heat [W/K] of each loss with a feed of its own, a struct
%               by the part of gbd.calc.efficiency.designLosses. The ring meshes of a
%               planetary stage have none: they run on the oil thrown off the sun meshes
%     leak      the same of the leakage and the other users, which pass no part
%     Q_Lmin    the flow of all of it [L/min]
%     margin    flow of the pump over the flow needed [-]
%     T_feed, T_air   temperature of the oil at the inlet and of the air around [°C]
%     oil       id of the oil (gbd.calc.shared.oil)
%     C_feed, C_sump  heat capacity of the oil in the tank and in the housing [J/K]
%     lube      the inputs used
%   Error gbd:therm:oil when the calculator has no flow for a part; the text names why.

if nargin < 2
    lube = [];
end
now = {res.arch, res.R.best, res.R.in, res.params, gbd.size.oilOf(res), gbd.calc.shared.detailOf(res), gbd.size.linerHeat(res), lube};
F = gbd.calc.shared.remember('oil_flows', now, @() flowsOf(res, lube));
end

function F = flowsOf(res, lube)
sets = gbd.calc.lube.designSets(res);
in = gbd.calc.shared.standard('lube');
if ~isempty(sets)
    for f = reshape(fieldnames(sets(1).values), 1, [])
        in.(f{1}) = sets(1).values.(f{1});
    end
end
if ~isempty(lube)
    for f = reshape(fieldnames(lube), 1, [])
        in.(f{1}) = lube.(f{1});
    end
end
part = feeds(res);
out = gbd.calc.lube.compute(in);
Q = nan(1, numel(part));
for k = 1:numel(part)
    Q(k) = rowOf(out, sprintf('Q_%d', k), 0);
end
[need, rho] = deal(rowOf(out, 'Q_need', NaN), rowOf(out, 'rho', NaN));
if isempty(part) || isnan(need) || height(in.lube_heat) ~= numel(part)
    error('gbd:therm:oil', '%s', strjoin(gbd.calc.shared.say('therm_no_oil', {out.summary_tr, out.summary_en}), ' / '));
end
oil = gbd.calc.shared.oil(char(in.lube_oil), in.Tin_C);
wk = rho * oil.cp / 6e4;                    % W/K per L/min
F = struct('mcp', struct(), 'leak', wk * (need - sum(Q)), 'Q_Lmin', need, 'margin', in.margin, ...
    'T_feed', in.Tin_C, 'T_air', in.Tair_C, 'oil', char(in.lube_oil), 'C_feed', 0, ...
    'C_sump', in.Vheld_L / 1000 * rho * oil.cp, 'lube', in);
for k = 1:numel(part)
    if Q(k) > 0
        F.mcp.(part{k}) = wk * Q(k);
    end
end
V_oil = rowOf(out, 'V_tank', 0) * (1 - in.exp_pct / 100);
F.C_feed = max(0, V_oil - in.Vheld_L) / 1000 * rho * oil.cp;
end

function part = feeds(res)
% The loss of each row of the heat table, in the order gbd.calc.lube.designSets writes them.
D = gbd.calc.efficiency.designLosses(res);
part = {};
mesh = {};
for t = D.items
    if any(strcmp(t.kind, {'mesh', 'windage'}))
        name = regexprep(t.part, '_pr$', '_sp');
        if any(strcmp(mesh, name) | strcmp(mesh, [name '_sp']))
            continue
        end
    end
    part{end + 1} = t.part; %#ok<AGROW>
    mesh{end + 1} = ''; %#ok<AGROW>
    if strcmp(t.kind, 'mesh')
        mesh{end} = t.part;
    end
end
end

function x = rowOf(out, id, none)
% The value of a result row, none when the calculator has left it out.
k = strcmp({out.rows.id}, id);
x = none;
if any(k)
    x = out.rows(k).value;
end
end
