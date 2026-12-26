Turboprop Gearbox Preliminary Design (GearboxDesigner)
======================================================

The GearboxDesigner.exe in this folder makes the preliminary design of turboprop gearboxes.
It needs no MATLAB. It needs Windows 10 or Windows 11 (64 bit) and the free MATLAB Runtime R2023b.

1. MATLAB Runtime
   The Runtime is the package that runs programs written with MATLAB. MathWorks gives it free of
   charge.
   - If you used the installer (GearboxDesigner-...-Kurulum.exe), the Runtime is installed. Go on
     with step 2. The installer downloads about 1.3 GB and needs 3.1 GB on the disk.
   - If you extracted the ZIP file, there are two ways:
     a) MATLAB R2023b is on your computer. You need to install nothing else.
        Double-click GearboxDesigner-Baslat.cmd.
     b) There is no MATLAB. Download the MATLAB Runtime R2023b from the MathWorks page and
        install it. The file is about 4.6 GB.
        https://www.mathworks.com/products/compiler/matlab-runtime.html
   - The Runtime of another release does not open this program. Choose R2023b.
   - To see whether the Runtime is ready, type this at a command prompt:
     where mclmcrrt23_2.dll
     When it shows the path of a file, the Runtime is ready.

2. Opening the program
   Double-click GearboxDesigner.exe. The first start takes longer than the later ones.
   A black command window opens together with the app. Do not close it, because the app closes
   with it.
   If the program says "Could not find version 23.2 of the MATLAB Runtime", Windows cannot find
   the folder of the Runtime. Then open the program with GearboxDesigner-Baslat.cmd.

3. If Windows warns you
   The program is not signed. A signature shows Windows who published a program. This is why a
   blue window with the words "Windows protected your PC" can appear at the first start.
   - If you got the file from the download page of the app itself, click "More info".
   - Then press "Run anyway".
   To see that the file was not changed, type this at a command prompt:
     certutil -hashfile GearboxDesigner-...-exe.zip SHA256
   The value has to be the same as in the file SHA256SUMS.txt of the download page.

4. Manual
   The user manual is the file User_Manual.pdf in this folder. The Turkish one is
   Kullanim_Kilavuzu.pdf. The chapter "Your first design" takes you through a first design.

5. If you find a fault
   Open the "About" window of the app and press "Create an error report". Attach the ZIP file it
   writes to a new issue on this page, and write what you did:
   https://github.com/tanboga20/turboprop-gearbox-designer/issues
   If the program does not open at all, go to this folder at a command prompt and type:
     GearboxDesigner.exe --selftest result.json
   The program calculates an example without opening a window. If it works, the file result.json
   begins with "ok":true. If it does not, attach this file to the issue too.

6. Removing the program
   - If you used the installer: open Apps, then Installed apps in the Windows settings and remove
     GearboxDesigner. The MATLAB Runtime has a line of its own in the list. Remove it too if no
     other program uses it.
   - If you extracted the ZIP file: delete the folder.
   Your settings and your earlier designs stay in the folder %LOCALAPPDATA%\GearboxDesigner.
   Delete it if you do not want them. The installer leaves about 450 MB of files in the folder
   %LOCALAPPDATA%\MathWorks. You can delete them when the installation has ended.

The other files of the folder
   OKU.txt                  this text in Turkish
   LICENSE-exe.txt          the licence of the ready program
   LICENSE-source.txt       the licence of the source code (BSD 3-Clause)
   pages_tr.csv, pages_en.csv   where the manual describes each page

MATLAB (R). (c) 1984-2023 The MathWorks, Inc.
