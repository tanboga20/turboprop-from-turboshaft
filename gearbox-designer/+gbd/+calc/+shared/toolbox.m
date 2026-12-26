function t = toolbox(id, tf)
%TOOLBOX Whether the toolboxes of a second method can be used here.
%   t = gbd.calc.shared.toolbox(id) looks for the products the second method id needs:
%     'pde'       Partial Differential Equation Toolbox (femodel; feature PDE_Toolbox)
%     'simscape'  Simulink, Simscape and Simscape Driveline (simulink and the block
%                 libraries fl_lib and sdl_lib; features SIMULINK, Simscape, SimDriveline)
%   A product is there when its function or library is on the path and, outside the
%   compiled app, its licence feature exists; none is checked out or loaded. t has the
%   fields
%     ok                    true when every product is there
%     name                  the full name of the first product that is missing; with ok,
%                           of the last one, the product particular to the method
%     reason_tr, reason_en  why the method is not available, with that name; '' with ok
%   For the tests, t = gbd.calc.shared.toolbox(id, tf) fixes the answer until
%   gbd.calc.shared.toolbox(id, []) releases it: tf is one logical for every product of
%   id, or one per product in the order above.
%   Nothing is thrown or warned when a product is missing; an id that is not listed is the
%   error gbd:calc:toolbox.

persistent fixed
if isempty(fixed)
    fixed = struct('pde', [], 'simscape', []);
end
switch id
    case 'pde'
        P = {'Partial Differential Equation Toolbox', 'femodel', 'PDE_Toolbox'};
    case 'simscape'
        P = {'Simulink', 'simulink', 'SIMULINK'
            'Simscape', 'fl_lib', 'Simscape'
            'Simscape Driveline', 'sdl_lib', 'SimDriveline'};
    otherwise
        error('gbd:calc:toolbox', 'No second method is called %s.', id);
end
n = size(P, 1);
if nargin > 1
    if ~any(numel(tf) == [0 1 n])
        error('gbd:calc:toolbox', '%s takes one answer or %d.', id, n);
    end
    fixed.(id) = logical(tf);
end
if isempty(fixed.(id))
    there = false(1, n);
    for k = 1:n
        there(k) = ~isempty(which(P{k, 2})) && (isdeployed || license('test', P{k, 3}));
    end
else
    there = true(1, n) & reshape(fixed.(id), 1, []);
end
t = struct('ok', all(there), 'name', P{end, 1}, 'reason_tr', '', 'reason_en', '');
if ~t.ok
    t.name = P{find(~there, 1), 1};
    reason = gbd.calc.shared.say('advanced_toolbox_missing', t.name);
    [t.reason_tr, t.reason_en] = reason{:};
end
end
