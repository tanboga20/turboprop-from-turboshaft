function writeMatml(M, file, lang)
%WRITEMATML Materials as a file ANSYS Workbench reads into its Engineering Data.
%   gbd.cad.writeMatml(M, file, lang): M the materials of gbd.cad.planMaterials, lang 'tr' or
%   'en' for the description of each. The file is MatML 3.1 inside the EngineeringData element
%   of ANSYS, UTF-8, in SI units; elements, names, qualifiers and units are those of the
%   sample libraries ANSYS 2023 R1 installs (Addins/EngineeringData/Samples), where the file
%   version 19.4.0.79 comes from. Each material has density, isotropic elasticity (with bulk
%   and shear modulus, E / 3(1 - 2 nu) and E / 2(1 + nu)), the secant coefficient of thermal
%   expansion with its reference temperature, tensile yield and tensile ultimate strength;
%   a property without a value is left out.
%   gbd.cad.readMatml reads it back. Error gbd:io:write.

U = units();
[prop, param] = deal(cell(1, 0));
body = cell(1, numel(M));
for k = 1:numel(M)
    m = M(k);
    m.K = m.E / (3 * (1 - 2 * m.nu));
    m.G = m.E / (2 * (1 + m.nu));
    iso = {'Behavior', 'Isotropic'};
    data = [property('Density', {}, {'Density', m.rho}, true), ...
        property('Coefficient of Thermal Expansion', [{'Definition', 'Secant'}, iso], ...
            {'Coefficient of Thermal Expansion', m.alpha}, true), ...
        property('Zero-Thermal-Strain Reference Temperature', [{'Definition', 'Secant'}, iso], ...
            {'Zero-Thermal-Strain Reference Temperature', m.T0, ...
            'Material Property', 'Coefficient of Thermal Expansion'}, false), ...
        property('Elasticity', [iso, {'Derive from', 'Young''s Modulus and Poisson''s Ratio'}], ...
            {'Young''s Modulus', 1e6 * m.E, 'Poisson''s Ratio', m.nu, 'Bulk Modulus', 1e6 * m.K, ...
            'Shear Modulus', 1e6 * m.G}, true), ...
        property('Tensile Yield Strength', {}, {'Tensile Yield Strength', 1e6 * m.Rp02}, false), ...
        property('Tensile Ultimate Strength', {}, {'Tensile Ultimate Strength', 1e6 * m.Rm}, false)];
    body{k} = [{'      <Material>', '        <BulkDetails>', ['          <Name>' esc(m.name) '</Name>'], ...
        ['          <Description>' esc(m.(['text_' lang])) '</Description>'], ...
        '          <Class>', '            <Name>Alloy</Name>', '          </Class>'}, data, ...
        {'        </BulkDetails>', '      </Material>'}];
end
meta = cell(1, 0);
for k = 1:numel(param)
    meta = [meta, {sprintf('        <ParameterDetails id="pa%d">', k - 1), ...
        ['          <Name>' esc(param{k}) '</Name>']}, U(param{k}), {'        </ParameterDetails>'}]; %#ok<AGROW>
end
for k = 1:numel(prop)
    meta = [meta, {sprintf('        <PropertyDetails id="pr%d">', k - 1), '          <Unitless />', ...
        ['          <Name>' esc(prop{k}) '</Name>'], '        </PropertyDetails>'}]; %#ok<AGROW>
end
txt = strjoin([{'<?xml version="1.0" encoding="UTF-8"?>', ...
    '<EngineeringData version="19.4.0.79" versiondate="6/9/2017 12:12:00 PM">', '  <Notes>', '  </Notes>', ...
    '  <Materials>', '    <MatML_Doc>'}, body{:}, {'      <Metadata>'}, meta, {'      </Metadata>', ...
    '    </MatML_Doc>', '  </Materials>', '</EngineeringData>', ''}], newline);
