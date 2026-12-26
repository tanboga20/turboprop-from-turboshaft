function B = gearBody(in)
%GEARBODY How thick the bodies of the gears are, as the inputs of the app name it.
%   B = gbd.arch.gearBody(in): in the inputs of a run (res.R.in, gbd.arch.baseInputs), a struct with
%     planet_rim_m   rim of the planets [modules]
%     ring_rim_m     rim of the ring gear [modules]
%     web_ratio      web of a wheel [share of the face width]
%   the user's value where in has one, else what the app takes itself.
%   B = gbd.arch.gearBody() gives what the app takes itself.

B = struct('planet_rim_m', rgb_inputs().rim, 'ring_rim_m', 3.5, 'web_ratio', gbd.cad.rule('web_ratio'));
if nargin == 0
    return
end
for x = {'planet_rim_m', 'rim'; 'ring_rim_m', 'ring_rim'; 'web_ratio', 'web_ratio'}'
    if isfield(in, x{2})
        B.(x{1}) = in.(x{2});
    end
end
end
