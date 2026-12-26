function res = diffCase(base, varargin)
%DIFFCASE A run of a design case with some inputs changed, made once in a MATLAB session.
%   res = diffCase(base, id, value, ...) takes the case base, enters the name-value pairs
%   as a user would and returns the gbd.run result, with or without a design; a later call
%   with the same arguments returns the kept result. base is
%     'M1'    the T700 study (studyRegistry), forced to M1; without changes designCase('M1')
%     'M4'    the study's propeller at 9000 rpm to 1500 rpm on one axis, every architecture
%             open ('auto'): a search of a second
%
%   Shared helper of the tests (not a test itself).

persistent kept
if isempty(kept)
    kept = containers.Map();
end
key = strjoin([{base}, cellfun(@(x) char(strjoin(string(x), ' ')), varargin, 'UniformOutput', false)], '|');
if strcmp(key, 'M1')
    kept(key) = designCase('M1');           % run once for every class that asks for it
end
if ~isKey(kept, key)
    reg = studyRegistry();
    if strcmp(base, 'M4')
        for c = {'axis_layout', 'coaxial'; 'architecture', 'auto'; 'n_out_rpm', 9000; 'n_prop_rpm', 1500}'
            reg.set(c{:});
        end
    end
    for k = 1:2:numel(varargin)
        reg.set(varargin{k}, varargin{k + 1});
    end
    kept(key) = gbd.run(reg);
end
res = kept(key);
end
