function R = ownData(reg, lang)
%OWNDATA The engine's own data of a design, what is missing first, as a page shows them.
%   R = gbd.lib.ownData(reg, lang) takes the inputs of a design (gbd.params.Registry) and
%   gives a 1xK struct array, one element per quantity that belongs to the engine and its
%   installation (gbd.lib.origins), with the fields
%     id         the quantity, 'mission' for the steps of the mission
%     name       its name in lang
%     group      'blocks'     a run waits for it: nothing can stand in for it by itself
%                'open'       not known; the check that needs it is not made
%                'estimated'  an estimate, an upper bound or a rule stands in
%                'without'    left out by the decision of the user
%                'known'      a value is given, or the design's own shaft gives it
%     value      the value as text, '' for none
%     origin     its code of gbd.lib.origins
%     source     its source as a reader sees it, '' for none
%     effect     what it affects; '' for a known one
%     where      where one finds it; '' for a known one
%     now        what is used now, with the method of an estimate; '' for a known one
%     ways       what the user can do, a cellstr of 'enter', 'estimate', 'usual',
%                'without', 'continuous', 'left_out' and 'undo'
%     field      the input that 'enter' goes to
%     lacks      ids of the inputs an estimate still needs, {} for none
%     decided    the user has decided on it
%   The groups come in the order above. No engine chosen: R is empty.

R = reshape(struct('id', {}, 'name', {}, 'group', {}, 'value', {}, 'origin', {}, 'source', {}, 'effect', {}, ...
    'where', {}, 'now', {}, 'ways', {}, 'field', {}, 'lacks', {}, 'decided', {}), 1, 0);
S = reg.toStruct();
if isempty(S.engine_id) || isempty(S.mission_mode)
    return
end
sources = struct();
for id = reshape(fieldnames(S), 1, [])
    sources.(id{1}) = reg.source(id{1});
end
O = gbd.lib.origins(S, sources);
M = reg.missing();
defs = gbd.params.definitions();
T = gbd.ui.str(lang);
given = ~strcmp(O(strcmp({O.id}, 'mission_t')).origin, 'none') ...
    && ~strcmp(O(strcmp({O.id}, 'mission_T')).origin, 'none');
