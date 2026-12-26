function d = simscapeTurns(links, n)
%SIMSCAPETURNS The sense in which every rotor of a drive train really turns.
%   d = simscapeTurns(links, n) is 1 for a rotor that turns as the first one does and -1
%   for one that turns against it, for n rotors joined by links (the columns kind, i, j and
%   carrier of gbd.calc.torsion.assemble): a shaft keeps the sense, an external mesh
%   reverses it, the carrier follows the sun and the planets turn against both.

d = zeros(1, n);
d(1) = 1;
for pass = 1:n
    for q = 1:height(links)
        switch char(links.kind{q})
            case 'shaft'
                r = [links.i(q), links.j(q)];
                sense = [1 1];
            case 'external'
                r = [links.i(q), links.j(q)];
                sense = [1 -1];
            case 'sun'
                r = [links.i(q), links.carrier(q), links.j(q)];
                sense = [1 1 -1];
            otherwise
                r = [links.carrier(q), links.i(q)];
                sense = [1 -1];
        end
        k = find(d(r), 1);
        if ~isempty(k)
            d(r) = d(r(k)) * sense(k) * sense;
        end
    end
end
end
