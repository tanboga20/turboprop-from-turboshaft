function YX = sizeFactor(mn)
%SIZEFACTOR The size factor Y_X of the tooth root strength at the normal module mn [mm].
%   YX = gbd.calc.shared.sizeFactor(mn) is the long life value of ISO 6336-3 for
%   case-hardened, nitrided and nitrocarburized steels: 1 up to mn = 5 mm, 1.05 - 0.01 mn
%   above it, 0.8 from 25 mm on. The static value is 1 at every module, so a static
%   check takes no Y_X. mn may be an array. The design rates with it too, whose modules go
%   from 1.25 to 8 mm: gbd.arch.stage.lifeRating and gbd.goal.grid.

YX = min(max(1.05 - 0.01 * mn, 0.8), 1);
end
