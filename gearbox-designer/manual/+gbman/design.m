function res = design(name)
%DESIGN A design run the numbers of the manual come from, computed once per session.
%   res = gbman.design(name) is the result of gbd.size.run, the design the app shows after
%   Calculate with the shafts, bearings and oil its temperatures ask for, for
%     'study'   the T700 example as the app opens with it (study_t700, architecture M1)
%     'fixed'   the same with the face width ratio 0.8 (gbd.lib.studyCase)
%     'safer'   the same with a larger margin against pitting (SH_min SAFER), for the
%               chapters that compare two calculations
%     'efficient' the example searched for the goal of the best efficiency (one to three
%               minutes, gbd.goal.search), for the chapter on the goals
%     'pt6a', 't56', 'ct7'   the examples pt6a_1971, t56_a1 and ct7_9 of the library
%               with every architecture free: architecture 'auto', any axis, any direction
%               of rotation, no least offset, as the validation runs them
%               (gbd.validate.run)
%     't56real' the example t56_a1 with the arrangement (M1) and the planet number (5) of
%               the real gearbox given, as the fixed run of the validation has it
%   and is kept for the MATLAB session. gbman.design() lists the names.
%   Errors: gbman:design for another name, or for a run without a design.

persistent kept
names = {'study', 'fixed', 'safer', 'efficient', 'pt6a', 't56', 't56real', 'ct7'};
SAFER = 1.3;                                        % the example asks for 1.2
if nargin == 0
    res = names;
    return
end
if ~any(strcmp(name, names))
    error('gbman:design', 'No design run is named %s.', name);
end
if isfield(kept, name)
    res = kept.(name);
    return
end
if strcmp(name, 'fixed')
    res = gbd.size.run(gbd.lib.studyCase());
elseif any(strcmp(name, {'study', 'safer', 'efficient'}))
    reg = gbd.params.Registry();
    gbd.lib.applyExample(reg, 'study_t700');
    if strcmp(name, 'safer')
        reg.set('SH_min', SAFER);
    elseif strcmp(name, 'efficient')
        reg.set('objective', 'efficiency');
    end
    res = gbd.size.run(reg);
else
    ids = struct('pt6a', 'pt6a_1971', 't56', 't56_a1', 't56real', 't56_a1', 'ct7', 'ct7_9');
    reg = gbd.params.Registry();
    gbd.lib.applyExample(reg, ids.(name));
    free = {'architecture', 'auto'; 'axis_layout', 'any'; 'prop_rotation', 'any'; 'offset_min_mm', NaN};
    if strcmp(name, 't56real')
        free = {'architecture', 'M1'; 'planet_counts', 5};
    end
    for k = 1:size(free, 1)
        reg.set(free{k, :});
    end
    res = gbd.size.run(reg);
end
if ~res.ok
    error('gbman:design', 'The run %s gave no design: %s', name, res.message_en);
end
kept.(name) = res;
end
