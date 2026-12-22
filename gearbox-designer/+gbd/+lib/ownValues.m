function [values, sources, notes] = ownValues(values, sources)
%OWNVALUES The inputs of a record of an earlier version, with the engine's own data.
%   [values, sources, notes] = gbd.lib.ownValues(values, sources) takes the inputs of a
%   project file, a run of the history or a script: values, a struct by parameter id, and
%   sources, a struct of the source texts (an id without one counts as entered). A record
%   that holds the input mission_mode was written with these inputs and comes back as it is;
%   so does one without an engine.
%   Earlier versions took the mission, the 1P moment, the speed limits, the accessory mass
%   and the spans of the T700 study for every engine, some of them scaled, and started the
%   overload factor, the thrust and the bearing life at its values.
%     - A record of the study (engine_id study_t700) gets what it took then: the study's own
%       rows (gbd.lib.engineData), and at another propeller torque or thrust the 1P moment
%       and the thrusts scaled as they were, with the source src_earlier. Its design is the
%       same as before, and notes is empty.
%     - A record of any other engine loses these values, and an input the engine's own rows
%       give takes them instead. So does an overload factor, thrust or bearing life that was
%       only the starting value (source 'varsayılan', or an example's row that says so) and
%       a propeller inertia taken from the study's propeller. What the user or a script
%       entered stays.
%   notes is a struct array with the fields code ('own_data'), msg_tr and msg_en, one per
%   value that changed: its name, what it was and what the design takes now.

notes = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
if isfield(values, 'mission_mode') || ~isfield(values, 'engine_id') || isempty(values.engine_id)
    return
end
engine = char(values.engine_id);
D = gbd.lib.engineData(engine);
defs = gbd.params.definitions();
ids = {defs(~strcmp({defs.kind}, 'derived')).id};
D = D(ismember({D.quantity}, ids));
source = @(d) sprintf('kütüphane: %s (%s)', engine, d.source);

[torque, thrust] = earlierScales(values);

if strcmp(engine, 'study_t700')
    for d = D
        if ~isfield(values, d.quantity)
            [values.(d.quantity), sources.(d.quantity)] = deal(d.value, source(d));
        end
    end
    C = gbd.lib.studyCase();                        % the starting values of a script without them
    for id = {'K_transient', 'thrust_N'}
        if ~isfield(values, id{1})
            [values.(id{1}), sources.(id{1})] = deal(C.(id{1}), gbd.ui.str('src_earlier', 'tr'));
        end
    end
    if torque ~= 1
        [values.M_1P_Nm, sources.M_1P_Nm] = deal(values.M_1P_Nm * torque, gbd.ui.str('src_earlier', 'tr'));
    end
    if thrust ~= 1
        [values.mission_F_N, sources.mission_F_N] = deal(values.mission_F_N * thrust, gbd.ui.str('src_earlier', 'tr'));
    end
    return
end

% what the record took from the study: its starting values, what an example took from the
% study's propeller, and the values that were no inputs then
old = struct();
for id = {'K_transient', 'thrust_N', 'prop_Ip_kgm2', 'L10_req_h'}
    if startingValue(values, sources, id{1})
        old.(id{1}) = values.(id{1});
        [values.(id{1}), sources.(id{1})] = deal([], '');
    end
end
for d = gbd.lib.engineData('study_t700')
    if any(strcmp(ids, d.quantity)) && ~isfield(values, d.quantity)
        old.(d.quantity) = d.value;
    end
end
if isfield(old, 'M_1P_Nm')
    old.M_1P_Nm = old.M_1P_Nm * torque;
end
if isfield(old, 'mission_F_N')
    old.mission_F_N = old.mission_F_N * thrust;
end

% the engine's own rows, where nothing was entered
new = struct();
for d = D
    if ~isfield(values, d.quantity) || isempty(values.(d.quantity)) || all(isnan(values.(d.quantity)))
        [values.(d.quantity), sources.(d.quantity)] = deal(d.value, source(d));
        new.(d.quantity) = d;
    end
end
for id = reshape(fieldnames(old), 1, [])
    was = old.(id{1});
    if ~isfield(new, id{1})
        now = ['input_now_' id{1}];
        if strcmp(id{1}, 'K_transient') && isfield(new, 'T_transient_Nm')
            now = 'input_now_K_transient_limit';
        end
        notes = [notes, note(defs, id{1}, was, gbd.ui.str(now, 'tr'), gbd.ui.str(now, 'en'))]; %#ok<AGROW>
    elseif ~isequal(new.(id{1}).value, was)
        d = new.(id{1});
        kind = d.relation;                          % 'same' or 'family'
        if strcmp(d.kind, 'estimate')
            kind = 'estimate';
        end
        is = @(lang) sprintf(gbd.ui.str(['input_now_own_' kind], lang), shown(d.value, d.unit, lang));
        notes = [notes, note(defs, id{1}, was, is('tr'), is('en'))]; %#ok<AGROW>
    end
end
end

function tf = startingValue(values, sources, id)
% Whether input id holds a value whose source says that it was only the starting value of
% an earlier version, or one an example took from the study's propeller (its factor
% k = 0.02754).
tf = isfield(values, id) && isnumeric(values.(id)) && ~isempty(values.(id)) && ~all(isnan(values.(id))) ...
    && isfield(sources, id);
if tf
    s = char(sources.(id));
    tf = strcmp(s, 'varsayılan') ...
        || (startsWith(s, 'örnek: ') && (endsWith(s, '(varsayılan)') || contains(s, '0,02754')));
end
end

function [torque, thrust] = earlierScales(values)
% What an earlier version multiplied the study's 1P moment and thrust steps with for this
% record: its propeller torque and its thrust over those of the study; 1 while the record
% does not give them. The operations are those of that version, so the study gives 1.
base = rgb_inputs();
[torque, thrust] = deal(1);
S = gbd.params.Registry().toStruct();
for f = reshape(fieldnames(values), 1, [])
    if ~isempty(values.(f{1}))                      % an optional input not given stays NaN
        S.(f{1}) = values.(f{1});
    end
end
try
    S = gbd.params.derive(S);
    P = S.T_design_Nm * (S.n_out_rpm * 2 * pi / 60);
    x = P / (S.n_prop_rpm * 2 * pi / 60) / base.T_prop;
    if isscalar(x) && isfinite(x) && x > 0
        torque = x;
    end
catch
    % an input that is not filled: no run then, and nothing to keep
end
if isnumeric(S.thrust_N) && isscalar(S.thrust_N) && S.thrust_N > 0
    thrust = S.thrust_N / base.thrust;
end
end

function n = note(defs, id, was, now_tr, now_en)
% The note on input id: its value of the study, was, and what the design takes now.
d = defs(strcmp({defs.id}, id));
n = struct('code', 'own_data', ...
    'msg_tr', sprintf(gbd.ui.str('input_note_own', 'tr'), d.label_tr, shown(was, d.unit, 'tr'), now_tr), ...
    'msg_en', sprintf(gbd.ui.str('input_note_own', 'en'), d.label_en, shown(was, d.unit, 'en'), now_en));
end

function s = shown(x, unit, lang)
% A value with its unit, a row of numbers without brackets; a percent as its language
% writes it.
s = strjoin(arrayfun(@(v) gbd.ui.fmt(v, lang, 'Significant', 4), x, 'UniformOutput', false), ' / ');
if strcmp(unit, '%') && strcmp(lang, 'tr')
    s = ['%' s];
elseif ~strcmp(unit, '–')
    s = [s ' ' unit];
end
end
