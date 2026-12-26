function o = oil(id, T)
%OIL The properties of a lubricating oil at a temperature.
%   o = gbd.calc.shared.oil(id, T) gives, for the oil id of the library data/oils.csv
%   ('mil23699', 'mil7808', 'dod85734') at the temperatures T [°C] (an array), the fields
%     nu    kinematic viscosity [mm²/s], through the oil's values at 40 and 100 °C by the
%           fit of ASTM D341 (gbd.calc.shared.walther)
%     eta   dynamic viscosity [mPa·s], nu rho
%     rho   density [kg/m³], rho15 (1 - alpha_rho (T - 15))
%     cp    specific heat [J/(kg·K)], one value for the oil
%     name  the oil's name (char)
%   nu, eta and rho have the size of T (NaN for an empty T).
%   id may also be a struct with the fields nu40, nu100 [mm²/s], rho15 [kg/m³],
%   alpha_rho [1/K], cp and, optional, name: an oil given by its own values.
%   L = gbd.calc.shared.oil() is the library as a table, one row per oil, with the columns
%   id, name, nu40, nu100, rho15, alpha_rho, cp, note (which values are assumptions),
%   source_url and read_date.
%   Nothing is thrown for a user's input: the values are NaN for an unknown oil, a
%   viscosity pair the fit does not take, a temperature that is no finite number above
%   absolute zero, or one at which the density is not positive.

if nargin == 0
    o = library();
    return
end
if isempty(T)
    T = NaN;
end
o = struct('nu', NaN(size(T)), 'eta', NaN(size(T)), 'rho', NaN(size(T)), 'cp', NaN, 'name', '');
if isstruct(id)
    P = id;
    if isfield(P, 'name')
        o.name = char(P.name);
    end
else
    if ~(ischar(id) || isstring(id))
        return
    end
    persistent known names          %#ok<TLEV> the search for a goal asks for its oil at every design
    if isempty(known)
        L = library();
        [known, names] = deal(table2struct(L), string(L.id));
    end
    P = known(strcmp(names, id));
    if ~isscalar(P)
        return
    end
    o.name = char(P.name);
end
o.cp = P.cp;
o.nu = gbd.calc.shared.walther(P.nu40, P.nu100, T);
rho = P.rho15 * (1 - P.alpha_rho * (T - 15));
ok = isfinite(T) & T > -273.15 & rho > 0;
o.rho(ok) = rho(ok);
o.eta = o.nu .* o.rho * 1e-3;
end

function L = library()
file = fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), 'data', 'oils.csv');
L = gbd.lib.readLibrary(file, {'nu40', 'nu100', 'rho15', 'alpha_rho', 'cp'});
end
