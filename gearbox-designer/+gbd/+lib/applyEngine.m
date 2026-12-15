function applyEngine(reg, id, T)
%APPLYENGINE Write an engine library entry to the registry.
%   gbd.lib.applyEngine(reg, id) sets P_TO_kW, P_MC_kW, n_out_rpm, T_lim_Nm, K_transient,
%   n_cruise_pct and T_corner_C (the flat rating temperature) from the entry id of the
%   engine library (gbd.lib.engines), with the source "kütüphane: <id> (<source>)". An
%   empty cell resets its parameter to where a new registry starts it, so no value of an
%   earlier choice stays in force: an optional input (T_lim_Nm, T_corner_C) becomes not
%   given (NaN, source ''), an input with a default (K_transient, n_cruise_pct) takes that
%   default with the source 'varsayılan', any other input becomes unfilled. The inputs of
%   the aircraft and the rating chosen (P_req_kW, dT_hot_C, h_TO_m, flat_pct) stay: the
%   rules of the new engine judge the rating again.
%   gbd.lib.applyEngine(reg, id, T) takes the entry from the table T instead, a table of
%   the form gbd.lib.engines returns (tests).
%   Error gbd:lib:unknown for an unknown id.
if nargin < 3
    T = gbd.lib.engines();
end
k = find(T.id == string(id), 1);
if isempty(k)
    error('gbd:lib:unknown', 'Bilinmeyen motor: %s.', string(id));
end
src = sprintf('kütüphane: %s (%s)', T.id(k), T.source(k));
defs = gbd.params.definitions();
for p = {'P_TO_kW', 'P_MC_kW', 'n_out_rpm', 'T_lim_Nm', 'K_transient', 'n_cruise_pct', 'T_corner_C'}
    v = T.(p{1})(k);
    if isnan(v)
        resetInput(reg, defs(strcmp({defs.id}, p{1})));
    else
        reg.set(p{1}, v, src);
    end
end
end
