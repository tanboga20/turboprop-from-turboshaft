function C = originChanges(values_a, sources_a, values_b, sources_b)
%ORIGINCHANGES The engine values that come from another source in the later of two designs.
%   C = gbd.lib.originChanges(values_a, sources_a, values_b, sources_b) takes the parameter
%   values and source texts of an earlier design a and a later one b (params and sources of
%   a gbd.run result or a digest) and gives a 1xK struct array, one element per quantity of
%   gbd.lib.origins whose origin differs: id, name_tr, name_en, origin_a, origin_b,
%   source_a, source_b. The steps of the mission are one quantity. A design of a version
%   that did not ask for this data (no mission_mode) has no origins, and C is empty.
C = reshape(struct('id', {}, 'name_tr', {}, 'name_en', {}, 'origin_a', {}, 'origin_b', {}, ...
    'source_a', {}, 'source_b', {}), 1, 0);
if ~asked(values_a) || ~asked(values_b)
    return
end
A = gbd.lib.origins(values_a, sources_a);
B = gbd.lib.origins(values_b, sources_b);
for k = 1:numel(A)
    id = A(k).id;
    twin = strcmp(id, 'mission_T') || strcmp(id, 'mission_F_N') && strcmp(A(k).origin, 'continuous') ...
        || strcmp(id, 'mission_F_N') && strcmp(B(k).origin, 'continuous');
    if strcmp(A(k).origin, B(k).origin) || twin     % said with the time shares
        continue
    end
    C(end + 1) = struct('id', id, 'name_tr', gbd.ui.str(['owndata_name_' id], 'tr'), ...
        'name_en', gbd.ui.str(['owndata_name_' id], 'en'), 'origin_a', A(k).origin, ...
        'origin_b', B(k).origin, 'source_a', A(k).source, 'source_b', B(k).source); %#ok<AGROW>
end
end

function tf = asked(values)
% Whether a design holds what the origins read; a digest of an earlier version may not.
tf = isstruct(values) && all(isfield(values, {'mission_mode', 'onep_mode', 'engine_id', 'T_transient_Nm', ...
    'K_transient', 'K_use', 'thrust_use_N', 'prop_Ip_use', 'M_1P_use_Nm', 'n_over_pct', 'n_cont_pct', ...
    'mission_t', 'mission_T', 'mission_F_N', 'prop_cg_mm', 'L10_req_h', 'overhang_mm', ...
    'span_prop_mm', 'span_stage_mm'})) && ~isempty(values.mission_mode);
end
