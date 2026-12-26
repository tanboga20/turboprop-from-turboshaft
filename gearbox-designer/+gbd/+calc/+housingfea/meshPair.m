function m = meshPair()
%MESHPAIR The two meshes a housing is judged with.
%   m = gbd.calc.housingfea.meshPair() is [1 1.4]: how many times as long their elements are as those of
%   gbd.calc.housingfea.elementSize. The tilts come from the first one. Of a stress the larger one counts
%   (gbd.calc.housingfea.strengthOf), as neither mesh finds every peak. The page of the housing
%   (gbd.calc.housingfea.compute) and the last step of its sizing (gbd.calc.housingfea.sizeHousing) both
%   take them from here, so that a housing the sizing keeps holds on the page too.

m = [1, 1.4];
end
