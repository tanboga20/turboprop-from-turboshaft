function M = readMatml(file)
%READMATML The materials of an Engineering Data file of ANSYS (gbd.cad.writeMatml).
%   M = gbd.cad.readMatml(file): a row of structs with name, text (the description), rho
%   [kg/m³], E [MPa], nu, alpha [1/K], T0 [°C], Rp02 [MPa] and Rm [MPa], NaN for a property the
%   material does not have. Names and units are read from the metadata of the file, so the
%   sample libraries of ANSYS can be read as well; of a value that depends on the temperature
%   the first one is taken.
%   Error gbd:cad:matml for a file that is not of this kind or a value in a unit other than SI.

FIELDS = {'rho', 'Density', 'Density', 'kg m^-3', 1
    'E', 'Elasticity', 'Young''s Modulus', 'Pa', 1e-6
    'nu', 'Elasticity', 'Poisson''s Ratio', '', 1
    'alpha', 'Coefficient of Thermal Expansion', 'Coefficient of Thermal Expansion', 'C^-1', 1
    'T0', 'Zero-Thermal-Strain Reference Temperature', 'Zero-Thermal-Strain Reference Temperature', 'C', 1
    'Rp02', 'Tensile Yield Strength', 'Tensile Yield Strength', 'Pa', 1e-6
    'Rm', 'Tensile Ultimate Strength', 'Tensile Ultimate Strength', 'Pa', 1e-6};
try
    doc = xmlread(char(file));
catch err
    error('gbd:cad:matml', 'The file %s cannot be read: %s', char(file), err.message);
end
meta = elements(doc, 'Metadata');
if isempty(meta)
    error('gbd:cad:matml', 'No materials of ANSYS in %s.', char(file));
end
name = containers.Map();                   % one each: a Map is a handle
unit = containers.Map();
for d = [elements(meta{1}, 'PropertyDetails'), elements(meta{1}, 'ParameterDetails')]
    id = char(d{1}.getAttribute('id'));
    name(id) = textOf(d{1}, 'Name');
    parts = cellfun(@(u) [textOf(u, 'Name') powerOf(u)], elements(d{1}, 'Unit'), 'UniformOutput', false);
    unit(id) = strjoin(parts, ' ');
end
M = struct('name', {}, 'text', {}, 'rho', {}, 'E', {}, 'nu', {}, 'alpha', {}, 'T0', {}, 'Rp02', {}, 'Rm', {});
for m = elements(doc, 'BulkDetails')        % one in each Material
    r = struct('name', textOf(m{1}, 'Name'), 'text', textOf(m{1}, 'Description'), 'rho', NaN, 'E', NaN, ...
        'nu', NaN, 'alpha', NaN, 'T0', NaN, 'Rp02', NaN, 'Rm', NaN);
    for p = elements(m{1}, 'PropertyData')
        property = name(char(p{1}.getAttribute('property')));
        for v = elements(p{1}, 'ParameterValue')
            id = char(v{1}.getAttribute('parameter'));
            k = find(strcmp(FIELDS(:, 2), property) & strcmp(FIELDS(:, 3), name(id)));
            if isempty(k)
                continue
            end
            if ~strcmp(unit(id), FIELDS{k, 4})
                error('gbd:cad:matml', '%s of %s is in %s, not in %s.', name(id), r.name, unit(id), FIELDS{k, 4});
            end
            r.(FIELDS{k, 1}) = FIELDS{k, 5} * str2double(regexp(textOf(v{1}, 'Data'), '^[^,]*', 'match', 'once'));
        end
    end
    M(end + 1) = r; %#ok<AGROW>
end
end

function c = elements(node, tag)
% The elements of this tag below a node as a row of cells.
list = node.getElementsByTagName(tag);
c = cell(1, list.getLength());
for k = 1:numel(c)
    c{k} = list.item(k - 1);
end
end

function s = textOf(node, tag)
% The text of the first element of this tag, '' without one.
s = '';
e = elements(node, tag);
if ~isempty(e)
    s = strtrim(char(e{1}.getTextContent()));
end
end

function s = powerOf(unit)
s = char(unit.getAttribute('power'));
if ~isempty(s)
    s = ['^' s];
end
end
