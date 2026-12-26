function msg = refusal(key, varargin)
%REFUSAL Why an operation on a drawing was not done, in both languages.
%   msg = gbd.sketch.refusal()                 no reason: the operation was done
%   msg = gbd.sketch.refusal(key, arg1, ...)   the text drwmodel_<key> of the dictionary
%                                              with its arguments (gbd.calc.shared.say)
%   msg is a struct array, 1x0 or 1x1, with the fields key, tr and en, so isempty(msg)
%   tells that the operation was done.

if nargin == 0
    msg = reshape(struct('key', {}, 'tr', {}, 'en', {}), 1, 0);
    return
end
t = gbd.calc.shared.say(['drwmodel_' key], varargin{:});
msg = struct('key', key, 'tr', t{1}, 'en', t{2});
end
