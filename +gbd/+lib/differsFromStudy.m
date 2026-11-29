function tf = differsFromStudy(S)
%DIFFERSFROMSTUDY Whether a design case leaves the T700 study its fixed assumptions are from.
%   tf = gbd.lib.differsFromStudy(S)
%
%   S holds parameter values under their ids (gbd.params.Registry toStruct, the params
%   of a gbd.run result). tf is true when the engine is not the study's (engine_id other
%   than study_t700) or a value the library fills differs from that of the study's
%   entries: the engine study_t700 (P_TO_kW, P_MC_kW, n_out_rpm, T_lim_Nm, K_transient,
%   n_cruise_pct; an empty cell is NaN, not given) and the propeller study_pc12 (D_prop_m,
%   prop_mass_kg, prop_Ip_kgm2, prop_blades). The M1 sizing keeps the load and layout
%   assumptions of the T700 study that are no parameters (legacy rgb_inputs: the 1P
%   moment, the bearing spans, the mission and the thrust spectrum, the accessory mass)
%   and does not scale them; the summary card of the app and the HTML report say so when
%   tf is true (dictionary text note_study_fixed). false for an S without these fields
%   (no values known).

engine = {'P_TO_kW', 'P_MC_kW', 'n_out_rpm', 'T_lim_Nm', 'K_transient', 'n_cruise_pct'};
propeller = {'D_prop_m', 'prop_mass_kg', 'prop_Ip_kgm2', 'prop_blades'};
columns = {'D_m', 'mass_kg', 'Ip_kgm2', 'blades'};            % of propellers.csv
tf = false;
if ~all(isfield(S, [{'engine_id'}, engine, propeller]))
    return
end
E = gbd.lib.engines();
E = E(E.id == "study_t700", :);
P = gbd.lib.propellers();
P = P(P.id == "study_pc12", :);
if ~strcmp(char(S.engine_id), 'study_t700')
    tf = true;
    return
end
for j = 1:numel(engine)
    if ~isequaln(double(S.(engine{j})), E.(engine{j}))
        tf = true;
        return
    end
end
for j = 1:numel(propeller)
    if ~isequaln(double(S.(propeller{j})), P.(columns{j}))
        tf = true;
        return
    end
end
end
