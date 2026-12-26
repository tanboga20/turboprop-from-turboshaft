function tf = stoppedByError(res)
%STOPPEDBYERROR Whether a run ended with an error of the calculation (gbd.run), which says nothing
%   about the inputs: "no design suits these inputs" would be wrong then.
%   tf = gbd.tools.design.stoppedByError(res)

tf = ~isempty(res) && ~isequal(res.ok, true) && startsWith(char(res.message_en), 'Unexpected error');
end
