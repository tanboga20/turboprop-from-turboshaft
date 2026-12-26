function t = thickness(x)
%THICKNESS How thick each zone of the housing is.
%   t = gbd.cad.plan.thickness(x) with the fields [mm]
%     shell    the shell round the stages
%     rear     the wall at the engine side, front the wall behind the front nose
%     nose     the tube of a nose and the wall at its end
%     tip      the ring of metal round a bearing that stands in a nose
%     hub      the same round every other bearing
%     plate    the plate between two stages
%   x is a struct with some of these fields, a number for one thickness of the whole
%   housing, or [] for rule('housing_wall'). What x leaves out follows: the walls, the nose and the
%   hubs the shell, the tip the nose, the plate rule('housing_plate_t').

if nargin < 1 || isempty(x)
    x = struct();
elseif isnumeric(x)
    x = struct('shell', x);
end
t = struct('shell', gbd.cad.rule('housing_wall'), 'rear', [], 'front', [], 'nose', [], 'tip', [], 'hub', [], ...
    'plate', gbd.cad.rule('housing_plate_t'));
for f = reshape(fieldnames(t), 1, [])
    if isfield(x, f{1}) && ~isempty(x.(f{1})) && isfinite(x.(f{1}))
        t.(f{1}) = x.(f{1});
    end
    if isempty(t.(f{1}))
        t.(f{1}) = t.shell;
        if strcmp(f{1}, 'tip')
            t.tip = t.nose;
        end
    end
end
end
