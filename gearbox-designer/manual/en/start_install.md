# Installing and opening

You can run the app in two ways. The ready program needs no MATLAB. The source code runs inside MATLAB R2023b. The calculations are the same in both.

Windows 10 or Windows 11 (64-bit) is required. This manual describes version {{value app.version}} of the app.

## Which file suits you?

| What is on your computer? | File to download | MATLAB licence |
| --- | --- | --- |
| No MATLAB | `GearboxDesigner-…-Kurulum.exe` | Not needed |
| No MATLAB, but the MATLAB Runtime R2023b | `GearboxDesigner-…-exe.zip` | Not needed |
| MATLAB R2023b | `GearboxDesigner-….mltbx` | Needed |

The three dots in the file name stand for the version number. “Kurulum” is the Turkish word for installation.

## The ready program

The ready program runs on the free **MATLAB Runtime** of the company MathWorks. This package runs programs written in MATLAB without MATLAB itself. No licence is needed. It must be the version R2023b, no other version works.

### With the installer

1. Check that the file you downloaded is undamaged. The section “If Windows warns you” below says how.
2. Double-click `GearboxDesigner-…-Kurulum.exe`. Stay connected to the internet. The installer downloads the Runtime from the server of MathWorks.
3. Follow the steps in the window. Read and accept the licence of the app and that of the Runtime.
4. When the installation is finished, open the app with its shortcut. If there is no shortcut, `GearboxDesigner.exe` is inside the folder you chose for the installation.

### With the ZIP file

1. Extract the ZIP file into a folder. Do not run the program from inside the ZIP file.
2. If the Runtime is not installed, download it from [the MathWorks page](https://www.mathworks.com/products/compiler/matlab-runtime.html) and install it. Choose the row R2023b in the list.
3. Double-click `GearboxDesigner.exe`.

### The first start

The first start takes longer than the later ones. A black command window also opens beside the app. Do not close it, because the app closes with it.

The PDF files of this manual, in both languages, are in the same folder as the program.

## With MATLAB

1. Open MATLAB R2023b.
2. Double-click the `.mltbx` file you downloaded and confirm the installation.
3. In the **Apps** tab of the MATLAB window, click the icon of GearboxDesigner.

If you downloaded the source code as a folder, nothing has to be installed. Open that folder in MATLAB, then type this on the command line:

`GearboxDesigner`

## What do the extra products add?

The main calculations of the app need no extra product. The programs below add something new to a few pages.

| Extra product | What does it add? | What happens without it? |
| --- | --- | --- |
| Partial Differential Equation Toolbox | Finite element analysis (FEA) on the pages {{tool advanced.toothfea}} and {{tool advanced.carrierfea}}. FEA divides the part into small elements and finds the stress from point to point. The plates of the planet carrier are sized with it too ({{tool cad.mounts}} and the detailed check). The page {{tool advanced.housingfea}} does not need this product. | The pages open and give the result of the simple method. The FEA checks stay {{ui page_state_not_evaluated}}. A message names the missing product. |
| Simulink, Simscape and Simscape Driveline | A second method on the page {{tool advanced.torsion}}. | The page calculates with its own method. |
| CATIA V5 | Real parts and the assembly on the pages of {{ui group_cad}}. | The app writes the scripts that build the parts. You can run them on another computer that has CATIA. |
| Microsoft Edge | The PDF file of the reports. | The report is written as HTML. You can open it in a browser and print it as a PDF. |

In the ready program, the products of the first two rows need no licence. The parts they need are inside the program and the Runtime.

## If Windows warns you

At the first start Windows may show a blue window and say that it protected your computer. Reason: The files of the program carry no digital signature, so Windows cannot know who wrote them.

Before you pass the warning, check that the file is the right one:

1. Type `cmd` in the search box of Windows and open the Command Prompt.
2. Type `certutil -hashfile`, leave a space and drag the file into the window. Then leave a space, type `SHA256` and press Enter.
3. Compare the long number that appears with the one beside the same name in the file `SHA256SUMS.txt` of the download page.

- If the numbers are the same, the file is sound. In the blue window click the text **More info** first, then the button **Run anyway**.
- If the numbers differ, the file is damaged or was changed. Do not run it. Delete it and download it again.

## If the program does not open

| What do you see? | Reason | What to do |
| --- | --- | --- |
| `Could not find version 23.2 of the MATLAB Runtime` | The Runtime is not installed, or Windows cannot find its folder. | If the Runtime R2023b is not installed, install it. If it is, open the program with `GearboxDesigner-Baslat.cmd` in the same folder. That file finds the folder of the Runtime itself. |
| The black window opens, but no app appears | The first start takes long. | Wait a few minutes. |
| The program still does not open | The window does not show the reason. | In the Command Prompt go to the folder of the program and type `GearboxDesigner.exe --selftest result.json`. The program calculates an example without opening a window. If the file `result.json` begins with `"ok":true`, the program works. If not, the file says which step stopped. |

## Removing the app

- **If you used the installer:** Open **Apps**, then **Installed apps** in the settings of Windows. Remove it from the row GearboxDesigner.
- **If you extracted the ZIP file:** Delete the folder.
- **If you installed it in MATLAB:** Open **Add-Ons**, then **Manage Add-Ons** in the MATLAB window. Remove it from the row GearboxDesigner.

The MATLAB Runtime is a row of its own in the list. If no other program needs it, remove it too.

Your settings and the calculations of your history stay in the folder `%LOCALAPPDATA%\GearboxDesigner`. If you install the app again, it finds them there. If you do not want them, delete the folder. The project files and reports you saved yourself are not deleted.
