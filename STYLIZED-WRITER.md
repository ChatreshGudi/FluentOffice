# Stylized Writer

This fork starts from LibreOffice 26.8.3. Writer opens with a light ribbon, a pale green workspace, and quick access to command search, comments, and the Navigator. The sidebar starts closed in a fresh profile. The Home ribbon groups formatting, paragraph tools, styles, and search. Title, Heading 1, and Heading 2 are available as one-click styles.

The tab row starts with File. Save, Undo, and Redo sit in the header above it. Design collects document themes, page styles, and watermarks. Mailings brings labels, envelopes, and the mail merge workflow together. Use **View** to turn rulers back on.

## Windows preview

Double-click [Launch Writer.cmd](<Launch Writer.cmd>) on Windows x64. On first run, the launcher downloads and verifies the pinned LibreOffice release, then extracts it into `.stylized-writer` in the checkout. Each revision of the preview resources has its own profile in that folder. This lets you launch an update while a previous preview still has a document open. Open or save documents through Writer as usual.

The preview runs the upstream executable with this branch's ribbon and workspace settings. It uses Windows' light control rendering. A source build also uses the fork's rounded ribbon surface and selected-tab underline from VCL.

- The ribbon layout lives in `sw/uiconfig/swriter/ui/notebookbar.ui`.
- The preview palette and workspace defaults live in `sw/uiconfig/swriter/stylized-writer-theme.xcd`.
- The rounded ribbon painting lives in `vcl/source/control/tabctrl.cxx`.
- Writer's default interface lives in `officecfg/registry/data/org/openoffice/Office/UI/ToolbarMode.xcu`.
