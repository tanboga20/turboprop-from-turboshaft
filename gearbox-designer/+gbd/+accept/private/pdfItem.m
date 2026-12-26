function it = pdfItem(label, why)
%PDFITEM The entry of a PDF that was not made, for the reason why of gbd.report.printPdf.

state = 'error';
if strcmp(why, 'no_edge')
    state = 'not_evaluated';
end
it = gbd.accept.item(label, state, gbd.calc.shared.say(['accept_pdf_' why]));
end
