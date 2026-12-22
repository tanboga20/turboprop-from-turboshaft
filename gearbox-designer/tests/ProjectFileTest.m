classdef ProjectFileTest < matlab.unittest.TestCase
%PROJECTFILETEST The project file (gbd.project: encode, decode, write, read): the inputs
%   of the design with their sources and the inputs of the tools kept through a write
%   and a read, the tool ids with their dots, only the fields of the format written,
%   unknown fields left out with a note in both languages, a newer version, another
%   schema, other units and text that is no JSON refused with their errors, and a
%   writer error that leaves the earlier file as it was.

    methods (Test)
        function testRoundTripKeepsInputsSourcesAndToolInputs(tc)
            P = studyProject();
            text = gbd.project.encode(P);
            [Q, notes] = gbd.project.decode(text);
            tc.verifyEmpty(notes);
            verifySameProject(tc, Q, P);
            % the study's optional inputs not given are null, a value given keeps its source
            tc.verifyEmpty(Q.design.inputs.T_lim_Nm.value);
            tc.verifyEqual(Q.design.inputs.P_TO_kW.source, P.design.inputs.P_TO_kW.source);
            tc.verifyEqual(Q.design.inputs.planet_counts.value, P.design.inputs.planet_counts.value);
            tc.verifySubstring(text, '"calc.stub"');
            % the stand-in tool: a number, a choice, a table and a blank field
            S = Q.tools('calc.stub').inputs;
            tc.verifyEqual(S.d_mm, []);
            tc.verifyEqual(S.P_kW, 1250);
            tc.verifyEqual(S.gear_steel, P.tools('calc.stub').inputs.gear_steel);
            tc.verifyClass(S.spectrum, 'table');
            tc.verifyEqual(S.spectrum.share_pct, [60; 40]);
            tc.verifyEqual(S.spectrum.power_pct, [100; NaN]);
            % written and read through a file, UTF-8 and all
            file = fullfile(tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder, ...
                'p.rgbproj.json');
            gbd.project.write(file, P);
            [R, notes] = gbd.project.read(file);
            tc.verifyEmpty(notes);
            verifySameProject(tc, R, P);
            tc.verifyEqual(R.design.inputs.engine_id.source, P.design.inputs.engine_id.source);
        end

        function testOnlyTheContractFieldsAreWritten(tc)
            P = studyProject();
            P.Result = struct('out', 1, 'trace', 2);
            P.tools('calc.stub') = struct('inputs', P.tools('calc.stub').inputs, 'out', 3);
            text = gbd.project.encode(P);
            J = jsondecode(text);
            tc.verifyEqual(fieldnames(J), {'schema'; 'version'; 'units'; 'language'; 'design'; 'tools'; 'ui'});
            tc.verifyEqual(J.schema, 'rgbproj');
            tc.verifyEqual(J.version, 1);
            tc.verifyEqual(J.units, 'SI-mm');
            tc.verifyEqual(J.ui.lastTool, 'design.trace');
            for key = {'"Result"', '"out"', '"trace"'}
                tc.verifyFalse(contains(text, key{1}), key{1});
            end
            tc.verifySubstring(text, newline);                      % indented
        end

        function testUnknownFieldsIgnoredWithAnInfo(tc)
            J = jsondecode(gbd.project.encode(studyProject()));
            J.extra = 5;
            J.ui.theme = 'dark';
            [P, notes] = gbd.project.decode(jsonencode(J));
            tc.verifyFalse(isfield(P, 'extra'));
            tc.verifyEqual(fieldnames(P.ui), {'lastTool'});
            tc.verifyEqual(P.ui.lastTool, 'design.trace');
            tc.assertNumElements(notes, 2);
            tc.verifyEqual({notes.code}, {'unknown_field', 'unknown_field'});
            names = {'extra', 'ui.theme'};
            for k = 1:2
                for lang = {'tr', 'en'}
                    tc.verifyEqual(notes(k).(['msg_' lang{1}]), ...
                        sprintf(gbd.ui.str('project_note_unknown', lang{1}), names{k}));
                end
            end
            tc.verifyNotEqual(notes(1).msg_tr, notes(1).msg_en);
        end

        function testNewerVersionRefusedWithAClearMessage(tc)
            J = jsondecode(gbd.project.encode(studyProject()));
            J.version = 2;
            for lang = {'tr', 'en'}
                try
                    gbd.project.decode(jsonencode(J), lang{1});
                    tc.verifyFail('a newer version was read');
                catch err
                    tc.verifyEqual(err.identifier, 'gbd:project:version');
                    tc.verifySubstring(err.message, '2');
                    tc.verifySubstring(err.message, '1');
                    tc.verifyEqual(err.message, sprintf(gbd.ui.str('project_err_version', lang{1}), '2', '1'));
                end
            end
        end

        function testNotAProjectFileRefused(tc)
            tc.verifyError(@() gbd.project.decode('{"schema": "rgbproj", '), 'gbd:project:json');
            tc.verifyError(@() gbd.project.decode('[1, 2]'), 'gbd:project:json');
            J = jsondecode(gbd.project.encode(studyProject()));
            K = J;
            K.schema = 'x';
            tc.verifyError(@() gbd.project.decode(jsonencode(K)), 'gbd:project:schema');
            K = J;
            K.units = 'SI-m';
            tc.verifyError(@() gbd.project.decode(jsonencode(K)), 'gbd:project:units');
            try
                gbd.project.decode(jsonencode(K), 'en');
                tc.verifyFail('other units were read');
            catch err
                tc.verifyEqual(err.message, sprintf(gbd.ui.str('project_err_units', 'en'), 'SI-m'));
            end
            % a value of rows that hold objects: the read error naming the input
            K = J;
            K.design.inputs.D_prop_m.value = struct('a', struct('b', 1));
            text = jsonencode(K);
            tc.verifyError(@() gbd.project.decode(text), 'gbd:project:read');
            try
                gbd.project.decode(text, 'en');
                tc.verifyFail('rows of objects were read');
            catch err
                tc.verifyEqual(err.identifier, 'gbd:project:read');
                tc.verifyEqual(err.message, sprintf(gbd.ui.str('project_err_read', 'en'), ...
                    sprintf(gbd.ui.str('project_err_value', 'en'), 'D_prop_m')));
            end
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            tc.verifyError(@() gbd.project.read(fullfile(folder, 'none.rgbproj.json')), 'gbd:project:read');
        end

        function testWriterErrorLeavesTheOldProject(tc)
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            file = fullfile(folder, 'p.rgbproj.json');
            gbd.project.write(file, studyProject());
            before = fileread(file);
            P = studyProject();
            P.design.inputs.D_prop_m.value = @sin;                  % no value a file holds
            tc.verifyError(@() gbd.project.write(file, P), 'gbd:project:value');
            P = studyProject();
            S = P.tools('calc.stub').inputs;
            S.d_mm = magic(3);                                      % a matrix: no input value
            P.tools('calc.stub') = struct('inputs', S);
            tc.verifyError(@() gbd.project.write(file, P), 'gbd:project:value');
            tc.verifyEqual(fileread(file), before);
            listed = dir(folder);
            tc.verifyEqual(setdiff({listed.name}, {'.', '..'}), {'p.rgbproj.json'});   % no temporary file
        end
    end
