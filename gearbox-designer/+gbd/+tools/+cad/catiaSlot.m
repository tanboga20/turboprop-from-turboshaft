function catiaSlot(app, what)
%CATIASLOT The slot of the status bar that tells whether CATIA answers.
%   gbd.tools.cad.catiaSlot(app)             makes the slot when the window opens. CATIA is not
%                                            asked then
%   gbd.tools.cad.catiaSlot(app, 'relabel')  writes it again in the language of the window
%   gbd.tools.cad.catiaSlot(app, c)          shows c, what gbd.cad.probe has found; the CAD
%                                            pages call it after they have looked
%   A press looks for CATIA (gbd.cad.probe, which never starts it), shows the answer and opens
%   the page Connection and check, which says what to do.

if ~isfield(app.StatusSlots, 'catia')
    addStatusSlot(app, 'catia', 'Action', @() pressed(app));
end
b = app.StatusSlots.catia;
if nargin < 2
    b.UserData = [];
elseif isstruct(what)
    b.UserData = what;
end
c = b.UserData;
lang = language(app);
[text, tone, tip] = deal(gbd.ui.str('cadrun_slot_ask', lang), 'info', gbd.ui.str('cadrun_slot_tip', lang));
if ~isempty(c)
    tip = strtrim([c.(['msg_' lang]) ' ' c.(['action_' lang])]);
    if strcmp(c.state, 'connected')
        [text, tone] = deal(sprintf(gbd.ui.str('cadrun_slot_on', lang), c.version), 'ok');
    else
        tone = 'error';
        text = gbd.ui.str(['cadrun_slot_' c.state], lang);
    end
end
setStatusSlot(app, 'catia', text, tone, tip);
end

function pressed(app)
gbd.tools.cad.catiaSlot(app, gbd.cad.probe());
openTool(app, 'cad.link');
end
