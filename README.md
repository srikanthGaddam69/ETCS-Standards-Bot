# ETCS Standards Bot

Offline search bot over the standards in `...\SEQ SPL VV REPORT REV.08\INPUTS\SYS\Cenelec` and `\Subset-026`
(EN 50126/50128/50129/50657/50716, ERTMS/ETCS SUBSET-026 v3.6.0).

- Open `index.html` in Edge/Chrome. It works from disk, with no server or internet.
- Ask in plain words or type a clause number. Results are quoted passages with document and page.
- "Copy as AI prompt" copies the top passages as a grounded prompt for an approved AI assistant.

## Rebuild the index
1. `java -cp tools\pdfbox.jar tools\Extract.java "<pdf>" "raw\<Group>__<name>.txt"` for each PDF.
2. `powershell -File tools\build-index.ps1` writes `data\chunks.js`.

`raw\` and `data\` contain copyrighted standards text and are git-ignored; do not publish them.
`PRENV 50127-1` is a scanned PDF with little extractable text (needs OCR).
