function made = make_simscape_models(what)
%MAKE_SIMSCAPE_MODELS The Simscape Driveline models of the torsional dynamics tool.
%   make_simscape_models() builds the model of every form of drive train the app knows
%   (gbd.calc.torsion.simscapeForms, gbd.calc.torsion.simscapeModel) and saves it as
%   data/simscape/<name>.slx; they are part of the repository, so this is needed only
%   after a change of simscapeModel. Needs Simulink, Simscape and Simscape Driveline.
%   make_simscape_models('programs') builds from each model the program that runs it in the
%   compiled app, data/simscape/programs/<name>.exe, with its parameters in <name>.mat (the
%   structure rtP, whose values the app replaces, and its step [s]). A program newer than its model stays as
%   it is. build_exe calls it; the programs are not part of the repository (about 2 MB
%   each, made in about half a minute). Needs Simulink Coder and MATLAB Coder as well; the
%   compiler that comes with MATLAB (lcc) is enough.
%     The programs are of the rapid simulation target (rsim.tlc) with External Mode off, so
%     they neither wait for a connection nor open a network port, and without instructions
%     beyond the basic ones of a 64-bit processor, which lcc could not compile. Their
%     solver is the one Simscape has for real-time programs, the trapezoidal rule with a
%     fixed step and a fixed number of iterations: it becomes part of the program. The
%     solver of the model, with its variable step, would need libmwsl_solver_rtw.dll, a
%     library of Simulink Coder that the MATLAB Runtime does not have.
%   made = make_simscape_models(...) returns the files written.

if nargin < 1
    what = 'models';
end
root = fileparts(fileparts(mfilename('fullpath')));
folder = fullfile(root, 'data', 'simscape');
programs = fullfile(folder, 'programs');
step = 5e-6;                                % of the programs [s]; simscapeValues scales the time to it
made = {};
work = tempname();
mkdir(work);
start = cd(work);                           % Simulink writes its files here
clean = onCleanup(@() leave(start, work));
for f = gbd.calc.torsion.simscapeForms()
    model = fullfile(folder, [f.name '.slx']);
    if strcmp(what, 'programs')
        file = fullfile(programs, f.name);
        if isNewer([file '.exe'], model) && isNewer([file '.mat'], model)
            continue
        end
        if ~isfolder(programs)
            mkdir(programs);
        end
        load_system(model);
        done = onCleanup(@() close_system(f.name, 0));
        set_param(f.name, 'SystemTargetFile', 'rsim.tlc');
        set_param(f.name, 'ExtMode', 'off', 'MatFileLogging', 'on', 'InstructionSetExtensions', 'None', ...
            'GenerateReport', 'off', 'RTWVerbose', 'off', 'SolverType', 'Fixed-step', ...
            'Solver', 'FixedStepDiscrete', 'FixedStep', sprintf('%.17g', step));
        set_param([f.name '/Solver'], 'UseLocalSolver', 'on', 'LocalSolverChoice', 'NE_TRAPEZOIDAL_ADVANCER', ...
            'LocalSolverSampleTime', sprintf('%.17g', step), 'DoFixedCost', 'on');
        evalc('slbuild(f.name)');
        rtP = rsimgetrtp(f.name); %#ok<NASGU> saved
        copyfile(fullfile(work, [f.name '.exe']), [file '.exe']);
        save([file '.mat'], 'rtP', 'step');
        clear done
        made{end + 1} = [file '.exe']; %#ok<AGROW>
    else
        if ~isfolder(folder)
            mkdir(folder);
        end
        gbd.calc.torsion.simscapeModel(f.name, f.links);
        done = onCleanup(@() close_system(f.name, 0));
        save_system(f.name, model);
        clear done
        made{end + 1} = model; %#ok<AGROW>
    end
    fprintf('make_simscape_models: %s\n', strrep(made{end}, [root filesep], ''));
end
end

function tf = isNewer(file, than)
a = dir(file);
b = dir(than);
tf = isscalar(a) && isscalar(b) && a.datenum > b.datenum;
end

function leave(start, work)
cd(start);
rmdir(work, 's');
end
