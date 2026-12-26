function html = symbolHtml(name, lang)
%SYMBOLHTML A parameter id or a trace symbol as HTML for a reader.
%   html = gbd.ui.symbolHtml(name) is the symbol of name, typeset. For a parameter id of
%   gbd.params.definitions it is the symbol the calculation trace writes for that
%   parameter (n_prop_rpm: n<sub>prop</sub>, M_tip_max: M<sub>tip,max</sub>, D_prop_m:
%   D), '' for an input without one (the choices, MTOW_kg, offset_min_mm). Any other
%   name is read as a trace symbol: the text after its first underscore is its
%   subscript, a further underscore a comma (u_1,min: u<sub>1,min</sub>; n_hunt_1:
%   n<sub>hunt,1</sub>); a symbol without an underscore, with the tag of a stage after a
%   comma, has that tag as its subscript (N,2: N<sub>2</sub>, the planet count of the
%   second stage); a LaTeX symbol has its subscripts and superscripts in braces or
%   of one character (M_{tip,max}, x^2); Greek letters are characters in both (\Delta:
%   Δ, \omega_{out}: ω<sub>out</sub>, \varphi: φ).
%   html = gbd.ui.symbolHtml(id, lang) names parameter id for a reader in lang ('tr' or
%   'en'): its label from gbd.params.definitions, a symbol written in it typeset too
%   (S_H: S<sub>H</sub>), then its symbol in parentheses where it has one ('Pervane
%   devri (n<sub>prop</sub>)'); a name that is no parameter id gives its symbol as above.
%   The text is escaped (gbd.ui.esc). The app writes every input of a conflict with this
%   function: the conflict list of each step (gbd.ui.conflictHtml) and its status line.
%   Error gbd:ui:lang when lang is not 'tr' or 'en'.

persistent defs symbols
if isempty(defs)
    defs = gbd.params.definitions();
    symbols = symbolTable();
end
name = char(name);
k = find(strcmp({defs.id}, name), 1);
if isempty(k)
    html = typeset(name);
    return
end
html = '';
if isfield(symbols, name)
    html = typeset(symbols.(name));
end
if nargin > 1
    lang = checkLang(lang);
    label = defs(k).(['label_' lang]);
    [words, between] = regexp(label, '[A-Za-z]+_[A-Za-z0-9,]+', 'match', 'split');
    label = gbd.ui.esc(between{1});             % a symbol in the label typeset too (S_H)
    for m = 1:numel(words)
        label = [label typeset(words{m}) gbd.ui.esc(between{m + 1})]; %#ok<AGROW>
    end
    if isempty(html)
        html = label;
    else
        html = sprintf('%s (%s)', label, html);
    end
end
end

function S = symbolTable()
% The symbol of each parameter as the calculation trace writes it (trace symbols:
% subscript after the first underscore), the derived values as their formulas do.
S = struct( ...
    'P_TO_kW', 'P_TO', 'P_MC_kW', 'P_MC', 'n_out_rpm', 'n_out', 'T_lim_Nm', 'T_lim', ...
    'n_over_pct', 'n_over', 'n_cont_pct', 'n_cont', 'T_transient_Nm', 'T_tr,lim', 'K_use', 'K_use', ...
    'S_wing_m2', 'S_w', 'b_wing_m', 'b_w', 'V_climb_kmh', 'V_climb', ...
    'K_transient', 'K_tr', 'P_req_kW', 'P_req', 'dT_hot_C', 'ΔT_hot', 'h_TO_m', 'h_TO', ...
    'T_corner_C', 'T_c', 'flat_pct', 'r_flat', 'P_rated_kW', 'P_rated', ...
    'T_lim_rated_Nm', 'T_lim,rated', 'flat_pct_min', 'r_flat,min', 'flat_pct_max', 'r_flat,max', ...
    'D_prop_m', 'D', 'M_tip_max', 'M_tip,max', ...
    'M_tip_static_max', 'M_tip,0,max', 'n_cruise_pct', 'n_cr', 'V_cruise_kmh', 'V_cruise', ...
    'h_cruise_m', 'h', 'omega_out_rads', '\omega_{out}', 'T_TO_Nm', 'T_TO', 'T_MC_Nm', 'T_MC', ...
    'T_design_Nm', 'T_design', 'a_cruise_ms', 'a', 'n_prop_max_rpm', 'n_prop,max', ...
    'i_min', 'i_min', 'n_prop_rpm', 'n_prop', 'prop_mass_kg', 'm_p', 'prop_Ip_kgm2', 'I_p', ...
    'prop_chord_mm', 'c_b', 'prop_cg_mm', 'a_cg', 'mission_t', 't_j', 'mission_T', 'τ_j', ...
    'mission_F_N', 'F_j', 'mission_V_kmh', 'V_j', 'mission_h_m', 'h_j', 'M_1P_Nm', 'M_1P', 'M_shaft_Nm', 'M_shaft', ...
    'gyro_yaw_rads', 'Ω_yaw', 'gyro_pitch_rads', 'Ω_pitch', 'gyro_nz', 'n_z', ...
    'gyro_yaw_use', 'Ω_yaw,use', 'gyro_pitch_use', 'Ω_pitch,use', 'gyro_nz_use', 'n_use', ...
    'overhang_mm', 'a_p', 'span_prop_mm', 'L_p', 'span_stage_mm', 'ΔL_1', ...
    'thrust_use_N', 'F_use', 'prop_Ip_use', 'I_use', 'M_1P_use_Nm', 'M_use', ...
    'prop_blades', 'B', 'thrust_N', 'F_thrust', 'L10_req_h', 'L_10,req', 'planet_counts', 'N', ...
    'm_min_mm', 'm_n,min', 'face_width_ratio', 'ψ', 'planet_rim_m', 's_R,P', 'ring_rim_m', 's_R,H', 'web_ratio', 'b_s/b', ...
    'p_plain_MPa', 'p_lim', 'T_oil_in_C', 'T_en', 'T_oil_out_C', 'T_ex,lim', ...
    'K_gamma_3', 'K_γ,3', 'K_gamma_4', 'K_γ,4', 'K_gamma_5', 'K_γ,5', ...
    'planet_play_um', 'S_0', 'case_tilt_mrad', 'ψ_h', 'T_brg_C', 'T_b', 'brg_steel_a', 'a_S', ...
    'i_total', 'i', 'T_prop_Nm', 'T_prop', 'M_tip_cruise', 'M_tip', 'M_tip_static', 'M_tip,0', ...
    'M_gyro_Nm', 'M_gyro', 'SH_min', 'S_H,min', 'SF_min', 'S_F,min');
end

function s = typeset(name)
% A trace or LaTeX symbol in HTML: sub- and superscripts, Greek letters as characters.
tex = any(name == '{') || any(name == '\');
s = gbd.ui.esc(name);
greek = {'varepsilon', 'ε'; 'varphi', 'φ'; 'vartheta', 'θ'; 'alpha', 'α'; 'beta', 'β'; ...
    'gamma', 'γ'; 'delta', 'δ'; 'epsilon', 'ε'; 'zeta', 'ζ'; ...
    'eta', 'η'; 'theta', 'θ'; 'kappa', 'κ'; 'lambda', 'λ'; 'mu', 'μ'; 'nu', 'ν'; 'xi', 'ξ'; ...
    'pi', 'π'; 'rho', 'ρ'; 'sigma', 'σ'; 'tau', 'τ'; 'phi', 'φ'; 'chi', 'χ'; 'psi', 'ψ'; ...
    'omega', 'ω'; 'Gamma', 'Γ'; 'Delta', 'Δ'; 'Theta', 'Θ'; 'Lambda', 'Λ'; 'Xi', 'Ξ'; ...
    'Pi', 'Π'; 'Sigma', 'Σ'; 'Phi', 'Φ'; 'Psi', 'Ψ'; 'Omega', 'Ω'; ...
    'rightarrow', '→'; 'pm', '±'; 'circ', '°'};                   % and the signs a symbol may be
for g = 1:size(greek, 1)
    s = regexprep(s, ['\\' greek{g, 1} '(?![a-zA-Z])'], greek{g, 2});
end
if tex
    s = regexprep(s, '_\{([^{}]*)\}', '<sub>$1</sub>');
    s = regexprep(s, '\^\{([^{}]*)\}', '<sup>$1</sup>');
    s = regexprep(s, '_([^\s{}<])', '<sub>$1</sub>');
    s = regexprep(s, '\^([^\s{}<])', '<sup>$1</sup>');
    s = regexprep(s, '\\[a-zA-Z]+\s*', '');            % other commands lose their name
    s = regexprep(s, '[{}]', '');
    return
end
k = find(s == '_', 1);
if isempty(k) && ~isempty(regexp(s, '^[^,]+(,\d+)+$', 'once'))   % a stage tag: N,2
    k = find(s == ',', 1);
end
if ~isempty(k)
    s = [s(1:k - 1) '<sub>' strrep(s(k + 1:end), '_', ',') '</sub>'];
end
s = regexprep(s, '\^(\w+)', '<sup>$1</sup>');
end
