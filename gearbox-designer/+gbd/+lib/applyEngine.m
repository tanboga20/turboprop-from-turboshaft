function applyEngine(reg, id, T)
%APPLYENGINE Write an engine to the registry: its library entry and its own data.
%   gbd.lib.applyEngine(reg, id) writes what is known of the engine id of the engine library
%   and leaves no value of another engine behind:
%     - its ratings and limits, from its entry (gbd.lib.engines: P_TO_kW, P_MC_kW,
%       n_out_rpm, T_lim_Nm, K_transient, n_cruise_pct, T_corner_C) and its published rows
%       (gbd.lib.engineData: n_over_pct, n_cont_pct, T_transient_Nm). One that neither gives
%       goes back to where a new registry starts it: not given, unfilled, or its default;
%     - every other input its rows give (the mission, the 1P moment, the bearing life, the
%       layout), unless the user entered it (source 'kullanıcı'). The
%       rows of the mission go together: one step entered by the user keeps his mission;
%     - an input that holds a value of another engine, from its library entry, its rows or an
%       example of it, goes back to where a new registry starts it. The propeller chosen for
%       that other engine goes with it.
%   What the user entered, or a script, stays. So do the inputs of the flat rating (P_req_kW,
%   dT_hot_C, h_TO_m, flat_pct), unless they are an example's: the rules of the new engine
%   judge the rating again.
%   gbd.lib.applyEngine(reg, 'custom') writes no value and clears those of the engine before
%   in the same way; its ratings too stay when the user entered them.
%   The source of a value is "kütüphane: <id> (<source>)". engine_id itself is not written.
%   gbd.lib.applyEngine(reg, id, T) takes the entry from the table T instead, a table of
%   the form gbd.lib.engines returns (tests).
%   Error gbd:lib:unknown for an unknown id.

if nargin < 3
    T = gbd.lib.engines();
end
id = char(id);
custom = strcmp(id, 'custom');
k = find(T.id == id, 1);
if isempty(k) && ~custom
    error('gbd:lib:unknown', 'Bilinmeyen motor: %s.', id);
end
defs = gbd.params.definitions();
inputs = defs(~strcmp({defs.kind}, 'derived') & ~strcmp({defs.id}, 'engine_id'));
sources = arrayfun(@(d) reg.source(d.id), inputs, 'UniformOutput', false);
user = strcmp(sources, 'kullanıcı');

% what is known of the engine: value and source by input
known = struct();
ratings = {'P_TO_kW', 'P_MC_kW', 'n_out_rpm', 'T_lim_Nm', 'K_transient', 'n_cruise_pct', 'T_corner_C'};
if ~custom
    for p = ratings
        if ~isnan(T.(p{1})(k))
            known.(p{1}) = {T.(p{1})(k), T.source(k)};
        end
    end
end
for d = gbd.lib.engineData(id)
    if any(strcmp({inputs.id}, d.quantity)) && ~isfield(known, d.quantity)
        known.(d.quantity) = {d.value, d.source};
    end
end
ratings = [ratings, {'n_over_pct', 'n_cont_pct', 'T_transient_Nm'}];
mission = startsWith({inputs.id}, 'mission_');
if any(user & mission)
    user = user | mission;
end

% the values another engine left: its own, its examples', and the propeller chosen for it
propellers = cellstr(gbd.lib.propellers().id)';
from = regexp(sources, '^(?:kütüphane|örnek): (\S+) \(', 'tokens', 'once');
from = cellfun(@(t) strjoin(t, ''), from, 'UniformOutput', false);
fromPropeller = ismember(from, propellers);
other = ~cellfun(@isempty, from) & ~fromPropeller & ~strcmp(from, id);
if any(other)
    other = other | fromPropeller;
end
other = other | startsWith(sources, gbd.agb.fromBox());         % the room of the box of the engine before

for j = 1:numel(inputs)
    d = inputs(j);
    rating = any(strcmp(d.id, ratings));
    if isfield(known, d.id) && (rating || ~user(j))
        reg.set(d.id, known.(d.id){1}, sprintf('kütüphane: %s (%s)', id, known.(d.id){2}));
    elseif (rating && ~(custom && (user(j) || strcmp(sources{j}, 'betik')))) || other(j)
        resetInput(reg, d);
    end
end
end
