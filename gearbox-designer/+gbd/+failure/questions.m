function q = questions()
%QUESTIONS The four effects the short list of the failure analysis asks for.
%   q = gbd.failure.questions() is a 1x4 struct array: id ('stops', 'overspeed', 'release', 'debris'),
%   key (its heading in the dictionary) and effects, the ids of data/failure/effects.csv that count
%   for it. A gearbox that leaves the engine takes the propeller with it, so it counts as 'release'.
%   A turbine that overspeeds may burst, so it counts as 'debris'.

q = struct('id', {'stops', 'overspeed', 'release', 'debris'}, ...
    'key', {'failure_ask_stops', 'failure_ask_overspeed', 'failure_ask_release', 'failure_ask_debris'}, ...
    'effects', {{'stops'}, {'prop_overspeed'}, {'release', 'separation'}, {'debris', 'turbine_overspeed'}});
end