end

% ---------------------------------------------------------------- helpers

function P = studyProject()
% The project of the study (studyRegistry: every input with its value and source, the
% optional ones not given as []) with the inputs of the stand-in calculator: a number,
% a choice, a table with a missing cell and a blank field; the last tool the trace.
reg = studyRegistry();
defs = gbd.params.definitions();
inputs = struct();
for d = defs(~strcmp({defs.kind}, 'derived'))
    v = reg.value(d.id);
    if isnumeric(v) && isscalar(v) && isnan(v)
        v = [];
    end
    inputs.(d.id) = struct('value', {v}, 'source', char(reg.source(d.id)));
end
inputs.engine_id.source = 'kütüphane: T700 sınıfı';             % a text beyond ASCII
S = gbd.calc.defaults(stubcalc.spec());
S.P_kW = 1250;
S.d_mm = [];
S.spectrum.power_pct(2) = NaN;
tools = containers.Map('KeyType', 'char', 'ValueType', 'any');
tools('calc.stub') = struct('inputs', S);
P = struct('schema', 'rgbproj', 'version', 1, 'units', 'SI-mm', 'language', 'tr', ...
    'design', struct('inputs', inputs), 'tools', tools, 'ui', struct('lastTool', 'design.trace'));
end

function verifySameProject(tc, Q, P)
% Q is P: the same fields, inputs and tools; a table input the same columns and values
% (its units and labels belong to the definition, which the window takes them from).
tc.verifyEqual(rmfield(Q, 'tools'), rmfield(P, 'tools'));
tc.verifyEqual(sort(keys(Q.tools)), sort(keys(P.tools)));
for id = keys(P.tools)
    A = Q.tools(id{1}).inputs;
    B = P.tools(id{1}).inputs;
    tc.verifyEqual(sort(fieldnames(A)), sort(fieldnames(B)), id{1});
    for f = reshape(fieldnames(B), 1, [])
        if istable(B.(f{1}))
            tc.verifyEqual(table2struct(A.(f{1})), table2struct(B.(f{1})), f{1});
            tc.verifyEqual(A.(f{1}).Properties.VariableNames, B.(f{1}).Properties.VariableNames, f{1});
        else
            tc.verifyEqual(A.(f{1}), B.(f{1}), f{1});
        end
    end
end
end
