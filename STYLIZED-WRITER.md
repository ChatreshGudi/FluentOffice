# Stylized Writer

This fork starts from LibreOffice 26.8.3. It gives Writer a ribbon by default, with a dedicated **Write** tab for formatting, styles, and search. **File** puts Save As alongside Save. **Insert** puts tables, media, and text tools up front. **Review** gives document comparison and merging their own group.

## Windows preview

Double-click [Launch Writer.cmd](<Launch Writer.cmd>) on Windows x64. On first run, the launcher downloads and verifies the pinned LibreOffice release, then extracts it into `.stylized-writer` in the checkout. It overlays the fork's Writer resources and uses a profile in the same folder. Open or save documents through Writer as usual.

The preview runs the upstream executable with this branch's UI resources. A full source build uses the same resource files through LibreOffice's regular build system.

- The ribbon layout lives in `sw/uiconfig/swriter/ui/notebookbar.ui`.
- Writer's default interface lives in `officecfg/registry/data/org/openoffice/Office/UI/ToolbarMode.xcu`.
