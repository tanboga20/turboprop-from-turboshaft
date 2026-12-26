function cls = filmClass(d, psi, hole)
%FILMCLASS The tolerance class of a journal that gives a plain bearing its clearance.
%   cls = gbd.cad.drw.filmClass(d, psi, hole): the journal of the diameter d [mm] runs in a bore
%   of the ISO 286 class hole ('H6') with the relative clearance psi of the design (0.0015 is
%   1.5 thousandths of d). Of d5, e5, f5 and g5, the classes of ISO 286 that leave a clearance
%   in every part, cls is the one whose mean clearance is nearest to psi d.

letters = 'defg';
off = zeros(1, numel(letters));
[ES, EI] = gbd.std.iso286.limits(d, hole);
for k = 1:numel(letters)
    [es, ei] = gbd.std.iso286.limits(d, [letters(k) '5']);
    off(k) = abs((ES + EI - es - ei) / 2 - 1000 * psi * d);
end
[~, k] = min(off);
cls = [letters(k) '5'];
end
