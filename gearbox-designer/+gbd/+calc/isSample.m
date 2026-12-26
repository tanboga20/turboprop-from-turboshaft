function tf = isSample(d)
%ISSAMPLE Whether the value an input of a calculator starts with is a mere sample.
%   tf = gbd.calc.isSample(d) is true when the source of the input d (an element of the
%   inputs of gbd.calc.validateSpec) says that its default is a sample: a value that only
%   fills the page, such as the length of a pipe or the torque of a flange, and that
%   belongs to no design. A default that is a general recommendation or a property of a
%   material is none. The pages mark a sample until the design or the user gives the value.
tf = ~isempty(regexpi(d.source_tr, '(örnek değer|örnektir)', 'once'));
end
