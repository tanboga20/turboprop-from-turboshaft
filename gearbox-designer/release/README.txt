GearboxDesigner - preliminary design of turboprop propeller gearboxes
=====================================================================

The GearboxDesigner.exe in this folder runs without opening MATLAB. It needs Windows 10 or
11 (64-bit) and the free MATLAB Runtime R2023b.

1. MATLAB Runtime
   - If you used the installer (GearboxDesigner-...-Kurulum.exe), the Runtime is installed; go
     on with step 2.
   - If you unpacked the ZIP file, there are two ways:
     a) MATLAB R2023b is installed on the computer: the folder runtime\win64 of the
        installation must be on the PATH (as a rule
        C:\Program Files\MATLAB\R2023b\runtime\win64).
     b) No MATLAB: download the MATLAB Runtime R2023b from the MathWorks page and install it:
        https://www.mathworks.com/products/compiler/matlab-runtime.html
   - To check, type this at a command prompt: where mclmcrrt23_2.dll
     When it shows a path, the Runtime is ready. Another release does not work.
   - When the program says "Could not find version 23.2 of the MATLAB Runtime", the Runtime is
     not installed, or its folder is not on the PATH. The installer cannot add the folder to
     a PATH that is very long already. Then open the program with GearboxDesigner-Baslat.cmd
     in this folder.

2. Start
   Double-click GearboxDesigner.exe. The first start takes longer than the later ones.
   The files are not signed; the first time, Windows may show a blue window saying that it
   stopped an app it does not know. If you downloaded the file from the release page and its
   SHA-256 is the one in SHA256SUMS.txt, choose "More info", then "Run anyway". To see the
   value: certutil -hashfile <file> SHA256

3. Manual
   The user manual (User_Manual.pdf) and its Turkish original (Kullanim_Kilavuzu.pdf) are in
   this folder.

4. Trying it out (optional)
   At a command prompt: GearboxDesigner.exe --selftest result.json
   The program computes a study without opening a window and writes the result to the file;
   the file must begin with "ok":true.

5. Removing it
   If you used the installer: Settings > Apps > Installed apps > GearboxDesigner. The MATLAB
   Runtime has a line of its own in the list; remove it too when no other app uses it.
   If you unpacked the ZIP file, delete the folder.
   Your settings and the history of your designs stay in %LOCALAPPDATA%\GearboxDesigner; delete
   that folder too when you do not want them. The installer leaves about 450 MB of files under
   %LOCALAPPDATA%\MathWorks; they can be deleted once the installation has ended.

Licence: LICENSE-exe.txt. The source code is offered under the BSD 3-Clause licence
(LICENSE-source.txt).
MATLAB (R). (c) 1984-2023 The MathWorks, Inc.
