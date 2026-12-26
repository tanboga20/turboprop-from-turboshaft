function O = origins(values, sources)
%ORIGINS Where the data of the engine, propeller, aircraft and layout of a design come from.
%   O = gbd.lib.origins(values, sources) takes the parameter values by id
%   (gbd.params.Registry toStruct, or params of a gbd.run result) and their source texts
%   (sources of the result) and gives a 1xK struct array, one element per quantity that
%   belongs to an engine and its installation and not to the app, with the fields
%     id       the input that gives it
%     value    the value the design takes, [] when the design computes it from its own shaft
%              (origin 'design') or there is none
%     origin   'published'   a document on this engine or propeller
%              'family'      a document on another model of the engine's family
%              'study'       the T700 example, for its own engine (a script that enters the
%                            study's value for it too)
%              'assumed'     an assumption an example makes and names, or the usual value the
%                            app offers for a value the user decides (L10_req_h)
%              'estimate'    a published method or published propellers with the design's own
%                            data, or a document that calls its value an estimate
%              'bound'       an upper bound from the design's own power and propeller
%              'rule'        a regulation, no limit of the engine
%              'design'      from the design's own shaft and bearings
%              'agb'         set by the app to make room for the accessory gearbox
%                            (gbd.agb.again); it does not hold the propeller's own centre of
%                            gravity
%              'user'        entered by the user or a script
%              'continuous', 'left_out'   the choice made for data that is missing
%              'none'        not known: what needs it is not evaluated
%     source   its source text, '' when it was not entered
%     choice   'entered'     the design uses a value that was entered
%              'estimated'   an estimate, a rule, a bound or the design's own shaft stands in
%              'without'     the design goes on without it, by the user's decision
%              ''            not given and not decided: gbd.params.Registry missing asks for it
%     decided  true when the user took this choice for a value that is not given
%              (gbd.params.decision, or the continuous mission and the 1P load left out)
%     range    the smallest and the largest value of an estimate the app makes itself
%              (gbd.phys.propInertia, gbd.arch.onePOf), else []
%   The design moment of the shaft (M_shaft_Nm) is among them only when it is given: a design
%   lacks nothing without it.

ids = {'K_transient', 'n_over_pct', 'n_cont_pct', 'mission_t', 'mission_T', 'mission_F_N', 'thrust_N', ...
    'prop_Ip_kgm2', 'M_1P_Nm', 'prop_cg_mm', 'L10_req_h', 'overhang_mm', 'span_prop_mm', ...
    'span_stage_mm'};
if isfield(values, 'M_shaft_Nm') && ~blank(values.M_shaft_Nm)
    ids = [ids(1:9), {'M_shaft_Nm'}, ids(10:end)];
end
used = struct('K_transient', 'K_use', 'thrust_N', 'thrust_use_N', 'prop_Ip_kgm2', 'prop_Ip_use', ...
    'M_1P_Nm', 'M_1P_use_Nm');                      % the derived value that is used
without = struct('K_transient', 'rule', 'mission_F_N', 'bound', 'thrust_N', 'bound', ...
    'prop_Ip_kgm2', 'estimate', 'M_1P_Nm', 'estimate', 'overhang_mm', 'design', 'span_prop_mm', 'design', ...
    'span_stage_mm', 'design');                     % what stands in for one not given
continuous = strcmp(values.mission_mode, 'continuous');
O = repmat(struct('id', '', 'value', [], 'origin', '', 'source', '', 'range', [], 'choice', '', ...
    'decided', false), 1, numel(ids));
for k = 1:numel(ids)
    id = ids{k};
    from = id;
    if strcmp(id, 'K_transient') && blank(values.(id)) && ~blank(values.T_transient_Nm)
        from = 'T_transient_Nm';                    % the engine's transient torque gives it
    end
    given = ~blank(values.(from));
    O(k).id = id;
    O(k).value = values.(id);
    if isfield(used, id)
        O(k).value = values.(used.(id));
    end
    if startsWith(id, 'mission_') && continuous
        O(k).origin = 'continuous';
    elseif strcmp(id, 'M_1P_Nm') && strcmp(values.onep_mode, 'left_out')
        O(k).origin = 'left_out';
    elseif given
        if isfield(sources, from)
            O(k).source = char(sources.(from));
        end
        O(k).origin = originOf(from, O(k).source);
        if strcmp(O(k).origin, 'user') && strcmp(char(values.engine_id), 'study_t700')
            own = gbd.lib.studyCase();                  % a script that holds the example's value
            if isequaln(double(values.(from)), double(own.(from)))
                O(k).origin = 'study';
            end
        end
    elseif isfield(without, id) && ~(isfield(used, id) && blank(O(k).value))
        O(k).origin = without.(id);
        O(k).range = rangeOf(id, values);
    else
        O(k).origin = 'none';
    end
    if blank(O(k).value) || any(strcmp(O(k).origin, {'continuous', 'design'}))
        O(k).value = [];
    end
    how = '';
    if ~given && isfield(sources, id)
        how = gbd.params.decision(sources.(id));
    end
    switch O(k).origin
        case {'continuous', 'left_out'}
            [O(k).choice, O(k).decided] = deal('without', true);
        case 'none'
            if strcmp(how, 'without')
                [O(k).choice, O(k).decided] = deal(how, true);
            end
        otherwise
            O(k).choice = 'estimated';
            O(k).decided = strcmp(how, 'estimated');
            if given
                [O(k).choice, O(k).decided] = deal('entered', false);
            end
    end
end
end

function r = rangeOf(id, values)
% The smallest and the largest value of the app's own estimate of input id, [] for another.
r = [];
switch id
    case 'prop_Ip_kgm2'
        [~, r] = gbd.phys.propInertia(values.prop_mass_kg, values.D_prop_m);
    case 'M_1P_Nm'
        [~, steps] = gbd.arch.onePOf(values);
        r = steps.range_Nm;
end
end

function o = originOf(id, source)
% The origin of a value of input id entered with the source text source.
t = regexp(source, '^(kütüphane|örnek): (\S+) \((.*)\)$', 'tokens', 'once');
if isempty(t)
    o = 'user';
    if startsWith(source, gbd.agb.fromBox())
        o = 'agb';
    elseif startsWith(source, gbd.ui.str('prefix_assumption', 'tr'))
        o = 'assumed';                              % the usual value the app offers
    end
elseif startsWith(t{2}, 'study_')
    o = 'study';
else
    o = 'published';
    if contains(t{3}, 'varsayım') && strcmp(t{1}, 'örnek')
        o = 'assumed';
    end
    D = gbd.lib.engineData(t{2});
    d = D(strcmp({D.quantity}, id) & strcmp({D.source}, t{3}));
    if ~isempty(d)
        if strcmp(d.kind, 'estimate')
            o = 'estimate';
        elseif strcmp(d.relation, 'family')
            o = 'family';
        end
    end
end
end

function tf = blank(x)
tf = isempty(x) || (isnumeric(x) && all(isnan(x)));
end
