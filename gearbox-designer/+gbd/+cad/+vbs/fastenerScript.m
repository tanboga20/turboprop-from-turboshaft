function [txt, data] = fastenerScript(X)
%FASTENERSCRIPT The CATIA script that adds bolts, nuts, washers and pins to the assembly.
%   [txt, data] = gbd.cad.vbs.fastenerScript(X): X of gbd.cad.fastenerPlan, txt the text of
%   <X.file>.wsf (gbd.cad.vbs.scriptFile), data that of <X.file>.csv (gbd.cad.vbs.placeTable).
%
%   The script makes a product of its own, CAD\<X.file>.CATProduct: the assembly, which has to be
%   there, and round it the pieces, each fixed at its place. A piece is a part of the catalogue
%   that was installed with the user's CATIA, set to the size of the table and saved in the folder
%   CAD of the job; the catalogue is only read. A size it does not have is left out and named in
%   the report. A CATIA without the catalogue gets no such product: the script says so, 'no_catalogue;...',
%   and ends without an error (MakePieces of catlib.vbs).

lit = @gbd.cad.vbs.lit;
line = {''; ''' The report of this run. A product that is already there is left as it is.'
    sprintf('StartReport %s, %s', lit(X.file), lit(['CAD\' X.file '.CATProduct']))
    ''; ''' The assembly must have been built before.'
    sprintf('NeedParts Array(%s)', lit(X.instances(1).file))
    'Connect'
    'On Error Resume Next'};
steps = {'Every bolt, nut, washer and pin of the table once, from the parts catalogue of this CATIA', 'Pieces', 'MakePieces'
    'A new, empty product', 'NewProduct', sprintf('NewProduct %s, %s', lit(X.file), lit(X.name_tr))
    'The assembly and round it every piece at its place', 'Instances', 'AddListed'
    'The colours of the table; the assembly keeps its own', 'Colours', 'PaintListed'
    'Everything stays where it is', 'Fix', 'FixListed'
    'The constraints carried out', 'Update', 'SettleConstraints'
    'The places CATIA has for the instances', 'ListInstances', 'ListInstances'
    'The product saved in the folder CAD', 'Save', 'SaveProduct'};
for k = 1:size(steps, 1)
    line = [line; gbd.cad.vbs.step(steps{k, :})]; %#ok<AGROW>
end
txt = gbd.cad.vbs.scriptFile([X.file '.wsf'], sprintf('builds %s, %s. The places stand in %s.csv', ...
    X.file, X.name_en, X.file), [line; {''; 'EndReport'}]);
data = gbd.cad.vbs.placeTable(X.instances);
end
