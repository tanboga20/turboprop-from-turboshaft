function line = step(about, name, call)
%STEP One step of a CATIA script: what it does in words, its name, its call and the check.
%   line = gbd.cad.vbs.step(about, name, call): about a sentence for the reader of the script,
%   name the name of the step in the report, call one line of VBScript. line is a cellstr
%   column. BeginStep writes the name down before the call, Check ends the script when the call
%   has failed (catlib.vbs).

about = regexprep(strrep(about, ']]>', ''), '\s+', ' ');
line = {''; [''' ' about]; ['BeginStep ' gbd.cad.vbs.lit(name)]; call; 'Check'};
end
