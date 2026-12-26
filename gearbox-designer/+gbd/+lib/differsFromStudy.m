function tf = differsFromStudy(S, arch)
%DIFFERSFROMSTUDY Whether a design case leaves the case of the T700 example.
%   tf = gbd.lib.differsFromStudy(S)
%   tf = gbd.lib.differsFromStudy(S, arch)
%
%   S holds parameter values under their ids (gbd.params.Registry toStruct, the params
%   of a gbd.run result). tf is true when the engine is not the example's (engine_id other
%   than study_t700), when a value the library fills differs from that of the example's
%   entries: the engine study_t700 (P_TO_kW, P_MC_kW, n_out_rpm, T_lim_Nm, K_transient,
%   n_cruise_pct; an empty cell is NaN, not given) and the propeller study_pc12 (D_prop_m,
%   prop_mass_kg, prop_Ip_kgm2, prop_blades), or when the propeller speed n_prop_rpm or
%   the thrust thrust_N differs from the example's (gbd.lib.studyCase: the 1P moment and
%   the spans of the example belong to its propeller at 1700 rpm and 20 kN), or when S
%   gives a flat rating flat_pct (the example uses the engine at its own rating; a run of
%   an earlier version, without the field, gives none). arch, the
%   code of the architecture shown (res.arch of gbd.run), makes tf true as well when it
%   is given, not empty and not 'M1', the layout of the example.
%   The mission, the propeller loads and the spans of the example belong to its own power,
%   propeller and layout: when they are kept for a case that leaves it, gbd.lib.dataNotice
%   says so. Without arch, or with '' (no architecture shown), only S counts; S without
%   these fields (no values known) is false then.

if nargin > 1 && ~isempty(char(arch)) && ~strcmp(char(arch), 'M1')
    tf = true;
    return
end
tf = false;
engine = {'P_TO_kW', 'P_MC_kW', 'n_out_rpm', 'T_lim_Nm', 'K_transient', 'n_cruise_pct'};
propeller = {'D_prop_m', 'prop_mass_kg', 'prop_Ip_kgm2', 'prop_blades'};
columns = {'D_m', 'mass_kg', 'Ip_kgm2', 'blades'};            % of propellers.csv
study = {'n_prop_rpm', 'thrust_N'};                           % of gbd.lib.studyCase
if ~all(isfield(S, [{'engine_id'}, engine, propeller, study]))
    return
end
E = gbd.lib.engines();
E = E(E.id == "study_t700", :);
P = gbd.lib.propellers();
P = P(P.id == "study_pc12", :);
C = gbd.lib.studyCase();
if ~strcmp(char(S.engine_id), 'study_t700') || (isfield(S, 'flat_pct') && any(~isnan(double(S.flat_pct))))
    tf = true;
    return
end
values = [cellfun(@(id) E.(id), engine, 'UniformOutput', false), ...
    cellfun(@(id) P.(id), columns, 'UniformOutput', false), ...
    cellfun(@(id) C.(id), study, 'UniformOutput', false)];
ids = [engine, propeller, study];
for j = 1:numel(ids)
    if ~isequaln(double(S.(ids{j})), values{j})
        tf = true;
        return
    end
end
end
