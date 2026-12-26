function e = entry()
%ENTRY The catalog entry of the stand-in calculator.
%   e = stubcalc.entry() is an entry as gbd.tools.catalog gives one: the tool calc.stub
%   of the group calc, titled "Taslak mil" / "Stand-in shaft", its page definition
%   stubcalc.spec and its compute stubcalc.compute.
%
%   Shared helper of the tests (not a test itself).

e = struct('id', 'calc.stub', 'group', 'calc', 'title_tr', 'Taslak mil', 'title_en', 'Stand-in shaft', ...
    'summary_tr', 'Taslak burulma hesabı.', 'summary_en', 'Stand-in torsion calculation.', ...
    'keywords_tr', {{'mil'}}, 'keywords_en', {{'shaft'}}, 'calc', @stubcalc.spec, 'build', [], ...
    'compute', @stubcalc.compute);
end