for o = O
    id = o.id;
    if strcmp(o.choice, 'entered') && isempty(o.value)
        o.value = S.(id);                           % given, its use not worked out yet
    end
    if strcmp(id, 'mission_T') || strcmp(id, 'mission_F_N') ...
            && (~given || strcmp(o.origin, 'continuous'))
        continue                                    % said with the steps of the mission
    end
    if strcmp(id, 'prop_cg_mm') && strcmp(o.origin, 'none') && ~any(strcmp({M.id}, id))
        continue                                    % the overhang that is given holds it
    end
    r = struct('id', id, 'name', T.(['owndata_name_' id]), 'group', 'known', 'value', '', ...
        'origin', o.origin, 'source', '', 'effect', '', 'where', '', 'now', '', 'ways', {{}}, ...
        'field', id, 'lacks', {{}}, 'decided', o.decided);
    if ~isempty(o.source)
        r.source = gbd.ui.prose(gbd.report.sourceText(o.source, lang), 'plain');
    end
    if strcmp(id, 'mission_t')
        if ~given && ~strcmp(o.origin, 'continuous')
            [o.origin, r.origin] = deal('none');
        end
        r.id = 'mission';
        if ~isempty(o.value)
            r.value = sprintf(T.engdata_steps, numel(o.value));
        end
        need = M(strcmp({M.id}, 'mission_mode'));
    else
        unit = defs(strcmp({defs.id}, id)).unit;
        if ~isempty(o.value) && isnumeric(o.value)
            r.value = gbd.ui.withUnit(strjoin(arrayfun(@(x) gbd.ui.fmt(x, lang), ...
                double(o.value(:).'), 'UniformOutput', false), '; '), unit, lang);
        end
        need = M(strcmp({M.id}, id));
    end
    if strcmp(o.origin, 'design')
        r.source = T.engdata_from_design;
    end
    switch o.origin
        case 'none'
            r.group = 'open';
            if ~isempty(need) && need.blocks
                r.group = 'blocks';
            elseif o.decided
                r.group = 'without';
            end
        case {'continuous', 'left_out'}
            r.group = 'without';
        case {'estimate', 'bound', 'rule'}
            if strcmp(o.choice, 'estimated')
                r.group = 'estimated';
            end
    end
    if ~strcmp(r.group, 'known')
        r = explained(r, o, need, S, T, defs, lang);
    end
    R(end + 1) = r; %#ok<AGROW>
end
[~, at] = ismember({R.group}, {'blocks', 'open', 'estimated', 'without', 'known'});
[~, order] = sort(at);
R = R(order);
end

function r = explained(r, o, need, S, T, defs, lang)
% What a value that is not given affects, where one finds it, what is used now and what
% the user can do about it.
key = r.id;
if strcmp(r.id, 'mission')
    key = 'mission_mode';
end
if isfield(T, ['input_need_' key '_why'])
    [r.effect, r.where] = deal(T.(['input_need_' key '_why']), T.(['input_need_' key '_where']));
else
    [r.effect, r.where] = deal(T.(['engdata_why_' key]), T.(['engdata_where_' key]));
end
if strcmp(r.id, 'K_transient')                      % the certificate gives it as a torque
    r.field = 'T_transient_Nm';
    r.where = sprintf(r.where, defs(strcmp({defs.id}, r.field)).(['label_' lang]));
end
r.now = nowText(r, o, T, defs, lang);
if ~isempty(need) && ~isempty(need.lacks)
    r.lacks = need.lacks;
end
undo = {};
if o.decided
    undo = {'undo'};
end
switch r.id
    case 'mission'
        r.ways = {'enter', 'continuous'};
        if ~isempty(undo)
            r.ways = undo;
        end
    case 'M_1P_Nm'
        r.ways = {'enter', 'estimate', 'left_out'};
        if strcmp(o.origin, 'left_out')
            r.ways = undo;
        elseif o.decided
            r.ways = {'enter', 'left_out', 'undo'};
        end
    case 'L10_req_h'
        r.ways = {'enter', 'usual'};
    otherwise
        if any(strcmp(r.group, {'open', 'without'}))
            r.ways = {'enter', 'without'};
            if any(strcmp(r.id, {'K_transient', 'thrust_N', 'prop_Ip_kgm2'}))
                r.ways = {'enter'};                 % the design cannot do without them
                r.now = T.engdata_waits;
            end
        else
            r.ways = {'enter', 'estimate'};
        end
        if ~isempty(undo)
            r.ways = {'enter', 'undo'};
        end
end
if any(strcmp(r.group, {'open', 'blocks'})) && any(strcmp(r.id, {'n_over_pct', 'n_cont_pct', 'prop_cg_mm'}))
    r.where = [r.where ' ' T.engdata_no_estimate];
end
if strcmp(r.id, 'M_1P_Nm') && isfield(S, 'onep_mode') && strcmp(S.onep_mode, 'left_out')
    r.now = T.owndata_lack_M_1P_Nm;
end
end

function s = nowText(r, o, T, defs, lang)
% What the design takes while the value is not given: the sentence of the dictionary, an
% estimate of the app with its value and, where it has one, its range.
switch o.origin
    case 'continuous'
        s = T.owndata_lack_continuous;
        return
    case 'left_out'
        s = T.owndata_lack_M_1P_Nm;
        return
end
key = ['input_now_' o.id];
s = '';
if ~isfield(T, key)
    return                                          % the row says what is not checked
end
s = T.(key);
if strcmp(o.origin, 'estimate') && isfield(T, [key '_estimate'])
    unit = defs(strcmp({defs.id}, o.id)).unit;
    f = @(x) gbd.ui.withUnit(gbd.ui.fmt(x, lang, 'Significant', 3), unit, lang);
    if isfield(o, 'range') && ~isempty(o.range)
        s = sprintf(T.([key '_estimate']), f(o.value), f(o.range(1)), f(o.range(2)));
    else
        s = sprintf(T.([key '_estimate']), f(o.value));
    end
elseif ~strcmp(o.origin, 'none') && ~isempty(r.value) && isscalar(o.value) && ~strcmp(o.origin, 'rule')
    s = [r.value '. ' s];
end
end
