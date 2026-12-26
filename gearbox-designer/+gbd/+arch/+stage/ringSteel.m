function steel = ringSteel(in)
%RINGSTEEL Which life curve the ring gear of a planetary stage follows.
%   steel = gbd.arch.stage.ringSteel(in) is 'case' for a carburized ring and 'nitrided' for a nitrided
%   one (gbd.std.iso6336.lifeCurve): in.ring_steel, which the material of the ring sets
%   (gbd.mat.put, input mat_ring), 'nitrided' without it.

steel = 'nitrided';
if isfield(in, 'ring_steel') && ~isempty(in.ring_steel)
    steel = in.ring_steel;
end
end
