function C = rearOf(O, a)
%REAROF The circles [x y R] the accessory a may not enter on the face towards the rear.
%   C = rearOf(O, a) for O = obstacles(Y, t, opt) and an element a of gbd.agb.duties. Behind a box
%   in front of the reducer the accessory hangs beside the nose. The ribs of the nose get higher
%   towards the wall, so a long accessory has to stand further out than a short one. Where its
%   length is not known, it is as long as its diameter, as in the 3D model.

PAD = 20;                                   % mm, no pad face lies further out of the box
C = O.rear;
if ~isempty(O.ribs)
    L = a.L;
    if isnan(L)
        L = a.D;
    end
    C(:, 3) = C(:, 3) + O.ribs(3) * min(max((L + PAD - O.ribs(1)) / diff(O.ribs(1:2)), 0), 1);
end
end