gbd.io.writeAtomic(file, txt);

    function s = property(name, qualifiers, values, byTemperature)
        % The lines of one property, none when a value of it is not known.
        s = cell(1, 0);
        numbers = cellfun(@(x) x, values(cellfun(@isnumeric, values)));
        if any(isnan(numbers))
            return
        end
        s = {sprintf('          <PropertyData property="pr%d">', idOf('property', name)), ...
            '            <Data format="string">-</Data>'};
        if byTemperature
            qualifiers = [qualifiers, {'Field Variable Compatible', 'Temperature'}];
        end
        for j = 1:2:numel(qualifiers)
            s{end + 1} = ['            ' qualifier(qualifiers{j}, qualifiers{j + 1})]; %#ok<AGROW>
        end
        if byTemperature
            s = [s, value('Options Variable', 'Interpolation Options', {'AlgorithmType', ...
                'Linear Multivariate', 'Normalized', 'True', 'Cached', 'True'})];
        end
        for j = 1:2:numel(values)
            if isnumeric(values{j + 1})
                s = [s, value(values{j}, values{j + 1}, {'Variable Type', 'Dependent'})]; %#ok<AGROW>
            else
                s = [s, value(values{j}, values{j + 1}, {})]; %#ok<AGROW>
            end
        end
        if byTemperature                   % one row for every temperature, as ANSYS writes it
            s = [s, value('Temperature', 7.88860905221012e-31, {'Variable Type', 'Independent', ...
                'Field Variable', 'Temperature', 'Default Data', '22', 'Field Units', 'C', ...
                'Upper Limit', 'Program Controlled', 'Lower Limit', 'Program Controlled'})];
        end
        s{end + 1} = '          </PropertyData>';
    end

    function s = value(name, x, qualifiers)
        [format, text] = deal('string', x);
        if isnumeric(x)
            [format, text] = deal('float', sprintf('%.15g', x));
        end
        s = {sprintf('            <ParameterValue parameter="pa%d" format="%s">', idOf('parameter', name), format), ...
            ['              <Data>' esc(text) '</Data>']};
        for j = 1:2:numel(qualifiers)
            s{end + 1} = ['              ' qualifier(qualifiers{j}, qualifiers{j + 1})]; %#ok<AGROW>
        end
        s{end + 1} = '            </ParameterValue>';
    end

    function n = idOf(list, name)
        % The number of a property or parameter in the metadata, a new one at its first use.
        if strcmp(list, 'property')
            if ~any(strcmp(prop, name))
                prop{end + 1} = name;
            end
            n = find(strcmp(prop, name)) - 1;
        else
            if ~any(strcmp(param, name))
                param{end + 1} = name;
            end
            n = find(strcmp(param, name)) - 1;
        end
    end
end

function s = qualifier(name, text)
s = ['<Qualifier name="' name '">' esc(text) '</Qualifier>'];
end

function s = esc(s)
s = strrep(strrep(strrep(s, '&', '&amp;'), '<', '&lt;'), '>', '&gt;');
end

function U = units()
% The unit lines of each parameter, as in the sample libraries.
of = @(quantity, varargin) [{['          <Units name="' quantity '">']}, varargin, {'          </Units>'}];
one = @(name) sprintf('            <Unit>\n              <Name>%s</Name>\n            </Unit>', name);
per = @(name, n) sprintf('            <Unit power="-%d">\n              <Name>%s</Name>\n            </Unit>', n, name);
U = containers.Map();
for name = {'Young''s Modulus', 'Bulk Modulus', 'Shear Modulus', 'Tensile Yield Strength', 'Tensile Ultimate Strength'}
    U(name{1}) = of('Stress', one('Pa'));
end
for name = {'Poisson''s Ratio', 'Options Variable', 'Material Property'}
    U(name{1}) = {'          <Unitless />'};
end
for name = {'Temperature', 'Zero-Thermal-Strain Reference Temperature'}
    U(name{1}) = of('Temperature', one('C'));
end
U('Density') = of('Density', one('kg'), per('m', 3));
U('Coefficient of Thermal Expansion') = of('InvTemp1', per('C', 1));
end
