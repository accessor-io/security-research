# Not included in this repository

| Pattern | Reason |
|---------|--------|
| `*.pcapng`, `*.pcap` | Captures may contain secrets or third-party traffic. |
| `*.dmg` | Binary installers, large. |
| `*evidence_archive*.tar.gz` | Archive > GitHub single-file limit (100 MB). |
| `superform-research/**/node_modules` | Dependencies; reinstall from lockfiles if present. |
| `superform-research/**/.git` | Nested clones removed. |
| `analysis/TRACE_RAW.txt` | Exceeds GitHub file size limit. |
| `misc-reports/**/*phone_*` | Personal/PII-oriented filenames excluded. |
| `misc-reports/**/*.mtgx` | Maltego project files (often sensitive). |

Re-add locally if you use Git LFS or split archives.
