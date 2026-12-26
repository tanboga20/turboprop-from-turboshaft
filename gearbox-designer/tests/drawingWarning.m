function id = drawingWarning()
%DRAWINGWARNING The warning a drawing left since lastwarn(''), '' for none.
%   id = drawingWarning() is the identifier of the last warning. The one with which MATLAB
%   releases after R2023b say, once in a session, that the computer has no graphics
%   hardware (a virtual machine) is about the computer, not about the drawing: ''.
%
%   Shared helper of the tests (not a test itself).

[~, id] = lastwarn;
if strcmp(id, 'MATLAB:graphics:HardwareUnavailable')
    id = '';
end
end
