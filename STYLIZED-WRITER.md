# Stylized Writer

This fork starts from LibreOffice 26.8.3. Writer opens with a light ribbon, a pale green workspace, and quick access to command search, comments, and the Navigator. The sidebar starts closed in a fresh profile. The Home ribbon includes Undo and Redo, quick paragraph-style cards, and a More Styles menu. The small corner arrows open the relevant LibreOffice dialogs.

The tab row starts with File. Save, Undo, and Redo sit in the header above it. Design collects document themes, page styles, and watermarks. Mailings brings labels, envelopes, and the mail merge workflow together. Use **View** to turn rulers back on.

## Windows preview

Double-click [Launch Writer.cmd](<Launch Writer.cmd>) on Windows x64. On first run, the launcher downloads and verifies the pinned LibreOffice release, then extracts it into `.stylized-writer` in the checkout. Each revision of the preview resources has its own profile in that folder. This lets you launch an update while a previous preview still has a document open. Open or save documents through Writer as usual.

By default, the preview applies this branch's ribbon layout, style cards, and workspace settings to the upstream executable. When `.stylized-writer/native-runtime` contains the fork's Windows build, the launcher also renders the rounded ribbon surface and its shadow, the selected-tab underline, and the simpler font fields. Each executable uses its own preview profile.

The Windows preview uses charcoal SVG icons for Home ribbon commands and the bundled Colibre SVG theme for other controls. Color controls show their current swatches. On the native ribbon, hover uses a light gray fill and selected buttons have a deeper gray fill and rounded outline. The blue active-tab underline matches the label width and extends on hover. It follows the Windows reduced-animation setting. Windows high-contrast settings take precedence.

With Windows transparency effects enabled on Windows 11 24H2 or later, the native Writer preview uses Desktop Acrylic with a light `#E7EFEC` tint in the workspace, tab strip, and status bar. The ribbon and document pages are opaque. The preview uses Skia's raster renderer to supply the alpha channel to Windows. Windows composites the blur. Older Windows versions and high-contrast mode use the solid colors.

- The ribbon layout lives in `sw/uiconfig/swriter/ui/notebookbar.ui`.
- The preview palette and workspace defaults live in `sw/uiconfig/swriter/stylized-writer-theme.xcd`.
- The rounded ribbon painting lives in `vcl/source/control/tabctrl.cxx`.
- Writer's default interface lives in `officecfg/registry/data/org/openoffice/Office/UI/ToolbarMode.xcu`.
