function applyEngine(reg, id)
%APPLYENGINE Write an engine library entry to the registry.
%   Sets P_TO_kW, P_MC_kW, n_out_rpm and, when not empty in the library, T_lim_Nm,
%   K_transient and n_cruise_pct, with source "kütüphane: <id> (<source>)".
%   Error gbd:lib:unknown for an unknown id.
T = gbd.lib.engines();
k = find(T.id == string(id), 1);
if isempty(k)
    error('gbd:lib:unknown', 'Bilinmeyen motor: %s.', string(id));
end
src = sprintf('kütüphane: %s (%s)', T.id(k), T.source(k));
cols = {'P_TO_kW', 'P_TO_kW'; 'P_MC_kW', 'P_MC_kW'; 'n_out_rpm', 'n_out_rpm'; ...
        'T_lim_Nm', 'T_lim_Nm'; 'K_transient', 'K_transient'; 'n_cruise_pct', 'n_cruise_pct'};
for j = 1:size(cols, 1)
    v = T.(cols{j, 1})(k);
    if ~isnan(v)
        reg.set(cols{j, 2}, v, src);
    end
end
end
