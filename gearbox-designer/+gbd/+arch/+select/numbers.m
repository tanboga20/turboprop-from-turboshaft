function in = numbers(in, part)
%NUMBERS The inputs a search calculates with: those of a run without the names of its materials.
%   in = gbd.arch.select.numbers(in): the search reads the values of a grade (gbd.mat.put), never its
%   name (in.mat). So two steels with the same values give the same search, and it is made once.
%   in = gbd.arch.select.numbers(in, 'ring') also leaves out the strength of the ring: for what does not
%   depend on it, the first stage and the layout.

out = {'mat'};
if nargin > 1 && strcmp(part, 'ring')
    out = [out, {'ring_sHlim', 'ring_sFlim', 'ring_steel', 'ring_ZNT_static', 'ring_YNT_static'}];
end
in = rmfield(in, intersect(out, fieldnames(in)));
end
