function n = traceName(name, tag)
%TRACENAME The trace name of a quantity of a design part.
%   n = traceName(name, tag) is name when tag is empty; otherwise name with ',<tag>'
%   added before a closing ',st' (a static rating), or at its end when there is none:
%   traceName('S_F,1,st', 'sp') is 'S_F,1,sp,st' and traceName('d_o', 'in') 'd_o,in'.
%   tag is the tag of a part of gbd.arch.parts.
%
%   Shared helper of the tests (not a test itself).

if isempty(tag)
    n = name;
elseif endsWith(name, ',st')
    n = [name(1:end - 3) ',' tag ',st'];
else
    n = [name ',' tag];
end
end
