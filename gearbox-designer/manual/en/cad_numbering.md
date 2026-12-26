# {{tool cad.numbering}}

## What it does

Every part has a number. On this page you decide what the numbers look like.

The number appears in the parts list, on the drawing and in the production documents. The name of the CATIA file comes from it too. So you see at once to which part a file belongs.

## When to use it

Use it before you build the parts in CATIA. If you change the numbers later, the files of the earlier job keep their old names. The new list and the old files then no longer agree.

If you have no numbering rule of your own, you can skip this page. The starting template of the app gives every part a number of its own.

## Inputs

| Field, button or column | What does it do? |
| --- | --- |
| {{ui cadpages_go_design}} | Appears when there is no up-to-date design and takes you to the page where you calculate it. |
| {{ui cadpages_num_project}} | The short name of the project. It stands at the start of the number. |
| {{ui cadpages_num_template}} | The pattern of the number. Each symbol is replaced by the value of the part. |
| {{ui cadpages_num_reset}} | Sets the template and the project name back to their starting values. |
| `<proje>` | This button adds the symbol of the project name to the end of the template. |
| `<grup>` | This button adds the symbol of the part group. |
| `<sıra>` | This button adds the symbol of the sequence number. The template must contain this symbol. |
| {{ui cadpages_num_col_part_no}} | The number the template gives to this part. |
| {{ui cadpages_num_col_name}} | The name of the part. |
| {{ui cadpages_num_col_group}} | The group the part belongs to. |
| {{ui cadpages_num_col_file}} | The name of the part’s file in CATIA. |

{{shot cad_numbering_page}}

## Step by step

1. Type the short name of the project in the field {{ui cadpages_num_project}} (1).
2. Type the pattern you want in the field {{ui cadpages_num_template}} (2). You can also press the button of a symbol to add it.
3. Read the example in bold type. It shows the number and the file name of the first part.
4. If a warning appears, follow the advice in its row. The app does not use a template with an error.
5. Look at a few numbers in the table. Then go to the page {{tool cad.parts}}.

## Reading the result

The three symbols of the template carry this information:

| Symbol | What takes its place? |
| --- | --- |
| `<proje>` | The project name you typed. |
| `<grup>` | The number of the group, with two digits. 01 is the first stage, 02 the second stage, 03 the shafts, 04 the housing and 09 the bought parts. |
| `<sıra>` | The place of the part in the list, written with three digits. |

You can write the number of digits inside the symbol. For example, `<sıra:4>` writes the sequence with four digits.

The other letters you type in the template stay as they are. CATIA does not accept Turkish letters in a file name. So the file name has s for ş and i for ı.

## Example

Calculate the CT7-9 design as in the chapter {{ref start_first}} and open this page. Type `CT7` as the project name. Type `<proje>-<grup>-<sıra:4>` as the template.

The numbers now begin with `CT7-` and end with a sequence of four digits. The two digits in the middle name the group. If you delete the symbol `<sıra:4>` from the template, the page warns you. Parts of the same group would then get the same number.

## Limits and common problems

| What do you see? | Why? | What should you do? |
| --- | --- | --- |
| The template is not accepted | It has no sequence symbol, or a symbol is misspelt. | Press the button `<sıra>` and delete the wrong symbol. |
| A character is not accepted | Windows does not allow this character in a file name. | Type a hyphen in its place. |
| A warning about a long file name | The folder path and the file name together can exceed the limit of Windows. | Shorten the project name. |

- When the design changes, the number of parts can change too. The same part can then get another sequence number.
- The number does not carry a revision. You type the revision of a drawing on the page {{tool cad.drawings}}.
