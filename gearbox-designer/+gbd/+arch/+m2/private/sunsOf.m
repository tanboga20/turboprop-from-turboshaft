function g = sunsOf(s1, s2)
% The suns of the stages s1 and s2 on their quill shafts, the input and the intermediate
% shaft, as gbd.arch.layout.gearFit takes them.
g = struct('name', {'s,1', 's,2'}, 'shaft', {'in', 'mid'}, 'd', {s1.ds, s2.ds}, 'm', {s1.m, s2.m});
end
