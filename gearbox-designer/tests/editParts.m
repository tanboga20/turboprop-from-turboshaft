function P = editParts()
%EDITPARTS Parts of a part plan for the tests of the part editor.
%   P = editParts() is a struct array of parts of gbd.cad.part, sizes as in the T700 study:
%     1 'mid_shaft'    a shaft of 50 x 30 mm, 176 mm long, two bearings and a gear seat
%     2 'planet_pin'   a pin of 28 x 14 mm, 60 mm long
%     3 'pinion'       a gear of 31 teeth cut on a shaft of 40 x 20 mm
%     4 'gear'         a disc gear of 112 teeth with hub, rim and web
%     5 'sun'          a solid disc gear of 39 teeth
%     6 'planet'       a planet of 31 teeth, its bore a raceway
%
%   Shared helper of the tests (not a test itself).

P = gbd.cad.part.shaft('mid_shaft', spec(50, 30, {0, 22, 'journal', 100; 60, 110, 'free', NaN; ...
    150, 176, 'journal', 120}));
P(2) = gbd.cad.part.pin('planet_pin', 28, 60, 14, struct('b', 40, 'qty', 5));
S = gbd.cad.part.shaft('pinion', spec(40, 20, {0, 18, 'journal', 80; 45, 97, 'free', NaN; 124, 142, 'journal', 80}));
S.z0 = 45;
P(3) = gbd.cad.part.gear('pinion', struct('z', 31, 'mn', 2, 'alpha_n', 20, 'beta', 15, 'hand', 'right', ...
    'b', 52), [], struct('shaft', S));
P(4) = gbd.cad.part.gear('gear', struct('z', 112, 'mn', 2, 'alpha_n', 20, 'beta', 15, 'hand', 'left', ...
    'b', 40), struct('bore', 50));
P(5) = gbd.cad.part.gear('sun', struct('z', 39, 'mn', 2.25, 'alpha_n', 20, 'b', 40), struct('bore', 50));
P(6) = gbd.cad.part.gear('planet', struct('z', 31, 'mn', 2.25, 'alpha_n', 20, 'b', 40), ...
    struct('bore', 44, 'bore_type', 'raceway'), struct('qty', 5));
end

function s = spec(d_o, d_i, rows)
s = struct('d_o', d_o, 'd_i', d_i, 'stations', cell2struct(rows, {'z0', 'z1', 'role', 'D_brg'}, 2).');
end
