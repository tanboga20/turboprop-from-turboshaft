function tf = knownSymbol(word)
%KNOWNSYMBOL Whether a word with an underscore is a symbol a reader sees typeset.
%   tf = gbd.ui.knownSymbol(word) is true for a symbol of the trace or of the dictionaries
%   that gbd.ui.prose sets with gbd.ui.sym although it is no trace symbol of one
%   subscript (gbd.trace.symbolPattern): a symbol of one or two letters with a subscript
%   of several parts (n_hunt_1: n<sub>hunt,1</sub>; m_sun,2), a Greek letter by its name
%   (alpha_n: α<sub>n</sub>), or one of the trace's symbols named by a word, the
%   outputs of the screening, the selection and the layout (offset_min, axis_ok,M0,
%   ratio_ok,k), also with an index (ratio_ok_k, pass_M1). An id of a library engine or propeller or of an example
%   (hc_d4n3_d9290) is none, whatever its stem; nor is any other word with an
%   underscore (a name of code): prose leaves it as written.

named = {'offset_min', 'axis_ok', 'rot_ok', 'ratio_ok', 'gears_ok', 'forced_ok', 'pass'};
greek = {'alpha', 'beta', 'gamma', 'delta', 'epsilon', 'zeta', 'eta', 'theta', 'kappa', ...
    'lambda', 'mu', 'nu', 'xi', 'pi', 'rho', 'sigma', 'tau', 'phi', 'chi', 'psi', 'omega', ...
    'Gamma', 'Delta', 'Theta', 'Lambda', 'Xi', 'Pi', 'Sigma', 'Phi', 'Psi', 'Omega'};
persistent ids
if isempty(ids)
    [E, P, X] = deal(gbd.lib.engines(), gbd.lib.propellers(), gbd.lib.examples());
    ids = [cellstr(E.id); cellstr(P.id); cellstr(unique(X.example))];
end
word = char(word);
if any(strcmp(word, ids))
    tf = false;
    return
end
stem = regexp(word, '^[^_]*', 'match', 'once');
base = regexp(word, '^[^,]*', 'match', 'once');
index = regexprep(base, '_[A-Za-z0-9]+$', '');   % ratio_ok_k, pass_M1: with an index
tf = ~isempty(regexp(stem, '^[A-Za-zα-ωΑ-Ω]{1,2}$', 'once')) || any(strcmp(stem, greek)) || ...
    any(strcmp(base, named)) || any(strcmp(index, named));
end
