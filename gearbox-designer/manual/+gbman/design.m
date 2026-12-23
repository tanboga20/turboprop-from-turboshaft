function res = design(name)
%DESIGN A design run the numbers of the manual come from, computed once per session.
%   res = gbman.design(name) is the result of gbd.run for
%     'study'   the T700 study (gbd.lib.studyCase, architecture M1)
%     'pt6a', 't56', 'ct7'   the examples pt6a_1971, t56_a1 and ct7_9 of the library
%               with every architecture free: architecture 'auto', any axis, any direction
%               of rotation, no least offset, as the validation runs them
%               (gbd.validate.run)
%     't56real' the example t56_a1 with the arrangement (M1) and the planet number (5) of
%               the real gearbox given, as the fixed run of the validation has it
%   and is kept for the MATLAB session. gbman.design() lists the names.
%   Errors: gbman:design for another name, or for a run without a design.

persistent kept
names = {'study', 'pt6a', 't56', 't56real', 'ct7'};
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
if strcmp(name, 'study')
    res = gbd.run(gbd.lib.studyCase());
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
    res = gbd.run(reg);
end
if ~res.ok
    error('gbman:design', 'The run %s gave no design: %s', name, res.message_en);
end
kept.(name) = res;
end
